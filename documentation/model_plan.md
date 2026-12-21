# Model plan

## Regression problem: expectations before fitting

*Written 2026-12-20 by Marisa, before any model was fitted. Saved exactly as written.*

Numeric target: procedures (number of procedures other than lab tests during the stay; units: procedures).

Predictors chosen: diagnosis_group, admission_type, age_band, prior_inpatient_visits, prior_outpatient_visits, and prior_emergency_visits.

Reference categories: diagnosis_group = Other; admission_type = Emergency; age_band = [40-50).

Expected direction for each predictor:

- diagnosis_group: Positive for surgical/procedural groups (such as Neoplasms, Circulatory, Musculoskeletal, and Injury) and negative for medical-management groups (such as Respiratory and Diabetes) relative to the reference category, because procedures vary heavily by primary diagnosis.
- admission_type: Positive for Elective and Urgent stays relative to Emergency stays, because planned admissions are more likely to involve scheduled procedures.
- age_band: [REWRITE RELATIVE TO [40-50)]
- prior_inpatient_visits: Negative or near zero, because patients with frequent prior inpatient visits may be admitted more for ongoing medical management than for new procedures.
- prior_outpatient_visits: Near zero, because outpatient visits are barely correlated with procedure counts (r ≈ −0.02).
- prior_emergency_visits: Negative or near zero, because emergency-heavy histories likely align more with unplanned medical admissions than procedural stays.
