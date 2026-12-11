## CPS Contextual Data Linking Project
## Dataset Transformation Modules (17 Datasets)
## All modules last verified against provider schemas: 2026-12-08
library(dplyr)
library(tidyr)

# ------------------------------------------------------------------------------
# 1. State Policy & Politics Database (SPPD)
# ------------------------------------------------------------------------------
prepare_sppd <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  sppd <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(sppd, c("state_fips", "year"), "SPPD", last_tested)
  
  sppd %>%
    dplyr::mutate(
      STATEFIP = as.numeric(state_fips),
      YEAR     = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(STATEFIP), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("state_fips", "year"))) %>%
    dplyr::distinct(YEAR, STATEFIP, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 2. National Database of Childcare Prices (NDCP)
# ------------------------------------------------------------------------------
prepare_ndcp <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  ndcp <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(ndcp, c("county_fips_code", "studyyear"), "NDCP", last_tested)
  
  ndcp %>%
    dplyr::mutate(
      COUNTY = as.numeric(county_fips_code),
      YEAR   = as.numeric(studyyear)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("county_fips_code", "studyyear"))) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 3. IPUMS NHGIS County Summary Tables (NHGIS)
# ------------------------------------------------------------------------------
# ------------------------------------------------------------------------------
# 3. IPUMS NHGIS County Summary Tables (NHGIS)
# ------------------------------------------------------------------------------
prepare_nhgis <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  nhgis <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(nhgis, c("year"), "NHGIS", last_tested)
  
  has_fp <- all(c("statefp", "countyfp") %in% names(nhgis))
  has_a  <- all(c("statea", "countya") %in% names(nhgis))
  
  if (!has_fp && !has_a) {
    assert_required_cols(nhgis, c("statea", "countya", "year"), "NHGIS", last_tested)
  }
  
  nhgis <- nhgis %>%
    dplyr::mutate(
      .st = if (has_fp && has_a) {
        dplyr::coalesce(as.numeric(statefp), as.numeric(statea))
      } else if (has_fp) {
        as.numeric(statefp)
      } else {
        as.numeric(statea)
      },
      .ct = if (has_fp && has_a) {
        dplyr::coalesce(as.numeric(countyfp), as.numeric(countya))
      } else if (has_fp) {
        as.numeric(countyfp)
      } else {
        as.numeric(countya)
      }
    )
  
  nhgis %>%
    dplyr::mutate(
      COUNTY = as.numeric(paste0(sprintf("%02d", .st), sprintf("%03d", .ct))),
      YEAR   = as.numeric(sub(".*([0-9]{4}).*", "\\1", as.character(year)))
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("year", ".st", ".ct"))) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 4. AHRQ Social Determinants of Health Database (SDOH_CLH)
# ------------------------------------------------------------------------------
prepare_sdoh_clh <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  sheet_arg <- if (tolower(file_format) %in% c("xlsx", "xls")) "Data" else NULL
  
  sdoh <- read_contextual_files(data_dir, file_names, file_format, sheet = sheet_arg) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(sdoh, c("countyfips", "year"), "SDOH_CLH", last_tested)
  
  sdoh %>%
    dplyr::mutate(
      COUNTY = as.numeric(countyfips),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename_with(~ paste0("sdoh_", .x), .cols = dplyr::any_of(c("statefips", "state", "county"))) %>%
    dplyr::select(-dplyr::any_of(c("countyfips", "year"))) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 5. CAFE Daily-to-Annual Temperature Data (CAFE_TEMP)
# ------------------------------------------------------------------------------
prepare_cafe_temp <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  cafe <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  # Normalize official CAFE ERA5 column names (t2m_*_areawt / t2m_*_popwt)
  alias_map <- c(
    tmean_aw = "t2m_mean_areawt",
    tmean_pw = "t2m_mean_popwt",
    tmax_aw  = "t2m_max_areawt",
    tmax_pw  = "t2m_max_popwt",
    tmin_aw  = "t2m_min_areawt",
    tmin_pw  = "t2m_min_popwt"
  )
  
  for (std_name in names(alias_map)) {
    alt_name <- alias_map[[std_name]]
    if (alt_name %in% names(cafe)) {
      if (std_name %in% names(cafe)) {
        cafe[[std_name]] <- dplyr::coalesce(cafe[[std_name]], cafe[[alt_name]])
      } else {
        cafe[[std_name]] <- cafe[[alt_name]]
      }
    }
  }
  
  assert_required_cols(
    cafe,
    c("geoid", "date", "tmean_aw", "tmean_pw", "tmax_aw", "tmax_pw", "tmin_aw", "tmin_pw"),
    "CAFE_TEMP",
    last_tested
  )
  
  safe_mean <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
  safe_max  <- function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE)
  safe_min  <- function(x) if (all(is.na(x))) NA_real_ else min(x, na.rm = TRUE)
  
  cafe %>%
    dplyr::mutate(
      COUNTY = as.numeric(geoid),
      YEAR   = as.numeric(format(as.Date(date), "%Y"))
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      cafe_tmean_aw_mean     = safe_mean(tmean_aw),
      cafe_tmean_pw_mean     = safe_mean(tmean_pw),
      cafe_tmax_aw_mean      = safe_mean(tmax_aw),
      cafe_tmax_pw_mean      = safe_mean(tmax_pw),
      cafe_tmin_aw_mean      = safe_mean(tmin_aw),
      cafe_tmin_pw_mean      = safe_mean(tmin_pw),
      cafe_tmax_aw_peak      = safe_max(tmax_aw),
      cafe_tmin_aw_min       = safe_min(tmin_aw),
      cafe_days_tmax_gt_90f  = if (all(is.na(tmax_aw))) NA_integer_ else sum(tmax_aw > 32.2222, na.rm = TRUE),
      cafe_days_tmin_lt_32f  = if (all(is.na(tmin_aw))) NA_integer_ else sum(tmin_aw < 0, na.rm = TRUE),
      cafe_days_observed     = sum(!is.na(tmean_aw)),
      .groups = "drop"
    )
}

# ------------------------------------------------------------------------------
# 6. CDC WONDER Natality / Mortality Exports (CDC_WONDER)
# ------------------------------------------------------------------------------
prepare_cdc_wonder <- function(data_dir, file_names, file_format, data_years, last_tested = "2026-12-11") {
  wonder <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    file_years  = data_years
  ) %>%
    dplyr::rename_with(~ gsub("[^a-z0-9]+", "_", tolower(.x)))
  
  assert_required_cols(wonder, c("county_of_residence_code", "year"), "CDC_WONDER", last_tested)
  
  wonder %>%
    dplyr::filter(!is.na(county_of_residence_code)) %>%
    dplyr::filter(!grepl("999$", as.character(county_of_residence_code))) %>%
    dplyr::mutate(
      COUNTY = as.numeric(county_of_residence_code),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("notes", "county_of_residence_code", "year"))) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 7. HUD Fair Market Rents (HUD_FMR - Historical Multi-Year Panel)
# ------------------------------------------------------------------------------
prepare_hud_fmr <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  hud <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(tolower)
  
  wide_fmr_cols <- grep("^fmr[0-9]{2}_[0-4]$", names(hud), value = TRUE)
  fips_candidates <- intersect(c("fips2027", "fips2024", "fips", "fips2010", "fips2000"), names(hud))
  
  message(sprintf("[HUD_FMR] Validating schema (module last tested: %s)...", last_tested))
  
  if (length(wide_fmr_cols) == 0 || length(fips_candidates) == 0) {
    found_preview <- paste(utils::head(names(hud), 20), collapse = ", ")
    if (ncol(hud) > 20) {
      found_preview <- paste0(found_preview, ", ... (", ncol(hud), " total columns)")
    }
    
    stop(
      sprintf(
        paste0(
          "\nSchema mismatch in 'HUD_FMR': expected HUD's full historical multi-year file ",
          "(e.g., FMR_All_1983_2027.csv) containing a 10-digit FIPS column (fips / fips2027) ",
          "and year-bedroom columns (fmrYY_0 through fmrYY_4).\n",
          "Single-year HUD FMR downloads are not supported—please download the complete historical FMR file from HUD USER.\n",
          "Columns found in your file: %s"
        ),
        found_preview
      ),
      call. = FALSE
    )
  }
  
  hud %>%
    dplyr::mutate(
      fips_raw = dplyr::coalesce(!!!rlang::syms(fips_candidates)),
      COUNTY   = as.numeric(substr(sprintf("%010.0f", as.numeric(fips_raw)), 1, 5))
    ) %>%
    dplyr::filter(!is.na(COUNTY)) %>%
    dplyr::select(COUNTY, dplyr::all_of(wide_fmr_cols)) %>%
    tidyr::pivot_longer(
      cols          = dplyr::all_of(wide_fmr_cols),
      names_to      = c("yy", "bedroom"),
      names_pattern = "^fmr([0-9]{2})_([0-4])$",
      values_to     = "fmr_val"
    ) %>%
    dplyr::mutate(
      yy_num  = as.numeric(yy),
      YEAR    = ifelse(yy_num >= 80, 1900 + yy_num, 2000 + yy_num),
      fmr_col = paste0("fmr_", bedroom)
    ) %>%
    dplyr::group_by(YEAR, COUNTY, fmr_col) %>%
    dplyr::summarise(
      fmr_val             = if (all(is.na(fmr_val))) NA_real_ else mean(as.numeric(fmr_val), na.rm = TRUE),
      hud_subcounty_units = dplyr::n(),
      .groups             = "drop"
    ) %>%
    tidyr::pivot_wider(
      names_from  = fmr_col,
      values_from = fmr_val
    )
}

# ------------------------------------------------------------------------------
# 8. CACES Land Use Regression Air Quality Models (CACES_LUR)
# ------------------------------------------------------------------------------
prepare_caces_lur <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  caces <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(caces, c("fips", "year", "pollutant", "pred_wght"), "CACES_LUR", last_tested)
  
  caces %>%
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
}

# ------------------------------------------------------------------------------
# 9. Vera Institute Incarceration Trends Dataset (VERA_INCAR)
# ------------------------------------------------------------------------------
prepare_vera_incar <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  vera <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(vera, c("county_fips", "year"), "VERA_INCAR", last_tested)
  
  vera %>%
    dplyr::mutate(
      COUNTY = as.numeric(county_fips),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename_with(
      ~ c(county_name = "vera_county_name", state_fips = "vera_state_fips")[.x],
      .cols = dplyr::any_of(c("county_name", "state_fips"))
    ) %>%
    dplyr::select(-county_fips, -year) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 10. HRSA Area Health Resources Files (HRSA_AHRF)
# ------------------------------------------------------------------------------
prepare_hrsa_ahrf <- function(data_dir, file_names, file_format, data_years, last_tested = "2026-12-11") {
  ahrf <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    file_years  = data_years
  ) %>%
    dplyr::rename_with(tolower)
  
  # Only filter 'notes' if present (not present in standard HRSA AHRF files)
  if ("notes" %in% names(ahrf)) {
    ahrf <- ahrf %>% dplyr::filter(is.na(notes) | notes == "")
  }
  
  # Resolve county FIPS across HRSA AHRF release conventions:
  # - f00002 / fips_st_cnty / cntyfips / geoid: 5-digit combined state+county FIPS
  # - f00011 (2-digit state FIPS) + f00012 (3-digit county FIPS)
  combined_candidates <- intersect(c("f00002", "fips_st_cnty", "cntyfips", "geoid", "fips"), names(ahrf))
  
  if (length(combined_candidates) > 0) {
    fips_col <- combined_candidates[1]
    assert_required_cols(ahrf, c(fips_col, "year"), "HRSA_AHRF", last_tested)
    
    ahrf <- ahrf %>%
      dplyr::mutate(
        COUNTY = as.numeric(.data[[fips_col]]),
        YEAR   = as.numeric(year)
      )
  } else if (all(c("f00011", "f00012") %in% names(ahrf))) {
    assert_required_cols(ahrf, c("f00011", "f00012", "year"), "HRSA_AHRF", last_tested)
    
    ahrf <- ahrf %>%
      dplyr::mutate(
        COUNTY = as.numeric(sprintf("%02d%03d", as.numeric(f00011), as.numeric(f00012))),
        YEAR   = as.numeric(year)
      )
  } else {
    assert_required_cols(ahrf, c("f00002", "year"), "HRSA_AHRF", last_tested)
  }
  
  ahrf %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 11. IPUMS CDOH Racial Spatial Context Indicator (CDOH_RSCI)
# ------------------------------------------------------------------------------
prepare_cdoh_rsci <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  cdoh <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(cdoh, c("fips", "year"), "CDOH_RSCI", last_tested)
  
  rsci_meta <- c(
    state      = "cdoh_state_name",
    statefips  = "cdoh_statefips",
    county     = "cdoh_county_name",
    countyfips = "cdoh_countyfips"
  )
  
  cdoh %>%
    dplyr::mutate(
      COUNTY = as.numeric(fips),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename_with(~ rsci_meta[.x], .cols = dplyr::any_of(names(rsci_meta))) %>%
    dplyr::select(-fips, -year) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# Shared Helper: 5-Year Pooled IPUMS CDOH County Structural Racism Datasets
# ------------------------------------------------------------------------------
prepare_cdoh_5yr_base <- function(data_dir, file_names, file_format, prefix, dataset_name, last_tested) {
  df <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(df, c("statefips", "countyfips", "year"), dataset_name, last_tested)
  
  df <- df %>%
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
prepare_cdoh_educ <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_educ", "CDOH_EDUC", last_tested)
}

# ------------------------------------------------------------------------------
# 13. IPUMS CDOH County Employment Inequity (CDOH_EMPL)
# ------------------------------------------------------------------------------
prepare_cdoh_empl <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_empl", "CDOH_EMPL", last_tested)
}

# ------------------------------------------------------------------------------
# 14. IPUMS CDOH County Homeownership Inequity (CDOH_HOME)
# ------------------------------------------------------------------------------
prepare_cdoh_home <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_home", "CDOH_HOME", last_tested)
}

# ------------------------------------------------------------------------------
# 15. IPUMS CDOH County Income Inequity / ICE (CDOH_INC)
# ------------------------------------------------------------------------------
prepare_cdoh_inc <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_inc", "CDOH_INC", last_tested)
}

# ------------------------------------------------------------------------------
# 16. IPUMS CDOH County Residential Segregation (CDOH_SEGR)
# ------------------------------------------------------------------------------
prepare_cdoh_segr <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_segr", "CDOH_SEGR", last_tested)
}

# ------------------------------------------------------------------------------
# 17. Eviction Lab Monthly Tracking Data (EVICTION_LAB)
# ------------------------------------------------------------------------------
prepare_eviction_lab <- function(data_dir, file_names, file_format, last_tested = "2026-12-11") {
  sum_or_na <- function(x) {
    if (all(is.na(x))) NA_real_ else sum(x, na.rm = TRUE)
  }
  
  eviction <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(
    eviction,
    c("geoid", "month", "filings_2020", "filings_avg", "filings_avg_prepandemic_baseline"),
    "EVICTION_LAB",
    last_tested
  )
  
  if ("type" %in% names(eviction)) {
    eviction <- eviction %>%
      dplyr::filter(tolower(trimws(as.character(type))) == "census tract")
  }
  
  eviction %>%
    dplyr::mutate(
      geoid_str   = trimws(as.character(geoid)),
      is_num_id   = grepl("^[0-9]+$", geoid_str),
      geoid_clean = ifelse(
        is_num_id,
        sprintf("%011s", geoid_str),
        NA_character_
      ),
      geoid_clean = gsub(" ", "0", geoid_clean),
      COUNTY      = suppressWarnings(as.numeric(substr(geoid_clean, 1, 5))),
      month_clean = trimws(as.character(month)),
      YEAR        = suppressWarnings(as.numeric(sub(".*/", "", month_clean)))
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      eviction_filings          = sum_or_na(as.numeric(filings_2020)),
      eviction_filings_avg      = sum_or_na(as.numeric(filings_avg)),
      eviction_filings_baseline = sum_or_na(as.numeric(filings_avg_prepandemic_baseline)),
      eviction_months_observed  = dplyr::n_distinct(month_clean),
      eviction_tract_months     = dplyr::n(),
      .groups = "drop"
    )
}