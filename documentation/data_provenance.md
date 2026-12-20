# Data provenance

| Field | Record | Source of the statement |
|---|---|---|
| Source and publisher | *Diabetes 130-US Hospitals for Years 1999–2008*. Creators: John Clore, Krzysztof Cios, Jon DeShazo, Beata Strack. Published by the UCI Machine Learning Repository. | UCI landing page, title and "Creators" fields: https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008 (read 2026-12-20) |
| Address and date | Landing page: https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008 · Zip file: https://archive.ics.uci.edu/static/public/296/diabetes+130-us+hospitals+for+years+1999-2008.zip · Downloaded by Marisa on 2026-12-19 at about 1:00 pm Pacific time; placed in data/raw on 2026-12-20. | Download date from Marisa's own record. Zip address follows UCI's standard download link for dataset 296. |
| Version | Donated 5/2/2014. No separate "last updated" date is stated on the page. Files inside the zip are dated 2023-07-12. | UCI page "Donated on" field, checked by Marisa on 2026-12-20; file dates read from the zip. |
| License and citation | "This dataset is licensed under a Creative Commons Attribution 4.0 International (CC BY 4.0) license." Citation: Clore, J., Cios, K., DeShazo, J., & Strack, B. (2014). Diabetes 130-US Hospitals for Years 1999-2008 [Dataset]. UCI Machine Learning Repository. https://doi.org/10.24432/C5230J | UCI page, License and "Cite" sections. |
| How obtained | Downloaded by hand as a zip file and uploaded to the assistant; the assistant extracted `diabetic_data.csv` and `IDS_mapping.csv` into data/raw unchanged. A scripted download (scripts/01_download_data.R) was first run on Marisa's Mac on 2026-12-20. It found both files already in data/raw with the expected MD5 checksums, so it downloaded nothing; its download step has not been tested. The 101,766 rows in `diabetic_data.csv` match the "# Instances" figure on the UCI page (read 2026-12-20). Manual steps: clicked Download on the UCI landing page, then extracted the two CSV files from the zip. | Prompt log, 2026-12-20. |
| File facts | See the File facts block below. Zip as received: 3,170,254 bytes, SHA-256 `f82ac129da2ddd2299391ff6fbae3a6a58b3edcf59ac9d7bd480c00fe453112a`. SHA-256 of the extracted files: `diabetic_data.csv` `0689e7ec031237dc63031b938805c48377748761a3b26acab621567afa24df97`; `IDS_mapping.csv` `f1bb82b471cb34649352597572c9b1fb00bd27f77b9f5a22a03dc3eb1039749e`. | Computed by the assistant on 2026-12-20. |
| What it covers | One row = one inpatient encounter of a patient with diabetes. Ten years (1999–2008) of clinical care at 130 US hospitals and integrated delivery networks. Included encounters: inpatient admissions with a diabetes diagnosis, a stay of 1 to 14 days, and lab tests and medications given. | UCI page, "Additional Information" / dataset description. |
| Known limits | Only stays of 1–14 days with labs and medications are included. Data end in 2008. Missing values are coded "?". UCI's page gives the size as 47 features in one place and "over 50" in another; the file has 50 columns. The page's variable table marks only race and weight as having missing values, but payer code and medical specialty are also heavily missing. Repeat encounters by the same patient are present. | UCI page; checked against the file. |

## Data dictionary

- `IDS_mapping.csv` (in data/raw): decodes `admission_type_id`, `discharge_disposition_id` and `admission_source_id`. Its 67 data rows hold three stacked tables, separated by blank lines.
- The UCI variable table (on the landing page) and the introductory paper are the definitions for the other columns: Strack, B., DeShazo, J. P., Gennings, C., Olmo, J. L., Ventura, S., Cios, K. J., & Clore, J. N. (2014). Impact of HbA1c measurement on hospital readmission rates: analysis of 70,000 clinical database patient records. *BioMed Research International*, 2014, Article ID 781670. https://doi.org/10.1155/2014/781670 (open access, CC BY; checked against PubMed 24804245 and PMC3996476 on 2026-12-20). Saved copies in data/raw: `uci_dataset_page.pdf` (the UCI landing page with its variable table, saved by Marisa on 2026-12-20) and `strack_2014_hba1c_readmission.pdf` (the paper, downloaded from Wiley Online Library on 2026-12-20). Table 1 of the paper lists every variable with its type, description and share missing; Table 2 gives the ICD-9 grouping of the primary diagnosis used in this project.

## File facts

<!-- BEGIN FILE FACTS (written by scripts/01_download_data.R; do not edit by hand) -->
Last verified: 2026-12-20 11:10 PST · Source zip: https://archive.ics.uci.edu/static/public/296/diabetes+130-us+hospitals+for+years+1999-2008.zip

| File | Size (bytes) | MD5 checksum | Rows (excluding header) | Columns |
|---|---:|---|---:|---:|
| diabetic_data.csv | 19,159,383 | `502f0cc004e4cf71536ec2e61596e42f` | 101,766 | 50 |
| IDS_mapping.csv |      2,547 | `e17b3b3ffa348d0a47a9bb3c92b218b3` |      67 | 2 |
<!-- END FILE FACTS -->

## Notes from the paper relevant to this project

- The data come from the Health Facts database (Cerner Corporation), an extract of 1999–2008 clinical records from 130 US hospitals and integrated delivery networks, deidentified before release (paper, section 2.1).
- The dataset was first released as a supplement to the paper before being submitted to UCI (section 2.1).
- Number of procedures is defined as "procedures (other than lab tests) performed during the encounter" (Table 1). The paper does not say that the count stops at 6, so the apparent cap at 6 remains UNDOCUMENTED.
- Prior outpatient, emergency and inpatient visits are counts for the year preceding the encounter (Table 1).
- The paper reports payer code as 52% missing in Table 1 but 40% in section 2.3, and medical specialty as 53% and 47%. The file itself shows 40% and 49%.
- The authors also kept one encounter per patient (the first) and removed deaths and discharges to hospice, leaving 69,984 encounters (section 2.3). This project keeps hospice discharges, removes unknown discharge destinations, unknown gender and missing primary diagnosis, and has 67,169 rows; the difference is a documented choice, not an error.

