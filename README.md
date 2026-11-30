# Linking Contextual Data to IPUMS CPS Microdata

> **Status: Public Testing / Work in Progress**  
> This repository provides an R workflow (`user_script.R`) to help researchers link external contextual datasets to Current Population Survey (CPS) microdata extracts.

## Overview

Researchers studying how local policies, environmental hazards, and community characteristics shape individual and household outcomes often need to merge external data onto CPS microdata. This pipeline standardizes external datasets across supported CPS geographic identifiers—**State (`STATEFIP`)**, **Metropolitan Area (`METFIPS`)**, and **County (`COUNTY`)**—and joins them cleanly onto your IPUMS CPS extract.

## Available Contextual Datasets

Before running the script, choose and download one or more of the following supported contextual datasets from their original providers:

| Dataset | Geographic Level | Domain / Content | Source / Access Notes |
| :--- | :--- | :--- | :--- |
| **CDC Chronic Disease Indicators (CDI)** | State (`STATEFIP`) | Chronic disease prevalence, risk factors, and public health indicators | Download via [CDC CDI Data Portal](https://data.cdc.gov/) |
| **USDA SNAP Policy Database** | State-Month (`STATEFIP`) | State-level SNAP eligibility rules, outreach, and administrative policies | Download via [USDA ERS SNAP Policy Database](https://www.ers.usda.gov/data-products/snap-policy-database/) |
| **Vera Institute Incarceration Trends** | County (`COUNTY`) | County-level jail and prison population counts and rates | Download CSV directly from the [Vera Incarceration Trends GitHub](https://github.com/vera-institute/incarceration-trends) |
| **NOAA Storm Events / OpenFEMA** | County (`COUNTY`) | Severe weather events, natural hazards, and federal disaster declarations | Download via [NOAA Storm Events](https://www.ncdc.noaa.gov/stormevents/) or [OpenFEMA](https://www.fema.gov/about/openfema/data-sets) |
| *(Optional / In Development)* **[Additional Dataset]** | `[State / MMSA / County]` | `[Brief description of variables]` | `[Link or download instructions]` |

*(Note: Due to provider redistribution terms and file sizes, raw contextual datasets and IPUMS CPS extracts are not stored in this repository.)*

---

## Prerequisites

* **R** (version 4.1 or higher recommended)
* Required R packages:
  ```r
  install.packages(c("tidyverse", "ipumsr", "data.table")) # Adjust to match exact packages in user_script.R
