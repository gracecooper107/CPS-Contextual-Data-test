## CPS Contextual Data Linking Project
## Dataset Transformation Modules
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
prepare_nhgis <- function(data_dir, file_names, file_format, last_tested = "2026-12-08") {
  nhgis <- read_contextual_files(data_dir, file_names, file_format) %>%
    dplyr::rename_with(tolower)
  
  assert_required_cols(nhgis, c("statea", "countya", "year"), "NHGIS", last_tested)
  
  nhgis %>%
    dplyr::mutate(
      COUNTY = as.numeric(paste0(sprintf("%02d", as.numeric(statea)), sprintf("%03d", as.numeric(countya)))),
      YEAR   = as.numeric(year)
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::select(-dplyr::any_of(c("year"))) %>%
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
      geoid_clean = ifelse(
        grepl("^[0-9]+$", geoid_str),
        sprintf("%011.0f", as.numeric(geoid_str)),
        geoid_str
      ),
      COUNTY      = as.numeric(substr(geoid_clean, 1, 5)),
      month_clean = trimws(as.character(month)),
      YEAR        = as.numeric(sub(".*/", "", month_clean))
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


# ------------------------------------------------------------------------------
# 18. BLS Local Area Unemployment Statistics (BLS_LAUS - County Annual Averages)
# ------------------------------------------------------------------------------
prepare_bls_laus <- function(data_dir, file_names, file_format, last_tested = "2026-12-15") {
  laus_raw <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  )
  
  # BLS LAUS county Excel tables place a title banner in row 1 and the real headers
  # in the first data row ("LAUS Code", "State FIPS Code", etc.). Promote that row
  # to column names if present (works across single-file and multi-file bind_rows).
  first_col <- names(laus_raw)[1]
  header_idx <- which(trimws(as.character(laus_raw[[first_col]])) == "LAUS Code")
  
  if (length(header_idx) > 0) {
    real_names <- trimws(as.character(unlist(laus_raw[header_idx[1], ], use.names = FALSE)))
    empty_idx  <- is.na(real_names) | real_names == ""
    real_names[empty_idx] <- paste0("empty_col_", which(empty_idx))
    real_names <- make.unique(real_names)
    
    laus_raw <- laus_raw[-header_idx, , drop = FALSE]
    names(laus_raw) <- real_names
  }
  
  laus <- laus_raw %>%
    dplyr::rename_with(tolower)
  
  required_cols <- c(
    "state fips code",
    "county fips code",
    "year",
    "labor force",
    "employed",
    "unemployed",
    "unemployment rate (%)"
  )
  assert_required_cols(laus, required_cols, "BLS_LAUS", last_tested)
  
  laus %>%
    dplyr::mutate(
      state_num  = suppressWarnings(as.numeric(`state fips code`)),
      county_num = suppressWarnings(as.numeric(`county fips code`)),
      YEAR       = suppressWarnings(as.numeric(year))
    ) %>%
    # Drop trailing BLS footnote rows and blank rows before constructing COUNTY
    dplyr::filter(!is.na(state_num), !is.na(county_num), !is.na(YEAR)) %>%
    dplyr::mutate(
      COUNTY                 = as.numeric(sprintf("%02d%03d", state_num, county_num)),
      laus_labor_force       = suppressWarnings(as.numeric(gsub(",", "", `labor force`))),
      laus_employed          = suppressWarnings(as.numeric(gsub(",", "", employed))),
      laus_unemployed        = suppressWarnings(as.numeric(gsub(",", "", unemployed))),
      laus_unemployment_rate = suppressWarnings(as.numeric(`unemployment rate (%)`))
    ) %>%
    dplyr::select(
      YEAR,
      COUNTY,
      laus_labor_force,
      laus_employed,
      laus_unemployed,
      laus_unemployment_rate
    ) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}


# ------------------------------------------------------------------------------
# 19. EPA Annual Air Quality Index by County (EPA_AIR)
# ------------------------------------------------------------------------------
prepare_epa_air <- function(data_dir, file_names, file_format, last_tested = "2026-12-15") {
  epa_raw <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(~ gsub("[^a-z0-9]+", "_", tolower(trimws(.x)))) %>%
    dplyr::rename_with(~ sub("^_|_$", "", .x))
  
  required_cols <- c(
    "state",
    "county",
    "year",
    "days_with_aqi",
    "good_days",
    "moderate_days",
    "unhealthy_for_sensitive_groups_days",
    "unhealthy_days",
    "very_unhealthy_days",
    "hazardous_days",
    "max_aqi",
    "x90th_percentile_aqi",
    "median_aqi"
  )
  assert_required_cols(epa_raw, required_cols, "EPA_AIR", last_tested)
  
  # Normalize state/county names across EPA vs. Census conventions
  normalize_geo <- function(x) {
    x <- tolower(trimws(as.character(x)))
    x <- iconv(x, to = "ASCII//TRANSLIT")
    x <- gsub("\\b(saint|sainte|ste)\\b", "st", x)
    x <- gsub("\\b(city and borough|borough|census area|municipality|municipio|parish|county|island)\\b", "", x)
    x <- gsub("[^a-z0-9]", "", x)
    x
  }
  
  if (requireNamespace("tigris", quietly = TRUE)) {
    fips_ref <- tigris::fips_codes %>%
      dplyr::transmute(
        state_key  = normalize_geo(state_name),
        county_raw = tolower(trimws(county)),
        county_key = normalize_geo(county),
        COUNTY     = as.numeric(paste0(state_code, county_code))
      ) %>%
      dplyr::distinct(state_key, county_key, .keep_all = TRUE)
    
    # Also add versions stripping trailing "city" so EPA "Alexandria" matches "Alexandria city"
    fips_city_alt <- fips_ref %>%
      dplyr::filter(grepl("\\bcity$", county_raw)) %>%
      dplyr::mutate(county_key = gsub("city$", "", county_key))
    
    fips_lookup <- dplyr::bind_rows(fips_ref, fips_city_alt) %>%
      dplyr::distinct(state_key, county_key, .keep_all = TRUE) %>%
      dplyr::select(state_key, county_key, COUNTY)
  } else if (requireNamespace("maps", quietly = TRUE)) {
    data("county.fips", package = "maps", envir = environment())
    fips_lookup <- county.fips %>%
      dplyr::mutate(
        state_part  = sub(",.*", "", polyname),
        county_part = sub(":.*", "", sub("^[^,]+,", "", polyname)),
        state_key   = normalize_geo(state_part),
        county_key  = normalize_geo(county_part),
        COUNTY      = as.numeric(fips)
      ) %>%
      dplyr::distinct(state_key, county_key, .keep_all = TRUE) %>%
      dplyr::select(state_key, county_key, COUNTY)
  } else {
    stop(
      "Package 'tigris' (or 'maps') is required to map EPA_AIR State/County names to FIPS codes. ",
      "Install via install.packages('tigris').",
      call. = FALSE
    )
  }
  
  # Explicit overrides for known EPA spelling/truncation quirks and USVI territories
  epa_overrides <- tibble::tribble(
    ~state_key,      ~county_key, ~COUNTY_override,
    "virginia",      "charles",   51036, # Charles City County, VA (EPA writes "Charles")
    "puertorico",    "mayagnez",  72097, # Mayagüez Municipio, PR (EPA ASCII typo)
    "virginislands", "stcroix",   78010, # St. Croix Island, VI
    "virginislands", "stjohn",    78020, # St. John Island, VI
    "virginislands", "stthomas",  78030  # St. Thomas Island, VI
  )
  
  epa_clean <- epa_raw %>%
    # Exclude non-U.S. transboundary monitors (e.g., "Country Of Mexico", "Canada")
    # and EPA placeholder rows for mobile monitors
    dplyr::filter(
      !grepl("^(country of mexico|canada)$", tolower(trimws(as.character(state)))),
      !grepl("MOBILE\\s*MONITORS?", county, ignore.case = TRUE)
    ) %>%
    dplyr::mutate(
      YEAR       = suppressWarnings(as.numeric(year)),
      state_key  = normalize_geo(state),
      county_key = normalize_geo(county)
    ) %>%
    dplyr::left_join(fips_lookup, by = c("state_key", "county_key")) %>%
    dplyr::left_join(epa_overrides, by = c("state_key", "county_key")) %>%
    dplyr::mutate(COUNTY = dplyr::coalesce(COUNTY, COUNTY_override)) %>%
    dplyr::select(-COUNTY_override)
  
  unmatched <- epa_clean %>%
    dplyr::filter(is.na(COUNTY)) %>%
    dplyr::distinct(state, county)
  
  if (nrow(unmatched) > 0) {
    warning(
      sprintf(
        "[EPA_AIR] %d U.S. county name(s) could not be mapped to FIPS (e.g., %s).",
        nrow(unmatched),
        paste(head(paste0(trimws(unmatched$county), ", ", trimws(unmatched$state)), 5), collapse = "; ")
      ),
      call. = FALSE
    )
  }
  
  epa_clean %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR)) %>%
    dplyr::rename(
      epa_days_with_aqi          = days_with_aqi,
      epa_good_days              = good_days,
      epa_moderate_days          = moderate_days,
      epa_usg_days               = unhealthy_for_sensitive_groups_days,
      epa_unhealthy_days         = unhealthy_days,
      epa_very_unhealthy_days    = very_unhealthy_days,
      epa_hazardous_days         = hazardous_days,
      epa_max_aqi                = max_aqi,
      epa_p90_aqi                = x90th_percentile_aqi,
      epa_median_aqi             = median_aqi,
      epa_days_co                = days_co,
      epa_days_no2               = days_no2,
      epa_days_ozone             = days_ozone,
      epa_days_pm25              = days_pm2_5,
      epa_days_pm10              = days_pm10
    ) %>%
    dplyr::select(
      YEAR,
      COUNTY,
      dplyr::starts_with("epa_")
    ) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}


# ------------------------------------------------------------------------------
# 20. CDC PLACES: Local Data for Better Health (CDC_PLACES - County)
# ------------------------------------------------------------------------------
prepare_cdc_places <- function(data_dir, file_names, file_format, last_tested = "2026-12-18") {
  places_raw <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(tolower)
  
  required_cols <- c(
    "year",
    "locationid",
    "measureid",
    "datavaluetypeid",
    "data_value"
  )
  assert_required_cols(places_raw, required_cols, "CDC_PLACES", last_tested)
  
  places_clean <- places_raw %>%
    dplyr::mutate(
      COUNTY = suppressWarnings(as.numeric(trimws(as.character(locationid)))),
      YEAR   = suppressWarnings(as.numeric(year)),
      val    = suppressWarnings(as.numeric(data_value)),
      # Combine measure + value type (e.g., "casthma_crdprv", "obesity_ageadjprv")
      metric = paste0(
        gsub("[^a-z0-9]+", "_", tolower(trimws(as.character(measureid)))),
        "_",
        gsub("[^a-z0-9]+", "_", tolower(trimws(as.character(datavaluetypeid))))
      )
    ) %>%
    dplyr::filter(!is.na(COUNTY), !is.na(YEAR), !is.na(metric))
  
  # Preserve county population denominators (constant across measures within Year-County)
  pop_cols <- places_clean %>%
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      places_total_pop       = if ("totalpopulation" %in% names(places_clean)) dplyr::first(suppressWarnings(as.numeric(totalpopulation))) else NA_real_,
      places_total_pop18plus = if ("totalpop18plus" %in% names(places_clean)) dplyr::first(suppressWarnings(as.numeric(totalpop18plus))) else NA_real_,
      .groups = "drop"
    )
  
  places_wide <- places_clean %>%
    dplyr::group_by(YEAR, COUNTY, metric) %>%
    dplyr::summarise(val = mean(val, na.rm = TRUE), .groups = "drop") %>%
    tidyr::pivot_wider(
      names_from   = metric,
      values_from  = val,
      names_prefix = "places_"
    )
  
  places_wide %>%
    dplyr::left_join(pop_cols, by = c("YEAR", "COUNTY")) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 21. CDC Daily County-Level PM2.5 Concentrations (CDC_PM25 - 2001-2022)
# ------------------------------------------------------------------------------
prepare_cdc_pm25 <- function(data_dir, file_names, file_format, last_tested = "2026-12-18") {
  pm25_raw <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(tolower)
  
  required_cols <- c(
    "year",
    "date",
    "statefips",
    "countyfips",
    "pm25_max_pred",
    "pm25_med_pred",
    "pm25_mean_pred",
    "pm25_pop_pred"
  )
  assert_required_cols(pm25_raw, required_cols, "CDC_PM25", last_tested)
  
  pm25_raw %>%
    dplyr::mutate(
      YEAR           = suppressWarnings(as.numeric(year)),
      state_num      = suppressWarnings(as.numeric(statefips)),
      county_num     = suppressWarnings(as.numeric(countyfips)),
      pm25_max_pred  = suppressWarnings(as.numeric(pm25_max_pred)),
      pm25_med_pred  = suppressWarnings(as.numeric(pm25_med_pred)),
      pm25_mean_pred = suppressWarnings(as.numeric(pm25_mean_pred)),
      pm25_pop_pred  = suppressWarnings(as.numeric(pm25_pop_pred))
    ) %>%
    dplyr::filter(!is.na(YEAR), !is.na(state_num), !is.na(county_num)) %>%
    dplyr::mutate(
      COUNTY = as.numeric(sprintf("%02d%03d", state_num, county_num))
    ) %>%
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      pm25_days_obs        = dplyr::n(),
      pm25_mean_of_max     = mean(pm25_max_pred, na.rm = TRUE),
      pm25_mean_of_med     = mean(pm25_med_pred, na.rm = TRUE),
      pm25_mean_of_mean    = mean(pm25_mean_pred, na.rm = TRUE),
      pm25_mean_of_pop     = mean(pm25_pop_pred, na.rm = TRUE),
      pm25_annual_max_mean = if (all(is.na(pm25_mean_pred))) NA_real_ else max(pm25_mean_pred, na.rm = TRUE),
      pm25_annual_max_pop  = if (all(is.na(pm25_pop_pred)))  NA_real_ else max(pm25_pop_pred, na.rm = TRUE),
      pm25_days_gt12_pop   = sum(pm25_pop_pred > 12, na.rm = TRUE),
      pm25_days_gt35_pop   = sum(pm25_pop_pred > 35, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}

# ------------------------------------------------------------------------------
# 22. NOAA NCEI Storm Events Database (NOAA_NCEI - Event-level to County-Year)
# ------------------------------------------------------------------------------
prepare_noaa_ncei <- function(data_dir, file_names, file_format, last_tested = "2026-12-18") {
  ncei_raw <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(tolower)
  
  required_cols <- c(
    "begin_date",
    "state",
    "cz_type",
    "cz_fips",
    "event_type",
    "deaths_direct",
    "deaths_indirect",
    "injuries_direct",
    "injuries_indirect",
    "damage_property_num",
    "damage_crops_num"
  )
  assert_required_cols(ncei_raw, required_cols, "NOAA_NCEI", last_tested)
  
  # Build state name -> 2-digit STATE FIPS lookup table
  normalize_state <- function(x) {
    x <- tolower(trimws(as.character(x)))
    x <- gsub("[^a-z0-9]", "", x)
    x
  }
  
  if (requireNamespace("tigris", quietly = TRUE)) {
    state_lookup <- tigris::fips_codes %>%
      dplyr::transmute(
        state_key  = normalize_state(state_name),
        state_fips = as.numeric(state_code)
      ) %>%
      dplyr::distinct(state_key, .keep_all = TRUE)
  } else if (requireNamespace("maps", quietly = TRUE)) {
    data("state.fips", package = "maps", envir = environment())
    state_lookup <- state.fips %>%
      dplyr::transmute(
        state_key  = normalize_state(sub(":.*", "", polyname)),
        state_fips = as.numeric(fips)
      ) %>%
      dplyr::distinct(state_key, .keep_all = TRUE)
  } else {
    stop(
      "Package 'tigris' (or 'maps') is required to map NOAA_NCEI STATE names to FIPS codes. ",
      "Install via install.packages('tigris').",
      call. = FALSE
    )
  }
  
  ncei_clean <- ncei_raw %>%
    # Keep county-level events only (exclude forecast zones "Z" and marine zones "M")
    dplyr::filter(toupper(trimws(as.character(cz_type))) == "C") %>%
    dplyr::mutate(
      YEAR = suppressWarnings(as.numeric(sub(".*([0-9]{4})$", "\\1", trimws(as.character(begin_date))))),
      state_key         = normalize_state(state),
      county_fips_num   = suppressWarnings(as.numeric(cz_fips)),
      deaths_direct     = dplyr::coalesce(suppressWarnings(as.numeric(deaths_direct)), 0),
      deaths_indirect   = dplyr::coalesce(suppressWarnings(as.numeric(deaths_indirect)), 0),
      injuries_direct   = dplyr::coalesce(suppressWarnings(as.numeric(injuries_direct)), 0),
      injuries_indirect = dplyr::coalesce(suppressWarnings(as.numeric(injuries_indirect)), 0),
      damage_prop       = dplyr::coalesce(suppressWarnings(as.numeric(damage_property_num)), 0),
      damage_crops      = dplyr::coalesce(suppressWarnings(as.numeric(damage_crops_num)), 0),
      evt_lower         = tolower(trimws(as.character(event_type)))
    ) %>%
    dplyr::left_join(state_lookup, by = "state_key") %>%
    dplyr::filter(!is.na(YEAR), !is.na(state_fips), !is.na(county_fips_num)) %>%
    dplyr::mutate(
      COUNTY = as.numeric(sprintf("%02d%03d", state_fips, county_fips_num))
    )
  
  ncei_clean %>%
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      ncei_events_total   = dplyr::n(),
      ncei_events_hail    = sum(grepl("hail", evt_lower), na.rm = TRUE),
      ncei_events_tstorm  = sum(grepl("thunderstorm wind", evt_lower), na.rm = TRUE),
      ncei_events_tornado = sum(grepl("tornado", evt_lower), na.rm = TRUE),
      ncei_events_flood   = sum(grepl("flood", evt_lower), na.rm = TRUE),
      ncei_deaths_direct  = sum(deaths_direct, na.rm = TRUE),
      ncei_deaths_total   = sum(deaths_direct + deaths_indirect, na.rm = TRUE),
      ncei_injuries_total = sum(injuries_direct + injuries_indirect, na.rm = TRUE),
      ncei_dmg_property   = sum(damage_prop, na.rm = TRUE),
      ncei_dmg_crops      = sum(damage_crops, na.rm = TRUE),
      ncei_dmg_total      = sum(damage_prop + damage_crops, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    dplyr::distinct(YEAR, COUNTY, .keep_all = TRUE)
}