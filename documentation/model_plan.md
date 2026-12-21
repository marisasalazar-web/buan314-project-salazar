# Model plan

## Regression problem: expectations before fitting

*Written 2026-12-20 by Marisa, before any model was fitted. Saved exactly as written; the age_band line was supplied later the same day, still before fitting.*

Numeric target: procedures (number of procedures other than lab tests during the stay; units: procedures).

Predictors chosen: diagnosis_group, admission_type, age_band, prior_inpatient_visits, prior_outpatient_visits, and prior_emergency_visits.

Reference categories: diagnosis_group = Other; admission_type = Emergency; age_band = [40-50).

Expected direction for each predictor:

- diagnosis_group: Positive for surgical/procedural groups (such as Neoplasms, Circulatory, Musculoskeletal, and Injury) and negative for medical-management groups (such as Respiratory and Diabetes) relative to the reference category, because procedures vary heavily by primary diagnosis.
- admission_type: Positive for Elective and Urgent stays relative to Emergency stays, because planned admissions are more likely to involve scheduled procedures.
- age_band: Compared with [40-50), I expect younger age bands ([0-10) through [30-40)) and the oldest age bands ([80-90) and [90-100)) to average fewer non-lab procedures, while [50-60) and [60-70) average slightly more and [70-80) is close to [40-50).
- prior_inpatient_visits: Negative or near zero, because patients with frequent prior inpatient visits may be admitted more for ongoing medical management than for new procedures.
- prior_outpatient_visits: Near zero, because outpatient visits are barely correlated with procedure counts (r ≈ −0.02).
- prior_emergency_visits: Negative or near zero, because emergency-heavy histories likely align more with unplanned medical admissions than procedural stays.

## Classification problem: expectations before fitting

*Written 2026-12-20 by Marisa, before the classification model was fitted. Saved exactly as written.*

Yes/no target: not_home (1 = not discharged home, any discharge code other than 1, home with home health counted as not home; 0 = discharged home).

* Predictors: `age_band`, `diagnosis_group`, `admission_type`, `prior_inpatient_visits`, `prior_outpatient_visits`, `prior_emergency_visits`
* Reference categories:
   * `age_band`: `[40-50)`
   * `diagnosis_group`: `Circulatory`
   * `admission_type`: `Emergency`
* Expected directions:
   * `age_band`: Positive and rising sharply for older age bands (`[50-60)` through `[90-100)`) and negative for younger bands (`[0-10)` through `[30-40)`) relative to `[40-50)`, because non-home discharge rates climbed steeply with age in exploration.
   * `diagnosis_group`: Strongly positive for `Injury` and `Musculoskeletal` and negative for `Digestive` and `Respiratory` relative to `Circulatory`, matching the large group differences seen in exploration (over 56% not home vs. 21.5%–31.7%).
   * `admission_type`: Slightly negative for `Elective` and `Urgent` and positive for `Not recorded` relative to `Emergency`, reflecting the non-home discharge rates seen in exploration.
   * `prior_inpatient_visits`: Positive, because patients with prior-year inpatient visits had a higher non-home discharge rate (41.0% vs. 33.1%) and a slight positive correlation (`r = 0.047`).
   * `prior_outpatient_visits`: Slightly positive or near zero, because outpatient visits had a weak positive correlation with `not_home` (`r = 0.043`).
   * `prior_emergency_visits`: Near zero, because emergency-visit counts showed almost no linear correlation with `not_home` (`r = 0.005`).

## Interpretation of both models after fitting

*Written by Marisa on 2026-12-20, after both models were fitted; revised the same day to fix problems found when it was checked against the estimates (`output/tables/r01_procedures_estimates.csv`, `r02_procedures_fit.csv`, `c01_not_home_estimates.csv`, `c02_not_home_fit.csv`).*

The procedures model explains 16.8% of the variation in procedures (R² = 0.168), and its typical prediction error is 1.59 procedures (RMSE), compared with 1.75 procedures when predicting the 1.41 average for every patient. Holding the other predictors fixed, Circulatory stays average 1.24 more procedures than stays in the Other group, and Elective admissions 0.94 more than Emergency admissions; Circulatory (+1.24) and Neoplasms (+1.04) show the largest differences among diagnosis groups, and Elective the largest among admission types. The not-home model explains 14.7% of the variation (R² = 0.147); holding the other predictors fixed, the probability of not being discharged home is 24 to 55 percentage points higher for patients aged 70+ than for ages 40–49 and 24 to 29 percentage points higher for Injury and Musculoskeletal stays than for Circulatory stays. These are associations in these data, not effects of belonging to a group, and both models were evaluated on the same 67,169 rows used to fit them and may predict new patients less well.
