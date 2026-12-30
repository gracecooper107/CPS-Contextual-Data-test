# Linking Contextual Data to IPUMS CPS Microdata

> **Status: Public Testing / Work in Progress**  
> This repository provides an R workflow (`user_script.R`) to help researchers link external contextual datasets to Current Population Survey (CPS) microdata extracts.

## Overview

Researchers studying how local policies, environmental hazards, structural inequities, and community characteristics shape individual and household outcomes often need to merge external data onto CPS microdata. This pipeline standardizes external datasets across supported CPS geographic identifiers—**State (`STATEFIP`)** and **County (`COUNTY`)**—and joins them cleanly onto your IPUMS CPS extract.

## Available Contextual Datasets

Before running the script, choose and download one or more of the following 22 supported contextual datasets from their original providers:

| Dataset | Code (`DATASET_NAME`) | Years | Geographic Key | Links & Download Notes |
| :--- | :--- | :--- | :--- | :--- |
| **AHRQ Social Determinants of Health** | `SDOH_CLH` | 2009–2023 | County (`COUNTY`) | **Links:** [Homepage & Download (.xlsx)](https://www.ahrq.gov/data/innovations/clh-data.html) \| [Documentation](https://www.ahrq.gov/sites/default/files/wysiwyg/data/clh/CLH-Data-Sources-Documentation-2025.pdf)<br>**Notes:** Download data for year(s) of interest under *County Data 2009–2023* (reads the `"Data"` sheet). To join multiple years to a single CPS dataset, specify all data files in `RAW_FILE_NAMES` and all corresponding years in `DATA_YEARS`. |
| **State Policy & Politics Database** | `SPPD` | 1980–2024 | State (`STATEFIP`) | **Links:** [Homepage](https://www.openicpsr.org/openicpsr/project/246713/version/V1/view) \| [Documentation](https://www.openicpsr.org/openicpsr/project/246713/version/V1/view?path=/openicpsr/246713/fcr:versions/V1/State-Policy---Politics-Database-Codebook_V2.0.pdf&type=file) \| [Direct Download (.dta)](https://www.openicpsr.org/openicpsr/project/246713/version/V1/view?path=/openicpsr/246713/fcr:versions/V1/SPPD_V2.0.dta&type=file) \| [Direct Download (.xlsx)](https://www.openicpsr.org/openicpsr/project/246713/version/V1/view?path=/openicpsr/246713/fcr:versions/V1/SPPD_V2.0.xlsx&type=file)<br>**Notes:** Provides state-level information only. Free openICPSR login required to download files. |
| **IPUMS NHGIS** | `NHGIS` | 1867–2024 | County (`COUNTY`) | **Links:** [Homepage, Documentation, & Data Download (.csv)](https://www.nhgis.org/)<br>**Notes:** Use the NHGIS Data Finder to extract county-level Census/ACS summary tables for year(s) of interest. To join multiple years to a single CPS dataset, specify all data files in `RAW_FILE_NAMES` and all corresponding years in `DATA_YEARS`. |
| **National Database of Childcare Prices** | `NDCP` | 2008–2022 | County (`COUNTY`) | **Links:** [Homepage](https://www.dol.gov/agencies/wb/topics/featured-childcare) \| [Documentation](https://dataportal.dol.gov/datasets/10278) \| [Full Data Direct Download (.csv/.zip)](https://data.dol.gov/data-catalog/WB/ndcp/WB_ndcp.zip)<br>**Notes:** Unzip the downloaded archive and specify the `.csv` file in `RAW_FILE_NAMES`. |
| **CAFE Temperature Data** | `CAFE_TEMP` | 1970–2024 | County (`COUNTY`) | **Links:** [Homepage](https://dataverse.harvard.edu/dataverse/CAFE) \| [Documentation](https://dataverse.harvard.edu/api/datasets/export?exporter=html&persistentId=doi%3A10.7910/DVN/KLEYJ3) \| [Full Data Download (.rds)](https://dataverse.harvard.edu/dataset.xhtml?persistentId=doi:10.7910/DVN/KLEYJ3#)<br>**Notes:** Select files for year ranges of interest and unzip (automatically aggregated to annual area- and population-weighted means, highs/lows, peaks, and extreme heat/freeze day counts). To join multiple files to a single CPS dataset, list all files in `RAW_FILE_NAMES`. |
| **CDC WONDER Natality / Mortality** | `CDC_WONDER` | 1995–2026 | County (`COUNTY`) | **Links:** [Homepage, Documentation, & Data (.xls, .csv, .tsv)](https://wonder.cdc.gov/)<br>**Notes:** Select *Current Final* datasets (not Provisional) and download a single year at a time (multi-year queries sum counts across the entire range). Under *Group By*, select **County of Residence** (unidentified county `999` residuals are excluded automatically). Specify all data files in `RAW_FILE_NAMES` and all corresponding years in `DATA_YEARS`. |
| **HUD Fair Market Rents** | `HUD_FMR` | 1983–2027 | County (`COUNTY`) | **Links:** [Homepage](https://www.huduser.gov/portal/datasets/fmr.html) \| [Documentation](https://www.huduser.gov/portal/datasets/FMR/READ_ME_FMRHIST_FY2025.docx) \| [Full Data Download (.csv)](https://www.huduser.gov/portal/datasets/FMR/FMR_All_1983_2027.csv) \| [Full Data Download (.xlsx)](https://www.huduser.gov/portal/datasets/FMR/FMR_All_1983_2027.xlsx)<br>**Notes:** Download the full multi-year historical file (`FMR_All_1983_2027.csv` or `.xlsx`; single-year files are not supported). The pipeline automatically reshapes all years (`1983–2027`) and aggregates New England town-level records to county-year means with `DATA_YEARS <- NULL`. |
| **CACES Land Use Regression** | `CACES_LUR` | 1979–2019 | County (`COUNTY`) | **Links:** [Homepage, Documentation, & Data (.csv)](https://www.caces.us/data)<br>**Notes:** Fill in user information, select **LUR**, select **National** for Geographic Area, select **County** for Spatial Resolution, choose pollutant(s) and year(s), verify CAPTCHA, and click *Get Data* (delivered via email). Reshaped automatically across pollutants (`caces_*`). |
| **Vera Incarceration Trends** | `VERA_INCAR` | 1970–2026 | County (`COUNTY`) | **Links:** [Homepage](https://github.com/vera-institute/incarceration-trends) \| [Documentation](https://github.com/vera-institute/incarceration-trends/blob/main/README.md) \| [Download (.csv)](https://github.com/vera-institute/incarceration-trends/blob/main/incarceration_trends_county.csv)<br>**Notes:** On the GitHub file page, select **Download raw file** (`incarceration_trends_county.csv`). |
| **HRSA Area Health Resources Files** | `HRSA_AHRF` | 2019–2026 | County (`COUNTY`) | **Links:** [Homepage, Documentation, & Data (.sas7bdat)](https://data.hrsa.gov/data/download)<br>**Notes:** Download only the `.sas7bdat` release(s) of interest (raw `.asc` files are not supported) and specify `DATA_YEARS` matching `RAW_FILE_NAMES`. Because the complete dataset contains ~7,000 variables, setting `OUTPUT_FORMAT <- "rds"` is strongly recommended to reduce save times and memory overhead. |
| **IPUMS CDOH Racial Spatial Context** | `CDOH_RSCI` | 1980–2010 | County (`COUNTY`) | **Links:** [Homepage](https://cdoh.ipums.org/) \| [Documentation](https://cdoh.ipums.org/download) \| [Direct Download (.csv/.zip)](https://secure-assets.ipums.org/cdoh/racial-ethnic-spatial-context-indicator.zip)<br>**Notes:** Decennial data available for `1980`, `1990`, `2000`, and `2010`. Unzip the downloaded archive and specify the `.csv` file in `RAW_FILE_NAMES`. |
| **IPUMS CDOH Educational Inequity** | `CDOH_EDUC` | 2005–2022 | County (`COUNTY`) | **Links:** [Homepage](https://cdoh.ipums.org/) \| [Documentation](https://cdoh.ipums.org/download) \| [Direct Download (.csv/.zip)](https://secure-assets.ipums.org/cdoh/racism-county-educational-inequity.zip)<br>**Notes:** Provided as pooled 5-year ACS estimates; the pipeline maps each pooled window onto its terminal year (e.g., `2005–2009` attaches to CPS `2009`). Unzip and specify the `.csv` file in `RAW_FILE_NAMES`. |
| **IPUMS CDOH Employment Inequity** | `CDOH_EMPL` | 2005–2022 | County (`COUNTY`) | **Links:** [Homepage](https://cdoh.ipums.org/) \| [Documentation](https://cdoh.ipums.org/download) \| [Direct Download (.csv/.zip)](https://secure-assets.ipums.org/cdoh/racism-county-employment-inequity.zip#EmploymentInequity)<br>**Notes:** Provided as pooled 5-year ACS estimates mapped onto the terminal year of each window (e.g., `2005–2009` attaches to CPS `2009`). Unzip and specify the `.csv` file in `RAW_FILE_NAMES`. |
| **IPUMS CDOH Homeownership Inequity** | `CDOH_HOME` | 2005–2022 | County (`COUNTY`) | **Links:** [Homepage](https://cdoh.ipums.org/) \| [Documentation](https://cdoh.ipums.org/download) \| [Direct Download (.csv/.zip)](https://secure-assets.ipums.org/cdoh/racism-county-homeownership-inequity.zip#HomeInequity)<br>**Notes:** Provided as pooled 5-year ACS estimates mapped onto the terminal year of each window (e.g., `2005–2009` attaches to CPS `2009`). Unzip and specify the `.csv` file in `RAW_FILE_NAMES`. |
| **IPUMS CDOH Income Inequity (ICE)** | `CDOH_INC` | 2005–2022 | County (`COUNTY`) | **Links:** [Homepage](https://cdoh.ipums.org/) \| [Documentation](https://cdoh.ipums.org/download) \| [Direct Download (.csv/.zip)](https://secure-assets.ipums.org/cdoh/racism-county-income-inequity.zip#IncomeInequity)<br>**Notes:** Provided as pooled 5-year ACS estimates mapped onto the terminal year of each window (e.g., `2005–2009` attaches to CPS `2009`). Unzip and specify the `.csv` file in `RAW_FILE_NAMES`. |
| **IPUMS CDOH Residential Segregation** | `CDOH_SEGR` | 2005–2022 | County (`COUNTY`) | **Links:** [Homepage](https://cdoh.ipums.org/) \| [Documentation](https://cdoh.ipums.org/download) \| [Direct Download (.csv/.zip)](https://secure-assets.ipums.org/cdoh/racism-county-residential-segregation.zip#ResidentSeg)<br>**Notes:** Index of Dissimilarity provided as pooled 5-year ACS estimates mapped onto the terminal year of each window (e.g., `2005–2009` attaches to CPS `2009`). Unzip and specify the `.csv` file in `RAW_FILE_NAMES`. |
| **Eviction Lab Tracking Data** | `EVICTION_LAB` | 2020–2026 | County (`COUNTY`) | **Links:** [Homepage](https://evictionlab.org/eviction-tracking/) \| [Documentation & Data Hub](https://evictionlab.org/eviction-tracking/get-the-data/) \| [Direct Download (.csv)](https://evictionlab.org/uploads/allstates_monthly.csv)<br>**Notes:** Full 5-digit county FIPS codes are extracted from the 11-digit Census tract `GEOID`, and monthly filings are aggregated to annual totals per county. |
| **BLS Local Area Unemployment Statistics** | `BLS_LAUS` | 1990–2025 | County (`COUNTY`) | **Links:** [Homepage](https://www.bls.gov/lau/) \| [Data (.xlsx)](https://www.bls.gov/lau/tables.htm#cntyaa)<br>**Notes:** To access county-level data, go to *Data > Tables and Maps > County*, then download data for the year(s) of your choice. |
| **EPA Air Quality Data** | `EPA_AIR` | 1980–2026 | County (`COUNTY`) | **Links:** [Homepage](https://www.epa.gov/outdoor-air-quality-data) \| [Documentation & Download (.csv)](https://aqs.epa.gov/aqsweb/airdata/download_files.html)<br>**Notes:** Select files for year ranges of interest and unzip. To join multiple years of contextual data to a single CPS dataset, specify all data files in `RAW_FILE_NAMES` and all corresponding years in `DATA_YEARS` in the R linking script. |
| **CDC PLACES: Local Data for Better Health** | `CDC_PLACES` | 2021–2025 | County (`COUNTY`) | **Links:** [Homepage](https://www.cdc.gov/places/) \| [Download Hub (.csv)](https://data.cdc.gov/browse?category=500+Cities+%26+Places&sortBy=relevance&tags=places&pageSize=20)<br>**Notes:** Navigate to the data year(s) you're interested in, click *Export*, then *CSV*. The pipeline combines `MeasureId` and `DataValueTypeID` (both crude and age-adjusted prevalence) and pivots wide to one row per county-year (`places_*`). Note that release years lag the underlying BRFSS data year by 2–3 years (e.g., the 2025 release links to CPS YEAR 2022 and 2023). |
| **CDC Daily County-Level PM2.5 Concentrations** | `CDC_PM25` | 2001–2022 | County (`COUNTY`) | **Links:** [Homepage](https://catalog.data.gov/dataset/daily-county-level-pm2-5-concentrations-2001-2022) \| [Direct Download (.csv)](https://data.cdc.gov/api/v3/views/53mz-4zqd/export.csv?accessType=DOWNLOAD)<br>**Notes:** Very large file (~24.9M daily rows); download and R workflow processing may take a while. Daily predictions are automatically aggregated to annual county-level averages, maxima, and exceedance day counts (`>12` and `>35` µg/m³). |
| **NOAA NCEI Storm Events Database** | `NOAA_NCEI` | 1950–2026 | County (`COUNTY`) | **Links:** [Homepage](https://www.ncei.noaa.gov/access/storm-events-database/) \| [Download Portal](https://www.ncei.noaa.gov/access/storm-events-database/search?d=)<br>**Notes:** In the download portal, click *Search by State/County* and select the states, counties, and event types of interest. Specify start and end dates (recommended to select entire month(s) and/or year(s) to coincide with CPS data), click *Search*, then click *Download Table CSV* under Export Data. County-level events (`CZ_TYPE == "C"`) are aggregated to county-year counts, fatalities, injuries, and damages. |

*(Note: Due to provider redistribution terms and file sizes, raw contextual datasets and IPUMS CPS extracts are not stored in this repository.)*

---

## Prerequisites

* **R** (version 4.1 or higher recommended)
* Required R packages:
  * `dplyr`, `tidyr`, `readr`, `readxl`, `haven`, `ipumsr`, `data.table`, `rlang` (and `writexl` if exporting outputs as `.xlsx`; `tigris` or `maps` for name-to-FIPS mapping in datasets like `EPA_AIR` and `NOAA_NCEI`)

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
   * Download the raw files directly from each provider's homepage or direct download link in a supported format (`"xlsx"`, `"csv"`, `"dta"`, `"rds"`, `"xls"`, `"tsv"`, or `"sas7bdat"`) and save them to a local folder (unzipping `.zip` archives first).
   * Keep the original column names intact—the pipeline relies on each provider's raw variable names to standardize them into CPS-compatible `YEAR` and `COUNTY` (or `STATEFIP`) keys.

4. **Configure `user_script.R`**
   * Open `user_script.R` in R or RStudio and fill in the configuration variables at the top of the file:
     * **`CPS_DATA_PATH`:** File path to your IPUMS CPS `.xml` DDI codebook or `.rds` extract.
     * **`DATASET_NAME`:** Exact dataset code from the table above (e.g., `"SDOH_CLH"`, `"VERA_INCAR"`, `"HRSA_AHRF"`, `"CDOH_SEGR"`).
     * **`RAW_DATA_DIR`:** Folder path containing your downloaded contextual file(s).
     * **`RAW_FILE_NAMES`:** Exact file name(s) inside `RAW_DATA_DIR`.
     * **`DATA_YEARS`:** Numeric year (or vector of years matching `RAW_FILE_NAMES`)—required **only** for `"CDC_WONDER"` and `"HRSA_AHRF"` (and multi-year file sets without internal year columns); leave as `NULL` for all other datasets, including `HUD_FMR`.
     * **`RAW_FILE_FORMAT`:** Input file format (`"xlsx"`, `"csv"`, `"dta"`, `"rds"`, `"xls"`, `"tsv"`, or `"sas7bdat"`).
     * **`OUTPUT_FORMAT`:** Desired output file format (`"csv"`, `"xlsx"`, `"rds"`, `"dta"`, or `"dat"`). Use `"rds"` for wide datasets such as `HRSA_AHRF`.
     * **`OUTPUT_PATH`:** Folder path where the linked dataset should be saved.

5. **Run `user_script.R` and Check the Output**
   * Source `user_script.R` in R or RStudio (do not edit the execution block at the bottom of the script).
   * The pipeline automatically validates your settings, cleans and standardizes the contextual dataset, merges it onto your CPS microdata, saves the linked file to `OUTPUT_PATH`, and prints a summary in the console.
   * Review the console summary to verify:
     * **Match rates:** Check coverage across years and geographies (because CPS suppresses county codes for smaller counties, respondents in unidentified counties will have `NA` values on county-level variables).
     * **Variable names and units:** Check the merged variable prefixes and units (such as Celsius temperatures in `CAFE_TEMP` or terminal-year mappings for 5-year ACS windows in `CDOH_*`).
```[cite: 2]