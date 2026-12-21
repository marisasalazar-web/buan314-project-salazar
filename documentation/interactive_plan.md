# Interactive report plan (docs/index.html)

Written 2026-12-20. Status: every view below is drawn in `docs/index.html`.

Figure numbers here are the exploration plan's. Both reports number figures in order of appearance: plan Figure 4 = report Figure 1, 5 = 2, 11 = 3, 8 = 4, 10 = 5, 12 = 6, 9 = 7. Report Figures 8, 9 and 10 (the model figures) were added after this plan and are static: they answer no numbered sub-question, and their data are patients counted by predicted value in steps of 0.02 (1,009 and 63 records). On a phone and with a keyboard, the hover views also work by tap and arrow keys.

The page rebuilds each report figure in its own CSS and JavaScript (no image files, no libraries from the web), with the project's colors from `output/figure_style.css`. Every view reads summary tables only. No view uses `patient_id` or `encounter_id`, and no table listed here contains them.

Reader: a hospital care-coordination director.

**Note on the interactions.** The prompt names one tested interaction (hover on Figure 12). The other two were left as a placeholder ("[ADD YOUR OTHER TWO ...]"). This plan used the two examples given in that placeholder: switching diagnosis groups on and off in Figure 10, and hover for exact values and n in Figure 11. On 2026-12-20 Marisa changed Figure 10 to hover for each point's n.

## Views

| View | Sub-question it serves | Static or interactive | What the reader can do | What changes on screen | Data it needs (data points) |
|---|---|---|---|---|---|
| Figure 4: average procedures by diagnosis group (ranked dot plot) | 4. Which diagnosis groups have the most and fewest procedures per stay? | Static | Read it | Nothing | `output/tables/q04_procedures_by_diagnosis.csv`: 9 groups + all patients = 10 rows; columns group, patients, mean (10) |
| Figure 5: share not home by diagnosis group (bar chart) | 5. Which diagnosis groups have the highest and lowest share not discharged home? | Static | Read it | Nothing | `output/tables/q05_not_home_by_diagnosis.csv`: 10 rows; columns group, patients, count not home, share (10) |
| Figure 8: share not home by age band (line with points) | 8. How does the share not discharged home change from one age band to the next? | Static | Read it | Nothing | `output/tables/q08_not_home_by_age.csv`: 10 bands + all patients = 11 rows; columns band, patients, count not home, share (11) |
| Figure 9: correlation heat map | 9. Do patients with more procedures also tend not to go home, and how do both outcomes move with age and prior-year visits? | Static | Read it | Nothing | `output/tables/q09e_correlation_matrix_all_numeric.csv`: 7 × 7 matrix plus the row count (49) |
| Figure 10: share not home by age, one panel per diagnosis group | 10. Does the age pattern in not going home hold within every diagnosis group, or only overall? | Interactive | Hover over (or tap) a point in any panel; the page opens looking like the report figure | A tooltip shows diagnosis group, age band, patients, count and share not home; points with 30 to 99 patients are marked as small groups in the tooltip; the point gets an outline | `output/tables/q10_not_home_by_diagnosis_and_age.csv`: 90 rows (86 with patients, 4 empty); columns group, band, patients, count not home, share, under-30 flag (90). Cells under 30 stay undrawn, as in the report |
| Figure 11: average procedures by diagnosis group and admission type (dot plot) | 11. Do the differences in procedures between diagnosis groups hold within each admission type? | Interactive | Hover over (or tap) a dot | A tooltip shows diagnosis group, admission type, patients, average and median procedures, and the difference from the all-patient average (1.41) | `output/tables/q11_procedures_by_diagnosis_and_type.csv`: 36 rows; columns group, type, patients, mean, median (36). Row order from q04 (9) |
| Figure 12: both outcomes, diagnosis group × admission type (bubble scatter) | 12. Which incoming groups are above the overall average on both procedures per stay and share not discharged home? | Interactive | Hover over (or tap) a point | A tooltip names the point (diagnosis group and admission type) and shows patients, average procedures, share not home and whether it is above both averages; the point gets an outline | `output/tables/q12b_both_outcomes_diagnosis_and_type.csv`: 36 rows; columns group, type, patients, mean, count not home, share, above-both flag (36). Reference lines from the "All" rows of q04 and q05 (2) |
| Explorer: outcomes by age for a chosen incoming group | 12 (which incoming groups need discharge-planning review), with 8 and 10 (the age pattern) | Interactive | Two drop-down controls (details below) | The chart and the summary numbers and table below it all redraw for the chosen group | `explorer` in the data block of `docs/index.html` (details below): 324 rows (2,916 numbers) |

## Explorer

**Controls**
1. **Diagnosis group.** A drop-down with "All groups" plus the 9 groups. Starting value: All groups.
2. **Admission type.** A drop-down with "All types" plus Emergency, Urgent, Elective and Not recorded. Starting value: All types.

**What updates**
- **Chart:** share not discharged home by age band for the chosen group, as a line with points, with the all-patient line at 34.0%. Bands with fewer than 30 patients are left out and named under the chart.
- **Summary numbers:** patients in the chosen group; average procedures per stay; share not discharged home (with its count); each compared with all patients (1.41 and 34.0%); and whether the group is above both averages.
- **Summary table:** one row per age band: patients, average procedures, count and share not home, and a mark where the band has fewer than 30 patients.

At the starting values (All groups, All types) the numbers equal the whole data: 67,169 patients, 1.41 procedures, 22,857 (34.0%) not home, and the chart equals Figure 8.

**Data it needs.** Made 2026-12-20 by `scripts/13_interactive_data.R` and saved in the data block of `docs/index.html`, which holds the data for every view: one row for every diagnosis group × admission type × age band that has patients, with patients, count not home, and the number of patients with 0, 1, 2, 3, 4, 5 and 6 procedures. That is 324 of the 360 possible cells (36 are empty) and 9 numbers per row, so 2,916 numbers, under the 5,000 limit. The page adds rows up for any choice, so every average and share is exact, and the median can be found from the procedure counts. It summarizes the processed data and changes no rows or columns of it.

**What the summary loses.**
- Individual patients: only counts per cell are kept, so the page cannot show single stays or link to any patient.
- The other variables: gender, admission source, prior-year visits and race are not in the table, so the explorer cannot filter on them.
- Small cells: 95 of the 324 cells have fewer than 30 patients (894 patients in all). They are kept so totals add up, but any band under 30 in the chosen group is left out of the chart and marked in the table. 15 of these cells hold a single patient; Marisa decided on 2026-12-20 to keep them.

## Why each interaction, and where it may not be needed

| View | Reason for the interaction (one sentence) | Could it be shown as well without it? |
|---|---|---|
| Figure 12 | Hover names each of the 36 points, so the reader can tell which 11 groups the title counts without decoding nine colors and four shapes from the legend. | No. Labels on all 36 points would overlap, and the review found that the points can't be identified as drawn. |
| Figure 10 | Hover shows the number of patients behind each point, so the reader can see which points rest on small groups (10 drawn cells have only 31 to 90 patients) instead of trusting them all equally. | **Flag: partly.** Printing n beside all 72 drawn points would crowd the panels, but the small groups alone could be marked in the static figure (for example a hollow point); hover is still the only way to see every point's n. |
| Figure 11 | Hover gives the exact average and the number of patients behind each dot, which the static figure leaves out. | **Flag: partly.** The same numbers could be shown nearly as well in a small table under the chart, since there are only 36 values. |
| Explorer | The two controls let the director pick any incoming group by diagnosis and admission type and see its age pattern and both outcomes against the averages at once. | No. The 36 combinations, each with 10 age bands, would need 36 charts or a 360-row table. |

## Coverage check

The report has seven figures: 4, 5, 8, 9, 10, 11 and 12. Each has one row in the views table above, plus the explorer. None is missing.

Course needs: at least three interactive views (this plan has four: Figures 10, 11 and 12 and the explorer), and one explorer whose two controls change both a chart and a summary (diagnosis group and admission type change the chart, the summary numbers and the table).
