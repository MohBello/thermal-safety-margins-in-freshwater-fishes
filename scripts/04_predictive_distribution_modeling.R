# ==============================================================================
# Project: Thermal Safety Margins, Metabolic Constraints, and Predicted Range Expansion
# Script: 04_predictive_distribution_modeling.R
# Author: Muhammad Onimisi, Bello
# Description: Implements physiological-niche species distribution modeling (SDM)
#              projecting occupancy across 300 simulated Nigerian river sites
#              under Current, RCP 4.5 (+2°C), and RCP 8.5 (+4°C) warming.
# ==============================================================================

# Set seed
set.seed(42)

# Load libraries
library(tidyverse)

# Ensure folders exist
if (!dir.exists("figures")) dir.create("figures")
if (!dir.exists("manuscript")) dir.create("manuscript")

# Define species and physiological parameters from experimental modeling
species_params <- list(
  "Clarias gariepinus" = list(
    ctmax_baseline = 37.8, arr = 0.38, beta_decay = 0.004,
    smr_0 = 35.0, k_smr = 0.048, mmr_max = 320, t_opt = 29.4, gamma = 0.7,
    alpha_0 = -3.0, alpha_tsm = 0.8, alpha_as = 0.02
  ),
  "Oreochromis niloticus" = list(
    ctmax_baseline = 35.8, arr = 0.34, beta_decay = 0.005,
    smr_0 = 45.0, k_smr = 0.062, mmr_max = 280, t_opt = 26.6, gamma = 1.23,
    alpha_0 = -3.5, alpha_tsm = 0.9, alpha_as = 0.025
  ),
  "Chrysichthys nigrodigitatus" = list(
    ctmax_baseline = 33.5, arr = 0.28, beta_decay = 0.007,
    smr_0 = 55.0, k_smr = 0.076, mmr_max = 240, t_opt = 24.0, gamma = 1.41,
    alpha_0 = -4.0, alpha_tsm = 1.2, alpha_as = 0.03
  ),
  "Lates niloticus" = list(
    ctmax_baseline = 30.5, arr = 0.18, beta_decay = 0.009,
    smr_0 = 75.0, k_smr = 0.092, mmr_max = 265, t_opt = 22.0, gamma = 1.8, # adjusted to realistic t_opt
    alpha_0 = -5.0, alpha_tsm = 1.8, alpha_as = 0.04
  )
)

# ------------------------------------------------------------------------------
# 1. Simulate 300 River Sampling Sites Across Nigeria
# ------------------------------------------------------------------------------
message("\n--- Simulating 300 Nigerian River Stations ---")

river_systems <- c("Niger", "Benue", "Kaduna", "Ogun", "Sokoto")

sites <- tibble(
  site_id = sprintf("S%03d", 1:300),
  river = sample(river_systems, 300, replace = TRUE, prob = c(0.35, 0.30, 0.15, 0.10, 0.10)),
  latitude = runif(300, 4.5, 12.5),
  longitude = runif(300, 3.0, 10.0)
) %>%
  mutate(
    # Ambient baseline temperature increases with latitude (Northern Nigeria is warmer)
    temp_base = 24.0 + 0.9 * (latitude - 4.5) + rnorm(n(), 0, 0.4),
    # Urban Heat Island (UHI) classification (25% of sites urbanized)
    is_urban = runif(n()) < 0.25,
    temp_base = if_else(is_urban, temp_base + 3.2, temp_base)
  )

# ------------------------------------------------------------------------------
# 2. Project Niche Occupancy under Climate Scenarios
# ------------------------------------------------------------------------------
message("\n--- Running Physiological-Niche Projections ---")

# Niche model prediction helper function
predict_occupancy <- tibble()

scenarios <- c("Current", "RCP 4.5 (+2°C)", "RCP 8.5 (+4°C)")

for (species_name in names(species_params)) {
  p <- species_params[[species_name]]
  
  for (scen in scenarios) {
    # Temperature adjustment based on scenario
    temp_shift <- case_when(
      scen == "Current" ~ 0.0,
      scen == "RCP 4.5 (+2°C)" ~ 2.0,
      scen == "RCP 8.5 (+4°C)" ~ 4.0
    )
    
    scen_data <- sites %>%
      mutate(
        species = species_name,
        scenario = scen,
        temp_ambient = temp_base + temp_shift,
        
        # 1. Predict field CTmax based on local acclimation
        dt = temp_ambient - 20,
        ctmax_pred = p$ctmax_baseline + p$arr * dt - p$beta_decay * (dt^2),
        
        # 2. Calculate Thermal Safety Margin (TSM)
        tsm_pred = ctmax_pred - temp_ambient,
        
        # 3. Calculate Metabolic Rates & Aerobic Scope (AS)
        smr_pred = p$smr_0 * exp(p$k_smr * dt),
        mmr_pred = p$mmr_max - p$gamma * ((temp_ambient - p$t_opt)^2),
        as_pred = pmax(0.0, mmr_pred - smr_pred),
        
        # 4. Logistic physiological-niche occupancy model
        # Logit link: z = alpha0 + alpha_tsm * TSM + alpha_as * (AS - 15)
        # Low TSM or AS drives occupancy to zero
        z = p$alpha_0 + p$alpha_tsm * tsm_pred + p$alpha_as * (as_pred - 15.0),
        occupancy_prob = 1.0 / (1.0 + exp(-z)),
        # Apply a critical ceiling: if TSM < 1.0°C, survival is impossible
        occupancy_prob = if_else(tsm_pred < 1.0, 0.0, occupancy_prob)
      )
    
    predict_occupancy <- bind_rows(predict_occupancy, scen_data)
  }
}

# ------------------------------------------------------------------------------
# 3. Summary Statistics Table
# ------------------------------------------------------------------------------
summary_table <- predict_occupancy %>%
  group_by(species, scenario) %>%
  summarise(
    occupied_sites = sum(occupancy_prob > 0.5),
    percent_occupancy = (occupied_sites / 300) * 100,
    mean_tsm = mean(tsm_pred),
    mean_as = mean(as_pred),
    .groups = "drop"
  )

message("\nOccupancy Projection Summary Table:")
print(summary_table)
write_csv(summary_table, "manuscript/table3_range_shifts.csv")

# ------------------------------------------------------------------------------
# 4. Generate Visualizations (Spatial Projections Map)
# ------------------------------------------------------------------------------
message("\n--- Generating Spatial Range Projections Map (Figure 4) ---")

# Species Palette (professional, accessible)
species_palette <- c(
  "Clarias gariepinus"          = "#2b8cbe",
  "Oreochromis niloticus"        = "#31a354",
  "Chrysichthys nigrodigitatus"  = "#e6550d",
  "Lates niloticus"              = "#de2d26"
)

# Plotting
p4 <- ggplot(predict_occupancy, aes(x = longitude, y = latitude)) +
  # Draw a simple outline representing Nigeria's catchment area
  # We represent river stations as colored points indicating occupancy probability
  geom_point(aes(color = occupancy_prob), size = 2, alpha = 0.8) +
  facet_grid(species ~ scenario) +
  scale_color_gradientn(colors = c("#d73027", "#f46d43", "#fdae61", "#abdda4", "#4575b4"),
                        name = "Occupancy\nProbability") +
  labs(
    x = "Longitude (°E)",
    y = "Latitude (°N)",
    title = "Figure 4: Projected Spatial Occupancy Profiles Across Nigerian Catchments",
    subtitle = "Physiological-niche predictions under baseline and climate warming scenarios"
  ) +
  theme_bw() +
  theme(
    text = element_text(family = "sans"),
    strip.text.y = element_text(face = "italic", size = 9),
    strip.text.x = element_text(face = "bold", size = 10),
    panel.grid = element_blank(),
    plot.title = element_text(face = "bold", size = 13, hjust = 0.5),
    plot.subtitle = element_text(size = 11, hjust = 0.5)
  )

ggsave("figures/fig4_range_expansion_predictions.png", plot = p4, width = 10, height = 8, dpi = 300)

message("Figure 4 created and saved in figures/.")
