# =============================================================================
# 00_make_data_subset.R
#
# NOT needed to reproduce Table 1. This documents how data/table1_data.csv was
# created from the authors' replication package, so the subset is transparent.
#
# Source: Jack, Jayachandran, Kala, and Pande (2025), Data and Code for
# "Money (Not) to Burn", AEA Data and Code Repository,
# https://doi.org/10.3886/E195486V1
# File: Data/Analysis/dataset_for_analysis.dta (built by the authors' 0_master.do)
#
# To rerun: set `source_dta` to the location of that file on your machine.
# =============================================================================

library(haven)
library(readr)

source_dta <- "path/to/Replication package/Data/Analysis/dataset_for_analysis.dta"

keep <- c(
  # identifiers
  "village_id",
  # treatment indicators
  "pesonly", "pesuct", "control",
  # strata fixed effects (randomization strata)
  "rabovemed", "district_fix", "baseline_complete",
  "listing_not_complete", "vill_added_back",
  # Table 1 outcomes
  "monfq_qual_compliance",    # (1) complied with contract
  "rs_f_not_burned_bin_max",  # (2) unburned, max accuracy
  "rs_f_not_burned_bin_min",  # (3) unburned, balanced accuracy
  "el_stubble_technique_10",  # (4) used baler (endline)
  "el_used_seeder"            # (5) used Happy Seeder (endline)
)

d <- read_dta(source_dta)[, keep]
d <- zap_labels(zap_formats(d))
write_csv(d, "data/table1_data.csv", na = "")
