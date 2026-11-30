# Linking Contextual Data to IPUMS CPS Microdata

> **Status: Public Testing / Work in Progress**  
> This repository provides an R workflow (`user_script.R`) to help researchers link external contextual datasets to Current Population Survey (CPS) microdata extracts.

## Overview

Researchers studying how local policies, environmental hazards, and community characteristics shape individual and household outcomes often need to merge external data onto CPS microdata. This pipeline standardizes external datasets across supported CPS geographic identifiers—**State (`STATEFIP`)** and **County (`COUNTY`)**—and joins them cleanly onto your IPUMS CPS extract.

## Available Contextual Datasets

Before running the script, choose and download one or more of the following supported contextual datasets from their original providers:

| Dataset | Module Function | Geographic Key | Domain / Content |
| :--- | :--- | :--- | :--- |
| **AHRQ Social Determinants of Health (SDOH_CLH)** | `prepare_sdoh_clh()` | County (`COUNTY`) | County-level social, economic, healthcare, and physical infrastructure indicators (`.xlsx` `"Data"` sheet or `.csv`) |
| **State Policy & Politics Database (SPPD)** | `prepare_sppd()` | State (`STATEFIP`) | Longitudinal state-level policy, political, and institutional indicators |
| **IPUMS NHGIS** | `prepare_nhgis()` | County (`COUNTY`) | Census and ACS historical/contemporary county-level summary tables (constructed from `STATEA` + `COUNTYA`) |
| **National Database of Childcare Prices (NDCP)** | `prepare_ndcp()` | County (`COUNTY`) | County-level childcare prices by provider type and child age group (DOL Women's Bureau) |
| **CAFE Temperature Data (CAFE_TEMP)** | `prepare_cafe_temp()` | County (`COUNTY`) | Daily temperature data aggregated to annual area- and population-weighted means, highs/lows, peaks, and extreme heat (>90°F) / freeze (<32°F) day counts |
| **CDC WONDER Natality / Mortality Exports** | `prepare_cdc_wonder()` | County (`COUNTY`) | County-year birth or mortality statistics exported from CDC WONDER (automatically excludes `999` unidentified county residuals) |
| **CDC BRFSS SMART Metro Survey Data** | `prepare_smart()` | Metro Area (`METFIPS`) | MMSA-weighted annual prevalence estimates across 15 chronic disease, mental health, healthcare access, and health behavior indicators |
*(Note: Due to provider redistribution terms and file sizes, raw contextual datasets and IPUMS CPS extracts are not stored in this repository.)*

---

## Prerequisites

* **R** (version 4.1 or higher recommended)
* Required R packages:
  ```r
  install.packages(c("tidyverse", "ipumsr", "data.table")) # Adjust to match exact packages in user_script.R


## Researcher Workflow

Follow these steps to link one or more supported contextual datasets to your IPUMS CPS microdata extract:

1. **Download the Repository Files**
   Clone this repository (or download `user_script.R`, `dataset_modules.R`, and any helper files) to your computer or server:

       git clone https://github.com/gracecooper107/[YOUR-REPO-NAME].git
       cd [YOUR-REPO-NAME]

2. **Prepare Your IPUMS CPS Extract**
   * Create and download an extract from [IPUMS CPS](https://cps.ipums.org/) with your analysis variables.
   * Include the time and geography variables needed for your chosen contextual datasets:
     * **Time keys:** `YEAR` (and `MONTH` if linking monthly data)
     * **Geography keys:** `STATEFIP` (state-level modules), `METFIPS` (metro-level modules like BRFSS SMART), and/or `COUNTY` (county-level modules like SDOH_CLH, NHGIS, NDCP, CAFE_TEMP, or CDC WONDER)
   * Save both the microdata file (`.dat` or `.dat.gz`) and its DDI codebook (`.xml`) in your local data folder.

3. **Download Your Chosen Contextual Dataset(s)**
   * Pick one or more datasets from the **Available Contextual Datasets** list above.
   * Download the raw files directly from each original provider in a supported format (such as `.csv`, `.xlsx`, `.txt`, or `.xpt`) and save them to a local folder.
   * Keep the original column names intact—each `prepare_*()` function relies on the provider's raw variable names (such as `COUNTYFIPS`, `state_fips`, `STATEA`/`COUNTYA`, `county_fips_code`, `GEOID`, `County of Residence Code`, or `_MMSA`) to standardize them into CPS-compatible keys.

4. **Configure `user_script.R`**
   * Open `user_script.R` in R or RStudio and update the settings at the top of the file:
     * Set the file path to your IPUMS CPS DDI codebook (`.xml`) and data folder.
     * Enter the folder path, exact file name(s), file format (`"csv"`, `"xlsx"`, etc.), and relevant years for each contextual dataset you want to link.
     * Choose the output path and file format for your final linked dataset.

5. **Run the Pipeline and Check the Output**
   * Run `user_script.R` in R or from the terminal:

         source("user_script.R")

   * The script loads `dataset_modules.R`, runs the `prepare_*()` function for each selected dataset, aligns the geographic keys (`STATEFIP`, `METFIPS`, `COUNTY`) and `YEAR`, and merges the contextual variables onto your CPS microdata.
   * Review the summary output printed by the script to verify:
     * **Match rates:** Check coverage across years and geographies (because CPS suppresses county and metro codes for smaller areas, respondents in unidentified counties or non-MMSA areas will typically have `NA` values on county- or metro-level variables).
     * **Variable names and units:** Check the merged variable prefixes and units (such as Celsius temperatures in `CAFE_TEMP` or weighted prevalence proportions in `SMART`) against `dataset_modules.R`[cite: 1].
