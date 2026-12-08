# Linking Contextual Data to IPUMS CPS Microdata

> **Status: Public Testing / Work in Progress**  
> This repository provides an R workflow (`user_script.R`) to help researchers link external contextual datasets to Current Population Survey (CPS) microdata extracts.

## Overview

Researchers studying how local policies, environmental hazards, structural inequities, and community characteristics shape individual and household outcomes often need to merge external data onto CPS microdata. This pipeline standardizes external datasets across supported CPS geographic identifiers—**State (`STATEFIP`)** and **County (`COUNTY`)**—and joins them cleanly onto your IPUMS CPS extract.

## Available Contextual Datasets

Before running the script, choose and download one or more of the following 17 supported contextual datasets from their original providers:

| Dataset | Code (`DATASET_NAME`) | Geographic Key | Description & Main Webpage |
| :--- | :--- | :--- | :--- |
| **AHRQ Social Determinants of Health** | `SDOH_CLH` | County (`COUNTY`) | County-level social, economic, healthcare, and physical infrastructure indicators from the [Agency for Healthcare Research and Quality (AHRQ) SDOH Database](https://www.ahrq.gov/sdoh/index.html) (reads the `"Data"` sheet from yearly `.xlsx` workbooks or `.csv` files). |
| **State Policy & Politics Database** | `SPPD` | State (`STATEFIP`) | Longitudinal state-level policy, political, and institutional indicators available through the [State Policy & Politics Database (openICPSR)](https://www.openicpsr.org/openicpsr/project/246713/version/V1/view). |
| **IPUMS NHGIS** | `NHGIS` | County (`COUNTY`) | Historical and contemporary Census and American Community Survey (ACS) county-level summary tables from [IPUMS NHGIS](https://www.nhgis.org/). |
| **National Database of Childcare Prices** | `NDCP` | County (`COUNTY`) | County-level childcare prices by provider type and child age group published by the [U.S. Department of Labor Women's Bureau](https://www.dol.gov/agencies/wb/topics/featured-childcare). |
| **CAFE Temperature Data** | `CAFE_TEMP` | County (`COUNTY`) | Daily county temperature records from the [CAFE Collection (Harvard Dataverse)](https://dataverse.harvard.edu/dataverse/CAFE), automatically aggregated to annual area- and population-weighted means, highs/lows, peaks, and extreme heat (>90°F) / freeze (<32°F) day counts. |
| **CDC WONDER Natality / Mortality** | `CDC_WONDER` | County (`COUNTY`) | County-year birth or mortality statistics exported from [CDC WONDER](https://wonder.cdc.gov/) (automatically excludes `999` unidentified county residuals; export single years rather than pooled multi-year totals and supply `DATA_YEARS`). |
| **HUD Fair Market Rents** | `HUD_FMR` | County (`COUNTY`) | County-level rental housing cost benchmarks from [HUD User Fair Market Rents](https://www.huduser.gov/portal/datasets/fmr.html) (automatically aggregates New England town-level records to county-year means; requires `DATA_YEARS`). |
| **CACES Land Use Regression** | `CACES_LUR` | County (`COUNTY`) | Annual county-level outdoor air pollution concentration estimates from the [Center for Air, Climate, and Energy Solutions (CACES)](https://www.caces.us/data), reshaped to wide format across pollutants (`caces_*`). |
| **Vera Incarceration Trends** | `VERA_INCAR` | County (`COUNTY`) | Historical county-level jail and prison populations, admissions, discharges, and demographic incarceration rates from the [Vera Institute of Justice Incarceration Trends](https://trends.vera.org/) dataset. |
| **HRSA Area Health Resources Files** | `HRSA_AHRF` | County (`COUNTY`) | County-level healthcare workforce, hospital capacity, and population health indicators from the [HRSA Data Downloads Portal](https://data.hrsa.gov/data/download). **Note:** Download the `.sas7bdat` release (raw fixed-width `.asc` files are not supported) and supply `DATA_YEARS`. |
| **IPUMS CDOH Racial Spatial Context** | `CDOH_RSCI` | County (`COUNTY`) | Decennial (1980–2010) county-level racial/ethnic spatial context and historical structural indicators from [IPUMS Contextual Determinants of Health (CDOH)](https://cdoh.ipums.org/). |
| **IPUMS CDOH Educational Inequity** | `CDOH_EDUC` | County (`COUNTY`) | Pooled 5-year ACS county racial/ethnic bachelor's degree attainment ratios (2005–2022) from [IPUMS CDOH](https://cdoh.ipums.org/), aligned to the terminal year of each 5-year window (e.g., `2005–2009` links to `2009`). |
| **IPUMS CDOH Employment Inequity** | `CDOH_EMPL` | County (`COUNTY`) | Pooled 5-year ACS county racial/ethnic employment ratios (2005–2022) from [IPUMS CDOH](https://cdoh.ipums.org/), aligned to the terminal year of each 5-year window. |
| **IPUMS CDOH Homeownership Inequity** | `CDOH_HOME` | County (`COUNTY`) | Pooled 5-year ACS county racial/ethnic homeownership ratios (2005–2022) from [IPUMS CDOH](https://cdoh.ipums.org/), aligned to the terminal year of each 5-year window. |
| **IPUMS CDOH Income Inequity (ICE)** | `CDOH_INC` | County (`COUNTY`) | Pooled 5-year ACS county Index of Concentration at the Extremes (ICE) income inequity measures (2005–2022) from [IPUMS CDOH](https://cdoh.ipums.org/), aligned to the terminal year of each 5-year window. |
| **IPUMS CDOH Residential Segregation** | `CDOH_SEGR` | County (`COUNTY`) | Pooled 5-year ACS county Index of Dissimilarity residential segregation measures (2005–2022) from [IPUMS CDOH](https://cdoh.ipums.org/), aligned to the terminal year of each 5-year window. |
| **Eviction Lab Tracking Data** | `EVICTION_LAB` | County (`COUNTY`) | Monthly tract-level eviction filings from the [Eviction Lab](https://evictionlab.org/eviction-tracking/), mapped to county FIPS via the 11-digit Census tract `GEOID` and aggregated to annual county totals. |

*(Note: Due to provider redistribution terms and file sizes, raw contextual datasets and IPUMS CPS extracts are not stored in this repository.)*

---

## Prerequisites

* **R** (version 4.1 or higher recommended)
* Required R packages:
  * `dplyr`, `tidyr`, `readr`, `readxl`, `haven`, `ipumsr` (and `writexl` if exporting outputs as `.xlsx`)

---

## Researcher Workflow

Follow these steps to link a supported contextual dataset to your IPUMS CPS microdata extract:

1. **Download the Repository Files**  
   Clone this repository (or download `user_script.R`, `core_engine.R`, and `dataset_modules.R`) into the same local project folder.

2. **Prepare Your IPUMS CPS Extract**
   * Create and download an extract from [IPUMS CPS](https://cps.ipums.org/) with your analysis variables.
   * Include the time and geography variables needed for your chosen contextual datasets:
     * **Time key:** `YEAR` (and `MONTH` if working with monthly CPS data)
     * **Geography keys:** `STATEFIP` (for state-level datasets such as `SPPD`) and/or `COUNTY` (for county-level datasets)
   * Save both the microdata file (`.dat` or `.dat.gz`) and its DDI codebook (`.xml`)—or a pre-saved `.rds` extract—in your local data folder.

3. **Download Your Chosen Contextual Dataset(s)**
   * Pick one or more datasets from the **Available Contextual Datasets** table above.
   * Download the raw files directly from each provider's main webpage in a supported format (`"xlsx"`, `"csv"`, `"dta"`, `"rds"`, `"xls"`, or `"sas7bdat"`) and save them to a local folder.
   * Keep the original column names intact—the pipeline relies on each provider's raw variable names to standardize them into CPS-compatible `YEAR` and `COUNTY` (or `STATEFIP`) keys.

4. **Configure `user_script.R`**
   * Open `user_script.R` in R or RStudio and fill in the configuration variables at the top of the file:
     * **`CPS_DATA_PATH`:** File path to your IPUMS CPS `.xml` DDI codebook or `.rds` extract.
     * **`DATASET_NAME`:** Exact dataset code from the table above (e.g., `"SDOH_CLH"`, `"VERA_INCAR"`, `"HRSA_AHRF"`, `"CDOH_SEGR"`).
     * **`RAW_DATA_DIR`:** Folder path containing your downloaded contextual file(s).
     * **`RAW_FILE_NAMES`:** Exact file name(s) inside `RAW_DATA_DIR`.
     * **`DATA_YEARS`:** Numeric year (or vector of years matching `RAW_FILE_NAMES`)—required **only** for `"CDC_WONDER"`, `"HUD_FMR"`, and `"HRSA_AHRF"`; leave as `NULL` for all other datasets.
     * **`RAW_FILE_FORMAT`:** Input file format (`"xlsx"`, `"csv"`, `"dta"`, `"rds"`, `"xls"`, or `"sas7bdat"`).
     * **`OUTPUT_FORMAT`:** Desired output file format (`"csv"`, `"xlsx"`, `"rds"`, `"dta"`, or `"dat"`).
     * **`OUTPUT_PATH`:** Folder path where the linked dataset should be saved.

5. **Run `user_script.R` and Check the Output**
   * Source `user_script.R` in R or RStudio (do not edit the execution block at the bottom of the script).
   * The pipeline automatically validates your settings, cleans and standardizes the contextual dataset, merges it onto your CPS microdata, saves the linked file to `OUTPUT_PATH`, and prints a summary in the console.
   * Review the console summary to verify:
     * **Match rates:** Check coverage across years and geographies (because CPS suppresses county codes for smaller counties, respondents in unidentified counties will have `NA` values on county-level variables).
     * **Variable names and units:** Check the merged variable prefixes and units (such as Celsius temperatures in `CAFE_TEMP` or terminal-year mappings for 5-year ACS windows in `CDOH_*`).
