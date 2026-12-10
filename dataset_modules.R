## CPS Contextual Data Linking Project
## Dataset Transformation Modules (17 Datasets)
## All modules last verified against provider schemas: 2026-12-08
library(dplyr)
library(tidyr)

# ------------------------------------------------------------------------------
# 1. State Policy & Politics Database (SPPD)
# ------------------------------------------------------------------------------
prepare_sppd <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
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
prepare_ndcp <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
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
prepare_nhgis <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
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
prepare_sdoh_clh <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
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
prepare_cafe_temp <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
  cafe <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(
    cafe,
    c("geoid", "date", "tmean_aw", "tmean_pw", "tmax_aw", "tmax_pw", "tmin_aw", "tmin_pw"),
    "CAFE_TEMP",
    last_tested
  )
  
  cafe %>%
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
}

# ------------------------------------------------------------------------------
# 6. CDC WONDER Natality / Mortality Exports (CDC_WONDER)
# ------------------------------------------------------------------------------
prepare_cdc_wonder <- function(data_dir, file_names, file_format, data_years, last_tested = "2026-12-08") {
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
# 7. HUD Fair Market Rents (HUD_FMR)
# ------------------------------------------------------------------------------
prepare_hud_fmr <- function(data_dir, file_names, file_format, data_years, last_tested = "2026-12-08") {
  hud <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    file_years  = data_years
  ) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(hud, c("fips", "year"), "HUD_FMR", last_tested)
  
  hud %>%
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
}

# ------------------------------------------------------------------------------
# 8. CACES Land Use Regression Air Quality Models (CACES_LUR)
# ------------------------------------------------------------------------------
prepare_caces_lur <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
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
prepare_vera_incar <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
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
prepare_hrsa_ahrf <- function(data_dir, file_names, file_format, data_years, last_tested = "2026-12-08") {
  ahrf <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    file_years  = data_years
  ) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(ahrf, c("f00002", "year"), "HRSA_AHRF", last_tested)
  
  ahrf_meta <- c(
    f00005 = "ahrf_release_year",
    f00008 = "ahrf_state_name",
    f12424 = "ahrf_state_abbr",
    f00010 = "ahrf_county_name",
    f04437 = "ahrf_county_st"
  )
  
  ahrf %>%
    dplyr::mutate(
      COUNTY = as.numeric(f00002),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename_with(~ ahrf_meta[.x], .cols = dplyr::any_of(names(ahrf_meta))) %>%
    dplyr::select(-f00002, -year) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 11. IPUMS CDOH Racial Spatial Context Indicator (CDOH_RSCI)
# ------------------------------------------------------------------------------
prepare_cdoh_rsci <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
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
prepare_cdoh_educ <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_educ", "CDOH_EDUC", last_tested)
}

# ------------------------------------------------------------------------------
# 13. IPUMS CDOH County Employment Inequity (CDOH_EMPL)
# ------------------------------------------------------------------------------
prepare_cdoh_empl <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_empl", "CDOH_EMPL", last_tested)
}

# ------------------------------------------------------------------------------
# 14. IPUMS CDOH County Homeownership Inequity (CDOH_HOME)
# ------------------------------------------------------------------------------
prepare_cdoh_home <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_home", "CDOH_HOME", last_tested)
}

# ------------------------------------------------------------------------------
# 15. IPUMS CDOH County Income Inequity / ICE (CDOH_INC)
# ------------------------------------------------------------------------------
prepare_cdoh_inc <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_inc", "CDOH_INC", last_tested)
}

# ------------------------------------------------------------------------------
# 16. IPUMS CDOH County Residential Segregation (CDOH_SEGR)
# ------------------------------------------------------------------------------
prepare_cdoh_segr <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
  prepare_cdoh_5yr_base(data_dir, file_names, file_format, "cdoh_segr", "CDOH_SEGR", last_tested)
}

# ------------------------------------------------------------------------------
# 17. Eviction Lab Monthly Tracking Data (EVICTION_LAB)
# ------------------------------------------------------------------------------
prepare_eviction_lab <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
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