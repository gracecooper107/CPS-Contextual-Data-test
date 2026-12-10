## CPS Contextual Data Linking Project
## User Script
library(ipumsr)
library(dplyr)
library(readr)

# ==============================================================================
# USER INPUT CONFIGURATION
# ==============================================================================

# 1. Path to your IPUMS CPS .xml or .rds file
CPS_DATA_PATH   <- "cps_00154.xml"

# 2. Dataset to link: Choose from "SPPD", "NDCP", "NHGIS", "SDOH_CLH", "CAFE_TEMP", 
#   "CDC_WONDER", "HUD_FMR", "CACES_LUR", "VERA_INCAR", "HRSA_AHRF", "CDOH_RSCI", 
#   "CDOH_EDUC", "CDOH_EMPL", "CDOH_HOME", "CDOH_INC", "CDOH_SEGR", "EVICTION_LAB"
DATASET_NAME    <- "CDC_WONDER"

# 3. Folder containing your downloaded raw files
RAW_DATA_DIR    <- "contextual_data_files"

# 4. Exact file name(s) inside RAW_DATA_DIR
RAW_FILE_NAMES  <- c("Natality, 2016-2025 expanded.xls")

# 5. Year(s) corresponding to RAW_FILE_NAMES (Required ONLY for "CDC_WONDER", "HUD_FMR", and "HRSA_AHRF"; leave NULL for other datasets)
DATA_YEARS      <- 2025

# 6. File format of the contextual dataset: Choose from "xlsx", "csv", "dta", "rds", "xls", "sas7bdat"
RAW_FILE_FORMAT <- "xls"

# 7. Output format for the linked dataset: Choose from "csv", "xlsx", "dat", "dta"
OUTPUT_FORMAT   <- "dta"

# 8. Where to save the linked output file (folder path)
OUTPUT_PATH     <- "linked_files"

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
