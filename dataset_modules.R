## CPS Contextual Data Linking Project
## Dataset Modules Script
library(dplyr)

# ------------------------------------------------------------------------------
# 1. AHRQ Social Determinants of Health Community-Level Health Database (SDOH_CLH)
# ------------------------------------------------------------------------------
prepare_sdoh_clh <- function(data_dir, file_names, file_format) {
  # SDOH_CLH Excel workbooks store data on the "Data" sheet
  sheet_arg <- if (file_format == "xlsx") "Data" else NULL
  
  combined <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    sheet       = sheet_arg,
    guess_max   = 5000
  ) %>%
    dplyr::select(-dplyr::any_of("STATEFIP")) %>%
    dplyr::rename(
      County_name = COUNTY,
      State_name  = STATE
    ) %>%
    dplyr::mutate(
      COUNTY        = as.numeric(COUNTYFIPS),
      SDOH_STATEFIP = as.numeric(STATEFIPS)
    )
  
  return(combined)
}

# ------------------------------------------------------------------------------
# 2. State Policy & Politics Database (SPPD)
# ------------------------------------------------------------------------------
prepare_sppd <- function(data_dir, file_names, file_format) {
  sppd <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename(
      STATEFIP = state_fips,
      YEAR     = year
    ) %>%
    dplyr::mutate(
      STATEFIP = as.numeric(STATEFIP),
      YEAR     = as.numeric(YEAR)
    )
  
  return(sppd)
}

# ------------------------------------------------------------------------------
# 3. IPUMS NHGIS
# ------------------------------------------------------------------------------
prepare_nhgis <- function(data_dir, file_names, file_format) {
  nhgis <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename(
      County_name = COUNTY
    ) %>%
    dplyr::mutate(
      COUNTY = as.numeric(paste0(sprintf("%02d", STATEA), sprintf("%03d", COUNTYA)))
    )
  
  return(nhgis)
}

# ------------------------------------------------------------------------------
# 4. National Database of Childcare Prices (NDCP)
# ------------------------------------------------------------------------------
prepare_ndcp <- function(data_dir, file_names, file_format) {
  ndcp <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    # Standardize column names to lowercase to handle both the uppercase XLSX
    # (NDCP homepage) and lowercase CSV (NDCP datasets page)
    dplyr::rename_with(tolower) %>%
    dplyr::rename(
      COUNTY = county_fips_code,
      YEAR   = studyyear
    ) %>%
    dplyr::mutate(
      COUNTY = as.numeric(COUNTY),
      YEAR   = as.numeric(YEAR)
    )
  
  return(ndcp)
}

# ------------------------------------------------------------------------------
# 5. CAFE Temperature Data (CAFE_TEMP)
# ------------------------------------------------------------------------------
prepare_cafe_temp <- function(data_dir, file_names, file_format) {
  cafe <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::mutate(
      COUNTY = as.numeric(GEOID),
      YEAR   = as.numeric(format(as.Date(date), "%Y"))
    ) %>%
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      # Annual mean temperatures (Celsius)
      t2m_mean_areawt_yr   = if (all(is.na(t2m_mean_areawt))) NA_real_ else mean(t2m_mean_areawt, na.rm = TRUE),
      t2m_mean_popwt_yr    = if (all(is.na(t2m_mean_popwt)))  NA_real_ else mean(t2m_mean_popwt, na.rm = TRUE),
      
      # Mean daily high & low temperatures
      t2m_max_areawt_yr    = if (all(is.na(t2m_max_areawt)))  NA_real_ else mean(t2m_max_areawt, na.rm = TRUE),
      t2m_max_popwt_yr     = if (all(is.na(t2m_max_popwt)))   NA_real_ else mean(t2m_max_popwt, na.rm = TRUE),
      t2m_min_areawt_yr    = if (all(is.na(t2m_min_areawt)))  NA_real_ else mean(t2m_min_areawt, na.rm = TRUE),
      t2m_min_popwt_yr     = if (all(is.na(t2m_min_popwt)))   NA_real_ else mean(t2m_min_popwt, na.rm = TRUE),
      
      # Annual extreme peak high and lowest low
      t2m_peak_max_popwt   = if (all(is.na(t2m_max_popwt)))   NA_real_ else max(t2m_max_popwt, na.rm = TRUE),
      t2m_peak_min_popwt   = if (all(is.na(t2m_min_popwt)))   NA_real_ else min(t2m_min_popwt, na.rm = TRUE),
      
      # Extreme temperature day counts (> 32.22°C / 90°F and < 0°C / 32°F)
      days_above_90f_popwt = if (all(is.na(t2m_max_popwt)))   NA_real_ else sum(t2m_max_popwt > 32.22, na.rm = TRUE),
      days_below_32f_popwt = if (all(is.na(t2m_min_popwt)))   NA_real_ else sum(t2m_min_popwt < 0, na.rm = TRUE),
      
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
    dplyr::filter(
      !is.na(`County of Residence Code`),
      !grepl("999$", `County of Residence Code`)
    ) %>%
    dplyr::rename(
      County_name = `County of Residence`
    ) %>%
    dplyr::mutate(
      COUNTY = as.numeric(`County of Residence Code`),
      YEAR   = as.numeric(YEAR)
    ) %>%
    dplyr::select(-`County of Residence Code`)
  
  return(wonder)
}


# ------------------------------------------------------------------------------
# 7. HUD Fair Market Rents (HUD_FMR)
# ------------------------------------------------------------------------------
prepare_hud_fmr <- function(data_dir, file_names, file_format, data_years) {
  fmr <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format,
    file_years  = data_years
  ) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      # Construct standard 5-digit county FIPS (STATE + COUNTY)
      COUNTY = as.numeric(paste0(sprintf("%02d", as.numeric(state)), sprintf("%03d", as.numeric(county)))),
      YEAR   = as.numeric(year)
    ) %>%
    # Collapse New England town-level (cousub) rows to 1 row per county-year
    # so merging onto CPS COUNTY does not create duplicate person rows
    dplyr::group_by(YEAR, COUNTY) %>%
    dplyr::summarise(
      fmr_state_alpha = dplyr::first(state_alpha),
      fmr_countyname  = dplyr::first(countyname),
      fmr_areaname    = dplyr::first(areaname),
      fmr_metro       = dplyr::first(metro),
      fmr_0           = mean(fmr_0, na.rm = TRUE),
      fmr_1           = mean(fmr_1, na.rm = TRUE),
      fmr_2           = mean(fmr_2, na.rm = TRUE),
      fmr_3           = mean(fmr_3, na.rm = TRUE),
      fmr_4           = mean(fmr_4, na.rm = TRUE),
      .groups = "drop"
    )
  
  return(fmr)
}


# ------------------------------------------------------------------------------
# 8. CACES Land Use Regression Air Pollution Data (CACES_LUR)
# ------------------------------------------------------------------------------
prepare_caces_lur <- function(data_dir, file_names, file_format) {
  caces <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::rename_with(tolower) %>%
    dplyr::mutate(
      COUNTY    = as.numeric(fips),
      YEAR      = as.numeric(year),
      pollutant = tolower(trimws(pollutant))
    ) %>%
    dplyr::select(YEAR, COUNTY, state_abbr, lat, lon, pollutant, pred_wght) %>%
    # Pivot wide so multiple pollutants per county-year become separate columns
    # (e.g., caces_o3, caces_pm25) and each (YEAR, COUNTY) row remains unique
    tidyr::pivot_wider(
      id_cols     = c(YEAR, COUNTY, state_abbr, lat, lon),
      names_from  = pollutant,
      values_from = pred_wght,
      names_prefix = "caces_"
    ) %>%
    dplyr::rename(
      caces_state_abbr = state_abbr,
      caces_lat        = lat,
      caces_lon        = lon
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
    dplyr::filter(!is.na(COUNTY)) %>%
    dplyr::rename(
      ahrf_release_year  = f00005,
      ahrf_state_name    = f00008,
      ahrf_state_abbr    = f12424,
      ahrf_county_name   = f00010,
      ahrf_county_st     = f04437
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
# Internal helper for 5-year pooled IPUMS CDOH county structural racism datasets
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
  
  names(df)[names(df) %in% c("period", "state", "statefips", "county", "countyfips")] <- paste0(
    prefix, "_",
    c(
      period     = "period",
      state      = "state_name",
      statefips  = "statefips",
      county     = "county_name",
      countyfips = "countyfips"
    )[names(df)[names(df) %in% c("period", "state", "statefips", "county", "countyfips")]]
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