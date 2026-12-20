# Exploration plan

*Proposed 2026-12-20. Marisa's expectations were entered the same day, before any of the summaries in this plan were computed. "What I found" stays blank until then.*

Data: `data/processed/diabetes_first_stays.csv`, one row per patient's first stay. Variables are defined in [codebook.md](codebook.md).

## Sub-questions

| No. | Sub-question | Variables involved | Summary or comparison that would answer it | Chart form | What I expect | What I found |
|---:|---|---|---|---|---|---|
| | **One variable at a time** | | | | | |
| 1 | How many non-lab procedures do patients have per stay, and how uneven is the count? | `procedures` | Count and share of stays at each value from 0 to 6; mean, median, standard deviation and quartiles; share at the maximum of 6 | Bar chart, one bar per value | I expect most patients to have 0 or 1 non-lab procedure, with fewer patients at each higher count up to the cap at 6. | |
| 2 | What share of patients are not discharged home, and how much of that share is home health? | `not_home`, `discharge_code` | Count and share not home; the same patients split by destination; the share again if home health counted as home | Single stacked bar, split by destination | I expect roughly one-third of diabetic patients to be discharged somewhere other than home, with most leaving to home independently. | |
| 3 | How many patients are in each diagnosis group, admission type and age band? | `diagnosis_group`, `admission_type`, `age_band` | Count and share of patients in each group, including "Not recorded" admission type; flag groups under 30 patients | Three bar charts side by side | I expect circulatory diagnoses to be the largest primary-diagnosis group, followed by respiratory and diabetes-related stays. | |
| | **Two variables at a time** | | | | | |
| 4 | Which diagnosis groups have the most and fewest procedures per stay? | `procedures`, `diagnosis_group` | Mean, median, quartiles and count per group; difference from the overall mean | Ranked dot plot of means, with a line at the overall mean | I expect circulatory patients to average the most non-lab procedures per stay, while respiratory and diabetes patients average fewer. | |
| 5 | Which diagnosis groups have the highest and lowest share not discharged home? | `not_home`, `diagnosis_group` | Share not home and count per group; difference from the overall share in percentage points | Ranked bar chart, with a line at the overall share | I expect injury and musculoskeletal patients to have the highest rates of not being discharged home because they more often need rehab or home health care. | |
| 6 | How do procedures per stay and the share not discharged home differ by admission type? | `procedures`, `not_home`, `admission_type` | Mean and median procedures, share not home and count per type; overall figures with and without "Not recorded" | Two bar charts side by side, one per outcome | I expect elective admissions to average more procedures per stay than emergency admissions, since planned stays are often scheduled for specific interventions. I expect emergency and urgent admissions to have higher non-home discharge rates than elective admissions because patients arriving unexpectedly are less likely to have home support ready. | |
| 7 | Do procedures per stay rise or fall with age? | `procedures`, `age_band`, `age_midpoint` | Mean, median and count per age band; correlation between `procedures` and `age_midpoint` | Line chart of the mean across age bands, with points sized by patients | I expect older age bands to have much higher rates of not being discharged home, while procedure counts stay fairly flat or peak in late middle age. | |
| 8 | How does the share not discharged home change from one age band to the next? | `not_home`, `age_band` | Share not home and count per band; change from the band before, in percentage points | Line chart across age bands | I expect older age bands to have much higher rates of not being discharged home, while procedure counts stay fairly flat or peak in late middle age. | |
| 9 | Do patients with more procedures also tend not to go home, and how do both outcomes move with age and prior-year visits? | `procedures`, `not_home`, `age_midpoint`, `prior_outpatient_visits`, `prior_emergency_visits`, `prior_inpatient_visits` | Correlation matrix with its count; share not home at each procedure count; correlations again without stays that have more than 10 prior visits of one kind | Heat map of the correlation matrix | I expect patients with more prior-year inpatient or emergency visits to be discharged somewhere other than home more often than patients with zero prior visits. | |
| | **Three variables at a time** | | | | | |
| 10 | Does the age pattern in not going home hold within every diagnosis group, or only overall? | `not_home`, `age_band`, `diagnosis_group` | Share not home and count for each age band within each diagnosis group; flag cells under 30 patients | Small line charts, one per diagnosis group | I expect the jump in non-home discharges among older patients to appear across every diagnosis group, with the steepest climb in injury and circulatory stays. | |
| 11 | Do the differences in procedures between diagnosis groups hold within each admission type? | `procedures`, `diagnosis_group`, `admission_type` | Mean procedures and count for each diagnosis group within each admission type; flag cells under 30 patients | Heat map, diagnosis group by admission type | I expect elective circulatory stays to average the highest procedure counts of any diagnosis-and-admission-type combination. | |
| 12 | Which incoming groups are above the overall average on both procedures per stay and share not discharged home? | `procedures`, `not_home`, `diagnosis_group`, `admission_type`, `age_band` | Mean procedures, share not home and count for every diagnosis group, admission type and age band, then for each diagnosis group within each admission type and within each age band; mark groups above both overall figures; flag groups under 30 patients | Scatter plots, one point per group sized by patients, with lines at the two overall figures; one panel for each way of grouping | I expect only a handful of incoming groups—especially older patients with circulatory or injury diagnoses—to sit above the overall average on both non-lab procedures and non-home discharges. | |

## Part of the problem statement each one serves

| No. | Words in the problem statement | How it serves them |
|---:|---|---|
| 1 | "average number of non-lab procedures per stay" | Shows what that average summarizes, and whether an average is a fair summary |
| 2 | "share of patients not discharged home (where home health counts as not home)" | Gives the overall share and shows how much depends on the home health rule |
| 3 | "diabetic patients' first hospital stays"; "primary diagnosis group, admission type, and age band" | Shows how many patients stand behind each comparison |
| 4 | "average number of non-lab procedures per stay ... vary by primary diagnosis group" | Compares the first outcome across the first driver |
| 5 | "share of patients not discharged home ... vary by primary diagnosis group" | Compares the second outcome across the first driver |
| 6 | "vary by ... admission type" | Compares both outcomes across the second driver |
| 7 | "average number of non-lab procedures per stay ... vary by ... age band" | Compares the first outcome across the third driver |
| 8 | "share of patients not discharged home ... vary by ... age band" | Compares the second outcome across the third driver |
| 9 | "both heavier procedure volume and higher non-home discharge rates" | Tests whether the two outcomes go together for individual patients. The prior-year visits in this question serve the predictive statement that follows, not the descriptive statement directly |
| 10 | "share of patients not discharged home ... vary by primary diagnosis group ... and age band" | Checks one driver's pattern within another |
| 11 | "average number of non-lab procedures per stay ... vary by primary diagnosis group, admission type" | Checks one driver's pattern within another |
| 12 | "which incoming groups have both heavier procedure volume and higher non-home discharge rates"; "which patients require discharge-planning review at admission" | Produces the list of groups the director would act on |

## What this plan cannot cover

- **Time:** the statement says "from 1999 to 2008", but the file has no date or year, so no change over time can be shown.
- **Place:** the statement says "at 130 US hospitals", but the file has no hospital or region, so hospitals cannot be compared.

Both phrases describe where the data come from. They belong in the report's scope and limitations.

## Decisions

- **Question 12:** "heavier" and "higher" mean above the overall average for all patients. Decided by Marisa on 2026-12-20; the statement itself does not set a cut-off. Diagnosis group by age band was added at Marisa's request, because the expectation is about older patients with particular diagnoses.
- **Question 9:** kept as a bridge between this exploration and the predictive problem statement, which uses prior-year outpatient, emergency and inpatient visits.
- **Expectations for questions 6 to 8:** Marisa's list numbered these differently. Question 6 holds two of the expectations, one per outcome. Questions 7 and 8 share one expectation that covers both outcomes by age.

## Choices for you to confirm

- **Race, gender and admission source** are left out because the statement does not mention them.
