# ==============================================================================
# Project: Thermal Safety Margins, Metabolic Constraints, and Predicted Range Expansion
# Script: 03_physiological_modeling.R
# Author: Muhammad Onimisi, Bello
# Description: Fits physiological models (ANCOVA, TPC polynomials, GLMs) and
#              generates publication-quality visualizations.
# ==============================================================================

# Set seed
set.seed(42)

# Load libraries
library(tidyverse)

# Ensure figures directory exists
if (!dir.exists("figures")) {
  dir.create("figures")
}

# Check if data exists
if (!file.exists("data/fish_physiological_data.csv")) {
  stop("Error: 'data/fish_physiological_data.csv' not found. Run '01_data_simulation.R' first.")
}

df <- read_csv("data/fish_physiological_data.csv")

# Ensure factors are set correctly
df <- df %>%
  mutate(
    species_factor = factor(species, levels = c("Clarias gariepinus", "Oreochromis niloticus", "Chrysichthys nigrodigitatus", "Lates niloticus")),
    accl_temp_factor = factor(acclimation_temp),
    habitat_factor = factor(habitat_type, levels = c("Rural", "Urban"))
  )

# ------------------------------------------------------------------------------
# 1. CTmax Modeling: ANCOVA, Post-hoc & Effect Size
# ------------------------------------------------------------------------------
message("\n============================================================")
message("1. CTMAX MODELING (ANCOVA)")
message("============================================================")

# Fit ANCOVA: acclimation temperature as numeric, species as factor
ancova_ctmax <- lm(ctmax ~ species_factor * acclimation_temp, data = df)
summary_ancova <- summary(ancova_ctmax)
print(summary_ancova)

# Also run as ANOVA with factor(temperature) for Tukey post-hoc tests
anova_ctmax <- aov(ctmax ~ species_factor * accl_temp_factor, data = df)
anova_summary <- summary(anova_ctmax)
print(anova_summary)

# Calculate Effect Size (Partial Eta-Squared, np2)
# np2 = SSeffect / (SSeffect + SSerror)
ss_table <- as.data.frame(anova_summary[[1]])
ss_error <- ss_table["Residuals", "Sum Sq"]
ss_table <- ss_table %>%
  rownames_to_column(var = "Effect") %>%
  filter(Effect != "Residuals") %>%
  mutate(partial_eta_sq = `Sum Sq` / (`Sum Sq` + ss_error))

message("\nEffect Sizes (Partial Eta-Squared) for CTmax Model:")
print(ss_table %>% select(Effect, `Sum Sq`, `Mean Sq`, `F value`, `Pr(>F)`, partial_eta_sq))

# Post-hoc pairwise comparisons (Tukey's HSD)
tukey_ctmax <- TukeyHSD(anova_ctmax, which = "species_factor")
message("\nTukey's HSD pairwise species comparisons:")
print(tukey_ctmax)

# ------------------------------------------------------------------------------
# 2. Metabolic Performance: TPC Fitting for Aerobic Scope (AS)
# ------------------------------------------------------------------------------
message("\n============================================================")
message("2. METABOLIC PERFORMANCE CURVES & OPTIMAL TEMPERATURE (Topt)")
message("============================================================")

# For each species, we fit a quadratic polynomial to Aerobic Scope:
# AS = beta0 + beta1 * Temp + beta2 * Temp^2
# The optimal temperature T_opt is calculated as: -beta1 / (2 * beta2)
tpc_results <- tibble()

species_list <- unique(df$species)
for (sp in species_list) {
  sp_data <- df %>% filter(species == sp)
  
  # Fit quadratic model
  fit_as <- lm(aerobic_scope ~ acclimation_temp + I(acclimation_temp^2), data = sp_data)
  coefs <- coef(fit_as)
  
  beta0 <- coefs[1]
  beta1 <- coefs[2]
  beta2 <- coefs[3]
  
  # Solve for Topt
  t_opt_calc <- -beta1 / (2 * beta2)
  max_as_calc <- beta0 + beta1 * t_opt_calc + beta2 * (t_opt_calc^2)
  
  # Check if model fits the dome shape (beta2 should be negative)
  is_dome <- beta2 < 0
  
  tpc_results <- bind_rows(tpc_results, tibble(
    species = sp,
    beta0 = beta0,
    beta1 = beta1,
    beta2 = beta2,
    R_squared = summary(fit_as)$r.squared,
    T_opt = if_else(is_dome, t_opt_calc, NA_real_),
    Max_AS = if_else(is_dome, max_as_calc, NA_real_)
  ))
}

message("\nDerived Thermal Performance Curve (TPC) Metrics for Aerobic Scope:")
print(tpc_results)
write_csv(tpc_results, "manuscript/table2_tpc_aerobic_scope.csv")

# ------------------------------------------------------------------------------
# 3. Oxidative Stress Biomarkers: GLMs
# ------------------------------------------------------------------------------
message("\n============================================================")
message("3. OXIDATIVE STRESS MODELING (GLMs)")
message("============================================================")

# MDA represents lipid peroxidation, a key cell damage marker. We model it using a GLM
# with a log-link function since concentrations are strictly positive and right-skewed.
glm_mda <- glm(mda ~ species_factor * acclimation_temp, family = Gamma(link = "log"), data = df)
summary_glm_mda <- summary(glm_mda)
print(summary_glm_mda)

# ------------------------------------------------------------------------------
# 4. Thermal Safety Margin (TSM) in Field habitats
# ------------------------------------------------------------------------------
message("\n============================================================")
message("4. FIELD THERMAL SAFETY MARGINS (TSM)")
message("============================================================")

# Fit linear model for field TSM as a function of species and habitat type
model_tsm <- lm(tsm_field ~ species_factor * habitat_factor, data = df)
summary_tsm <- summary(model_tsm)
print(summary_tsm)

# Run post-hoc contrast of Rural vs Urban within each species
anova_tsm <- aov(tsm_field ~ species_factor * habitat_factor, data = df)
tukey_tsm <- TukeyHSD(anova_tsm)
message("\nTukey contrasts for Species:Habitat interaction on TSM:")
print(tukey_tsm$`species_factor:habitat_factor`[1:4, ]) # Focus on primary comparisons

# ------------------------------------------------------------------------------
# 5. Publication-Quality Visualizations
# ------------------------------------------------------------------------------
message("\n============================================================")
message("5. GENERATING PUBLICATION-QUALITY FIGURES")
message("============================================================")

# Set custom ggplot theme for academic publishing
theme_publication <- function(base_size = 12) {
  theme_classic(base_size = base_size) +
    theme(
      text = element_text(family = "sans"),
      axis.line = element_line(colour = "black", linewidth = 0.8),
      axis.ticks = element_line(colour = "black", linewidth = 0.8),
      axis.text = element_text(color = "black"),
      legend.position = "right",
      legend.background = element_blank(),
      legend.key = element_blank(),
      strip.background = element_blank(),
      strip.text = element_text(face = "italic", size = 11),
      plot.title = element_text(face = "bold", size = 13, hjust = 0.5)
    )
}

# Species Palette (professional, accessible)
species_palette <- c(
  "Clarias gariepinus"          = "#2b8cbe",
  "Oreochromis niloticus"        = "#31a354",
  "Chrysichthys nigrodigitatus"  = "#e6550d",
  "Lates niloticus"              = "#de2d26"
)

# ----------------- Figure 1: Metabolic Performance Curves -----------------
# SMR, MMR, and Aerobic Scope on the same plot, faceted by species
df_long_metabolic <- df %>%
  select(species, acclimation_temp, smr, mmr, aerobic_scope) %>%
  pivot_longer(cols = c(smr, mmr, aerobic_scope), names_to = "metric", values_to = "value") %>%
  mutate(
    metric = factor(metric, levels = c("mmr", "smr", "aerobic_scope"), 
                    labels = c("Maximum Metabolic Rate (MMR)", "Standard Metabolic Rate (SMR)", "Aerobic Scope (AS)"))
  )

fig1_summary <- df_long_metabolic %>%
  group_by(species, acclimation_temp, metric) %>%
  summarise(
    mean_val = mean(value, na.rm = TRUE),
    se_val = sd(value, na.rm = TRUE) / sqrt(n()),
    .groups = "drop"
  )

p1 <- ggplot(fig1_summary, aes(x = acclimation_temp, y = mean_val, color = metric, shape = metric)) +
  geom_line(aes(linetype = metric), linewidth = 1) +
  geom_errorbar(aes(ymin = mean_val - se_val, ymax = mean_val + se_val), width = 0.5, color = "black") +
  geom_point(size = 3) +
  facet_wrap(~species, scales = "free_y") +
  scale_color_manual(values = c("Maximum Metabolic Rate (MMR)" = "#de2d26", 
                               "Standard Metabolic Rate (SMR)" = "#3182bd", 
                               "Aerobic Scope (AS)" = "#31a354")) +
  scale_shape_manual(values = c(15, 16, 17)) +
  scale_linetype_manual(values = c("solid", "solid", "dashed")) +
  labs(
    x = "Acclimation Temperature (°C)",
    y = expression(paste("Metabolic Rate (mg ", O[2], " ", kg^-1, " ", h^-1, ")")),
    title = "Figure 1: Thermal Performance Curves (SMR, MMR, and Aerobic Scope)"
  ) +
  theme_publication() +
  theme(legend.position = "bottom", legend.title = element_blank())

ggsave("figures/fig1_thermal_performance_curves.png", plot = p1, width = 10, height = 8, dpi = 300)

# ----------------- Figure 2: Oxidative Stress Biomarkers -----------------
# 4 panels: MDA, H2O2, SOD, CAT
df_long_biomarkers <- df %>%
  select(species, acclimation_temp, mda, h2o2, sod, cat) %>%
  pivot_longer(cols = c(mda, h2o2, sod, cat), names_to = "biomarker", values_to = "value") %>%
  mutate(
    biomarker = factor(biomarker, levels = c("mda", "h2o2", "sod", "cat"),
                       labels = c("MDA~(nmol~mg^{-1}~protein)", 
                                  "H[2]*O[2]~(nmol~mg^{-1}~protein)", 
                                  "SOD~Activity~(U~mg^{-1}~protein)", 
                                  "Catalase~Activity~(U~mg^{-1}~protein)"))
  )

fig2_summary <- df_long_biomarkers %>%
  group_by(species, acclimation_temp, biomarker) %>%
  summarise(
    mean_val = mean(value, na.rm = TRUE),
    se_val = sd(value, na.rm = TRUE) / sqrt(n()),
    .groups = "drop"
  )

p2 <- ggplot(fig2_summary, aes(x = acclimation_temp, y = mean_val, color = species, group = species)) +
  geom_line(linewidth = 1) +
  geom_errorbar(aes(ymin = mean_val - se_val, ymax = mean_val + se_val), width = 0.5, color = "black") +
  geom_point(size = 2.5) +
  facet_wrap(~biomarker, scales = "free_y", labeller = label_parsed) +
  scale_color_manual(values = species_palette) +
  labs(
    x = "Acclimation Temperature (°C)",
    y = "Concentration / Enzyme Activity Metric",
    title = "Figure 2: Cellular Oxidative Stress & Antioxidant Responses Across Temperatures"
  ) +
  theme_publication() +
  theme(legend.position = "bottom", legend.title = element_blank(), legend.text = element_text(face = "italic"))

ggsave("figures/fig2_oxidative_stress_biomarkers.png", plot = p2, width = 10, height = 8, dpi = 300)

# ----------------- Figure 3: Thermal Safety Margins -----------------
# Boxplot comparing Rural vs Urban habitat types across species
p3 <- ggplot(df, aes(x = species_factor, y = tsm_field, fill = habitat_factor)) +
  geom_boxplot(outlier.shape = 1, width = 0.6, linewidth = 0.8) +
  scale_fill_manual(values = c("Rural" = "#a6bddb", "Urban" = "#fdbb84")) +
  geom_hline(yintercept = 0, linetype = "dotted", color = "red", linewidth = 1) +
  labs(
    x = "",
    y = expression(paste("Field Thermal Safety Margin (TSM = ", CT[max], " - ", T[ambient], ", °C)")),
    title = "Figure 3: Thermal Safety Margins under Rural vs. Urban Warming Gradients",
    fill = "Habitat type"
  ) +
  theme_publication() +
  theme(
    axis.text.x = element_text(face = "italic"),
    legend.position = "right"
  )

ggsave("figures/fig3_thermal_safety_margins.png", plot = p3, width = 9, height = 6, dpi = 300)

message("All figures created and saved in figures/.")
