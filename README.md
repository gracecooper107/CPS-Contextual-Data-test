# Linking Contextual Data to IPUMS CPS Microdata

> **Status: Public Testing / Work in Progress**  
> This repository provides a modular R workflow (`user_script.R`, `core_engine.R`, and `dataset_modules.R`) to help researchers link external contextual datasets to Current Population Survey (CPS) microdata extracts.

---

## Table of Contents
1. [Overview & Architecture](#overview--architecture)
2. [Available Contextual Datasets](#available-contextual-datasets)
3. [Prerequisites](#prerequisites)
4. [Researcher Workflow](#researcher-workflow)
5. [Complete Codebase](#complete-codebase)
   - [`user_script.R`](#1-user_scriptr)
   - [`core_engine.R`](#2-core_enginer)
   - [`dataset_modules.R`](#3-dataset_modulesr)
   - [`inspect_raw_data.R` (Optional Helper)](#4-inspect_raw_datar-optional-helper)

---

## Overview & Architecture

Researchers studying how local policies, environmental hazards, structural inequities, and community characteristics shape individual and household outcomes often need to merge external data onto CPS microdata. This pipeline standardizes external datasets across supported CPS geographic identifiers—**State (`STATEFIP`)** and **County (`COUNTY`)**—and `YEAR`, joining them cleanly onto your IPUMS CPS extract via a `many-to-one` merge.

The codebase separates configuration, execution, and dataset-specific transformations into three core files:
* **`user_script.R`**: User-facing configuration script where you define input paths, dataset codes, file formats, and output preferences.
* **`core_engine.R`**: Centralized validation, file I/O (`xlsx`, `csv`, `dta`, `rds`, `xls`, `sas7bdat`), module dispatch, key verification, and `many-to-one` join execution.
* **`dataset_modules.R`**: Dataset-specific cleaning and transformation functions (`prepare_*()`) that normalize provider schemas into standardized `(YEAR, COUNTY)` or `(YEAR, STATEFIP)` keys without column collisions.

---

## Available Contextual Datasets

Before running the script, choose and download one or more of the following 16 supported contextual datasets from their original providers:

| Dataset | Module Function | Geographic Key | Years | Formats | Main Link & Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **AHRQ Social Determinants of Health (`SDOH_CLH`)** | `prepare_sdoh_clh()` | County (`COUNTY`) | 2009–2023 | `xlsx` | [AHRQ SDOH](https://www.ahrq.gov/sdoh/index.html) — Reads `"Data"` sheet from yearly workbooks |
| **State Policy & Politics Database (`SPPD`)** | `prepare_sppd()` | State (`STATEFIP`) | 1980–2024 | `xlsx`, `dta` | [openICPSR SPPD](https://www.openicpsr.org/openicpsr/project/246713/version/V1/view) — State-level policy and political indicators |
| **IPUMS NHGIS (`NHGIS`)** | `prepare_nhgis()` | County (`COUNTY`) | 1867–2024 | `csv` | [IPUMS NHGIS](https://www.nhgis.org/) — Historical/contemporary Census & ACS tables (`STATEA` + `COUNTYA`) |
| **National Database of Childcare Prices (`NDCP`)** | `prepare_ndcp()` | County (`COUNTY`) | 2008–2022 | `csv`, `xlsx` | [DOL Childcare Prices](https://www.dol.gov/agencies/wb/topics/featured-childcare) — County childcare prices by provider type and child age |
| **CAFE Temperature Data (`CAFE_TEMP`)** | `prepare_cafe_temp()` | County (`COUNTY`) | 1970–2024 | `rds` | [CAFE Dataverse](https://dataverse.harvard.edu/dataverse/CAFE) — Aggregates daily data to annual area/pop-weighted means, peaks, and extreme heat (>90°F) / freeze (<32°F) day counts |
| **CDC WONDER Natality / Mortality (`CDC_WONDER`)** | `prepare_cdc_wonder()` | County (`COUNTY`) | 1995–2026 | `csv`, `xlsx`, `xls` | [CDC WONDER](https://wonder.cdc.gov/) — Excludes `999` unidentified county residuals; requires `DATA_YEARS` (avoid multi-year pooled exports that sum counts across years) |
| **HUD Fair Market Rents (`HUD_FMR`)** | `prepare_hud_fmr()` | County (`COUNTY`) | 1983–2027 | `csv`, `xlsx` | [HUD FMR](https://www.huduser.gov/portal/datasets/fmr.html) — Collapses New England town-level (`cousub`) rows to county-year means; requires `DATA_YEARS` |
| **CACES Land Use Regression (`CACES_LUR`)** | `prepare_caces_lur()` | County (`COUNTY`) | 1979–2019 | `csv` | [CACES Data](https://www.caces.us/data) — Pivots multi-pollutant air quality predictions (`caces_*`) to wide county-year format |
| **Vera Incarceration Trends (`VERA_INCAR`)** | `prepare_vera_incar()` | County (`COUNTY`) | 1970–2026 | `csv` | [Vera Incarceration Trends](https://github.com/vera-institute/incarceration-trends) — County-level jail and prison populations, admissions, discharges, and demographic rates |
| **HRSA Area Health Resources Files (`HRSA_AHRF`)** | `prepare_hrsa_ahrf()` | County (`COUNTY`) | 1999–2026 | `sas7bdat` | [HRSA Data Download](https://data.hrsa.gov/data/download) — Use the `.sas7bdat` release (raw `.asc` fixed-width files are not supported); requires `DATA_YEARS` |
| **IPUMS CDOH Racial Spatial Context (`CDOH_RSCI`)** | `prepare_cdoh_rsci()` | County (`COUNTY`) | 1980–2010 | `csv` | [IPUMS CDOH](https://cdoh.ipums.org/) — Decennial county racial/ethnic spatial context and historical structural indicators |
| **IPUMS CDOH Educational Inequity (`CDOH_EDUC`)** | `prepare_cdoh_educ()` | County (`COUNTY`) | 2005–2022 | `csv` | [IPUMS CDOH](https://cdoh.ipums.org/) — Maps each 5-year ACS window (e.g., `"2005-2009"`) to its end year (`2009`) |
| **IPUMS CDOH Employment Inequity (`CDOH_EMPL`)** | `prepare_cdoh_empl()` | County (`COUNTY`) | 2005–2022 | `csv` | [IPUMS CDOH](https://cdoh.ipums.org/) — Maps each 5-year ACS window (e.g., `"2005-2009"`) to its end year (`2009`) |
| **IPUMS CDOH Homeownership Inequity (`CDOH_HOME`)** | `prepare_cdoh_home()` | County (`COUNTY`) | 2005–2022 | `csv` | [IPUMS CDOH](https://cdoh.ipums.org/) — Maps each 5-year ACS window (e.g., `"2005-2009"`) to its end year (`2009`) |
| **IPUMS CDOH Income Inequity / ICE (`CDOH_INC`)** | `prepare_cdoh_inc()` | County (`COUNTY`) | 2005–2022 | `csv` | [IPUMS CDOH](https://cdoh.ipums.org/) — Maps each 5-year ACS window (e.g., `"2005-2009"`) to its end year (`2009`) |
| **IPUMS CDOH Residential Segregation (`CDOH_SEGR`)** | `prepare_cdoh_segr()` | County (`COUNTY`) | 2005–2022 | `csv` | [IPUMS CDOH](https://cdoh.ipums.org/) — Index of dissimilarity; maps each 5-year ACS window (e.g., `"2005-2009"`) to its end year (`2009`) |

*(Note: Due to provider redistribution terms and file sizes, raw contextual datasets and IPUMS CPS extracts are not stored in this repository.)*

---

## Prerequisites

* **R** (version 4.1 or higher recommended)
* Required R packages:
  ```r
  install.packages(c("dplyr", "tidyr", "readr", "readxl", "haven", "ipumsr", "writexl"))
  ```

---

## Researcher Workflow

1. **Download the Repository Files**  
   Save `user_script.R`, `core_engine.R`, and `dataset_modules.R` into the same project directory (or clone the repository):
   ```bash
   git clone [https://github.com/gracecooper107/](https://github.com/gracecooper107/)[YOUR-REPO-NAME].git
   cd [YOUR-REPO-NAME]
   ```

2. **Prepare Your IPUMS CPS Extract**
   * Create and download an extract from [IPUMS CPS](https://cps.ipums.org/) with your analysis variables.
   * Include the time and geography variables needed for your chosen contextual datasets:
     * **Time keys:** `YEAR` (and `MONTH` if linking monthly CPS data)
     * **Geography keys:** `STATEFIP` (state-level modules such as `SPPD`) and/or `COUNTY` (all county-level modules)
   * Save both the microdata file (`.dat` or `.dat.gz`) and its DDI codebook (`.xml`)—or a pre-saved `.rds` extract—in your local data folder.

3. **Download Your Chosen Contextual Dataset(s)**
   * Pick one or more datasets from the **Available Contextual Datasets** table above.
   * Download the raw files directly from each provider's main page in a supported format (`"xlsx"`, `"csv"`, `"dta"`, `"rds"`, `"xls"`, or `"sas7bdat"`) and save them to a local folder.
   * Keep the original column names intact—each `prepare_*()` function relies on the provider's raw variable names (such as `COUNTYFIPS`, `state_fips`, `STATEA`/`COUNTYA`, `county_fips_code`, `GEOID`, `County of Residence Code`, `f00002`, or `statefips`/`countyfips`) to standardize them into CPS-compatible keys.

4. **Configure `user_script.R`**
   * Open `user_script.R` in R or RStudio and update the settings at the top of the file:
     * **`CPS_DATA_PATH`:** Path to your IPUMS CPS `.xml` DDI codebook or `.rds` extract.
     * **`DATASET_NAME`:** Exact dataset code from the table above (e.g., `"SDOH_CLH"`, `"VERA_INCAR"`, `"HRSA_AHRF"`, `"CDOH_SEGR"`).
     * **`RAW_DATA_DIR` & `RAW_FILE_NAMES`:** Folder path and exact file name(s) of your downloaded contextual data.
     * **`DATA_YEARS`:** Numeric year (or vector of years matching `RAW_FILE_NAMES`)—required **only** for `"CDC_WONDER"`, `"HUD_FMR"`, and `"HRSA_AHRF"`; leave as `NULL` for all other datasets.
     * **`RAW_FILE_FORMAT`:** Input file extension (`"xlsx"`, `"csv"`, `"dta"`, `"rds"`, `"xls"`, or `"sas7bdat"`).
     * **`OUTPUT_FORMAT` & `OUTPUT_PATH`:** Desired output format (`"csv"`, `"xlsx"`, `"rds"`, or `"dta"`) and destination folder.

5. **Run the Pipeline and Check the Output**
   * Run `user_script.R` in R or from the terminal:
     ```r
     source("user_script.R")
     ```
   * Review the diagnostic summary printed in the console to verify:
     * **Match rates:** Check coverage across years and geographies (because CPS suppresses county codes for smaller counties, respondents in unidentified counties will typically have `NA` values on county-level variables).
     * **Variable names and units:** Check the merged variable prefixes and units (such as Celsius temperatures in `CAFE_TEMP` or 5-year ACS window end-year mappings in `CDOH_*`) against `dataset_modules.R`.

---

## Complete Codebase

### 1. `user_script.R`

```r
## CPS Contextual Data Linking Project
## User Script
library(ipumsr)
library(dplyr)
library(readr)

# ==============================================================================
# USER INPUT CONFIGURATION
# ==============================================================================

# 1. Path to your IPUMS CPS .xml or .rds file
CPS_DATA_PATH   <- "input/CPS/cps_00152.xml"

# 2. Dataset to link: Choose from "SPPD", "NDCP", "NHGIS", "SDOH_CLH", "CAFE_TEMP", 
#   "CDC_WONDER", "HUD_FMR", "CACES_LUR", "VERA_INCAR", "HRSA_AHRF", "CDOH_RSCI", 
#   "CDOH_EDUC", "CDOH_EMPL", "CDOH_HOME", "CDOH_INC", "CDOH_SEGR"
DATASET_NAME    <- "[NAME]"

# 3. Folder containing your downloaded raw files
RAW_DATA_DIR    <- "[FILEPATH]"

# 4. Exact file name(s) inside RAW_DATA_DIR
RAW_FILE_NAMES  <- c("[FILENAME]")

# 5. Year(s) corresponding to RAW_FILE_NAMES (Required ONLY for "CDC_WONDER", "HUD_FMR", and "HRSA_AHRF"; leave NULL for other datasets)
DATA_YEARS      <- NULL

# 6. File format of the contextual dataset: Choose from "xlsx", "csv", "dta", "rds", "xls", "sas7bdat"
RAW_FILE_FORMAT <- "[FORMAT]"

# 7. Output format for the linked dataset: Choose from "csv", "xlsx", "rds", "dta"
OUTPUT_FORMAT   <- "[FORMAT]"

# 8. Where to save the linked output file (folder path)
OUTPUT_PATH     <- "[FILEPATH]"

# ==============================================================================
# RUN LINKAGE (Do not edit below this line)
# ==============================================================================
source("core_engine.R")

linked_cps <- execute_cps_linkage(
  cps_path        = CPS_DATA_PATH,
  dataset_name    = DATASET_NAME,
  raw_data_dir    = RAW_DATA_DIR,
  raw_file_names  = RAW_FILE_NAMES,
  data_years      = DATA_YEARS,
  raw_file_format = RAW_FILE_FORMAT,
  output_format   = OUTPUT_FORMAT,
  output_path     = OUTPUT_PATH
)
```

---

### 2. `core_engine.R`

```r
## CPS Contextual Data Linking Project
## Core Engine (Validation, File I/O, Dispatch, and Linkage)

library(dplyr)
library(readr)
library(readxl)
library(haven)
library(ipumsr)

source("dataset_modules.R")

# ------------------------------------------------------------------------------
# 1. Validate User Configuration Inputs
# ------------------------------------------------------------------------------
validate_user_inputs <- function(cps_path, dataset_name, raw_data_dir, raw_file_names,
                                 data_years, raw_file_format, output_format, output_path) {
  if (!file.exists(cps_path)) {
    stop("CPS_DATA_PATH does not exist: ", cps_path)
  }

  allowed_datasets <- c(
    "SPPD", "NDCP", "NHGIS", "SDOH_CLH", "CAFE_TEMP", "CDC_WONDER", "HUD_FMR",
    "CACES_LUR", "VERA_INCAR", "HRSA_AHRF", "CDOH_RSCI", "CDOH_EDUC",
    "CDOH_EMPL", "CDOH_HOME", "CDOH_INC", "CDOH_SEGR"
  )

  if (!dataset_name %in% allowed_datasets) {
    stop(
      "Invalid DATASET_NAME '", dataset_name, "'. Must be one of: ",
      paste(allowed_datasets, collapse = ", ")
    )
  }

  if (!dir.exists(raw_data_dir)) {
    stop("RAW_DATA_DIR does not exist: ", raw_data_dir)
  }

  full_paths <- file.path(raw_data_dir, raw_file_names)
  missing_files <- full_paths[!file.exists(full_paths)]
  if (length(missing_files) > 0) {
    stop("The following file(s) were not found in RAW_DATA_DIR: ", paste(basename(missing_files), collapse = ", "))
  }

  allowed_formats <- c("xlsx", "csv", "dta", "rds", "xls", "sas7bdat")
  if (!tolower(raw_file_format) %in% allowed_formats) {
    stop(
      "Invalid RAW_FILE_FORMAT '", raw_file_format, "'. Must be one of: ",
      paste(allowed_formats, collapse = ", ")
    )
  }

  # Validate DATA_YEARS for datasets lacking an internal year column
  if (dataset_name %in% c("CDC_WONDER", "HUD_FMR", "HRSA_AHRF")) {
    if (is.null(data_years) || !is.numeric(data_years) || any(is.na(data_years)) || length(data_years) != length(raw_file_names)) {
      stop(
        "For '", dataset_name, "', DATA_YEARS must be a numeric year (or vector of years) with the exact same length as RAW_FILE_NAMES (",
        length(raw_file_names), " file(s))."
      )
    }
  }

  allowed_outputs <- c("csv", "xlsx", "rds", "dta", "dat")
  if (!tolower(output_format) %in% allowed_outputs) {
    stop("Invalid OUTPUT_FORMAT '", output_format, "'. Must be one of: ", paste(allowed_outputs, collapse = ", "))
  }

  if (!dir.exists(output_path)) {
    dir.create(output_path, recursive = TRUE)
  }
}

# ------------------------------------------------------------------------------
# 2. Read Contextual Data File(s)
# ------------------------------------------------------------------------------
read_contextual_files <- function(data_dir, file_names, file_format, sheet = NULL, file_years = NULL) {
  fmt <- tolower(file_format)
  dfs <- vector("list", length(file_names))

  for (i in seq_along(file_names)) {
    f <- file.path(data_dir, file_names[i])

    df <- switch(
      fmt,
      "csv"      = readr::read_csv(f, show_col_types = FALSE),
      "xlsx"     = if (is.null(sheet)) readxl::read_excel(f) else readxl::read_excel(f, sheet = sheet),
      "xls"      = if (is.null(sheet)) readxl::read_excel(f) else readxl::read_excel(f, sheet = sheet),
      "dta"      = haven::read_dta(f),
      "rds"      = readRDS(f),
      "sas7bdat" = haven::read_sas(f),
      stop("Unsupported file format: ", file_format)
    )

    if (!is.null(file_years)) {
      df$year <- file_years[i]
    }

    dfs[[i]] <- df
  }

  dplyr::bind_rows(dfs)
}

# ------------------------------------------------------------------------------
# 3. Read IPUMS CPS Microdata
# ------------------------------------------------------------------------------
read_cps_microdata <- function(cps_path) {
  ext <- tolower(tools::file_ext(cps_path))
  if (ext == "xml") {
    ddi <- ipumsr::read_ipums_ddi(cps_path)
    cps <- ipumsr::read_ipums_micro(ddi, verbose = FALSE)
  } else if (ext == "rds") {
    cps <- readRDS(cps_path)
  } else {
    stop("CPS_DATA_PATH must end in .xml or .rds")
  }
  return(cps)
}

# ------------------------------------------------------------------------------
# 4. Execute Linkage & Save Output
# ------------------------------------------------------------------------------
execute_cps_linkage <- function(cps_path, dataset_name, raw_data_dir, raw_file_names,
                                data_years = NULL, raw_file_format, output_format, output_path) {
  validate_user_inputs(
    cps_path, dataset_name, raw_data_dir, raw_file_names,
    data_years, raw_file_format, output_format, output_path
  )

  message("Reading IPUMS CPS microdata...")
  cps <- read_cps_microdata(cps_path)

  message("Preparing contextual dataset: ", dataset_name, "...")
  context_data <- switch(
    dataset_name,
    "SPPD"       = prepare_sppd(raw_data_dir, raw_file_names, raw_file_format),
    "NDCP"       = prepare_ndcp(raw_data_dir, raw_file_names, raw_file_format),
    "NHGIS"      = prepare_nhgis(raw_data_dir, raw_file_names, raw_file_format),
    "SDOH_CLH"   = prepare_sdoh_clh(raw_data_dir, raw_file_names, raw_file_format),
    "CAFE_TEMP"  = prepare_cafe_temp(raw_data_dir, raw_file_names, raw_file_format),
    "CDC_WONDER" = prepare_cdc_wonder(raw_data_dir, raw_file_names, raw_file_format, data_years),
    "HUD_FMR"    = prepare_hud_fmr(raw_data_dir, raw_file_names, raw_file_format, data_years),
    "CACES_LUR"  = prepare_caces_lur(raw_data_dir, raw_file_names, raw_file_format),
    "VERA_INCAR" = prepare_vera_incar(raw_data_dir, raw_file_names, raw_file_format),
    "HRSA_AHRF"  = prepare_hrsa_ahrf(raw_data_dir, raw_file_names, raw_file_format, data_years),
    "CDOH_RSCI"  = prepare_cdoh_rsci(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_EDUC"  = prepare_cdoh_educ(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_EMPL"  = prepare_cdoh_empl(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_HOME"  = prepare_cdoh_home(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_INC"   = prepare_cdoh_inc(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_SEGR"  = prepare_cdoh_segr(raw_data_dir, raw_file_names, raw_file_format)
  )

  # Determine join keys (State-level vs. County-level)
  join_keys <- if ("COUNTY" %in% names(context_data)) {
    c("YEAR", "COUNTY")
  } else if ("STATEFIP" %in% names(context_data)) {
    c("YEAR", "STATEFIP")
  } else {
    stop("Prepared dataset must contain 'YEAR' and either 'COUNTY' or 'STATEFIP'.")
  }

  # Ensure numeric keys on both sides to prevent join type mismatches
  for (k in join_keys) {
    if (!k %in% names(cps)) {
      stop("Required join key '", k, "' is missing from your IPUMS CPS extract.")
    }
    cps[[k]]          <- as.numeric(cps[[k]])
    context_data[[k]] <- as.numeric(context_data[[k]])
  }

  message("Merging onto CPS microdata using keys: ", paste(join_keys, collapse = ", "), "...")
  linked_cps <- dplyr::left_join(
    cps,
    context_data,
    by           = join_keys,
    relationship = "many-to-one"
  )

  # Diagnostic summary
  added_cols <- setdiff(names(context_data), join_keys)
  if (length(added_cols) > 0) {
    matched_rows <- sum(!is.na(linked_cps[[added_cols[1]]]))
    match_pct    <- round(100 * matched_rows / nrow(linked_cps), 2)
    message(sprintf(
      "Linkage complete: %s of %s CPS rows matched (%s%%) on %s.",
      format(matched_rows, big.mark = ","),
      format(nrow(linked_cps), big.mark = ","),
      match_pct,
      added_cols[1]
    ))
  }

  # Save linked dataset
  out_ext  <- tolower(output_format)
  out_file <- file.path(output_path, paste0("cps_linked_", tolower(dataset_name), ".", out_ext))

  message("Saving output to: ", out_file)
  switch(
    out_ext,
    "csv"  = readr::write_csv(linked_cps, out_file),
    "rds"  = saveRDS(linked_cps, out_file),
    "dta"  = haven::write_dta(linked_cps, out_file),
    "xlsx" = {
      if (!requireNamespace("writexl", quietly = TRUE)) {
        stop("Package 'writexl' is required to write .xlsx outputs. Install via install.packages('writexl').")
      }
      writexl::write_xlsx(linked_cps, out_file)
    },
    "dat"  = readr::write_tsv(linked_cps, out_file)
  )

  return(linked_cps)
}
```

---

### 3. `dataset_modules.R`

```r
## CPS Contextual Data Linking Project
## Dataset Transformation Modules (16 Datasets)

library(dplyr)
library(tidyr)

# ------------------------------------------------------------------------------
# 1. State Policy & Politics Database (SPPD)
# ------------------------------------------------------------------------------
prepare_sppd <- function(data_dir, file_names, file_format) {
  sppd <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      STATEFIP = as.numeric(state_fips),
      YEAR     = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(STATEFIP), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("state_fips", "year"))) %>%
    dplyr::distinct(YEAR, STATEFIP, .keep_all = TRUE)

  return(sppd)
}

# ------------------------------------------------------------------------------
# 2. National Database of Childcare Prices (NDCP)
# ------------------------------------------------------------------------------
prepare_ndcp <- function(data_dir, file_names, file_format) {
  ndcp <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY = as.numeric(county_fips_code),
      YEAR   = as.numeric(studyyear)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("county_fips_code", "studyyear"))) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)

  return(ndcp)
}

# ------------------------------------------------------------------------------
# 3. IPUMS NHGIS County Summary Tables (NHGIS)
# ------------------------------------------------------------------------------
prepare_nhgis <- function(data_dir, file_names, file_format) {
  nhgis <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY = as.numeric(paste0(sprintf("%02d", as.numeric(statea)), sprintf("%03d", as.numeric(countya)))),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("year"))) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)

  return(nhgis)
}

# ------------------------------------------------------------------------------
# 4. AHRQ Social Determinants of Health Database (SDOH_CLH)
# ------------------------------------------------------------------------------
prepare_sdoh_clh <- function(data_dir, file_names, file_format) {
  sheet_arg <- if (tolower(file_format) %in% c("xlsx", "xls")) "Data" else NULL

  sdoh <- read_contextual_files(data_dir, file_names, file_format, sheet = sheet_arg) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY = as.numeric(countyfips),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename_with(~ paste0("sdoh_", .x), .cols = dplyr::any_of(c("statefips", "state", "county"))) %>%
    dplyr::select(-dplyr::any_of(c("countyfips", "year"))) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)

  return(sdoh)
}

# ------------------------------------------------------------------------------
# 5. CAFE Daily-to-Annual Temperature Data (CAFE_TEMP)
# ------------------------------------------------------------------------------
prepare_cafe_temp <- function(data_dir, file_names, file_format) {
  cafe <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY = as.numeric(geoid),
      YEAR   = as.numeric(format(as.Date(date), "%Y"))
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      cafe_tmean_aw_mean     = mean(tmean_aw, na.rm = TRUE),
      cafe_tmean_pw_mean     = mean(tmean_pw, na.rm = TRUE),
      cafe_tmax_aw_mean      = mean(tmax_aw, na.rm = TRUE),
      cafe_tmax_pw_mean      = mean(tmax_pw, na.rm = TRUE),
      cafe_tmin_aw_mean      = mean(tmin_aw, na.rm = TRUE),
      cafe_tmin_pw_mean      = mean(tmin_pw, na.rm = TRUE),
      cafe_tmax_aw_peak      = max(tmax_aw, na.rm = TRUE),
      cafe_tmin_aw_min       = min(tmin_aw, na.rm = TRUE),
      cafe_days_tmax_gt_90f  = sum(tmax_aw > 32.2222, na.rm = TRUE),
      cafe_days_tmin_lt_32f  = sum(tmin_aw < 0, na.rm = TRUE),
      cafe_days_observed     = dplyr::n(),
      .groups = "drop"
    )

  return(cafe)
}

# ------------------------------------------------------------------------------
# 6. CDC WONDER Natality / Mortality Exports (CDC_WONDER)
# ------------------------------------------------------------------------------
prepare_cdc_wonder <- function(data_dir, file_names, file_format, data_years) {
  wonder <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    file_years  = data_years
  ) %>%
    dplyr::rename_with(~ gsub("[^a-z0-9]+", "_", tolower(.x))) %>%
    dplyr::filter(!is.na(county_of_residence_code)) %>%
    dplyr::filter(!grepl("999$", as.character(county_of_residence_code))) %>%
    dplyr::mutate(
      COUNTY = as.numeric(county_of_residence_code),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("notes", "county_of_residence_code", "year"))) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)

  return(wonder)
}

# ------------------------------------------------------------------------------
# 7. HUD Fair Market Rents (HUD_FMR)
# ------------------------------------------------------------------------------
prepare_hud_fmr <- function(data_dir, file_names, file_format, data_years) {
  hud <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    file_years  = data_years
  ) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      fips_clean = sprintf("%010.0f", as.numeric(fips)),
      COUNTY     = as.numeric(substr(fips_clean, 1, 5)),
      YEAR       = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      dplyr::across(dplyr::starts_with("fmr_"), ~ mean(as.numeric(.x), na.rm = TRUE)),
      hud_subcounty_units = dplyr::n(),
      .groups = "drop"
    )

  return(hud)
}

# ------------------------------------------------------------------------------
# 8. CACES Land Use Regression Air Quality Models (CACES_LUR)
# ------------------------------------------------------------------------------
prepare_caces_lur <- function(data_dir, file_names, file_format) {
  caces <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY    = as.numeric(fips),
      YEAR      = as.numeric(year),
      pollutant = tolower(trimws(pollutant))
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR), !is.na(pollutant)) %>%
    dplyr::group_by(YEAR, COUNTY, pollutant) %>%
    dplyr::summarise(pred_wght = mean(as.numeric(pred_wght), na.rm = TRUE), .groups = "drop") %>%
    tidyr::pivot_wider(
      names_from   = pollutant,
      values_from  = pred_wght,
      names_prefix = "caces_"
    )

  return(caces)
}

# ------------------------------------------------------------------------------
# 9. Vera Institute Incarceration Trends Dataset (VERA_INCAR)
# ------------------------------------------------------------------------------
prepare_vera_incar <- function(data_dir, file_names, file_format) {
  vera <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY = as.numeric(county_fips),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename(
      vera_county_name = county_name,
      vera_state_fips  = state_fips
    ) %>%
    dplyr::select(-county_fips, -year) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)

  return(vera)
}

# ------------------------------------------------------------------------------
# 10. HRSA Area Health Resources Files (HRSA_AHRF)
# ------------------------------------------------------------------------------
prepare_hrsa_ahrf <- function(data_dir, file_names, file_format, data_years) {
  ahrf <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    file_years  = data_years
  ) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY = as.numeric(f00002),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename(
      ahrf_release_year = f00005,
      ahrf_state_name   = f00008,
      ahrf_state_abbr   = f12424,
      ahrf_county_name  = f00010,
      ahrf_county_st    = f04437
    ) %>%
    dplyr::select(-f00002, -year) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)

  return(ahrf)
}

# ------------------------------------------------------------------------------
# 11. IPUMS CDOH Racial Spatial Context Indicator (CDOH_RSCI)
# ------------------------------------------------------------------------------
prepare_cdoh_rsci <- function(data_dir, file_names, file_format) {
  cdoh <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY = as.numeric(fips),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename(
      cdoh_state_name  = state,
      cdoh_statefips   = statefips,
      cdoh_county_name = county,
      cdoh_countyfips  = countyfips
    ) %>%
    dplyr::select(-fips, -year) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)

  return(cdoh)
}

# ------------------------------------------------------------------------------
# Shared Helper: 5-Year Pooled IPUMS CDOH County Structural Racism Datasets
# ------------------------------------------------------------------------------
prepare_cdoh_5yr_base <- function(data_dir, file_names, file_format, prefix) {
  df <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY = as.numeric(paste0(sprintf("%02d", as.numeric(statefips)), sprintf("%03d", as.numeric(countyfips)))),
      period = as.character(year),
      # Extract end year from 5-year ACS window (e.g., "2005-2009" -> 2009)
      YEAR   = as.numeric(sub(".*-", "", trimws(period)))
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::select(-year) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)

  meta_cols <- names(df)[names(df) %in% c("period", "state", "statefips", "county", "countyfips")]
  names(df)[names(df) %in% meta_cols] <- paste0(
    prefix, "_",
    c(
      period     = "period",
      state      = "state_name",
      statefips  = "statefips",
      county     = "county_name",
      countyfips = "countyfips"
    )[meta_cols]
  )

  return(df)
}

# ------------------------------------------------------------------------------
# 12. IPUMS CDOH County Educational Inequity (CDOH_EDUC)
# ------------------------------------------------------------------------------
prepare_cdoh_educ <- function(data_dir, file_names, file_format) {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, prefix = "cdoh_educ")
}

# ------------------------------------------------------------------------------
# 13. IPUMS CDOH County Employment Inequity (CDOH_EMPL)
# ------------------------------------------------------------------------------
prepare_cdoh_empl <- function(data_dir, file_names, file_format) {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, prefix = "cdoh_empl")
}

# ------------------------------------------------------------------------------
# 14. IPUMS CDOH County Homeownership Inequity (CDOH_HOME)
# ------------------------------------------------------------------------------
prepare_cdoh_home <- function(data_dir, file_names, file_format) {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, prefix = "cdoh_home")
}

# ------------------------------------------------------------------------------
# 15. IPUMS CDOH County Income Inequity / ICE (CDOH_INC)
# ------------------------------------------------------------------------------
prepare_cdoh_inc <- function(data_dir, file_names, file_format) {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, prefix = "cdoh_inc")
}

# ------------------------------------------------------------------------------
# 16. IPUMS CDOH County Residential Segregation (CDOH_SEGR)
# ------------------------------------------------------------------------------
prepare_cdoh_segr <- function(data_dir, file_names, file_format) {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, prefix = "cdoh_segr")
}
```

---

### 4. `inspect_raw_data.R` (Optional Helper)

Use this scratch script when onboarding new raw datasets to verify column names and formats before writing a new `prepare_*()` module:

```r
library(readxl)
library(dplyr)
library(readr)
library(haven)

# 1. CSV
contextual_data <- read_csv("input/VERA_INCAR/incarceration_trends_county.csv")
glimpse(contextual_data)

# 2. Excel (.xlsx / .xls)
file_path <- "input/HUD_FMR/FY2019_4050_FMRs_rev2.xlsx"
excel_sheets(file_path)
contextual_data <- read_excel(file_path)
glimpse(contextual_data)

# 3. SAS (.sas7bdat)
contextual_data <- read_sas("input/HRSA_AHRF/ahrf2023.sas7bdat")
glimpse(contextual_data)
```
