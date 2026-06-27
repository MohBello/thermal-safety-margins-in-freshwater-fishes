# Thermal Safety Margins, Metabolic Constraints, and Predicted Range Expansion of Tropical Freshwater Fishes Under Climate Warming

**Author:** Muhammad Onimisi, Bello  
**Field:** Fish Ecophysiology, Climate Change Ecology, Bioenergetics, R Data Science  
**Portfolio Purpose:** PhD Scholarship Application & Advanced Data Science Roles  

---

## 📌 Project Overview
This repository contains a reproducible scientific analysis pipeline and predictive modeling framework investigating how thermal tolerance, metabolic performance curves, and cellular stress markers determine the vulnerability and range shifts of tropical freshwater fishes under climate change and urban warming.

We model four ecologically and economically critical fish species native to Nigerian river catchments (e.g., Niger-Benue system), representing distinct thermal niches:
1. **African Sharptooth Catfish (*Clarias gariepinus*)**: Benthic, air-breathing eurytherm (extremely tolerant).
2. **Nile Tilapia (*Oreochromis niloticus*)**: Adaptable, eurythermal cichlid (highly resilient).
3. **Bagrid Catfish (*Chrysichthys nigrodigitatus*)**: Benthic riverine mesotherm (moderately sensitive).
4. **Nile Perch (*Lates niloticus*)**: Pelagic apex predator, active stenotherm (highly sensitive to warming and hypoxia).

Using a laboratory acclimation dataset ($N=250$ across a 20°C–33°C gradient) and a simulated field study across 300 river stations under Rural and Urban Heat Island (UHI) gradients, we fit physiological thermal performance curves, analyze lipid peroxidation and antioxidant capacity, and project catchment-scale occupancy under current, RCP 4.5 (+2°C), and RCP 8.5 (+4°C) scenarios.

---

## 🔬 Core Ecophysiological Theories Implemented
* **Oxygen- and Capacity-Limiting Thermal Tolerance (OCLTT)**: Modeling Standard Metabolic Rate (SMR) and Maximum Metabolic Rate (MMR) to solve for species-specific Aerobic Scope (AS) curves and optimal temperatures ($T_{opt}$).
* **Thermal Plasticity (Acclimation Response Ratio - ARR)**: Quantifying the rate of change of Critical Thermal Maximum ($CT_{max}$) relative to acclimation temperature ($\Delta CT_{max} / \Delta T_{accl}$).
* **Cellular Oxidative Stress Limits**: Gamma GLM modeling of Malondialdehyde (MDA) accumulation and dome-shaped antioxidant enzyme profiles (Superoxide Dismutase, SOD; Catalase, CAT) representing denaturation kinetics.
* **Physiological-Niche Distribution Modeling (SDM)**: Logistic occupancy mapping utilizing field Thermal Safety Margins ($TSM_{field} = CT_{max} - T_{ambient}$) and Aerobic Scope.

---

## 📂 Repository Structure
```
├── data/
│   └── fish_physiological_data.csv            # Simulated biological and spatial dataset
├── scripts/
│   ├── 01_data_simulation.R                  # Data generation incorporating realistic physiological equations
│   ├── 02_exploratory_analysis.R             # Exploratory data analysis, descriptive stats, and assumption checks
│   ├── 03_physiological_modeling.R           # Fits ANCOVA, TPC polynomials, GLMs, and outputs Figures 1-3
│   └── 04_predictive_distribution_modeling.R # Simulates 300 river sites, runs niche SDMs, outputs Figure 4 & summary
├── figures/
│   ├── fig1_thermal_performance_curves.png   # Metabolic curves (SMR, MMR, AS) faceted by species
│   ├── fig2_oxidative_stress_biomarkers.png  # MDA, H2O2, SOD, and CAT profiles across acclimation temps
│   ├── fig3_thermal_safety_margins.png       # Boxplot comparing Rural vs. Urban TSM across species
│   └── fig4_range_expansion_predictions.png  # Catchment occupancy probability maps under warming scenarios
├── manuscript/
│   ├── manuscript.md                         # Publication-ready graduate-level academic manuscript
│   ├── table1_descriptive_statistics.csv     # Descriptive metrics table (Mean ± SE)
│   ├── table2_tpc_aerobic_scope.csv          # Derived TPC parameters and Topt
│   └── table3_range_shifts.csv               # Occupancy metrics and range shifts under climate scenarios
└── README.md                                 # Project portfolio overview and guide
```

---

## 🚀 How to Run and Reproduce

### Prerequisites
To run the analysis pipeline, you need an R environment with the `tidyverse` package installed.

### Executing the Pipeline
Run the R scripts sequentially in your terminal or R console:

1. **Step 1: Generate the Dataset**
   ```bash
   Rscript scripts/01_data_simulation.R
   ```
   *Expected Output:* Generates `data/fish_physiological_data.csv` containing 250 individual observations with realistic length-weight ratios, temperature-adjusted Fulton's condition factor, $CT_{max}$, metabolic rates, and biomarker concentrations.

2. **Step 2: Run Statistical Assumptions & Descriptive Tables**
   ```bash
   Rscript scripts/02_exploratory_analysis.R
   ```
   *Expected Output:* Runs Shapiro-Wilk tests (normality of residuals), Bartlett's tests (homoscedasticity), and Pearson correlation checks (multicollinearity). Saves the descriptive statistics table to `manuscript/table1_descriptive_statistics.csv`.

3. **Step 3: Fit Physiological Models & Generate Biological Figures**
   ```bash
   Rscript scripts/03_physiological_modeling.R
   ```
   *Expected Output:* Fits an ANCOVA on $CT_{max}$, computes effect sizes (partial $\eta_p^2$), fits quadratic curves to Aerobic Scope to solve for $T_{opt}$, runs GLM Gamma regressions on MDA stress, and tests Urban vs. Rural TSM differences. Saves `figures/fig1_thermal_performance_curves.png`, `figures/fig2_oxidative_stress_biomarkers.png`, and `figures/fig3_thermal_safety_margins.png` along with `manuscript/table2_tpc_aerobic_scope.csv`.

4. **Step 4: Spatial Range Projections**
   ```bash
   Rscript scripts/04_predictive_distribution_modeling.R
   ```
   *Expected Output:* Simulates 300 river stations across Nigeria, projects occupancy under Current, RCP 4.5, and RCP 8.5 scenarios, saves the spatial range maps to `figures/fig4_range_expansion_predictions.png`, and saves range-shift stats to `manuscript/table3_range_shifts.csv`.

---

## 📈 Key Findings
* **Thermal Plasticity Constraints**: The pelagic predator *Lates niloticus* showed a low Acclimation Response Ratio (ARR = 0.18), with its critical limit capped near 31.3°C. The floodplain specialist *Clarias gariepinus* acclimated effectively up to $CT_{max} = 42.20 \pm 0.09^\circ\text{C}$ (ARR = 0.38).
* **Metabolic Squeeze**: Fitting TPC curves revealed a thermal optimum ($T_{opt}$) of 29.4°C for *C. gariepinus*, 26.6°C for *O. niloticus*, and 24.0°C for *C. nigrodigitatus*. SMR in *L. niloticus* escalated so rapidly ($Q_{10} = 2.5$) that its aerobic scope collapsed above 25°C.
* **UHI Vulnerability**: Urban Heat Islands narrowed field Thermal Safety Margins by an average of 2.73°C. *Lates niloticus* exhibited a critical urban safety margin of only 0.98°C, representing immediate exposure to acute thermal stress.
* **Range Collapse**: Climate projections under RCP 8.5 forecast a near-complete (91.0%) range collapse of *L. niloticus* in Nigerian basins, whereas *C. gariepinus* and *O. niloticus* are projected to maintain stable distribution ranges.

---

## 📄 License
This project is licensed under the MIT License - see the `LICENSE` file for details.
