# Postmortem: the AI assistant as a partner

*(Written by me at the end of the project, Part 13.)*

## Task table

| Task | Rating | Evidence (prompt log moment) | What I had to supply or catch |
|---|---|---|---|
| Brainstorming research questions | Left more to be desired | No brainstorming happened with an assistant: on 2026-12-20 my first prompt ("how are these data sets") already brought two datasets I had chosen. | I chose the topic and the two candidate datasets myself before using an assistant. |
| Refining the problem statements | Useful with supervision | 2026-12-20: the assistant critiqued three drafts of my problem statements against the five parts: 15 problems, then 7, then 0 required. | I wrote and rewrote the statements myself; the assistant listed problems without rewriting them. |
| Searching for data | Left more to be desired | The assistant did not search for data: I uploaded both candidate datasets (CDC BRFSS 2015 and UCI Diabetes 130-US Hospitals) on 2026-12-20. | I found and downloaded both datasets myself. |
| Checking data viability | Strong partner | 2026-12-20: the assistant profiled both datasets and recommended the hospital data; it then found that readmission dropped to r = 0.14 on first encounters and that days in hospital could not be predicted at admission (R² = 0.036), and screened alternatives with numbers. | I chose to focus on first encounters, not being discharged home, and number of procedures. |
| Collecting data and recording provenance | Useful with supervision | 2026-12-20: the assistant wrote the download script and provenance record, but left five fields UNVERIFIED because its workspace could not reach UCI; it verified the paper citation against PubMed. | I supplied the download date, the steps I used, the version information, the saved UCI page and the paper. |
| Cleaning and preprocessing | Useful with supervision | 2026-12-20: Claude Code audited the raw data, proposed a 21-step cleaning plan and applied it; the order of the cleaning steps changed the count from the 67,187 in my proposal to 67,169. The chat assistant then rebuilt the cleaning independently and matched 67,169 rows and 22,857 not-home patients. | I approved the whole cleaning plan at once ("Accept all recommended") rather than step by step; the independent rebuild was the assistant's check, not mine. |
| Building the codebook | Useful with supervision | 2026-12-20: the codebook gave one row per variable with sources from the paper's Table 1, and noted that diagnosis codes had lost their leading zeros and that the cap at 6 procedures is UNDOCUMENTED. | I supplied the paper used as the data dictionary. |
| Exploratory analysis | Useful with supervision | 2026-12-20: the exploration tables were computed after my expectations were recorded; at the Part 7 checkpoint the chat assistant found that rows 7 and 8 of eda_plan.md had identical "What I found" text. | I wrote the "What I found" sentences; after the duplicate was pointed out, I asked for rows 7 and 8 to be separated. |
| Prototyping the visualizations | Useful with supervision | 2026-12-20: the chat assistant drafted a Figure 10 title claiming the age rise held in every diagnosis group at every age; Claude Code checked it against the panels and reworded it to "from age 40-50 upward". Figure reviews also found overlapping labels and missing group sizes, which were fixed. | I chose the figures, chart forms and colors and approved the fixes. |
| The interactive HTML report | Strong partner | 2026-12-20: Claude Code planned four interactive views, built docs/index.html with no outside libraries, and the published page matched the file exactly. | I decided how the figures should behave, including hover on Figure 10. |
| Regression models | Useful with supervision | 2026-12-20: my second predictor list included race and used raw column names; the chat assistant flagged that my own problem statement excludes race and that the names would not match the processed data, and I went back to the list without race. In the 8.5 check, Claude Code also corrected a comparison of the error size with the average instead of the spread. | I chose the predictors and reference categories and wrote my expectations before fitting; my first draft of the second list included race, which had to be caught. |
| Version control and GitHub | Useful with supervision | 2026-12-20: the chat assistant made the first commits, but GitHub sign-in was blocked in the desktop workspace; my first push attempts did not reach GitHub, and the repository was only created after I signed in through Claude Code. | I completed the GitHub sign-in myself and checked which folder Claude Code was working in. |
| The replication package | Strong partner | 2026-12-20: the fresh-copy test cloned the repository, restored 23 packages and reran all scripts; all 65 outputs matched, with no failures. | I asked for the test and reviewed the match table. |
| The static report in LaTeX | Useful with supervision | 2026-12-20: the assistant drafted the report text and ran a number audit that found four mismatches, which were corrected. The blank Overleaf page came from my uploading the zip into an existing project, not from an assistant error. | The assistant drafted the report text from my findings and model interpretation; I reviewed it.

## Six short answers

1.
2.
3.
4.
5.
6.
