# Wrangling log

Step numbers match [cleaning_plan.md](cleaning_plan.md). The plan counted steps 5 to 21 before steps 10 and 11 dropped 13 rows, so a few counts here are slightly lower.

<!-- BEGIN CLEANING STEPS (written by scripts/03_clean_data.R; do not edit by hand) -->
| Step | What changed | Why | Rows before | Rows after | Script |
|---|---|---|---:|---:|---|
| 1 | Kept each patient's lowest `encounter_id` | The problem statement is about first stays; each patient counts once. That lower numbers are earlier is UNDOCUMENTED. | 101,766 | 71,518 | scripts/03_clean_data.R |
| 2 | No change: kept patients whose encounter numbers may not follow time (25 remain after step 4) | The file has no dates to show which record is wrong. Limitation to report. | 71,518 | 71,518 | scripts/03_clean_data.R |
| 3 | Dropped first stays that ended in death (codes 11, 19, 20, 21) | Discharge destination does not apply. Done after step 1 so nobody returns through an encounter numbered after their death. | 71,518 | 70,434 | scripts/03_clean_data.R |
| 4 | Dropped stays with an unknown discharge destination (codes 18, 25, 26) | The yes/no target cannot be worked out. | 70,434 | 67,182 | scripts/03_clean_data.R |
| 5 | Created `not_home`: 0 if the discharge code is 1, otherwise 1 (22,865 not home, 44,317 home) | Project rule. Home with home health (code 6) counts as not home. | 67,182 | 67,182 | scripts/03_clean_data.R |
| 6 | No change: 6 patients aged 10 or over with the newborn discharge code 10 stay, counted as not home | The code means a move to another hospital. | 67,182 | 67,182 | scripts/03_clean_data.R |
| 7 | No change: kept `num_procedures` as recorded (3,600 rows at the maximum, 6) | Whether the count was capped is UNDOCUMENTED. Limitation to report. | 67,182 | 67,182 | scripts/03_clean_data.R |
| 8 | Changed `?` to missing: 1,889 values in `race` and 10 in `diag_1` | `?` is the file's own missing marker. | 67,182 | 67,182 | scripts/03_clean_data.R |
| 9 | No change: 1,889 rows with missing race stay, marked missing; race is the value on the first stay | Race is for description only, so it costs the models nothing. To be shown as "Not recorded" in tables. | 67,182 | 67,182 | scripts/03_clean_data.R |
| 10 | Dropped rows with gender `Unknown/Invalid`; gender is the value on the first stay | Gender is a predictor, and `lm` would silently skip a missing one. | 67,182 | 67,179 | scripts/03_clean_data.R |
| 11 | Dropped rows with no primary diagnosis | The diagnosis group is a predictor, and any other value would be a guess. | 67,179 | 67,169 | scripts/03_clean_data.R |
| 12 | Created `diagnosis_group` from `diag_1`: Circulatory 20,227, Respiratory 9,157, Digestive 6,273, Diabetes 5,504, Injury 4,525, Musculoskeletal 3,863, Genitourinary 3,361, Neoplasms 2,542, Other 11,717 | Nine groups from Table 2 of the introductory paper. The original code is kept. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 13 | Created `admission_type`; codes 5, 6 and 8 became "Not recorded" (7,174 values) | Keeps these patients in the models and shows that the type is unknown. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 14 | In `admission_type`, Newborn became "Not recorded" (9) and Trauma Center joined Emergency (18) | Too few rows to compare. Eight of the 9 newborn codes counted in the plan are for patients aged 10 or over. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 15 | Created `admission_source`; codes 9, 17 and 20 became "Not recorded or other" (4,867 values) | Same reason as step 13. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 16 | Grouped `admission_source`: Emergency room 36,046, Referral 21,830, Transfer 4,411, Not recorded or other 4,882 | Many codes were too small to compare. Birth codes (11 to 14) and court or police (8) are in the last group. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 17 | No change: kept high prior-year visit counts as recorded | High counts are possible, and nothing shows they are errors. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 18 | Made the age band an ordered category and created `age_midpoint` (5, 15, ... 95 years) | Bands serve the description; the midpoint can serve the models. Exact ages are not in the file. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 19 | Left out 37 of the 50 raw columns | Not used by the analysis, mostly empty (`weight`, `medical_specialty`, `payer_code`), or known only after admission. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 20 | Renamed 10 columns (old and new names are in the codebook) | Clearer names. | 67,169 | 67,169 | scripts/03_clean_data.R |
| 21 | Set column types; wrote `AfricanAmerican` as "African American" (11,990 values) | Prevents averaging of codes, and tables read properly. | 67,169 | 67,169 | scripts/03_clean_data.R |

**Row accounting:** 101,766 raw rows - 30,248 (step 1) - 1,084 (step 3) - 3,252 (step 4) - 3 (step 10) - 10 (step 11) = 67,169 processed rows.
<!-- END CLEANING STEPS -->

<!-- BEGIN PAGE DATA (written by scripts/13_interactive_data.R; do not edit by hand) -->
## Data for the interactive report

Written into the marked block of `docs/index.html` by scripts/13_interactive_data.R from the 67,169 processed rows. These are summaries for display: the processed data keep the same rows and columns, so they are not cleaning steps. No sampling: every view uses all 67,169 patients. No identifier or code column is included. The numbers, result tables and equations in the page's text are copied from the files script 12 writes for the LaTeX report, with the same rounding.

| View | How it was summarized | Rounding | Rows used | Records saved |
|---|---|---|---:|---:|
| Figure 4 | Patients and total procedures per `diagnosis_group`, ranked by average, plus all patients | None: whole-number totals | 67,169 | 10 |
| Figure 5 | Patients and patients not home per `diagnosis_group`, ranked by share, plus all patients | None: whole-number totals | 67,169 | 10 |
| Figure 8 | Patients and patients not home per `age_band`, plus all patients | None: whole-number totals | 67,169 | 11 |
| Figure 9 | Correlations between 7 variables; `gender` coded 1 = Male, 0 = Female for this view only | Correlations rounded to 6 decimals | 67,169 | 7 |
| Figure 10 | Patients and patients not home per `diagnosis_group` and `age_band`; 4 empty combinations kept with 0 patients. The page does not draw the 14 combinations with 1 to 29 patients (141 patients) | None: whole-number totals | 67,169 | 90 |
| Figure 11 | Patients, total and median procedures per `diagnosis_group` and `admission_type` | None: totals are whole numbers and medians are exact | 67,169 | 36 |
| Figure 12 | Patients, total procedures and patients not home per `diagnosis_group` and `admission_type`; above-both mark set from unrounded figures | None: whole-number totals | 67,169 | 36 |
| Report Figures 8 and 9 (procedures model) | Patients per number of procedures and predicted value; the planned regression refitted and matched to its saved estimates. Steps with no patients are left out | Predictions grouped into steps of 0.02 | 67,169 | 1009 |
| Report Figure 10 (not-home model) | Patients who went home and who did not, per predicted probability; the planned regression refitted and matched to its saved estimates | Predictions grouped into steps of 0.02, the bars of the static figure | 67,169 | 63 |
| Explorer | Patients, patients not home and patients with 0 to 6 procedures per `diagnosis_group`, `admission_type` and `age_band`; 36 of 360 combinations have no patients and are left out. 95 combinations have fewer than 30 patients (894 patients), 15 of them only 1 | None: whole-number counts | 67,169 | 324 |

The page works out averages, shares and differences from these totals and rounds them only when it shows them.
<!-- END PAGE DATA -->
