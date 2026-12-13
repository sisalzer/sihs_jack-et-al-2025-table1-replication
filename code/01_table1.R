# =============================================================================
# 01_table1.R
#
# Replicates Table 1 ("Contract Compliance, Not Burning, and CRM Use") from
#   Jack, B. K., Jayachandran, S., Kala, N., & Pande, R. (2025).
#   Money (Not) to Burn: Payments for Ecosystem Services to Reduce Crop
#   Residue Burning. American Economic Review: Insights, 7(1), 39-55.
#
# Estimating equation (paper's equation 1):
#   y_ij = a + b * StandardPES_j + g * UpfrontPES_j + strata FE_j + e_ij
# OLS, standard errors clustered at the village level.
#
# Run from the repository root:  Rscript code/01_table1.R
# =============================================================================

# ---- 0. set local wd, load libraries -----------------------------------------

# set wd to repository root so that relative paths work (replace with your own path)
# setwd("/Users/sophiasalzer/Documents/ARE_FQ_26/ARE_202A/replication/sihs_jack-et-al-2025-table1-replication")

# install packages
install.packages(c("sandwich", "lmtest"))

suppressPackageStartupMessages({
  library(sandwich)  # cluster-robust variance
  library(lmtest)    # coeftest
})

# ---- 1. Load data -----------------------------------------------------------
d <- read.csv("data/table1_data.csv")

# Drop the 8 farmers with no treatment assignment (sample = 1,668 farmers)
d <- d[!is.na(d$pesonly) & !is.na(d$pesuct), ]

# ---- 2. Outcomes (Table 1 columns) -----------------------------------------
outcomes <- c(
  "(1) Complied with contract" = "monfq_qual_compliance",
  "(2) Unburned: max accuracy" = "rs_f_not_burned_bin_max",
  "(3) Unburned: balanced accuracy" = "rs_f_not_burned_bin_min",
  "(4) Baler" = "el_stubble_technique_10",
  "(5) Seeder" = "el_used_seeder"
)

# Strata fixed effects, as in the authors' Stata code:
#   i.rabovemed i.district_fix i.baseline_complete i.listing_not_complete
#   i.vill_added_back
rhs <- paste("pesonly + pesuct + factor(rabovemed) + factor(district_fix) +",
             "factor(baseline_complete) + factor(listing_not_complete) +",
             "factor(vill_added_back)")

# ---- 3. Estimate each column ------------------------------------------------
estimate_column <- function(y) {
  dat <- d[!is.na(d[[y]]), ]
  fit <- lm(as.formula(paste(y, "~", rhs)), data = dat)

  # Stata-style clustered SEs (CR1): G/(G-1) * (N-1)/(N-K) adjustment
  V <- vcovCL(fit, cluster = ~village_id, type = "HC1")
  G <- length(unique(dat$village_id))

  # Stata uses t(G-1) for inference with clustered SEs
  ct <- coeftest(fit, vcov. = V, df = G - 1)

  # Wald test: Standard PES = Up-front PES, F(1, G-1)
  r <- c(pesonly = 1, pesuct = -1)
  diff <- sum(r * coef(fit)[names(r)])
  var_diff <- drop(t(r) %*% V[names(r), names(r)] %*% r)
  F_stat <- diff^2 / var_diff
  p_equal <- pf(F_stat, 1, G - 1, lower.tail = FALSE)

  c(
    b_standard  = ct["pesonly", 1], se_standard = ct["pesonly", 2],
    b_upfront   = ct["pesuct", 1],  se_upfront  = ct["pesuct", 2],
    p_equal     = p_equal,
    mean_control  = mean(dat[[y]][dat$control == 1]),
    mean_standard = mean(dat[[y]][dat$pesonly == 1]),
    mean_upfront  = mean(dat[[y]][dat$pesuct == 1]),
    N = nrow(dat)
  )
}

res <- sapply(outcomes, estimate_column)

# ---- 4. Print the replicated table ------------------------------------------
fmt <- function(x, digits = 3) formatC(x, format = "f", digits = digits)
rows <- rbind(
  fmt(res["b_standard", ]),
  paste0("(", fmt(res["se_standard", ]), ")"),
  fmt(res["b_upfront", ]),
  paste0("(", fmt(res["se_upfront", ]), ")"),
  fmt(res["p_equal", ]),
  fmt(res["mean_control", ]),
  fmt(res["mean_standard", ]),
  fmt(res["mean_upfront", ]),
  format(res["N", ], big.mark = ",")
)
rownames(rows) <- c("Standard PES", "  (SE)", "Up-front PES", "  (SE) ",
                    "p-value: Standard = Up-front", "Control mean",
                    "Standard PES mean", "Up-front PES mean", "Observations")
colnames(rows) <- c("(1)", "(2)", "(3)", "(4)", "(5)")
cat("\nReplicated Table 1 (Jack et al. 2025)\n")
cat("(1) Complied  (2) Unburned-max acc.  (3) Unburned-bal. acc.",
    " (4) Baler  (5) Seeder\n\n")
print(noquote(rows))

dir.create("output", showWarnings = FALSE)
write.csv(rows, "output/table1_replicated.csv")

# ---- 5. Compare with the published Table 1 ----------------------------------
published <- rbind(
  b_standard    = c(0.085, 0.020, 0.008, -0.010, -0.020),
  se_standard   = c(0.015, 0.030, 0.042,  0.037,  0.023),
  b_upfront     = c(0.183, 0.077, 0.115,  0.096,  0.013),
  se_upfront    = c(0.020, 0.032, 0.042,  0.039,  0.026),
  p_equal       = c(0.000, 0.071, 0.008,  0.014,  0.157),
  mean_control  = c(0.000, 0.091, 0.202,  0.199,  0.102),
  mean_standard = c(0.084, 0.098, 0.198,  0.171,  0.087),
  mean_upfront  = c(0.185, 0.161, 0.313,  0.295,  0.112),
  N             = c(1668,  1664,  1664,   1387,   1387)
)
colnames(published) <- colnames(res)

replicated <- res
replicated[rownames(replicated) != "N", ] <-
  round(replicated[rownames(replicated) != "N", ], 3)
diff <- replicated - published

comparison <- data.frame(
  statistic = rep(rownames(published), times = ncol(published)),
  column    = rep(colnames(rows), each = nrow(published)),
  published = as.vector(published),
  replicated = as.vector(replicated),
  difference = round(as.vector(diff), 3)
)
write.csv(comparison, "output/table1_comparison.csv", row.names = FALSE)

cat("\nComparison with published Table 1 (rounded to 3 decimals):\n")
cat("Max absolute difference:", max(abs(comparison$difference)), "\n")
mismatch <- comparison[comparison$difference != 0, ]
if (nrow(mismatch) == 0) {
  cat("All 45 statistics match the published table exactly.\n")
} else {
  cat("Statistics that differ:\n")
  print(mismatch, row.names = FALSE)
}

# ---- 6. Sensitivity: how much does the standard-error choice matter? --------
# Stata's default clustered SEs apply a small-sample correction (CR1).
# Below: up-front PES SEs under CR1 (Stata default, used above), CR0 (no
# correction), and conventional (non-clustered) OLS SEs, for comparison.
se_compare <- sapply(outcomes, function(y) {
  dat <- d[!is.na(d[[y]]), ]
  fit <- lm(as.formula(paste(y, "~", rhs)), data = dat)
  c(CR1_stata = sqrt(vcovCL(fit, cluster = ~village_id, type = "HC1")["pesuct", "pesuct"]),
    CR0       = sqrt(vcovCL(fit, cluster = ~village_id, type = "HC0", cadjust = FALSE)["pesuct", "pesuct"]),
    OLS_iid   = sqrt(vcov(fit)["pesuct", "pesuct"]))
})
colnames(se_compare) <- colnames(rows)
cat("\nUp-front PES standard errors under alternative variance estimators:\n")
print(round(se_compare, 4))
write.csv(round(se_compare, 4), "output/se_sensitivity.csv")
