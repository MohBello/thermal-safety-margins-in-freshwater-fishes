# ==============================================================================
# Project: Thermal Safety Margins, Metabolic Constraints, and Predicted Range Expansion
# Script: 02_exploratory_analysis.R
# Author: Muhammad Onimisi, Bello
# Description: Performs exploratory data analysis (EDA), computes descriptive
#              statistics, and validates parametric assumptions.
# ==============================================================================

# Set seed
set.seed(42)

# Load libraries
library(tidyverse)

# Check if data exists
if (!file.exists("data/fish_physiological_data.csv")) {
  stop("Error: 'data/fish_physiological_data.csv' not found. Run '01_data_simulation.R' first.")
}

df <- read_csv("data/fish_physiological_data.csv")

# ------------------------------------------------------------------------------
# 1. Academic Descriptive Summary Table
# ------------------------------------------------------------------------------
# We summarize primary physiological variables (CTmax, Aerobic Scope, MDA, SOD)
# across species and acclimation temperatures to report as Mean +/- SE.
academic_summary <- df %>%
  group_by(species, acclimation_temp) %>%
  summarise(
    n = n(),
    # CTmax summary
    ctmax_mean = mean(ctmax, na.rm = TRUE),
    ctmax_se   = sd(ctmax, na.rm = TRUE) / sqrt(n),
    # Aerobic Scope summary
    as_mean    = mean(aerobic_scope, na.rm = TRUE),
    as_se      = sd(aerobic_scope, na.rm = TRUE) / sqrt(n),
    # MDA summary
    mda_mean   = mean(mda, na.rm = TRUE),
    mda_se     = sd(mda, na.rm = TRUE) / sqrt(n),
    # SOD summary
    sod_mean   = mean(sod, na.rm = TRUE),
    sod_se     = sd(sod, na.rm = TRUE) / sqrt(n),
    .groups = "drop"
  ) %>%
  mutate(
    CTmax_formatted = sprintf("%.2f ± %.2f", ctmax_mean, ctmax_se),
    AS_formatted    = sprintf("%.2f ± %.2f", as_mean, as_se),
    MDA_formatted   = sprintf("%.3f ± %.3f", mda_mean, mda_se),
    SOD_formatted   = sprintf("%.2f ± %.2f", sod_mean, sod_se)
  ) %>%
  select(species, acclimation_temp, n, CTmax_formatted, AS_formatted, MDA_formatted, SOD_formatted)

# Save the academic summary table
if (!dir.exists("manuscript")) {
  dir.create("manuscript")
}
write_csv(academic_summary, "manuscript/table1_descriptive_statistics.csv")

message("--- Academic Summary Table Saved (manuscript/table1_descriptive_statistics.csv) ---")
print(academic_summary)

# ------------------------------------------------------------------------------
# 2. Assumption Checks
# ------------------------------------------------------------------------------
message("\n--- Statistical Assumption Checks ---")

# A. Normality checks (Shapiro-Wilk test on residuals of a linear model)
# We test the hypothesis that residuals are normally distributed for a model
# predicting CTmax by Species and Acclimation Temperature.
model_ctmax <- lm(ctmax ~ species * factor(acclimation_temp), data = df)
shapiro_residuals <- residuals(model_ctmax)
sw_test <- shapiro.test(shapiro_residuals)

message(sprintf("Shapiro-Wilk Normality Test on residuals: W = %.4f, p-value = %.4f", 
                sw_test$statistic, sw_test$p.value))
if (sw_test$p.value > 0.05) {
  message("  Interpretation: Fail to reject the null hypothesis. Residuals are normally distributed (p > 0.05).")
} else {
  message("  Interpretation: Reject null hypothesis. Residuals deviate from normality (p <= 0.05). Consider transformations or robust models.")
}

# B. Homogeneity of Variance (Bartlett's test)
# H0: Variances across species groups are equal.
bartlett_species <- bartlett.test(ctmax ~ species, data = df)
message(sprintf("\nBartlett's Test for Homoscedasticity across Species: K^2 = %.4f, p-value = %.4f", 
                bartlett_species$statistic, bartlett_species$p.value))

bartlett_temp <- bartlett.test(ctmax ~ factor(acclimation_temp), data = df)
message(sprintf("Bartlett's Test for Homoscedasticity across Acclimation Temp: K^2 = %.4f, p-value = %.4f", 
                bartlett_temp$statistic, bartlett_temp$p.value))

if (bartlett_species$p.value > 0.05 && bartlett_temp$p.value > 0.05) {
  message("  Interpretation: Variances are homogeneous (p > 0.05). Linear parametric models (ANOVA/ANCOVA) are valid.")
} else {
  message("  Interpretation: Variances are heterogeneous (p <= 0.05). Welch-corrected ANOVA or Generalized Least Squares (GLS) may be required.")
}

# C. Multicollinearity (Correlation Analysis among stress biomarkers)
# High collinearity between MDA, H2O2, and enzyme responses should be checked
# if we intend to run multi-variable physiological models.
biomarker_cor <- df %>%
  select(mda, h2o2, sod, cat) %>%
  cor(method = "pearson")

message("\nBiomarker Pearson Correlation Matrix:")
print(round(biomarker_cor, 3))

# ------------------------------------------------------------------------------
# 3. Morphometric Condition Diagnostics
# ------------------------------------------------------------------------------
# Fulton's condition factor (K) represents fish nutritional state.
# We check if K varies significantly across temperature treatments.
k_anova <- aov(condition_factor_K ~ species * factor(acclimation_temp), data = df)
summary_k_anova <- summary(k_anova)

message("\nANOVA: Fulton's Condition Factor (K) across Species and Temperature:")
print(summary_k_anova)
