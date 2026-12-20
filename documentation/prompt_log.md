# Prompt log

Entries for 2026-12-20 were written by the assistant (Claude, in the Claude desktop app) from the conversation in which they happened; prompts are quoted as written.

| Date | My prompt | What the assistant did | Files changed |
|---|---|---|---|
| 2026-12-20 | "how are these data sets" (uploaded CDC BRFSS 2015 diabetes indicators zip and UCI Diabetes 130-US Hospitals zip) | Profiled both files and screened correlations. CDC: 253,680 rows but mostly 0/1 flags, a Kaggle re-upload, survey weights removed. Hospital: 101,766 encounters, 8 numeric counts, primary UCI source. Recommended the hospital data. | none |
| 2026-12-20 | "yes" (run the viability scorecard) | Checked the UCI page for license and provenance; recomputed after removing deaths and keeping first encounters (70,439 rows). Found readmission correlation drops from 0.22 to 0.14 on first encounters. | viability_scorecard_diabetes130.md |
| 2026-12-20 | "let's keep first ecounters and switch the yes/no target to 'not discharged home'" | Tested definitions of "home"; found days in hospital can't be predicted at admission (R² 0.036). I chose: home = code 1 only, drop unknown codes; change the numeric target. | none |
| 2026-12-20 | "number of procedures" | Screened numeric targets against admission-time predictors; procedures R² 0.16 (circulatory diagnosis r = 0.26). Updated scorecard to Go; noted procedures appear capped at 6. | viability_scorecard_diabetes130.md |
| 2026-12-20 | Three drafts of my problem statements | Critiqued against the five parts (Prompt 1.4): 15 problems, then 7, then 0 required. | none |
| 2026-12-20 | "how can i save the documentation/proposal.md ?" | Combined my final statements and the scorecard into documentation/proposal.md. | documentation/proposal.md |
| 2026-12-20 | "using R" | Built the Part 3 skeleton: folder layout, README, CLAUDE.md, .gitignore, documentation files with headings. | all of the above |
| 2026-12-20 | "Planning at Admission: Procedure Demand and Non-Home Discharges Among Diabetic Inpatients. name: Marisa Salazar" | Filled in the project title and author name in the README. | README.md |
| 2026-12-20 | Prompt 3.2 (put the folder under Git, create public repository buan314-project-salazar, push) | Checked for files over 50 MB (none); started Git and made the first commit. GitHub sign-in was blocked from the desktop app's workspace, so the repository was not created or pushed; to be finished in Claude Code on my Mac. | documentation/prompt_log.md |
| 2026-12-20 | "Keep BUAN_314_370_PROJECT_INSTRUCTIONS (2).html out of the repository by adding it to .gitignore" | Added the course instructions file to .gitignore so the instructor's material is not published. | .gitignore, documentation/prompt_log.md |
| 2026-12-20 | "This folder is already under Git with two commits, and nothing is uncommitted. My GitHub username is marisasalazar-web. Create a public repository on my account named buan314-project-salazar and push the main branch to it. If my computer is not signed in to GitHub, walk me through signing in one step at a time and wait for me after each step. Tell me what you are about to create on GitHub and wait for my yes. Then give me the repository's web address and confirm that GitHub holds the same latest commit as my computer (3e10282)." (then "Yes, go ahead" and "done") | Installed GitHub's command-line tool (gh 2.108.0) outside the project; I signed in through the browser. Created the public repository and pushed main. GitHub and my computer matched at 7a8a841, one commit newer than 3e10282, which is included. | documentation/prompt_log.md |
| 2026-12-20 | "here is the dataset. also for the project, a presentation is no longer required" (uploaded the UCI zip) | Placed diabetic_data.csv and IDS_mapping.csv in data/raw unchanged (checksums match the earlier upload); wrote scripts/01_download_data.R (download from UCI, verify MD5, record file facts), not yet run because the assistant's workspace has no R and cannot reach UCI; filled in data_provenance.md with 5 fields marked UNVERIFIED. Removed the presentation from the README deliverables and the postmortem task list. | data/raw/diabetic_data.csv, data/raw/IDS_mapping.csv, scripts/01_download_data.R, documentation/data_provenance.md, README.md, documentation/postmortem.md |

## Part 2 loops

| What I tried | Why it failed | What I changed |
|---|---|---|
| CDC BRFSS 2015 diabetes health indicators | Re-upload of a weighted survey with weights removed; only 3 truly numeric variables; no decision-maker or lever | Switched to UCI Diabetes 130-US Hospitals |
| Yes/no target: readmitted (first encounters only) | Strongest correlation 0.14, below the 0.2 bar | Yes/no target: not discharged home (age r = 0.30) |
| Numeric target: days in hospital, predicted at admission | Admission-time information explains 3.6%; strongest correlation 0.13 | Numeric target: number of procedures (r = 0.26) |
