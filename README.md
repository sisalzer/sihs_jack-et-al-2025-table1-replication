# Replication of Table 1: Jack, Jayachandran, Kala, and Pande (2025)

This repository reproduces **Table 1 ("Contract Compliance, Not Burning, and CRM Use")** from:

> Jack, B. Kelsey, Seema Jayachandran, Namrata Kala, and Rohini Pande. 2025. "Money (Not) to Burn: Payments for Ecosystem Services to Reduce Crop Residue Burning." *American Economic Review: Insights* 7 (1): 39–55. https://doi.org/10.1257/aeri.20230431

The repository is self-contained. It includes the data needed for Table 1 and an R script that estimates every number in the table. You do not need Stata or the original replication package.

My write-up is included in the root folder (*write_up.md*). 

## Quick start

1. Install [R](https://cran.r-project.org/) (version 4.0 or later).
2. Install the two required packages (one time only). In R:
   ```r
   install.packages(c("sandwich", "lmtest"))
   ```
3. Download or clone this repository:
   ```bash
   git clone https://github.com/sisalzer/jack-et-al-2025-table1-replication.git
   cd sihs_jack-et-al-2025-table1-replication
   ```
4. Run the script **from the repository's top folder**:
   ```bash
   Rscript code/01_table1.R
   ```
   In RStudio or VSCode, open the repository folder, set the working directory as your project or workspace, confirm with getwd(), that R is in the repository's top folder, and run code/01_table.R. 

The script runs in a few seconds. It prints the replicated table, compares it with the published table, and saves the results to `output/`.

## Repository structure

```
.
├── README.md
├── code/
│   ├── 00_make_data_subset.R   # documents how data/table1_data.csv was built (not needed to run; to re-run, edit the two paths at the top)
│   └── 01_table1.R             # reproduces Table 1  <-- run this, edit the working directory at the top of the script to your wd
├── data/
│   └── table1_data.csv         # farmer-level data (1,676 rows, 14 variables)
└── output/
    ├── table1_replicated.csv   # replicated Table 1
    ├── table1_comparison.csv   # replicated vs. published, statistic by statistic
    └── se_sensitivity.csv      # standard errors under alternative estimators
```

## What the script does

Each column of Table 1 is an OLS regression of an outcome on the two treatment indicators plus randomization-strata fixed effects (the paper's equation 1):

$$y_{ij} = \alpha + \beta \, \text{StandardPES}_j + \gamma \, \text{UpfrontPES}_j + \psi X_j + \varepsilon_{ij}$$

where $i$ indexes farmers, $j$ indexes villages, and $X_j$ are strata fixed effects. Standard errors are clustered by village.

| Column | Outcome | Variable |
|---|---|---|
| (1) | Complied with contract | `monfq_qual_compliance` |
| (2) | Unburned, max-accuracy satellite classification | `rs_f_not_burned_bin_max` |
| (3) | Unburned, balanced-accuracy satellite classification | `rs_f_not_burned_bin_min` |
| (4) | Used a baler (endline survey) | `el_stubble_technique_10` |
| (5) | Used a Happy Seeder (endline survey) | `el_used_seeder` |

- **Treatment indicators:** `pesonly` (standard PES) and `pesuct` (up-front PES). The control group is the omitted category.
- **Strata fixed effects:** `rabovemed`, `district_fix`, `baseline_complete`, `listing_not_complete`, and `vill_added_back`.
- **Standard errors:** clustered by `village_id` using Stata's default small-sample correction (CR1). Inference uses a *t* distribution with *G* − 1 degrees of freedom, where *G* is the number of villages.
- **p-value row:** a Wald test that the standard-PES and up-front-PES coefficients are equal.
- **Sample:** eight farmers with no treatment assignment are dropped, leaving 1,668. Columns 2–3 lose four farmers with no satellite prediction. Columns 4–5 lose farmers who did not complete the endline survey.

## Result

All 45 reported statistics (coefficients, standard errors, p-values, group means, and sample sizes) match the published Table 1 exactly at three decimal places.

## Data source

`data/table1_data.csv` is a column subset of `Data/Analysis/dataset_for_analysis.dta` from the authors' replication package:

> Jack, B. Kelsey, Seema Jayachandran, Namrata Kala, and Rohini Pande. 2025. *Data and Code for: "Money (Not) to Burn: Payments for Ecosystem Services to Reduce Crop Residue Burning."* American Economic Association [publisher]; Inter-university Consortium for Political and Social Research [distributor]. https://doi.org/10.3886/E195486V1

`code/00_make_data_subset.R` shows exactly which variables were kept. The authors built this dataset from raw survey and monitoring data with their Stata cleaning scripts.

The satellite-based "unburned" outcomes (columns 2–3) come from a random forest model trained on PlanetScope and Sentinel-2 imagery. The PlanetScope imagery is under a restricted license, so this repository, like the authors' package, uses the model's farmer-level predictions as given. The model itself is documented in Walker et al. (2022), arXiv:2209.10148.
