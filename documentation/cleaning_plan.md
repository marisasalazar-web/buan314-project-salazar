# Cleaning plan (approved)

*Prepared and decided 2026-12-20: Marisa accepted every recommendation ("Accept all recommended"). The approved steps are carried out by `scripts/03_clean_data.R` and recorded in [wrangling_log.md](wrangling_log.md).*

## How to read the counts

- Steps 1 to 4 choose the rows. Their counts show what each step removes if the recommended options before it are used.
- Steps 5 to 21 are counted on the **67,182 rows left after step 4**, unless the text says "raw". Choosing differently in steps 1 to 4 changes them slightly.
- "P" numbers refer to the problems in [data_audit.md](data_audit.md).
- "Marked missing" keeps the row. However, `lm` skips any row with a missing target or predictor, so those rows still leave the models.

## Row count if you accept every recommendation

| After step | Rows | Removed |
|---|---:|---:|
| Raw file | 101,766 | |
| 1. First stay for each patient | 71,518 | 30,248 |
| 3. Remove deaths | 70,434 | 1,084 |
| 4. Remove unknown destinations | 67,182 | 3,252 |
| 10 and 11. Remove unknown gender and missing diagnosis | 67,169 | 13 |

## The plan

### Choosing the rows

| Step | Problem | Evidence | Options | Rows or values affected | Recommended, and why | My decision |
|---|---|---|---|---|---|---|
| 1 | Patients appear more than once (audit P1) | 101,766 rows but 71,518 patients | **A.** Keep each patient's lowest `encounter_id`<br>**B.** Keep every encounter | **A.** 30,248 rows dropped; 71,518 left<br>**B.** 0 rows dropped | **A.** Your problem statement is about first stays, and each patient then counts once. It assumes lower numbers are earlier, which is UNDOCUMENTED. | A |
| 2 | Signs that `encounter_id` may not follow time (P4, P5) | The age band goes down for 18 patients, and 13 patients have an encounter numbered after their death | **A.** Keep the row chosen in step 1<br>**B.** Keep the row, mark `age` as missing<br>**C.** Drop these patients | **A.** 0 changed<br>**B.** 25 ages marked missing<br>**C.** 25 rows dropped | **A.** There is no date to show which record is wrong, and only 25 of the 67,182 rows left after step 4 are involved. State it as a limitation. | A |
| 3 | Patient died, so discharge destination does not apply | 1,652 rows in the raw file (codes 11, 19, 20, 21); 1,084 are a patient's first stay | **A.** Drop deaths **after** picking the first stay<br>**B.** Drop deaths **before** picking the first stay (the order in your proposal)<br>**C.** Keep the row, mark the discharge outcome as missing | **A.** 1,084 rows dropped; 70,434 left<br>**B.** 1,652 rows dropped before step 1; 70,439 left<br>**C.** 1,084 outcomes marked missing; 0 rows dropped | **A.** Under B, 5 patients come back in through an encounter numbered after their own death. The final count changes from 67,187 to 67,182. | A |
| 4 | Discharge destination unknown (P20) | 4,680 raw rows have codes 18, 25 or 26; 3,252 remain after steps 1 and 3 | **A.** Drop the row<br>**B.** Keep the row, mark the discharge outcome as missing<br>**C.** Use the patient's next stay with a known destination instead | **A.** 3,252 rows dropped; 67,182 left<br>**B.** 3,252 outcomes marked missing; 0 rows dropped<br>**C.** 584 patients kept through a later stay; the other 2,668 dropped | **A.** The yes/no target cannot be worked out, and both targets then use the same patients. C would break the "first stay" definition. | A |

### Targets

| Step | Problem | Evidence | Options | Rows or values affected | Recommended, and why | My decision |
|---|---|---|---|---|---|---|
| 5 | New yes/no target `not_home`; some codes are not clearly "home" or "not home" | Codes other than 1 include home health (6) 8,289, hospice (13, 14) 461, left against advice (7) 409, home IV (8) 73, still in this hospital or outpatient (9, 12, 16, 17) 22 | **A.** 1 if code is not 1, otherwise 0 (your project rule)<br>**B.** As A, but mark the outcome missing for codes 7, 9, 12, 16 and 17<br>**C.** As A, but drop hospice rows, as the paper did<br>**D.** As A, but drop codes 7, 9, 12, 16 and 17 | **A.** 67,182 values created: 22,865 not home (34.03%), 44,317 home<br>**B.** 431 outcomes marked missing<br>**C.** 461 rows dropped<br>**D.** 431 rows dropped | **A.** It is the rule you already set, and it is simple to explain. The unclear codes are few. | A |
| 6 | Discharged as a newborn, but aged 10 or over (P10) | 6 rows with code 10 | **A.** Keep the row and count it as not home<br>**B.** Keep the row, mark the discharge outcome as missing<br>**C.** Drop the row | **A.** 0 changed beyond step 5<br>**B.** 6 outcomes marked missing<br>**C.** 6 rows dropped | **A.** The code means a move to another hospital. The "newborn" part looks wrong, but nothing shows the patient went home. | A |
| 7 | `num_procedures` piles up at 6 (P14) | 3,600 rows at 6, 2,222 at 5, none above 6. Whether it was capped is UNDOCUMENTED | **A.** Keep the values as they are<br>**B.** Keep the values and add a yes/no column `procedures_at_max`<br>**C.** Keep the row, mark 6 as missing<br>**D.** Drop rows at 6 | **A.** 0 changed<br>**B.** 67,182 values created, 3,600 of them yes<br>**C.** 3,600 values marked missing (5.36%)<br>**D.** 3,600 rows dropped | **A.** C and D would remove the patients with the most procedures. State the possible cap as a limitation, since averages may be too low. | A |

### Predictors and comparison variables

| Step | Problem | Evidence | Options | Rows or values affected | Recommended, and why | My decision |
|---|---|---|---|---|---|---|
| 8 | `?` is stored as ordinary text (P18) | Among the columns you need, only `race` (1,889) and `diag_1` (10) contain it | **A.** Change `?` to a proper missing value<br>**B.** Leave `?` as a category<br>**C.** Drop every row with `?` in either column | **A.** 1,899 values changed<br>**B.** 0 changed<br>**C.** 1,898 rows dropped | **A.** R then recognizes them as missing. Steps 9 and 11 decide what happens next. | A |
| 9 | Race missing or inconsistent (P3, P18) | 1,889 missing (2.81%); 116 patients have different races across encounters | **A.** Keep the row, mark as missing, show as "Not recorded" in tables<br>**B.** Fill from the patient's other encounters when they agree<br>**C.** Drop the row | **A.** 1,889 values stay missing<br>**B.** 92 values filled; 1,797 stay missing<br>**C.** 1,889 rows dropped | **A.** Race is for description only, so missing values cost the models nothing. For inconsistent patients, use the value on the first stay. | A |
| 10 | Gender unknown or inconsistent (P2, P23) | 3 rows `Unknown/Invalid`; 3 patients have different genders across encounters | **A.** Keep the row, mark as missing<br>**B.** Keep as its own category<br>**C.** Drop the row | **A.** 3 values marked missing<br>**B.** 0 changed<br>**C.** 3 rows dropped | **C.** Gender is a predictor, and `lm` silently skips rows with a missing predictor. Dropping 3 rows openly means the models use every processed row, as your rules require. For inconsistent patients, use the value on the first stay. | C |
| 11 | Primary diagnosis missing (P12, P18) | 10 rows with no `diag_1` | **A.** Keep the row, mark as missing<br>**B.** Put it in the "Other" group<br>**C.** Use `diag_2` or `diag_3` instead<br>**D.** Drop the row | **A.** 10 values marked missing<br>**B.** 10 values recoded<br>**C.** up to 9 values filled<br>**D.** 10 rows dropped | **D.** Same reason as step 10. B and C would guess the diagnosis. Steps 10 and 11 together drop 13 rows, leaving 67,169. | D |
| 12 | Diagnosis codes are too many to compare; new variable `diagnosis_group` (P33, P34) | 691 different codes. 1,581 have lost leading zeros, 5,306 have decimals and 869 start with E or V | **A.** The nine groups in the paper's Table 2<br>**B.** The paper's groups, with neoplasms moved into Other<br>**C.** Keep the separate codes | **A.** 67,172 values grouped: Circulatory 20,228, Other 11,717, Respiratory 9,157, Digestive 6,273, Diabetes 5,504, Injury 4,527, Musculoskeletal 3,863, Genitourinary 3,361, Neoplasms 2,542<br>**B.** As A, with 2,542 more in Other<br>**C.** 0 changed; 691 categories | **A.** It is published, documented and in your proposal. Group by the number before the decimal, which makes the lost zeros harmless. Keep `diag_1` beside it unchanged. | A |
| 13 | Admission type unknown (P19) | 7,174 rows (10.68%) with codes 5, 6 or 8 | **A.** Keep the row, mark as missing<br>**B.** Keep the row, with one category "Not recorded"<br>**C.** Drop the row | **A.** 7,174 values marked missing; `lm` would skip those rows<br>**B.** 7,174 values recoded; 0 rows lost<br>**C.** 7,174 rows dropped | **B.** A and C both lose about one patient in nine from the models. B keeps them and shows openly that the type is unknown. | B |
| 14 | Very small or implausible admission types (P8) | Newborn 9 rows, 8 of them aged 10 or over; Trauma Center 18 rows | **A.** Newborn to "Not recorded"; Trauma Center joins Emergency<br>**B.** Keep the row, mark both as missing<br>**C.** Keep both as separate categories<br>**D.** Drop the rows | **A.** 27 values recoded<br>**B.** 27 values marked missing<br>**C.** 0 changed<br>**D.** 27 rows dropped | **A.** Averages from 9 or 18 patients are unstable. Placing trauma with Emergency is a judgment for you to confirm. | A |
| 15 | Admission source unknown (P21) | 4,867 rows (7.24%) with codes 9, 17 or 20. Type or source is unknown in 7,970 rows | **A.** Keep the row, mark as missing<br>**B.** Keep the row, with one category "Not recorded"<br>**C.** Drop the row | **A.** 4,867 values marked missing; `lm` would skip those rows<br>**B.** 4,867 values recoded; 0 rows lost<br>**C.** 4,867 rows dropped | **B.** Same reason as step 13. | B |
| 16 | Too many small admission sources, some implausible (P9) | 17 codes in use. Birth codes 4 rows, all aged 10 or over; court or police 11 | **A.** Four groups: Emergency room, Referral, Transfer, Not recorded or other<br>**B.** As A, but mark birth codes as missing<br>**C.** Keep all codes separate<br>**D.** As A, but drop the birth-code rows | **A.** 67,182 values grouped: 36,050, 21,837, 4,413 and 4,882<br>**B.** 4 values marked missing<br>**C.** 0 changed<br>**D.** 4 rows dropped | **A.** Each group is large enough to compare. Birth and court codes (15 rows) go in the last group. | A |
| 17 | Very high prior-year visit counts (P16) | Highest: outpatient 42, emergency 42, inpatient 12. Above 10 visits: 98, 8 and 4 rows. The four raw rows above 52 are already gone after step 4 | **A.** Keep as recorded<br>**B.** Keep the row, mark counts above 10 as missing<br>**C.** Drop rows with a count above 10 | **A.** 0 changed<br>**B.** 110 values marked missing<br>**C.** 110 rows dropped | **A.** High counts are possible for very ill patients, and nothing shows they are errors. The limit of 10 is only an example. | A |
| 18 | Age is a text range; possible new variable `age_midpoint` | 10 bands, the smallest [0-10) with 143 rows. Under 30: 1,742 rows | **A.** Keep the 10 bands as an ordered category **and** add a midpoint in years (5, 15, ... 95)<br>**B.** Ordered category only<br>**C.** Merge the three bands under 30 | **A.** 67,182 values created<br>**B.** 0 values changed<br>**C.** 1,742 values recoded | **A.** Your description needs the bands, while a midpoint gives the models one simple slope. Midpoints are an approximation, since exact ages are not in the file. | A |

### Columns, names and types

| Step | Problem | Evidence | Options | Rows or values affected | Recommended, and why | My decision |
|---|---|---|---|---|---|---|
| 19 | Columns you do not need, some mostly empty or implausible (P7, P18) | Missing here: `weight` 64,395 (95.85%), `medical_specialty` 31,927, `payer_code` 27,320. In the raw file, 1,019 adult weights are under 75 pounds | **A.** Leave unused columns out of the processed file<br>**B.** Keep all 50 columns, with `?` and implausible weights marked missing<br>**C.** Drop rows with no weight | **A.** 37 of 50 columns left out; 0 rows<br>**B.** 123,642 `?` values marked missing in these three columns, plus implausible weights<br>**C.** 64,395 rows dropped | **A.** Length of stay, lab tests, drugs and readmission are known only after admission, so your models cannot use them. The raw file still has everything. | A |
| 20 | Column names are unclear or inconsistent | For example `patient_nbr`, `diag_1`, `num_procedures` and `number_inpatient` | **A.** Rename using the list below<br>**B.** Keep the original names | **A.** 10 of the 13 kept columns renamed<br>**B.** 0 changed | **A.** Clear names are easier to read in tables and figures. The codebook will record each old name. | A |
| 21 | Types are wrong and labels are hard to read (P30, P31) | Identifiers and category codes are stored as numbers; labels such as `AfricanAmerican` have no space | **A.** Set types using the list below and write labels in plain words<br>**B.** Set types only<br>**C.** Leave as stored | **A.** 13 columns typed; 11,994 race labels respaced<br>**B.** 13 columns typed<br>**C.** 0 changed | **A.** It prevents averaging of codes, and tables will read properly without later fixes. | A |

## Names and types (steps 20 and 21)

**Columns kept from the raw file**

| Original name | New name | Type | Use |
|---|---|---|---|
| `encounter_id` | `encounter_id` | text | Identifier |
| `patient_nbr` | `patient_id` | text | Identifier; keep out of the HTML report |
| `race` | `race` | category | Description only, not a model predictor |
| `gender` | `gender` | category | Predictor |
| `age` | `age_band` | ordered category | Predictor |
| `admission_type_id` | `admission_type_code` | text | Original code, kept for checking |
| `discharge_disposition_id` | `discharge_code` | text | Original code, kept for checking |
| `admission_source_id` | `admission_source_code` | text | Original code, kept for checking |
| `num_procedures` | `procedures` | whole number | Numeric target |
| `number_outpatient` | `prior_outpatient_visits` | whole number | Predictor |
| `number_emergency` | `prior_emergency_visits` | whole number | Predictor |
| `number_inpatient` | `prior_inpatient_visits` | whole number | Predictor |
| `diag_1` | `primary_diagnosis_code` | text | Original code, kept for checking |

**New variables**

| Name | Type | Use | Created in step |
|---|---|---|---|
| `not_home` | whole number, 0 or 1 | Yes/no target | 5 |
| `diagnosis_group` | category | Predictor | 12 |
| `admission_type` | category | Predictor | 13, 14 |
| `admission_source` | category | Predictor | 15, 16 |
| `age_midpoint` | number | Possible predictor, instead of `age_band` | 18 |

## Two points to settle

- **Race:** your cleaning request lists race with the admission-time predictors, and so does decision 6 in the proposal. Your project rules and predictive statement say it is for description only. This plan follows the rules.
- **Primary diagnosis:** the proposal notes that it is recorded at discharge, so treating it as known at admission is an approximation to state in the report.
