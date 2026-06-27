# ==============================================================================
# Project: Thermal Safety Margins, Metabolic Constraints, and Predicted Range Expansion
# Script: 01_data_simulation.R
# Author: Muhammad Onimisi, Bello
# Description: Generates the synthetic physiological dataset for 4 Nigerian fish
#              species under experimental and simulated field gradients.
# ==============================================================================

# Set seed for exact reproducibility
set.seed(42)

# Load libraries (use base R and tidyverse for reproducibility)
if (!requireNamespace("tidyverse", quietly = TRUE)) {
  install.packages("tidyverse", repos = "https://cloud.r-project.org")
}
library(tidyverse)

# Create data directory if it does not exist
if (!dir.exists("data")) {
  dir.create("data")
}

# ------------------------------------------------------------------------------
# 1. Experimental and Field Biological Parameter Definition
# ------------------------------------------------------------------------------
species_list <- c(
  "Clarias gariepinus",          # Tolerant air-breather (eurytherm)
  "Oreochromis niloticus",        # Adaptable cichlid (moderate-high eurytherm)
  "Chrysichthys nigrodigitatus",  # Riverine benthic bagrid catfish (mesotherm)
  "Lates niloticus"              # Pelagic predator (stenotherm, highly sensitive)
)

# Total target observations = 250
species_counts <- c(62, 63, 62, 63)
acclimation_temps <- c(20, 25, 30, 33)

simulated_data <- tibble()
fish_counter <- 1

for (sp_idx in seq_along(species_list)) {
  species <- species_list[sp_idx]
  count <- species_counts[sp_idx]
  
  # Establish biological parameters for morphometrics, TPCs, and biomarkers
  if (species == "Clarias gariepinus") {
    len_mean <- 38.0; len_sd <- 5.0
    a_lw <- 0.007; b_lw <- 3.08
    ctmax_baseline <- 37.8
    arr <- 0.38
    beta_decay <- 0.004
    smr_0 <- 35.0; k_smr <- 0.048
    mmr_max <- 320; t_opt <- 31.0; gamma <- 0.7
    mda_0 <- 1.2; k_mda <- 0.05
    h2o2_0 <- 4.5; k_h2o2 <- 0.04
    sod_base <- 15.0; sod_topt <- 30.0; sod_gamma <- 0.15
    cat_base <- 8.0; cat_topt <- 30.0; cat_gamma <- 0.08
    lat_range <- c(5.0, 11.5)
    lon_range <- c(3.5, 8.5)
  } else if (species == "Oreochromis niloticus") {
    len_mean <- 22.0; len_sd <- 3.0
    a_lw <- 0.016; b_lw <- 2.98
    ctmax_baseline <- 35.8
    arr <- 0.34
    beta_decay <- 0.005
    smr_0 <- 45.0; k_smr <- 0.062
    mmr_max <- 280; t_opt <- 29.0; gamma <- 0.9
    mda_0 <- 1.4; k_mda <- 0.065
    h2o2_0 <- 5.0; k_h2o2 <- 0.055
    sod_base <- 18.0; sod_topt <- 28.0; sod_gamma <- 0.20
    cat_base <- 10.0; cat_topt <- 28.0; cat_gamma <- 0.10
    lat_range <- c(4.5, 12.0)
    lon_range <- c(3.0, 9.0)
  } else if (species == "Chrysichthys nigrodigitatus") {
    len_mean <- 29.0; len_sd <- 4.0
    a_lw <- 0.010; b_lw <- 3.01
    ctmax_baseline <- 33.5
    arr <- 0.28
    beta_decay <- 0.007
    smr_0 <- 55.0; k_smr <- 0.076
    mmr_max <- 240; t_opt <- 26.5; gamma <- 1.2
    mda_0 <- 1.8; k_mda <- 0.085
    h2o2_0 <- 6.2; k_h2o2 <- 0.075
    sod_base <- 12.0; sod_topt <- 26.0; sod_gamma <- 0.22
    cat_base <- 7.0; cat_topt <- 26.0; cat_gamma <- 0.12
    lat_range <- c(4.8, 8.5)
    lon_range <- c(3.2, 7.5)
  } else { # Lates niloticus
    len_mean <- 48.0; len_sd <- 7.0
    a_lw <- 0.011; b_lw <- 3.09
    ctmax_baseline <- 30.5
    arr <- 0.18
    beta_decay <- 0.009
    smr_0 <- 75.0; k_smr <- 0.092
    mmr_max <- 265; t_opt <- 23.5; gamma <- 1.8
    mda_0 <- 2.5; k_mda <- 0.115
    h2o2_0 <- 8.5; k_h2o2 <- 0.105
    sod_base <- 10.0; sod_topt <- 23.0; sod_gamma <- 0.35
    cat_base <- 5.0; cat_topt <- 23.0; cat_gamma <- 0.18
    lat_range <- c(7.5, 12.5)
    lon_range <- c(4.5, 10.0)
  }
  
  # ----------------------------------------------------------------------------
  # 2. Individual Simulation Loop
  # ----------------------------------------------------------------------------
  for (i in 1:count) {
    fish_id <- sprintf("F%03d", fish_counter)
    fish_counter <- fish_counter + 1
    
    # Assign acclimation temperature based on systematic design
    accl_temp <- acclimation_temps[((i - 1) %% length(acclimation_temps)) + 1]
    
    # Morphometrics: Length and Weight (multiplicative error for lognormal biology)
    length <- rnorm(1, len_mean, len_sd)
    length <- max(10.0, length) # lower physiological bounds
    
    weight <- a_lw * (length^b_lw) * rlnorm(1, 0, 0.06)
    
    # Fulton's K (100 * W / L^3)
    condition_K <- 100 * weight / (length^3)
    
    # Temperature penalty on body condition at extreme temperatures
    temp_diff <- accl_temp - t_opt
    temp_penalty <- if_else(temp_diff > 0, 0.005 * (temp_diff^2), 0.002 * (temp_diff^2))
    condition_K <- max(0.2, condition_K - temp_penalty)
    
    # Recalculate weight from corrected condition factor to preserve mathematical links
    weight <- (condition_K * (length^3)) / 100
    
    # Thermal tolerance limit (CTmax): Acclimation capability with upper ceiling decay
    dt <- accl_temp - 20
    ctmax <- ctmax_baseline + arr * dt - beta_decay * (dt^2) + rnorm(1, 0, 0.35)
    
    # SMR: exponential biological scaling relative to 20°C baseline
    smr <- smr_0 * exp(k_smr * (accl_temp - 20)) * rlnorm(1, 0, 0.05)
    
    # MMR: dome-shaped thermal performance curve
    mmr <- (mmr_max - gamma * ((accl_temp - t_opt)^2)) * rlnorm(1, 0, 0.04)
    
    # Aerobic Scope (MMR - SMR)
    aerobic_scope <- max(5.0, mmr - smr)
    
    # Stress Biomarkers (lipids and peroxide, scaled relative to 20°C baseline)
    mda <- mda_0 * exp(k_mda * (accl_temp - 20)) + rnorm(1, 0, 0.15)
    mda <- max(0.1, mda)
    
    h2o2 <- h2o2_0 * exp(k_h2o2 * (accl_temp - 20)) + rnorm(1, 0, 0.4)
    h2o2 <- max(0.5, h2o2)
    
    # Antioxidants: upregulation under stress, decline due to cellular degradation/denaturation
    sod <- sod_base + 5.0 * (accl_temp - 20) - sod_gamma * ((accl_temp - sod_topt)^2) + rnorm(1, 0, 1.2)
    sod <- max(1.0, sod)
    
    cat <- cat_base + 2.5 * (accl_temp - 20) - cat_gamma * ((accl_temp - cat_topt)^2) + rnorm(1, 0, 0.6)
    cat <- max(0.5, cat)
    
    # Field conditions simulation: Rural vs Urban river sectors
    habitat <- if_else(i %% 2 == 0, "Urban", "Rural")
    
    if (habitat == "Rural") {
      ambient_temp <- rnorm(1, 27.2, 0.8)
    } else {
      ambient_temp <- rnorm(1, 30.6, 1.1) # Warmed due to UHI
    }
    
    # Acclimatized Field CTmax
    dt_field <- ambient_temp - 20
    ctmax_field <- ctmax_baseline + arr * dt_field - beta_decay * (dt_field^2) + rnorm(1, 0, 0.35)
    
    # Thermal Safety Margin (TSM)
    tsm_field <- ctmax_field - ambient_temp
    
    # Spatial data within Nigerian catchments
    latitude <- runif(1, lat_range[1], lat_range[2])
    longitude <- runif(1, lon_range[1], lon_range[2])
    
    # Compile
    simulated_data <- bind_rows(simulated_data, tibble(
      fish_id = fish_id,
      species = species,
      acclimation_temp = accl_temp,
      length_cm = round(length, 2),
      weight_g = round(weight, 2),
      condition_factor_K = round(condition_K, 3),
      ctmax = round(ctmax, 2),
      smr = round(smr, 2),
      mmr = round(mmr, 2),
      aerobic_scope = round(aerobic_scope, 2),
      mda = round(mda, 3),
      h2o2 = round(h2o2, 3),
      sod = round(sod, 2),
      cat = round(cat, 2),
      habitat_type = habitat,
      ambient_temp = round(ambient_temp, 2),
      ctmax_field = round(ctmax_field, 2),
      tsm_field = round(tsm_field, 2),
      latitude = round(latitude, 4),
      longitude = round(longitude, 4)
    ))
  }
}

# ------------------------------------------------------------------------------
# 3. Output Generation & Diagnostic Summary
# ------------------------------------------------------------------------------
write_csv(simulated_data, "data/fish_physiological_data.csv")

message("------------------------------------------------------------")
message("Success: Simulated physiological dataset created!")
message("Saved as: data/fish_physiological_data.csv")
message(paste("Total Observations:", nrow(simulated_data)))
message("Species Breakdown:")
print(table(simulated_data$species))
message("------------------------------------------------------------")
