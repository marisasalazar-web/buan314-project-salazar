# Data audit (raw data, before cleaning)

*Written by `scripts/02_audit_raw_data.R`; do not edit by hand. Report only: nothing was fixed, dropped or recoded, and no data file was saved.*

- File: `data/raw/diabetic_data.csv`, 101,766 rows and 50 columns.
- One row is one inpatient encounter, identified by `encounter_id` (101,766 distinct). `patient_nbr` identifies the patient (71,518 distinct).
- Dictionary: Table 1 of the introductory paper, the saved UCI page (which shows only the first 25 of the 50 variables) and `IDS_mapping.csv`.

## 1. Profile of every column

Missing means the value is `?`. Distinct values do not count `?`. Every percentage is out of all rows; counts are in brackets. Categorical columns show up to five most common values.

| Column | Type | Share missing | Distinct values | Min | Median | Mean | Max | Most common values (count) |
|---|---|---|---|---|---|---|---|---|
| `encounter_id` | identifier, stored as whole number | 0.00% (0) | 101,766 |  |  |  |  |  |
| `patient_nbr` | identifier, stored as whole number | 0.00% (0) | 71,518 |  |  |  |  |  |
| `race` | categorical, stored as text | 2.23% (2,273) | 5 |  |  |  |  | `Caucasian` 76,099; `AfricanAmerican` 19,210; `Hispanic` 2,037; `Other` 1,506; `Asian` 641 |
| `gender` | categorical, stored as text | 0.00% (0) | 3 |  |  |  |  | `Female` 54,708; `Male` 47,055; `Unknown/Invalid` 3 |
| `age` | categorical, stored as text | 0.00% (0) | 10 |  |  |  |  | `[70-80)` 26,068; `[60-70)` 22,483; `[50-60)` 17,256; `[80-90)` 17,197; `[40-50)` 9,685 |
| `weight` | categorical, stored as text | 96.86% (98,569) | 9 |  |  |  |  | `[75-100)` 1,336; `[50-75)` 897; `[100-125)` 625; `[125-150)` 145; `[25-50)` 97 |
| `admission_type_id` | categorical, stored as whole number | 0.00% (0) | 8 |  |  |  |  | `1` (Emergency) 53,990; `3` (Elective) 18,869; `2` (Urgent) 18,480; `6` (NULL) 5,291; `5` (Not Available) 4,785 |
| `discharge_disposition_id` | categorical, stored as whole number | 0.00% (0) | 26 |  |  |  |  | `1` (Discharged to home) 60,234; `3` (Discharged/transferred to SNF) 13,954; `6` (Discharged/transferred to home with home health service) 12,902; `18` (NULL) 3,691; `2` (Discharged/transferred to another short term hospital) 2,128 |
| `admission_source_id` | categorical, stored as whole number | 0.00% (0) | 17 |  |  |  |  | `7` (Emergency Room) 57,494; `1` (Physician Referral) 29,565; `17` (NULL) 6,781; `4` (Transfer from a hospital) 3,187; `6` (Transfer from another health care facility) 2,264 |
| `time_in_hospital` | numeric, stored as whole number | 0.00% (0) | 14 | 1 | 4 | 4.40 | 14 |  |
| `payer_code` | categorical, stored as text | 39.56% (40,256) | 17 |  |  |  |  | `MC` 32,439; `HM` 6,274; `SP` 5,007; `BC` 4,655; `MD` 3,532 |
| `medical_specialty` | categorical, stored as text | 49.08% (49,949) | 72 |  |  |  |  | `InternalMedicine` 14,635; `Emergency/Trauma` 7,565; `Family/GeneralPractice` 7,440; `Cardiology` 5,352; `Surgery-General` 3,099 |
| `num_lab_procedures` | numeric, stored as whole number | 0.00% (0) | 118 | 1 | 44 | 43.10 | 132 |  |
| `num_procedures` | numeric, stored as whole number | 0.00% (0) | 7 | 0 | 1 | 1.34 | 6 |  |
| `num_medications` | numeric, stored as whole number | 0.00% (0) | 75 | 1 | 15 | 16.02 | 81 |  |
| `number_outpatient` | numeric, stored as whole number | 0.00% (0) | 39 | 0 | 0 | 0.37 | 42 |  |
| `number_emergency` | numeric, stored as whole number | 0.00% (0) | 33 | 0 | 0 | 0.20 | 76 |  |
| `number_inpatient` | numeric, stored as whole number | 0.00% (0) | 21 | 0 | 0 | 0.64 | 21 |  |
| `diag_1` | categorical, stored as text | 0.02% (21) | 716 |  |  |  |  | `428` 6,862; `414` 6,581; `786` 4,016; `410` 3,614; `486` 3,508 |
| `diag_2` | categorical, stored as text | 0.35% (358) | 748 |  |  |  |  | `276` 6,752; `428` 6,662; `250` 6,071; `427` 5,036; `401` 3,736 |
| `diag_3` | categorical, stored as text | 1.40% (1,423) | 789 |  |  |  |  | `250` 11,555; `401` 8,289; `276` 5,175; `428` 4,577; `427` 3,955 |
| `number_diagnoses` | numeric, stored as whole number | 0.00% (0) | 16 | 1 | 8 | 7.42 | 16 |  |
| `max_glu_serum` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `None` 96,420; `Norm` 2,597; `>200` 1,485; `>300` 1,264 |
| `A1Cresult` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `None` 84,748; `>8` 8,216; `Norm` 4,990; `>7` 3,812 |
| `metformin` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 81,778; `Steady` 18,346; `Up` 1,067; `Down` 575 |
| `repaglinide` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 100,227; `Steady` 1,384; `Up` 110; `Down` 45 |
| `nateglinide` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 101,063; `Steady` 668; `Up` 24; `Down` 11 |
| `chlorpropamide` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 101,680; `Steady` 79; `Up` 6; `Down` 1 |
| `glimepiride` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 96,575; `Steady` 4,670; `Up` 327; `Down` 194 |
| `acetohexamide` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `No` 101,765; `Steady` 1 |
| `glipizide` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 89,080; `Steady` 11,356; `Up` 770; `Down` 560 |
| `glyburide` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 91,116; `Steady` 9,274; `Up` 812; `Down` 564 |
| `tolbutamide` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `No` 101,743; `Steady` 23 |
| `pioglitazone` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 94,438; `Steady` 6,976; `Up` 234; `Down` 118 |
| `rosiglitazone` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 95,401; `Steady` 6,100; `Up` 178; `Down` 87 |
| `acarbose` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 101,458; `Steady` 295; `Up` 10; `Down` 3 |
| `miglitol` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 101,728; `Steady` 31; `Down` 5; `Up` 2 |
| `troglitazone` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `No` 101,763; `Steady` 3 |
| `tolazamide` | categorical, stored as text | 0.00% (0) | 3 |  |  |  |  | `No` 101,727; `Steady` 38; `Up` 1 |
| `examide` | categorical, stored as text | 0.00% (0) | 1 |  |  |  |  | `No` 101,766 |
| `citoglipton` | categorical, stored as text | 0.00% (0) | 1 |  |  |  |  | `No` 101,766 |
| `insulin` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 47,383; `Steady` 30,849; `Down` 12,218; `Up` 11,316 |
| `glyburide-metformin` | categorical, stored as text | 0.00% (0) | 4 |  |  |  |  | `No` 101,060; `Steady` 692; `Up` 8; `Down` 6 |
| `glipizide-metformin` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `No` 101,753; `Steady` 13 |
| `glimepiride-pioglitazone` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `No` 101,765; `Steady` 1 |
| `metformin-rosiglitazone` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `No` 101,764; `Steady` 2 |
| `metformin-pioglitazone` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `No` 101,765; `Steady` 1 |
| `change` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `No` 54,755; `Ch` 47,011 |
| `diabetesMed` | categorical, stored as text | 0.00% (0) | 2 |  |  |  |  | `Yes` 78,363; `No` 23,403 |
| `readmitted` | categorical, stored as text | 0.00% (0) | 3 |  |  |  |  | `NO` 54,864; `>30` 35,545; `<30` 11,357 |

## 2. Problems found

| No. | Kind | Problem | Count |
|---|---|---|---|
| P1 | Duplicated identifiers | Patients who appear in more than one row | 16,773 patients, covering 47,021 rows; 30,248 rows beyond each patient's first |
| P2 | Duplicated identifiers | Same patient recorded with different genders | 3 patients |
| P3 | Duplicated identifiers | Same patient recorded with different races | 123 patients |
| P4 | Duplicated identifiers | Patient's age band goes down at the next encounter number | 18 pairs of rows |
| P5 | Impossible or implausible values | Encounter numbered after the one in which the patient died | 13 pairs of rows |
| P6 | Impossible or implausible values | Marked "no record of readmission" but the patient has a later-numbered encounter | 490 rows |
| P7 | Impossible or implausible values | Adult weights that are implausible if read in pounds | 1,019 rows under 75; 136 of them under 50 |
| P8 | Impossible or implausible values | Admission type "Newborn" for a patient aged 10 or over | 9 rows (of 10 with this code) |
| P9 | Impossible or implausible values | Admission source is a birth code for a patient aged 10 or over | 5 rows |
| P10 | Impossible or implausible values | Discharged as a neonate (code 10) but aged 10 or over | 6 rows |
| P11 | Impossible or implausible values | Same diagnosis code entered twice in one row | 5,492 rows |
| P12 | Impossible or implausible values | Diagnosis slot empty while a later slot is filled | 99 rows |
| P13 | Impossible or implausible values | More diagnoses counted than shown, although a slot is empty | 282 rows |
| P14 | Impossible or implausible values | Pile-up at the highest procedure count, 6 | 4,954 rows at 6, against 3,078 at 5 and 4,180 at 4; none above 6 |
| P15 | Impossible or implausible values | Pile-up at 9 diagnoses | 49,474 rows at 9; only 115 rows above 9 |
| P16 | Impossible or implausible values | More than 52 visits of one kind in the prior year | 4 rows |
| P17 | Impossible or implausible values | 40 or more different medications in a one-day stay | 4 rows |
| P18 | Missing values and codes that mean "unknown" | Columns with missing values marked `?` | 7 columns: `weight` 98,569 (96.86%); `medical_specialty` 49,949 (49.08%); `payer_code` 40,256 (39.56%); `race` 2,273 (2.23%); `diag_3` 1,423 (1.40%); `diag_2` 358 (0.35%); `diag_1` 21 (0.02%) |
| P19 | Missing values and codes that mean "unknown" | Several codes in `admission_type_id` that all mean "not known" | 10,396 rows (10.22%): `5` Not Available 4,785; `6` NULL 5,291; `8` Not Mapped 320 |
| P20 | Missing values and codes that mean "unknown" | Several codes in `discharge_disposition_id` that all mean "not known" | 4,680 rows (4.60%): `18` NULL 3,691; `25` Not Mapped 989; `26` Unknown/Invalid 0 |
| P21 | Missing values and codes that mean "unknown" | Several codes in `admission_source_id` that all mean "not known" | 7,067 rows (6.94%): `9` Not Available 125; `15` Not Available 0; `17` NULL 6,781; `20` Not Mapped 161; `21` Unknown/Invalid 0 |
| P22 | Missing values and codes that mean "unknown" | Blood test results recorded as `None` | `max_glu_serum` 96,420 (94.75%); `A1Cresult` 84,748 (83.28%) |
| P23 | Missing values and codes that mean "unknown" | Gender recorded as `Unknown/Invalid` | 3 rows |
| P24 | Missing values and codes that mean "unknown" | Specialty recorded as `PhysicianNotFound` | 11 rows |
| P25 | Categories written more than one way | Radiology under two names | `Radiologist` 1,140; `Radiology` 53 |
| P26 | Categories written more than one way | General surgery terms that may overlap | `Surgery-General` 3,099; `Surgeon` 45; `SurgicalSpecialty` 33 |
| P27 | Categories written more than one way | Obstetrics and gynecology under several names | `ObstetricsandGynecology` 671; `Gynecology` 58; `Obstetrics` 19; `Obsterics&Gynecology-GynecologicOnco` 25 |
| P28 | Categories written more than one way | Endocrinology under two names | `Endocrinology` 120; `Endocrinology-Metabolism` 8 |
| P29 | Categories written more than one way | Cardiovascular and thoracic surgery labels that overlap | `Surgery-Cardiovascular/Thoracic` 652; `Surgery-Cardiovascular` 98; `Surgery-Thoracic` 109 |
| P30 | Columns stored as the wrong type | Category codes stored as numbers | 3 columns, all 101,766 rows: `admission_type_id`, `discharge_disposition_id`, `admission_source_id` |
| P31 | Columns stored as the wrong type | Identifiers stored as numbers | 2 columns, all 101,766 rows: `encounter_id`, `patient_nbr` |
| P32 | Columns stored as the wrong type | Weight is a number in the dictionary but a text range in the file | 3,197 rows with a weight |
| P33 | Columns stored as the wrong type | Diagnosis codes that have lost their leading zeros | 5,732 codes in 5,567 rows (`diag_1` 2,646; `diag_2` 1,560; `diag_3` 1,526) |
| P34 | Columns stored as the wrong type | Diagnosis codes with decimals, although the dictionary says three digits | 20,848 codes in 20,166 rows; 20,847 are diabetes codes (250.xx) |
| P35 | Columns and values the data dictionary does not explain | `citoglipton` is not in the dictionary | 1 column; all 101,766 rows are `No` |
| P36 | Columns and values the data dictionary does not explain | `payer_code` abbreviations are not defined | 17 codes in 61,510 rows: `MC` 32,439; `HM` 6,274; `SP` 5,007; `BC` 4,655; `MD` 3,532; `CP` 2,533; `UN` 2,448; `CM` 1,937; `OG` 1,033; `PO` 592; `DM` 549; `CH` 146; `WC` 135; `OT` 95; `MP` 79; `SI` 55; `FR` 1 |
| P37 | Columns and values the data dictionary does not explain | `medical_specialty` labels with no explanation | `DCPTEAM` 6; `OutreachServices` 12; `Resident` 2; `Speech` 1 |
| P38 | Columns and values the data dictionary does not explain | `readmitted` does not say where exactly 30 days belongs | 46,902 rows marked `<30` or `>30` |
| P39 | Columns and values the data dictionary does not explain | Drug columns with one value only | 2 columns: `examide`, `citoglipton`; all 101,766 rows are `No` |
| P40 | Columns and values the data dictionary does not explain | Drugs used in fewer than 100 encounters | 10 columns: `chlorpropamide` 86; `acetohexamide` 1; `tolbutamide` 23; `miglitol` 38; `troglitazone` 3; `tolazamide` 39; `glipizide-metformin` 13; `glimepiride-pioglitazone` 1; `metformin-rosiglitazone` 2; `metformin-pioglitazone` 1 |

**Dates outside the stated period: cannot be checked.** The file has no date or year column, so nothing in it confirms that encounters fall in 1999-2008, or which of a patient's encounters came first.

## 3. Example rows for each problem

"Row in file" counts the header as row 1, so it matches the row number in a spreadsheet. Unless a note says otherwise, examples are the first ones in the file. Fewer than three are shown only where fewer exist.

### Duplicated identifiers

**P1. Patients who appear in more than one row**

Count: 16,773 patients, covering 47,021 rows; 30,248 rows beyond each patient's first.

Expected in the raw file. There are 71,518 distinct patients. The examples are the first three of 40 rows for the patient with the most encounters.

| Row in file | encounter_id | patient_nbr | age | diag_1 | readmitted |
|---|---|---|---|---|---|
| 38309 | `119039172` | `88785891` | `[20-30)` | `250.13` | `>30` |
| 40254 | `125094312` | `88785891` | `[20-30)` | `250.11` | `<30` |
| 40663 | `126171582` | `88785891` | `[20-30)` | `250.13` | `>30` |

**P2. Same patient recorded with different genders**

Count: 3 patients.

One row is shown for each value recorded.

| Row in file | encounter_id | patient_nbr | gender | age |
|---|---|---|---|---|
| 65864 | `183845022` | `109210482` | `Female` | `[50-60)` |
| 66708 | `186533256` | `109210482` | `Male` | `[50-60)` |
| 74246 | `220872936` | `40867677` | `Male` | `[40-50)` |
| 76847 | `232356060` | `40867677` | `Female` | `[40-50)` |
| 3318 | `20729328` | `55500588` | `Female` | `[70-80)` |
| 29502 | `96312942` | `55500588` | `Male` | `[80-90)` |

**P3. Same patient recorded with different races**

Count: 123 patients.

Rows with `?` are ignored. One row is shown for each value recorded, for three patients.

| Row in file | encounter_id | patient_nbr | race | age |
|---|---|---|---|---|
| 51413 | `153403926` | `100322946` | `Hispanic` | `[50-60)` |
| 72129 | `210542046` | `100322946` | `Other` | `[50-60)` |
| 42108 | `130012560` | `101753730` | `Caucasian` | `[60-70)` |
| 82724 | `257929266` | `101753730` | `AfricanAmerican` | `[60-70)` |
| 55425 | `160284600` | `102150216` | `Caucasian` | `[80-90)` |
| 97235 | `386113904` | `102150216` | `Other` | `[80-90)` |

**P4. Patient's age band goes down at the next encounter number**

Count: 18 pairs of rows.

The file has no dates, so rows are ordered by `encounter_id`. Whether that is time order is UNDOCUMENTED. Rows are shown in pairs: an encounter, then the same patient's next one. This matters for choosing a patient's "first" encounter.

| Row in file | encounter_id | patient_nbr | age |
|---|---|---|---|
| 295 | `3105702` | `493038` | `[70-80)` |
| 6671 | `32737416` | `493038` | `[60-70)` |
| 11272 | `46809666` | `23611986` | `[70-80)` |
| 12749 | `51490764` | `23611986` | `[60-70)` |
| 32002 | `102340878` | `23738805` | `[70-80)` |
| 33596 | `106020738` | `23738805` | `[60-70)` |

### Impossible or implausible values

**P5. Encounter numbered after the one in which the patient died**

Count: 13 pairs of rows.

Death is discharge code 11, 19, 20 or 21. The file has no dates, so rows are ordered by `encounter_id`. Whether that is time order is UNDOCUMENTED. Rows are shown in pairs: an encounter, then the same patient's next one.

| Row in file | encounter_id | patient_nbr | age | discharge_disposition_id | readmitted |
|---|---|---|---|---|---|
| 95822 | `366716030` | `33896214` | `[70-80)` | `11` | `NO` |
| 99940 | `419589938` | `33896214` | `[70-80)` | `1` | `<30` |
| 98068 | `396107486` | `38056068` | `[70-80)` | `11` | `NO` |
| 100351 | `424880516` | `38056068` | `[70-80)` | `3` | `>30` |
| 94325 | `346690328` | `38147922` | `[70-80)` | `11` | `NO` |
| 97471 | `389048186` | `38147922` | `[70-80)` | `2` | `>30` |

**P6. Marked "no record of readmission" but the patient has a later-numbered encounter**

Count: 490 rows.

The file has no dates, so rows are ordered by `encounter_id`. Whether that is time order is UNDOCUMENTED. Rows are shown in pairs: an encounter, then the same patient's next one.

| Row in file | encounter_id | patient_nbr | readmitted | discharge_disposition_id |
|---|---|---|---|---|
| 27675 | `90671322` | `1189206` | `NO` | `3` |
| 27727 | `90851034` | `1189206` | `NO` | `1` |
| 24369 | `82617192` | `1305612` | `NO` | `3` |
| 24561 | `83131620` | `1305612` | `NO` | `1` |
| 27602 | `90400272` | `1405557` | `NO` | `1` |
| 27774 | `91020096` | `1405557` | `NO` | `2` |

**P7. Adult weights that are implausible if read in pounds**

Count: 1,019 rows under 75; 136 of them under 50.

Adults here are age 20 and over. The dictionary says weight is in pounds. Only 3,197 rows have any weight. The examples are from the under-50 group.

| Row in file | encounter_id | age | gender | weight |
|---|---|---|---|---|
| 1134 | `8235036` | `[60-70)` | `Female` | `[0-25)` |
| 2593 | `16732086` | `[40-50)` | `Female` | `[0-25)` |
| 2720 | `17477880` | `[60-70)` | `Female` | `[0-25)` |

**P8. Admission type "Newborn" for a patient aged 10 or over**

Count: 9 rows (of 10 with this code).

| Row in file | encounter_id | age | admission_type_id | admission_source_id |
|---|---|---|---|---|
| 2045 | `13169532` | `[50-60)` | `4` | `4` |
| 2205 | `14369772` | `[80-90)` | `4` | `4` |
| 2463 | `16168812` | `[70-80)` | `4` | `4` |

**P9. Admission source is a birth code for a patient aged 10 or over**

Count: 5 rows.

Codes 11 normal delivery, 12 premature delivery, 13 sick baby, 14 extramural birth, 23 and 24 born inside or outside this hospital.

| Row in file | encounter_id | age | admission_source_id | admission_type_id |
|---|---|---|---|---|
| 35879 | `110766078` | `[60-70)` | `14` | `4` |
| 83434 | `261241218` | `[70-80)` | `14` | `1` |
| 83512 | `261714048` | `[20-30)` | `11` | `1` |

**P10. Discharged as a neonate (code 10) but aged 10 or over**

Count: 6 rows.

| Row in file | encounter_id | age | discharge_disposition_id |
|---|---|---|---|
| 489 | `4211154` | `[70-80)` | `10` |
| 1029 | `7735086` | `[70-80)` | `10` |
| 1103 | `8038050` | `[60-70)` | `10` |

**P11. Same diagnosis code entered twice in one row**

Count: 5,492 rows.

May be a side effect of codes being shortened to three digits.

| Row in file | encounter_id | diag_1 | diag_2 | diag_3 |
|---|---|---|---|---|
| 56 | `604188` | `618` | `997` | `618` |
| 70 | `796152` | `414` | `424` | `424` |
| 83 | `1077924` | `198` | `197` | `197` |

**P12. Diagnosis slot empty while a later slot is filled**

Count: 99 rows.

Of these, 20 are missing the primary diagnosis, `diag_1`.

| Row in file | encounter_id | diag_1 | diag_2 | diag_3 | number_diagnoses |
|---|---|---|---|---|---|
| 520 | `4342662` | `?` | `780` | `997` | `4` |
| 1008 | `7599132` | `?` | `595` | `250.6` | `7` |
| 1269 | `8927178` | `?` | `250.82` | `401` | `5` |

**P13. More diagnoses counted than shown, although a slot is empty**

Count: 282 rows.

| Row in file | encounter_id | diag_1 | diag_2 | diag_3 | number_diagnoses |
|---|---|---|---|---|---|
| 341 | `3339828` | `722` | `729` | `?` | `3` |
| 520 | `4342662` | `?` | `780` | `997` | `4` |
| 1008 | `7599132` | `?` | `595` | `250.6` | `7` |

**P14. Pile-up at the highest procedure count, 6**

Count: 4,954 rows at 6, against 3,078 at 5 and 4,180 at 4; none above 6.

Whether the count was capped at 6 is UNDOCUMENTED. This is the project's numeric target.

| Row in file | encounter_id | num_procedures | time_in_hospital | diag_1 |
|---|---|---|---|---|
| 7 | `35754` | `6` | `3` | `414` |
| 122 | `2087892` | `6` | `5` | `410` |
| 149 | `2363592` | `6` | `1` | `414` |

**P15. Pile-up at 9 diagnoses**

Count: 49,474 rows at 9; only 115 rows above 9.

Why counts stop at 9 for most rows is UNDOCUMENTED.

| Row in file | encounter_id | number_diagnoses | diag_1 | diag_2 | diag_3 |
|---|---|---|---|---|---|
| 3 | `149190` | `9` | `276` | `250.01` | `255` |
| 7 | `35754` | `9` | `414` | `411` | `250` |
| 12 | `28236` | `9` | `250.7` | `403` | `996` |

**P16. More than 52 visits of one kind in the prior year**

Count: 4 rows.

The cut-off, more than one a week, is the audit's own. Highest values: outpatient 42, emergency 76, inpatient 21.

| Row in file | encounter_id | patient_nbr | number_outpatient | number_emergency | number_inpatient |
|---|---|---|---|---|---|
| 83846 | `263161812` | `36645885` | `2` | `76` | `2` |
| 88081 | `282476916` | `36645885` | `2` | `64` | `2` |
| 88899 | `286546980` | `36645885` | `2` | `63` | `3` |

**P17. 40 or more different medications in a one-day stay**

Count: 4 rows.

The cut-off of 40 is the audit's own.

| Row in file | encounter_id | time_in_hospital | num_medications | num_procedures |
|---|---|---|---|---|
| 49187 | `149160786` | `1` | `40` | `1` |
| 57942 | `164733792` | `1` | `41` | `3` |
| 84561 | `266697492` | `1` | `42` | `2` |

### Missing values and codes that mean "unknown"

**P18. Columns with missing values marked `?`**

Count: 7 columns: `weight` 98,569 (96.86%); `medical_specialty` 49,949 (49.08%); `payer_code` 40,256 (39.56%); `race` 2,273 (2.23%); `diag_3` 1,423 (1.40%); `diag_2` 358 (0.35%); `diag_1` 21 (0.02%).

The examples are rows with at least three `?` values.

| Row in file | encounter_id | weight | medical_specialty | payer_code | race | diag_3 | diag_2 | diag_1 |
|---|---|---|---|---|---|---|---|---|
| 2 | `2278392` | `?` | `Pediatrics-Endocrinology` | `?` | `Caucasian` | `?` | `?` | `250.83` |
| 3 | `149190` | `?` | `?` | `?` | `Caucasian` | `255` | `250.01` | `276` |
| 4 | `64410` | `?` | `?` | `?` | `AfricanAmerican` | `V27` | `250` | `648` |

**P19. Several codes in `admission_type_id` that all mean "not known"**

Count: 10,396 rows (10.22%): `5` Not Available 4,785; `6` NULL 5,291; `8` Not Mapped 320.

These are not marked `?`, so the missing shares in section 1 do not count them.

| Row in file | encounter_id | admission_type_id |
|---|---|---|
| 3091 | `19613118` | `5` |
| 2 | `2278392` | `6` |
| 7791 | `36234528` | `8` |

**P20. Several codes in `discharge_disposition_id` that all mean "not known"**

Count: 4,680 rows (4.60%): `18` NULL 3,691; `25` Not Mapped 989; `26` Unknown/Invalid 0.

These are not marked `?`, so the missing shares in section 1 do not count them.

| Row in file | encounter_id | discharge_disposition_id |
|---|---|---|
| 3547 | `21820548` | `18` |
| 2 | `2278392` | `25` |
| 119 | `1968528` | `25` |

**P21. Several codes in `admission_source_id` that all mean "not known"**

Count: 7,067 rows (6.94%): `9` Not Available 125; `15` Not Available 0; `17` NULL 6,781; `20` Not Mapped 161; `21` Unknown/Invalid 0.

These are not marked `?`, so the missing shares in section 1 do not count them.

| Row in file | encounter_id | admission_source_id |
|---|---|---|
| 24886 | `83845344` | `9` |
| 1041 | `7823112` | `17` |
| 471 | `4116180` | `20` |

**P22. Blood test results recorded as `None`**

Count: `max_glu_serum` 96,420 (94.75%); `A1Cresult` 84,748 (83.28%).

The dictionary says `None` means the test was not taken, so it is a real category, not a lost value. It is not marked `?`, so section 1 shows 0% missing for these columns.

| Row in file | encounter_id | max_glu_serum | A1Cresult |
|---|---|---|---|
| 2 | `2278392` | `None` | `None` |
| 3 | `149190` | `None` | `None` |
| 4 | `64410` | `None` | `None` |

**P23. Gender recorded as `Unknown/Invalid`**

Count: 3 rows.

| Row in file | encounter_id | gender | age | race |
|---|---|---|---|---|
| 30508 | `98634858` | `Unknown/Invalid` | `[70-80)` | `Other` |
| 75553 | `226864668` | `Unknown/Invalid` | `[60-70)` | `?` |
| 82575 | `257364294` | `Unknown/Invalid` | `[70-80)` | `?` |

**P24. Specialty recorded as `PhysicianNotFound`**

Count: 11 rows.

| Row in file | encounter_id | medical_specialty |
|---|---|---|
| 26348 | `86953248` | `PhysicianNotFound` |
| 27565 | `90270978` | `PhysicianNotFound` |
| 33778 | `106434774` | `PhysicianNotFound` |

### Categories written more than one way

**P25. Radiology under two names**

Count: `Radiologist` 1,140; `Radiology` 53.

One names the person, the other the field.

| Row in file | encounter_id | medical_specialty |
|---|---|---|
| 41279 | `127800120` | `Radiologist` |
| 590 | `4765758` | `Radiology` |
| 1004 | `7567170` | `Radiology` |

**P26. General surgery terms that may overlap**

Count: `Surgery-General` 3,099; `Surgeon` 45; `SurgicalSpecialty` 33.

Whether these mean the same thing is UNDOCUMENTED.

| Row in file | encounter_id | medical_specialty |
|---|---|---|
| 29 | `248916` | `Surgery-General` |
| 19069 | `68293890` | `Surgeon` |
| 39867 | `123929574` | `SurgicalSpecialty` |

**P27. Obstetrics and gynecology under several names**

Count: `ObstetricsandGynecology` 671; `Gynecology` 58; `Obstetrics` 19; `Obsterics&Gynecology-GynecologicOnco` 25.

The last one is also misspelled ("Obsterics"). Whether the others should be combined is a decision, not an error.

| Row in file | encounter_id | medical_specialty |
|---|---|---|
| 200 | `2638410` | `ObstetricsandGynecology` |
| 2184 | `14176182` | `Gynecology` |
| 37717 | `117054204` | `Obstetrics` |

**P28. Endocrinology under two names**

Count: `Endocrinology` 120; `Endocrinology-Metabolism` 8.

Whether these mean the same thing is UNDOCUMENTED.

| Row in file | encounter_id | medical_specialty |
|---|---|---|
| 320 | `3247932` | `Endocrinology` |
| 91567 | `310837316` | `Endocrinology-Metabolism` |
| 400 | `3712704` | `Endocrinology` |

**P29. Cardiovascular and thoracic surgery labels that overlap**

Count: `Surgery-Cardiovascular/Thoracic` 652; `Surgery-Cardiovascular` 98; `Surgery-Thoracic` 109.

The first label combines the other two.

| Row in file | encounter_id | medical_specialty |
|---|---|---|
| 119 | `1968528` | `Surgery-Cardiovascular/Thoracic` |
| 25887 | `85863132` | `Surgery-Cardiovascular` |
| 2614 | `16936944` | `Surgery-Thoracic` |

### Columns stored as the wrong type

**P30. Category codes stored as numbers**

Count: 3 columns, all 101,766 rows: `admission_type_id`, `discharge_disposition_id`, `admission_source_id`.

The numbers are labels, so averages of them mean nothing. `IDS_mapping.csv` gives their meanings.

| Row in file | encounter_id | admission_type_id | discharge_disposition_id | admission_source_id |
|---|---|---|---|---|
| 2 | `2278392` | `6` | `25` | `1` |
| 3 | `149190` | `1` | `1` | `7` |
| 4 | `64410` | `1` | `1` | `7` |

**P31. Identifiers stored as numbers**

Count: 2 columns, all 101,766 rows: `encounter_id`, `patient_nbr`.

They are labels, not quantities.

| Row in file | encounter_id | patient_nbr |
|---|---|---|
| 2 | `2278392` | `8222157` |
| 3 | `149190` | `55629189` |
| 4 | `64410` | `86047875` |

**P32. Weight is a number in the dictionary but a text range in the file**

Count: 3,197 rows with a weight.

Table 1 of the paper calls it numeric; the UCI page calls it categorical.

| Row in file | encounter_id | weight | age |
|---|---|---|---|
| 1104 | `8042082` | `[75-100)` | `[50-60)` |
| 1110 | `8057670` | `[50-75)` | `[80-90)` |
| 1134 | `8235036` | `[0-25)` | `[60-70)` |

**P33. Diagnosis codes that have lost their leading zeros**

Count: 5,732 codes in 5,567 rows (`diag_1` 2,646; `diag_2` 1,560; `diag_3` 1,526).

ICD-9 codes have three digits before the decimal point, so `8` stands for 008. This suggests the codes were once handled as numbers.

| Row in file | encounter_id | diag_1 | diag_2 | diag_3 |
|---|---|---|---|---|
| 5 | `500364` | `8` | `250.43` | `403` |
| 10 | `12522` | `398` | `427` | `38` |
| 40 | `358776` | `998` | `41` | `414` |

**P34. Diagnosis codes with decimals, although the dictionary says three digits**

Count: 20,848 codes in 20,166 rows; 20,847 are diabetes codes (250.xx).

| Row in file | encounter_id | diag_1 | diag_2 | diag_3 |
|---|---|---|---|---|
| 2 | `2278392` | `250.83` | `?` | `?` |
| 3 | `149190` | `276` | `250.01` | `255` |
| 5 | `500364` | `8` | `250.43` | `403` |

### Columns and values the data dictionary does not explain

**P35. `citoglipton` is not in the dictionary**

Count: 1 column; all 101,766 rows are `No`.

The paper lists "sitagliptin" in that position. Whether they are the same drug is UNDOCUMENTED.

| Row in file | encounter_id | citoglipton |
|---|---|---|
| 2 | `2278392` | `No` |
| 3 | `149190` | `No` |
| 4 | `64410` | `No` |

**P36. `payer_code` abbreviations are not defined**

Count: 17 codes in 61,510 rows: `MC` 32,439; `HM` 6,274; `SP` 5,007; `BC` 4,655; `MD` 3,532; `CP` 2,533; `UN` 2,448; `CM` 1,937; `OG` 1,033; `PO` 592; `DM` 549; `CH` 146; `WC` 135; `OT` 95; `MP` 79; `SI` 55; `FR` 1.

The dictionary gives examples of payers but no list matching codes to names.

| Row in file | encounter_id | payer_code |
|---|---|---|
| 20448 | `72091308` | `MC` |
| 20739 | `72848634` | `MC` |
| 20826 | `73062156` | `MC` |

**P37. `medical_specialty` labels with no explanation**

Count: `DCPTEAM` 6; `OutreachServices` 12; `Resident` 2; `Speech` 1.

The dictionary does not list the specialties.

| Row in file | encounter_id | medical_specialty |
|---|---|---|
| 92039 | `316754486` | `DCPTEAM` |
| 47543 | `146018166` | `OutreachServices` |
| 95601 | `363787034` | `Resident` |

**P38. `readmitted` does not say where exactly 30 days belongs**

Count: 46,902 rows marked `<30` or `>30`.

The dictionary defines `<30` as less than 30 days and `>30` as more than 30.

| Row in file | encounter_id | readmitted |
|---|---|---|
| 3 | `149190` | `>30` |
| 7 | `35754` | `>30` |
| 9 | `63768` | `>30` |

**P39. Drug columns with one value only**

Count: 2 columns: `examide`, `citoglipton`; all 101,766 rows are `No`.

They carry no information. Listed here because the dictionary does not mention it.

| Row in file | encounter_id | examide | citoglipton |
|---|---|---|---|
| 2 | `2278392` | `No` | `No` |
| 3 | `149190` | `No` | `No` |
| 4 | `64410` | `No` | `No` |

**P40. Drugs used in fewer than 100 encounters**

Count: 10 columns: `chlorpropamide` 86; `acetohexamide` 1; `tolbutamide` 23; `miglitol` 38; `troglitazone` 3; `tolazamide` 39; `glipizide-metformin` 13; `glimepiride-pioglitazone` 1; `metformin-rosiglitazone` 2; `metformin-pioglitazone` 1.

The cut-off of 100 encounters is the audit's own.

| Row in file | encounter_id | chlorpropamide | acetohexamide | tolbutamide | miglitol | troglitazone | tolazamide | glipizide-metformin | glimepiride-pioglitazone | metformin-rosiglitazone | metformin-pioglitazone |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 63 | `679722` | `No` | `No` | `No` | `No` | `Steady` | `No` | `No` | `No` | `No` | `No` |
| 65 | `685086` | `No` | `No` | `No` | `No` | `Steady` | `No` | `No` | `No` | `No` | `No` |
| 101 | `1260216` | `No` | `No` | `Steady` | `No` | `No` | `No` | `No` | `No` | `No` | `No` |

**Distinct values stated in the dictionary and found in the file**

This concerns whole columns, so there are no example rows.

| Column | Distinct values stated | Distinct values in file (without `?`) |
|---|---|---|
| `admission_type_id` | 9 | 8 |
| `discharge_disposition_id` | 29 | 26 |
| `admission_source_id` | 21 | 17 |
| `payer_code` | 23 | 17 |
| `medical_specialty` | 84 | 72 |
| `diag_1` | 848 | 716 |
| `diag_2` | 923 | 748 |
| `diag_3` | 954 | 789 |

## 4. Checks that found nothing

| Check | Rows found |
|---|---|
| `encounter_id` values that repeat | 0 |
| Rows that are identical in every column | 0 |
| Rows identical in everything except `encounter_id` | 0 |
| Blank cells, or values with extra spaces | 0 |
| Negative values in numeric columns | 0 |
| Stays outside the stated 1 to 14 days | 0 |
| Rows with no lab tests or no medications (the dictionary says every row has both) | 0 |
| Category labels that differ only in capital letters, spaces or punctuation (columns with up to 100 values) | 0 |
| Id codes missing from `IDS_mapping.csv` | 0 |
| `diabetesMed` disagreeing with the drug columns | 0 |
| Dosage went up or down but `change` is `No` | 0 |
| More diabetes drugs than `num_medications` | 0 |
| Fewer diagnoses counted than shown | 0 |
| Male patients with a pregnancy code (630-679) | 0 |
| Male patients with a code for female organs (179-184, 614-629) | 0 |
| Female patients with a code for male organs (185-187, 600-608) | 0 |
| Patients who died but are marked readmitted | 0 |

The sex-specific code ranges come from ICD-9, not from the project's dictionary.

