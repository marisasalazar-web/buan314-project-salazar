# Planning at Admission: Procedure Demand and Non-Home Discharges Among Diabetic Inpatients

**Author:** Marisa Salazar · BUAN 314-370 · University of San Diego

| Deliverable | Link |
|---|---|
| Static report (PDF) | [report/BUAN314_report_overleaf.pdf](report/BUAN314_report_overleaf.pdf) (compiled in Overleaf). LaTeX source: `report/static/main.tex` |
| Interactive report | https://marisasalazar-web.github.io/buan314-project-salazar/ (the file `docs/index.html`, served by GitHub Pages) |
| Proposal | [documentation/proposal.md](documentation/proposal.md) |
| Postmortem | [documentation/postmortem.md](documentation/postmortem.md) |

## Problem statements

**1. Descriptive.** For the care-coordination director, across diabetic patients' first hospital stays at 130 US hospitals from 1999 to 2008, how do the average number of non-lab procedures per stay and the share of patients not discharged home (where home health counts as not home) vary by primary diagnosis group, admission type, and age band? Knowing which incoming groups have both heavier procedure volume and higher non-home discharge rates lets the director decide which patients require discharge-planning review at admission.

**2. Predictive.** At admission, for each diabetic patient's first hospital stay at 130 US hospitals from 1999 to 2008, the care-coordination director needs two estimates built from age band, gender, admission type, admission source, prior-year outpatient, emergency, and inpatient visit counts, and primary diagnosis group (with race reserved for descriptive comparisons only):

* Number of non-lab procedures during the stay, and
* Likelihood of not being discharged home (counting home health services as not home).

Receiving both estimates at arrival lets the director flag complex stays needing extra coordination and prioritize early discharge-planning referrals for patients least likely to return home independently.

**3. Prescriptive.** Given each incoming diabetic patient's predicted likelihood of not being discharged home, which patients should the care-coordination director assign to early discharge-planning referrals at admission to maximize the number of referred patients who ultimately leave to a non-home setting, subject to a fixed daily cap on case-manager referral slots?

## Data

- **Source:** *Diabetes 130-US Hospitals for Years 1999–2008*, UCI Machine Learning Repository. Creators: John Clore, Krzysztof Cios, Jon DeShazo, Beata Strack. Landing page: https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008
- **Citation:** Clore, J., Cios, K., DeShazo, J., & Strack, B. (2014). Diabetes 130-US Hospitals for Years 1999-2008 [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5230J
- **License:** Creative Commons Attribution 4.0 International (CC BY 4.0).
- **How to obtain it:** nothing to do. The two raw files (`diabetic_data.csv`, `IDS_mapping.csv`) are in `data/raw`, and `scripts/01_download_data.R` checks their MD5 fingerprints. If they are missing, the same script downloads the zip from https://archive.ics.uci.edu/static/public/296/diabetes+130-us+hospitals+for+years+1999-2008.zip and checks the fingerprints again. That download step has not been tested, because the files were always present. Full details: [documentation/data_provenance.md](documentation/data_provenance.md).
- **Analysis rows:** 67,169, one per patient's first stay, after the approved exclusions listed in [documentation/wrangling_log.md](documentation/wrangling_log.md).

## Software needed

| Software | Version used | Notes |
|---|---|---|
| R | 4.6.1 | https://cran.r-project.org |
| RStudio Desktop | any recent version | Only used to open the project and run one command; the analysis does not depend on it. |
| R packages | ggplot2 4.0.3, ragg 1.5.2, renv 1.3.1, and their dependencies (24 packages in all) | Recorded with exact versions in `renv.lock`; installed in step 3 below. All other code uses base R. |

A plain-text list of every version, with how to restore them, is in [documentation/package_versions.txt](documentation/package_versions.txt) (written from `renv.lock` by `scripts/record_package_versions.R`). An internet connection is needed once, to install the packages.

## How to run everything

You need only R and RStudio installed.

1. **Get the project.** On the GitHub page, click **Code → Download ZIP** and unzip it (or clone the repository).
2. **Open it.** Double-click `buan314-project-salazar.Rproj`. RStudio opens in the project folder, and renv starts by itself; the first time, it may install renv.
3. **Install the recorded packages.** In the RStudio Console, type `renv::restore()` and answer `Y`. This installs the exact package versions in `renv.lock` into the project only. Some of these versions may have to be built from source, which needs developer tools: Xcode Command Line Tools on a Mac (run `xcode-select --install` in Terminal) or Rtools on Windows (https://cran.r-project.org/bin/windows/Rtools/). In a test on 2026-12-20, six packages (S7, vctrs, systemfonts, ggplot2, textshaping, ragg) were built this way on a Mac.
4. **Run the analysis.** In the Console, type `source("run_all.R")`. Each numbered script runs in order, in its own fresh R session, and a line appears as each one finishes. The run stops and names the script if anything fails.
5. **Check the result.** The last lines say "All 13 scripts finished" and list every file written. The same list is saved in `output/run_log.txt`. Tables are in `output/tables`, figures in `output/figures`.

**Expected run time:** about 35 seconds for step 4 (36.3 seconds on the author's Mac, Apple silicon, R 4.6.1, including R's start-up). Step 3 took 95 seconds in a fresh copy on the same Mac, including building six packages from source; it depends on your internet connection and computer.

Running everything again rewrites the outputs with the same results. The only differences are the creation dates stored inside the PDF figures, and the "Last verified" time in `documentation/data_provenance.md`. The files in `data/raw` are never changed.

## Folder map

| Folder or file | Contents |
|---|---|
| `run_all.R` | Master script: runs every numbered script in order |
| `buan314-project-salazar.Rproj` | RStudio project file; opens the project folder |
| `renv.lock`, `renv/`, `.Rprofile` | Recorded package versions and the renv setup that loads them |
| `data/raw` | Files exactly as downloaded (the data, its code mapping, the UCI page and the source paper); never edited |
| `data/processed` | The cleaned analysis data, as CSV and as RDS |
| `scripts` | Numbered R scripts, plus `figure_style.R`, the shared figure style |
| `output/tables` | Summary tables, model estimates and predictions |
| `output/figures` | Report figures, as PNG and PDF |
| `output/figure_style.css` | The figure colors, for the interactive report |
| `documentation` | Proposal, provenance, audit, cleaning plan, wrangling log, codebook, exploration plan, interactive plan, model plan, prompt log, postmortem |
| `report/static` | LaTeX source for Overleaf: `main.tex` (main file), `sections` (the text), `tables` and `numbers.tex` (written by script 12), `figures` (copies), `references.bib`. Compiled PDF to be added |
| `docs` | `index.html`, the interactive report: one hand-written file, with a data block written by script 13 |
| `presentation` | Slides and recording (to be added) |

## Script table

Times are from one run of `run_all.R` on 2026-12-20.

| Script | What it does | Reads | Writes | Time |
|---|---|---|---|---:|
| `01_download_data.R` | Checks the raw files' MD5 fingerprints and downloads them only if they are missing; records each file's size, checksum, rows and columns | `data/raw` | File-facts block of `documentation/data_provenance.md` | 1.5 s |
| `02_audit_raw_data.R` | Profiles every raw column and lists problems; report only, fixes nothing | `data/raw/diabetic_data.csv`, `IDS_mapping.csv` | `documentation/data_audit.md` | 7.2 s |
| `03_clean_data.R` | Carries out the approved cleaning plan step by step; stops before saving if any step's count differs from the plan | `data/raw/diabetic_data.csv`, `IDS_mapping.csv` | `data/processed/diabetes_first_stays.csv` and `.rds`; logged block of `documentation/wrangling_log.md` | 3.0 s |
| `04_validate_data.R` | Checks the processed data against the codebook and the wrangling log; stops if any test fails; writes nothing | `data/processed`, `data/raw/diabetic_data.csv`, `IDS_mapping.csv`, `documentation/codebook.md`, `documentation/wrangling_log.md` | nothing | 2.0 s |
| `05_explore.R` | Summary tables for exploration sub-questions 1 to 12, and the correlation heat map | `data/processed/diabetes_first_stays.rds`, `data/raw/IDS_mapping.csv`, `documentation/codebook.md` | `output/tables/q01a` … `q12c` (22 tables); `output/figures/q09e_correlation_heatmap` | 2.5 s |
| `06_check_figure_style.R` | Checks the figure colors under simulated color-vision deficiency and checks every color scale; stops if a check fails | `scripts/figure_style.R` | `output/tables/style_color_vision_pairs.csv`, `style_colors.csv`; `output/figures/style_sample`, `style_color_vision_check` | 2.2 s |
| `07_figures.R` | Report figures for sub-questions 4, 5, 8, 10, 11 and 12 | `data/processed/diabetes_first_stays.rds`, `documentation/codebook.md` | `output/figures/q04`, `q05`, `q08`, `q10`, `q11`, `q12` (PNG and PDF) | 3.8 s |
| `08_candidate_predictors.R` | Measures how each allowed predictor goes with each target and with each other; fits no model | `data/processed/diabetes_first_stays.rds` | `output/tables/m01_candidate_evidence.csv`, `m02_candidate_group_averages.csv`, `m03_candidate_pairs.csv` | 1.3 s |
| `09_regression_procedures.R` | Linear regression of procedures on the planned predictors, all rows; three rows worked by hand | `data/processed/diabetes_first_stays.rds` | `output/tables/r01_procedures_estimates.csv`, `r02_procedures_fit.csv`, `r03_procedures_equation.txt`; `output/figures/r01`, `r02` | 4.1 s |
| `10_classification_not_home.R` | Linear probability model of not going home, all rows; checks the target's coding; cutoff 0.5 | `data/processed/diabetes_first_stays.rds` | `output/tables/c01_not_home_estimates.csv`, `c02_not_home_fit.csv`, `c03_not_home_confusion.csv`, `c04_not_home_equation.txt`; `output/figures/c01` | 2.5 s |
| `11_case_predictions.R` | Refits both models, checks them against the saved estimates, and predicts three example cases | `data/processed/diabetes_first_stays.rds`, `output/tables/r01_…`, `c01_…` | `output/tables/p01_case_predictions.csv` | 1.2 s |
| `12_report_inputs.R` | Writes every number, equation and results table the LaTeX report uses, the codebook and wrangling-log appendix tables, and the figure copies; refits both models only to settle rounding; stops if a statement in the report does not match the results | `output/tables`, `output/figures`, `data/processed/diabetes_first_stays.rds`, `documentation` (codebook, wrangling log, provenance, proposal), `renv.lock`, `report/static/sections`, `references.bib` | `report/static/numbers.tex`, `report/static/tables`, `report/static/figures` | 1.5 s |
| `13_interactive_data.R` | Builds the group totals each view of the interactive report needs (refitting both planned models to count predictions) and writes them, with the numbers and tables its text uses, into the marked block of the page; records how in the wrangling log | `data/processed/diabetes_first_stays.rds`, `documentation/codebook.md`, `report/static/numbers.tex`, `report/static/tables`, saved model estimates in `output/tables` | the data block of `docs/index.html`; page-data block of `documentation/wrangling_log.md` | 1.4 s |
| `figure_style.R` | Shared figure colors, theme and save function; loaded by scripts 05, 06, 07, 09 and 10, not run on its own | none | `output/figure_style.css` | — |

## AI-use statement

I used Claude in the desktop app and Claude Code. They helped me work through all of the prompts in the course instructions and refine my project files from there. I also used Gemini to help me compare the code from Claude with my HTML report. I checked the data by comparing numbers with the saved tables, running the validation tests, and reviewing the figures.
