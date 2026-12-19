## CPS Contextual Data Linking Project
## Core Engine Script
library(ipumsr)
library(dplyr)
library(readxl)
library(writexl)
library(haven)
library(data.table)

# Load dataset modules (swap to raw GitHub URL once pushed)
source("dataset_modules.R")

# ==============================================================================
# Input Validation Helper
# ==============================================================================
validate_user_inputs <- function(cps_path, dataset_name, raw_data_dir, raw_file_names, 
                                 raw_file_format, output_format, output_path, data_years = NULL) {
  
  # 1. Enforce exact allowed values (case-sensitive, no leading dots)
  allowed_datasets <- c(
    "SPPD", "NDCP", "NHGIS", "SDOH_CLH", "CAFE_TEMP", "CDC_WONDER", "HUD_FMR",
    "CACES_LUR", "VERA_INCAR", "HRSA_AHRF", "CDOH_RSCI", "CDOH_EDUC",
    "CDOH_EMPL", "CDOH_HOME", "CDOH_INC", "CDOH_SEGR", "EVICTION_LAB",
    "BLS_LAUS", "EPA_AIR", "CDC_PLACES", "CDC_PM25", "NOAA_NCEI"
  )
  if (!is.character(dataset_name) || length(dataset_name) != 1 || !(dataset_name %in% allowed_datasets)) {
    stop(
      "Invalid DATASET_NAME: '", dataset_name, "'.\n",
      "You must enter one of the exact strings: ", paste(shQuote(allowed_datasets), collapse = ", ")
    )
  }
  
  allowed_formats <- c("xlsx", "csv", "dta", "rds", "xls", "sas7bdat")
  if (!is.character(raw_file_format) || length(raw_file_format) != 1 || !(raw_file_format %in% allowed_formats)) {
    stop(
      "Invalid RAW_FILE_FORMAT: '", raw_file_format, "'.\n",
      "You must enter one of the exact lowercase strings (no leading dot): ", paste(shQuote(allowed_formats), collapse = ", ")
    )
  }
  
  # 2. Enforce non-empty character vectors for paths and file names
  if (!is.character(raw_file_names) || length(raw_file_names) == 0 || any(raw_file_names == "")) {
    stop("RAW_FILE_NAMES must be a non-empty character string or vector of file names.")
  }
  
  # 2b. Validate DATA_YEARS when linking datasets without an internal year column
  if (dataset_name %in% c("CDC_WONDER", "HUD_FMR", "HRSA_AHRF")) {
    if (is.null(data_years) || !is.numeric(data_years) || any(is.na(data_years)) || length(data_years) != length(raw_file_names)) {
      stop(
        "For '", dataset_name, "', DATA_YEARS must be a numeric year (or vector of years) with the exact same length as RAW_FILE_NAMES (",
        length(raw_file_names), " file(s))."
      )
    }
  }
  
  # 3. Verify that every file name actually ends with the declared format
  expected_suffix <- paste0("\\.", raw_file_format, "$")
  mismatched_files <- raw_file_names[!grepl(expected_suffix, raw_file_names)]
  if (length(mismatched_files) > 0) {
    stop(
      "File extension mismatch! RAW_FILE_FORMAT is '", raw_file_format, 
      "', but the following file(s) do not end in '.", raw_file_format, "':\n",
      paste(mismatched_files, collapse = "\n")
    )
  }
  
  # 4. Verify directories and files exist on disk before loading anything
  if (!file.exists(cps_path)) {
    stop("CPS_DATA_PATH does not exist: ", cps_path)
  }
  if (!dir.exists(raw_data_dir)) {
    stop("RAW_DATA_DIR folder does not exist: ", raw_data_dir)
  }
  
  full_paths <- file.path(raw_data_dir, raw_file_names)
  missing_files <- full_paths[!file.exists(full_paths)]
  if (length(missing_files) > 0) {
    stop("The following file(s) were not found in RAW_DATA_DIR:\n", paste(missing_files, collapse = "\n"))
  }
  
  # 5. Enforce valid CPS input extension (case-sensitive lowercase)
  if (!grepl("\\.(xml|rds)$", cps_path)) {
    stop("CPS_DATA_PATH must end in '.xml' or '.rds'.")
  }
  
  # 6. Enforce exact allowed output formats (lowercase, no leading dot)
  allowed_out_formats <- c("csv", "xlsx", "dat", "dta")
  if (!is.character(output_format) || length(output_format) != 1 || !(output_format %in% allowed_out_formats)) {
    stop(
      "Invalid OUTPUT_FORMAT: '", output_format, "'.\n",
      "You must enter one of the exact lowercase strings (no leading dot): ", 
      paste(shQuote(allowed_out_formats), collapse = ", ")
    )
  }
  
  # 7. Enforce valid non-empty output_path string (and prevent passing a filename by mistake)
  if (!is.character(output_path) || length(output_path) != 1 || output_path == "" || grepl("\\.[a-zA-Z0-9]+$", basename(output_path))) {
    stop("output_path must be a folder path (e.g., 'output/'), not a file name.")
  }
}

# ==============================================================================
# Read explicit files in the user-specified format
# ==============================================================================
read_contextual_files <- function(data_dir, file_names, file_format, sheet = NULL, guess_max = 5000, file_years = NULL) {
  full_paths <- file.path(data_dir, file_names)
  
  data_list <- lapply(seq_along(full_paths), function(i) {
    f <- full_paths[i]
    df <- switch(
      file_format,
      "xlsx" = if (!is.null(sheet)) readxl::read_excel(f, sheet = sheet, guess_max = guess_max) else readxl::read_excel(f, guess_max = guess_max),
      "csv"  = read.csv(f),
      "dta"  = haven::read_dta(f),
      "rds"  = readRDS(f),
      "xls"  = data.table::fread(f, sep = "\t", fill = TRUE),
      "sas7bdat" = haven::read_sas(f) %>%
        dplyr::as_tibble() %>%
        dplyr::filter(is.na(Notes) | Notes == "") %>%
        dplyr::select(-dplyr::any_of("Notes"))
    )
    
    if (!is.null(file_years)) {
      df$YEAR <- file_years[i]
    }
    
    df
  })
  
  dplyr::bind_rows(data_list)
}

# ------------------------------------------------------------------------------
# Helper: Validate Expected Provider Linking Columns & Report Last-Tested Date
# ------------------------------------------------------------------------------
assert_required_cols <- function(df, required_cols, dataset_name, last_tested) {
  message(sprintf("[%s] Validating schema (module last tested: %s)...", dataset_name, last_tested))
  
  missing_cols <- setdiff(required_cols, names(df))
  
  if (length(missing_cols) > 0) {
    found_preview <- paste(utils::head(names(df), 20), collapse = ", ")
    if (ncol(df) > 20) {
      found_preview <- paste0(found_preview, ", ... (", ncol(df), " total columns)")
    }
    
    stop(
      sprintf(
        paste0(
          "\nSchema mismatch in '%s': expected linking variable(s) [%s] were not found.\n",
          "Note: This module was last tested on %s. The data provider may have renamed ",
          "its geographic or temporal variables in a newer release, or the wrong file/sheet was selected.\n",
          "Columns found in your file: %s"
        ),
        dataset_name,
        paste(missing_cols, collapse = ", "),
        last_tested,
        found_preview
      ),
      call. = FALSE
    )
  }
}

# ==============================================================================
# Helper function to write the linked dataset in the chosen format
# ==============================================================================
write_linked_output <- function(linked_data, output_format, output_path) {
  dir.create(dirname(output_path), showWarnings = FALSE, recursive = TRUE)
  
  if (output_format == "xlsx" && nrow(linked_data) > 1048576) {
    stop(
      "Cannot export to 'xlsx': Linked dataset has ", nrow(linked_data), 
      " rows, which exceeds Excel's 1,048,576 row limit. Please choose 'csv', 'dat', or 'dta'."
    )
  }
  
  if (output_format == "dta") {
    # 1. Replace illegal characters with underscores and ensure valid start character
    clean_names <- gsub("[^a-zA-Z0-9_]", "_", names(linked_data))
    clean_names <- gsub("^([0-9])", "_\\1", clean_names)
    
    # 2. Truncate to Stata's 32-character limit and guarantee uniqueness
    clean_names <- make.unique(strtrim(clean_names, 32), sep = "_")
    clean_names <- strtrim(clean_names, 32)
    
    names(linked_data) <- clean_names
  }
  
  switch(
    output_format,
    "csv"  = data.table::fwrite(linked_data, output_path, sep = ","),
    "xlsx" = writexl::write_xlsx(linked_data, output_path),
    "dat"  = data.table::fwrite(linked_data, output_path, sep = "\t"),
    "dta"  = haven::write_dta(linked_data, output_path)
  )
}

# ==============================================================================
# Helper function to read IPUMS CPS microdata (.xml DDI or pre-saved .rds)
# ==============================================================================
read_cps_microdata <- function(cps_path) {
  if (grepl("\\.rds$", cps_path, ignore.case = TRUE)) {
    return(readRDS(cps_path))
  } else if (grepl("\\.xml$", cps_path, ignore.case = TRUE)) {
    ddi <- ipumsr::read_ipums_ddi(cps_path)
    return(ipumsr::read_ipums_micro(ddi, verbose = FALSE))
  } else {
    stop("Unsupported CPS_DATA_PATH file extension. Provide a '.xml' DDI or '.rds' file.")
  }
}

# ==============================================================================
# Execute Linkage & Save Output
# ==============================================================================
execute_cps_linkage <- function(cps_path, dataset_name, raw_data_dir, raw_file_names,
                                data_years = NULL, raw_file_format, output_format, output_path) {
  # 1. Validate user paths, dataset name, file existence, and DATA_YEARS rules
  validate_user_inputs(
    cps_path        = cps_path,
    dataset_name    = dataset_name,
    raw_data_dir    = raw_data_dir,
    raw_file_names  = raw_file_names,
    raw_file_format = raw_file_format,
    output_format   = output_format,
    output_path     = output_path,
    data_years      = data_years
  )
  
  # 2. Load IPUMS CPS microdata
  message("Reading IPUMS CPS microdata...")
  cps <- read_cps_microdata(cps_path)
  
  # 3. Dispatch to dataset module (each module calls assert_required_cols()
  #    internally and logs its `last_tested` date before transforming)
  message("Preparing contextual dataset: ", dataset_name, "...")
  context_data <- switch(
    dataset_name,
    "SPPD"         = prepare_sppd(raw_data_dir, raw_file_names, raw_file_format),
    "NDCP"         = prepare_ndcp(raw_data_dir, raw_file_names, raw_file_format),
    "NHGIS"        = prepare_nhgis(raw_data_dir, raw_file_names, raw_file_format),
    "SDOH_CLH"     = prepare_sdoh_clh(raw_data_dir, raw_file_names, raw_file_format),
    "CAFE_TEMP"    = prepare_cafe_temp(raw_data_dir, raw_file_names, raw_file_format),
    "CDC_WONDER"   = prepare_cdc_wonder(raw_data_dir, raw_file_names, raw_file_format, data_years),
    "HUD_FMR"      = prepare_hud_fmr(raw_data_dir, raw_file_names, raw_file_format, data_years),
    "CACES_LUR"    = prepare_caces_lur(raw_data_dir, raw_file_names, raw_file_format),
    "VERA_INCAR"   = prepare_vera_incar(raw_data_dir, raw_file_names, raw_file_format),
    "HRSA_AHRF"    = prepare_hrsa_ahrf(raw_data_dir, raw_file_names, raw_file_format, data_years),
    "CDOH_RSCI"    = prepare_cdoh_rsci(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_EDUC"    = prepare_cdoh_educ(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_EMPL"    = prepare_cdoh_empl(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_HOME"    = prepare_cdoh_home(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_INC"     = prepare_cdoh_inc(raw_data_dir, raw_file_names, raw_file_format),
    "CDOH_SEGR"    = prepare_cdoh_segr(raw_data_dir, raw_file_names, raw_file_format),
    "EVICTION_LAB" = prepare_eviction_lab(raw_data_dir, raw_file_names, raw_file_format),
    "BLS_LAUS"     = prepare_bls_laus(raw_data_dir, raw_file_names, raw_file_format),
    "EPA_AIR"      = prepare_epa_air(raw_data_dir, raw_file_names, raw_file_format),
    "CDC_PLACES"   = prepare_cdc_places(raw_data_dir, raw_file_names, raw_file_format),
    "CDC_PM25"     = prepare_cdc_pm25(raw_data_dir, raw_file_names, raw_file_format),
    "NOAA_NCEI"    = prepare_noaa_ncei(raw_data_dir, raw_file_names, raw_file_format),
  )
  
  # 4. Determine standardized join keys (County-level vs. State-level)
  join_keys <- if ("COUNTY" %in% names(context_data)) {
    c("YEAR", "COUNTY")
  } else if ("STATEFIP" %in% names(context_data)) {
    c("YEAR", "STATEFIP")
  } else {
    stop(
      sprintf(
        "\nInternal module error in '%s': prepared output is missing 'YEAR' and either 'COUNTY' or 'STATEFIP'.",
        dataset_name
      ),
      call. = FALSE
    )
  }
  
  # 5. UPDATED: Verify all required join keys exist in the user's CPS extract
  #    and report which keys are missing if they forgot to include them in IPUMS
  missing_cps_keys <- setdiff(join_keys, names(cps))
  if (length(missing_cps_keys) > 0) {
    stop(
      sprintf(
        paste0(
          "\nMissing required IPUMS CPS variable(s): [%s].\n",
          "To link '%s', re-export your IPUMS CPS extract with %s included.\n",
          "(Pipeline linkage engine last tested: 2026-12-08)"
        ),
        paste(missing_cps_keys, collapse = ", "),
        dataset_name,
        paste(missing_cps_keys, collapse = " and ")
      ),
      call. = FALSE
    )
  }
  
  # 6. NEW: Guard against silent parsing failure (e.g., if a provider changed date
  #    or FIPS formatting so every row turned into NA during transformation)
  if (nrow(context_data) == 0) {
    stop(
      sprintf(
        paste0(
          "\nNo valid rows remained in '%s' after parsing geographic/year keys.\n",
          "The provider may have changed its FIPS or date string format since this module was last tested."
        ),
        dataset_name
      ),
      call. = FALSE
    )
  }
  
  # 7. Ensure numeric join keys on both sides to prevent join type mismatches
  for (k in join_keys) {
    cps[[k]]          <- as.numeric(cps[[k]])
    context_data[[k]] <- as.numeric(context_data[[k]])
  }
  
  # 8. Merge contextual dataset onto CPS microdata
  message("Merging onto CPS microdata using keys: ", paste(join_keys, collapse = ", "), "...")
  linked_cps <- dplyr::left_join(
    cps,
    context_data,
    by           = join_keys,
    relationship = "many-to-one"
  )
  
  # 9. Print match rate diagnostic summary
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
  
  # 10. Save linked dataset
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