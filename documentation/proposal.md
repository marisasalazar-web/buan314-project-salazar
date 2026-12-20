# Project proposal

## Problem statements

### 1. Descriptive
For the care-coordination director, across diabetic patients' first hospital stays at 130 US hospitals from 1999 to 2008, how do the average number of non-lab procedures per stay and the share of patients not discharged home (where home health counts as not home) vary by primary diagnosis group, admission type, and age band? Knowing which incoming groups have both heavier procedure volume and higher non-home discharge rates lets the director decide which patients require discharge-planning review at admission.

### 2. Predictive
At admission, for each diabetic patient's first hospital stay at 130 US hospitals from 1999 to 2008, the care-coordination director needs two estimates built from age band, gender, admission type, admission source, prior-year outpatient, emergency, and inpatient visit counts, and primary diagnosis group (with race reserved for descriptive comparisons only):

* Number of non-lab procedures during the stay, and
* Likelihood of not being discharged home (counting home health services as not home).

Receiving both estimates at arrival lets the director flag complex stays needing extra coordination and prioritize early discharge-planning referrals for patients least likely to return home independently.

### 3. Prescriptive
Given each incoming diabetic patient's predicted likelihood of not being discharged home, which patients should the care-coordination director assign to early discharge-planning referrals at admission to maximize the number of referred patients who ultimately leave to a non-home setting, subject to a fixed daily cap on case-manager referral slots?

---

## Viability scorecard: Diabetes 130-US Hospitals for Years 1999–2008

Source page: https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008 (opened 2026-12-20)
Files checked: `diabetic_data.csv` (19.2 MB, 101,766 rows × 50 columns) and `IDS_mapping.csv`

> Evidence for you to check. The scores and the final go decision are yours.

### Decisions made so far (2026-12-20)

| # | Decision | Reason |
|---|---|---|
| 1 | One row = a patient's **first** inpatient encounter (lowest `encounter_id`), chosen before any exclusion | Each patient counts once, so rows are independent |
| 2 | Remove encounters where the patient died (discharge codes 11, 19, 20, 21) | Discharge destination doesn't apply |
| 3 | Remove unknown discharge destinations (codes 18 NULL, 25 Not Mapped, 26 Unknown/Invalid) | The yes/no target can't be assigned |
| 4 | **Yes/no target: not discharged home** = 1 if discharge code ≠ 1. "Home with home health service" (code 6) counts as *not* home | Captures every patient who needs post-discharge services or placement |
| 5 | **Numeric target: number of procedures** (`num_procedures`, non-lab procedures during the stay) | Admission-time information predicts it better than any other numeric outcome |
| 6 | **Moment of prediction: at admission.** Allowed predictors: age, gender, admission type and source, prior outpatient / emergency / inpatient visits, primary-diagnosis group | Days in hospital, medications, lab tests and the number of diagnoses are known only after the stay, so they're excluded. Race is for descriptive comparisons only |

### Row counts

| Step | Rows | Removed |
|---|---:|---:|
| Raw file | 101,766 | — |
| Keep each patient's first encounter | 71,518 | 30,248 |
| Remove deaths (codes 11, 19, 20, 21) | 70,434 | 1,084 |
| Remove unknown discharge destination (codes 18, 25, 26) | 67,182 | 3,252 |
| Remove unknown gender | 67,179 | 3 |
| Remove missing primary diagnosis | **67,169** | 10 |

(Updated 2026-12-20 to match the approved cleaning plan; see [wrangling_log.md](wrangling_log.md). The first version of this proposal removed deaths before choosing first encounters and had 67,187 rows. That order let 5 patients back in through an encounter numbered after their death.)

### Correlation screen (n = 67,187, admission-time variables only)

*Run before cleaning, on the first version's 67,187 rows. These figures have not been recomputed on the final 67,169 rows.*

| Target | Distribution | Strongest correlations |
|---|---|---|
| **Number of procedures** | 0: 29,783 · 1: 13,496 · 2: 8,601 · 3: 6,694 · 4: 2,791 · 5: 2,222 · 6: 3,600 | circulatory primary diagnosis **0.26**; elective admission **0.21**; admitted through ER −0.21 |
| **Not discharged home** | 34.0% yes | age **0.30**; injury and musculoskeletal diagnoses ≈ 0.11–0.13 |

With all admission-time predictors together: R² ≈ 0.16 for procedures and ≈ 0.14 for not discharged home. These are first-pass figures from the screen; your Part 8 models will produce their own.

### Scorecard

| Criterion | Score | Evidence | Resolution of concerns |
|---|---|---|---|
| Access | **Pass** | Free download from UCI with no sign-in; file is in hand. | — |
| License | **Pass** | UCI page: "This dataset is licensed under a Creative Commons Attribution 4.0 International (CC BY 4.0) license." Reposting with credit is allowed; 19.2 MB is under GitHub's 50 MB warning. | — |
| Relevance | **Pass** | Both targets are in the file, with several admission-time drivers of each. | — |
| Granularity | **Pass** | One row = a patient's first diabetic inpatient encounter. | — |
| Size | **Pass** | 67,169 rows after cleaning. | — |
| Variable mix | **Pass** | Numeric: procedures, age (band midpoints), prior outpatient / emergency / inpatient visits. Categorical: admission type, admission source, diagnosis group, gender, race. The yes/no target is two-category by construction. | Age is a 10-year band. Treating band midpoints as numeric is a modeling choice to state, or keep age as a category. |
| Correlation | **Pass** | Procedures: 0.26 (circulatory diagnosis), 0.21 (elective). Not home: 0.30 (age). | — |
| Documentation | **Pass** | UCI variable table, `IDS_mapping.csv` for the three ID columns, and Strack et al. (2014), *BioMed Research International*. | Save the variable table and the paper to `data/raw`. |
| Provenance | **Pass** | Creators: John Clore, Krzysztof Cios, Jon DeShazo, Beata Strack; donated 5/2/2014; DOI 10.24432/C5230J. Collected from 130 US hospitals and integrated delivery networks, 1999–2008. | — |
| Privacy and ethics | **Pass** | No names or contact details; `patient_nbr` is a de-identified number. | Keep `patient_nbr` out of the HTML report. Word any race comparisons carefully. |
| Room to grow | **Pass** | A care-coordination or operations director controls procedure-room and staff scheduling and early discharge-planning referrals, with capacity limits. | — |

### Open questions to settle in cleaning

- **Procedures appear to stop at 6.** There are more patients with 6 (3,600) than with 5 (2,222), which suggests 6 means "6 or more". The UCI page doesn't say. Mark this UNDOCUMENTED and mention it in Limitations, because it compresses the top of the numeric target.
- **Primary-diagnosis groups are a new variable.** `diag_1` holds about 700 ICD-9 codes. Group them (circulatory 390–459 and 785, respiratory 460–519 and 786, digestive, diabetes 250.xx, injury 800–999, musculoskeletal 710–739, genitourinary, neoplasms 140–239, other), following the grouping in Strack et al. Log the step. The primary diagnosis is recorded at discharge, so treating it as "known at admission" is an approximation to state.
- Missing values are stored as `?`. Weight (97%), medical specialty (49%) and payer code (40%) are probably unusable; race is about 2% missing. Gender has 3 "Unknown/Invalid" rows.

### Limitations built into the data

- UCI's inclusion criteria: inpatient admissions with a diabetes diagnosis, a 1–14 day stay, and lab tests and medications given. The findings apply only to such stays.
- Data from 1999–2008; coding and discharge practice have changed since.
- Admission-time information explains only a modest share of either target (R² ≈ 0.14–0.16), as expected for a first-pass linear model.

### Recommendation

**Go.** No fails remain, and each concern has a stated resolution.
