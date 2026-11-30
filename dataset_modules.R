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
# 7. CDC BRFSS SMART Metro-Level Survey Data (SMART)
# ------------------------------------------------------------------------------
prepare_smart <- function(data_dir, file_names, file_format) {
  # Helper for MMSA-weighted prevalence (returns NA_real_ if all weights/values missing)
  wtd_prev <- function(x, w) {
    valid <- !is.na(x) & !is.na(w) & w > 0
    if (!any(valid)) return(NA_real_)
    stats::weighted.mean(x[valid], w[valid])
  }
  
  smart <- read_contextual_files(
    data_dir    = data_dir,
    file_names  = file_names,
    file_format = file_format
  ) %>%
    dplyr::mutate(
      YEAR     = as.numeric(floor(SEQNO / 1e6)),
      METFIPS  = as.numeric(`_MMSA`),
      mmsa_wt  = as.numeric(`_MMSAWT`),
      
      # Recode BRFSS calculated indicators to clean 0/1 flags (9 / 77 / 99 -> NA)
      fair_poor_hlth = dplyr::case_when(`_RFHLTH` == 2 ~ 1, `_RFHLTH` == 1 ~ 0, TRUE ~ NA_real_),
      phys_hlth_14d  = dplyr::case_when(`_PHYS14D` == 3 ~ 1, `_PHYS14D` %in% c(1, 2) ~ 0, TRUE ~ NA_real_),
      ment_hlth_14d  = dplyr::case_when(`_MENT14D` == 3 ~ 1, `_MENT14D` %in% c(1, 2) ~ 0, TRUE ~ NA_real_),
      uninsured_u65  = dplyr::case_when(`_HCVU651` == 2 ~ 1, `_HCVU651` == 1 ~ 0, TRUE ~ NA_real_),
      high_bp        = dplyr::case_when(`_RFHYPE5` == 2 ~ 1, `_RFHYPE5` == 1 ~ 0, TRUE ~ NA_real_),
      high_chol      = dplyr::case_when(`_RFCHOL2` == 2 ~ 1, `_RFCHOL2` == 1 ~ 0, TRUE ~ NA_real_),
      chd_or_mi      = dplyr::case_when(`_MICHD` == 1 ~ 1, `_MICHD` == 2 ~ 0, TRUE ~ NA_real_),
      curr_asthma    = dplyr::case_when(`_CASTHM1` == 2 ~ 1, `_CASTHM1` == 1 ~ 0, TRUE ~ NA_real_),
      arthritis      = dplyr::case_when(`_DRDXAR2` == 1 ~ 1, `_DRDXAR2` == 2 ~ 0, TRUE ~ NA_real_),
      diabetes       = dplyr::case_when(DIABETE4 == 1 ~ 1, DIABETE4 %in% c(2, 3, 4) ~ 0, TRUE ~ NA_real_),
      depression     = dplyr::case_when(ADDEPEV3 == 1 ~ 1, ADDEPEV3 == 2 ~ 0, TRUE ~ NA_real_),
      obese_bmi30    = dplyr::case_when(`_BMI5CAT` == 4 ~ 1, `_BMI5CAT` %in% c(1, 2, 3) ~ 0, TRUE ~ NA_real_),
      curr_smoker    = dplyr::case_when(`_RFSMOK3` == 2 ~ 1, `_RFSMOK3` == 1 ~ 0, TRUE ~ NA_real_),
      binge_drinker  = dplyr::case_when(`_RFBING5` == 2 ~ 1, `_RFBING5` == 1 ~ 0, TRUE ~ NA_real_),
      phys_inactive  = dplyr::case_when(`_TOTINDA` == 2 ~ 1, `_TOTINDA` == 1 ~ 0, TRUE ~ NA_real_)
    ) %>%
    dplyr::group_by(YEAR, METFIPS) %>%
    dplyr::summarise(
      smart_mmsa_name     = dplyr::first(MMSANAME),
      smart_sample_n      = dplyr::n(),
      smart_fair_poor_hlth = wtd_prev(fair_poor_hlth, mmsa_wt),
      smart_phys_hlth_14d  = wtd_prev(phys_hlth_14d, mmsa_wt),
      smart_ment_hlth_14d  = wtd_prev(ment_hlth_14d, mmsa_wt),
      smart_uninsured_u65  = wtd_prev(uninsured_u65, mmsa_wt),
      smart_high_bp        = wtd_prev(high_bp, mmsa_wt),
      smart_high_chol      = wtd_prev(high_chol, mmsa_wt),
      smart_chd_or_mi      = wtd_prev(chd_or_mi, mmsa_wt),
      smart_curr_asthma    = wtd_prev(curr_asthma, mmsa_wt),
      smart_arthritis      = wtd_prev(arthritis, mmsa_wt),
      smart_diabetes       = wtd_prev(diabetes, mmsa_wt),
      smart_depression     = wtd_prev(depression, mmsa_wt),
      smart_obese_bmi30    = wtd_prev(obese_bmi30, mmsa_wt),
      smart_curr_smoker    = wtd_prev(curr_smoker, mmsa_wt),
      smart_binge_drinker  = wtd_prev(binge_drinker, mmsa_wt),
      smart_phys_inactive  = wtd_prev(phys_inactive, mmsa_wt),
      .groups = "drop"
    )
  
  return(smart)
}