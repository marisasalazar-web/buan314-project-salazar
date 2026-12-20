# 02_audit_raw_data.R
# Profiles every column of the raw data and lists the problems found.
#
# REPORT ONLY: it reads data/raw and writes one document,
# documentation/data_audit.md. It fixes nothing, drops nothing and saves no data.
#
# Everything is read as plain text, so each value is seen exactly as stored.
# "?" is the file's own missing marker; here it is only counted, not changed.
#
# Uses base R only. Run from the project folder:
#   source("scripts/02_audit_raw_data.R")

raw_file <- file.path("data", "raw", "diabetic_data.csv")
map_file <- file.path("data", "raw", "IDS_mapping.csv")
out_file <- file.path("documentation", "data_audit.md")

d <- read.csv(raw_file, colClasses = "character", check.names = FALSE,
              na.strings = character(0))
n <- nrow(d)

# ---- Helpers ----------------------------------------------------------------
num  <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
pct  <- function(x) {
  p <- 100 * x / n
  ifelse(x > 0 & p < 0.01, "<0.01%", sprintf("%.2f%%", p))
}
code <- function(x) paste0("`", x, "`")
int  <- function(col) as.integer(d[[col]])
md_table <- function(df) {
  c(paste0("| ", paste(names(df), collapse = " | "), " |"),
    paste0("|", paste(rep("---", ncol(df)), collapse = "|"), "|"),
    apply(as.matrix(df), 1, function(r) paste0("| ", paste(trimws(r), collapse = " | "), " |")))
}
examples <- function(idx, cols) {
  cols <- unique(c("encounter_id", cols))
  e <- d[idx, cols, drop = FALSE]
  e[] <- lapply(e, code)
  md_table(cbind("Row in file" = as.character(idx + 1), e))
}

# One row for each listed value, topped up to three rows with further matches.
pick <- function(col, vals) {
  vals <- vals[vals %in% d[[col]]]
  first <- sapply(vals, function(k) which(d[[col]] == k)[1])
  head(unique(c(first, which(d[[col]] %in% vals))), 3)
}

# ---- Lookup table for the three id columns ----------------------------------
map_raw <- read.csv(map_file, colClasses = "character", na.strings = character(0))
heads <- c(0, which(map_raw[[1]] %in% c("discharge_disposition_id", "admission_source_id")))
map <- list(
  admission_type_id        = map_raw[1:(heads[2] - 1), ],
  discharge_disposition_id = map_raw[(heads[2] + 1):(heads[3] - 1), ],
  admission_source_id      = map_raw[(heads[3] + 1):nrow(map_raw), ]
)
map <- lapply(map, function(m) m[m[[1]] != "", ])
label_of <- function(col, x) trimws(map[[col]][[2]][match(x, map[[col]][[1]])])

# ---- 1. Profile of every column ---------------------------------------------
id_cols   <- c("encounter_id", "patient_nbr")
code_cols <- names(map)
num_cols  <- c("time_in_hospital", "num_lab_procedures", "num_procedures",
               "num_medications", "number_outpatient", "number_emergency",
               "number_inpatient", "number_diagnoses")
diag_cols <- c("diag_1", "diag_2", "diag_3")
med_cols  <- names(d)[match("metformin", names(d)):match("metformin-pioglitazone", names(d))]

profile <- do.call(rbind, lapply(names(d), function(col) {
  x <- d[[col]]; seen <- x[x != "?"]
  stored <- if (all(grepl("^-?[0-9]+$", seen))) "whole number" else "text"
  role <- if (col %in% id_cols) "identifier" else if (col %in% num_cols) "numeric" else "categorical"
  stats <- rep("", 4); top <- ""
  if (role == "numeric") {
    v <- as.numeric(seen)
    stats <- c(num(min(v)), num(median(v)), sprintf("%.2f", mean(v)), num(max(v)))
  } else if (role == "categorical") {
    t <- sort(table(seen), decreasing = TRUE); t <- t[seq_len(min(5, length(t)))]
    lab <- if (col %in% code_cols) paste0(" (", label_of(col, names(t)), ")") else ""
    top <- paste0(code(names(t)), lab, " ", num(as.vector(t)), collapse = "; ")
  }
  data.frame(Column = code(col), Type = paste0(role, ", stored as ", stored),
             "Share missing" = paste0(pct(sum(x == "?")), " (", num(sum(x == "?")), ")"),
             "Distinct values" = num(length(unique(seen))),
             Min = stats[1], Median = stats[2], Mean = stats[3], Max = stats[4],
             "Most common values (count)" = top, check.names = FALSE)
}))

# ---- 2. Problems ------------------------------------------------------------
problems <- list()
add <- function(group, title, count, idx, cols, note = "", max_rows = 3) {
  if (is.logical(idx)) idx <- which(idx)
  stopifnot(length(idx) > 0)   # a problem with no cases belongs in section 4
  problems[[length(problems) + 1]] <<- list(group = group, title = title, count = count,
    note = note, table = examples(head(idx, max_rows), cols))
}
g_id <- "Duplicated identifiers"; g_val <- "Impossible or implausible values"
g_mis <- "Missing values and codes that mean \"unknown\""
g_cat <- "Categories written more than one way"
g_typ <- "Columns stored as the wrong type"
g_dic <- "Columns and values the data dictionary does not explain"

# Order within a patient. The file has no dates, so encounter_id is the only
# ordering available; whether it runs in time order is UNDOCUMENTED.
o <- order(as.numeric(d$patient_nbr), as.numeric(d$encounter_id))
same_next <- d$patient_nbr[o][-1] == d$patient_nbr[o][-n]
cur <- o[-n][same_next]; nxt <- o[-1][same_next]   # row, and same patient's next row
pairs_of <- function(hit) as.vector(rbind(cur[hit], nxt[hit]))

# Identifiers
visits <- table(d$patient_nbr); rep_pat <- names(visits)[visits > 1]
top_pat <- names(which.max(visits))
add(g_id, "Patients who appear in more than one row",
    paste0(num(length(rep_pat)), " patients, covering ", num(sum(visits[rep_pat])), " rows; ",
           num(n - length(visits)), " rows beyond each patient's first"),
    d$patient_nbr == top_pat, c("patient_nbr", "age", "diag_1", "readmitted"),
    paste0("Expected in the raw file. There are ", num(length(visits)), " distinct patients. The examples are the first three of ",
           max(visits), " rows for the patient with the most encounters."))

conflict <- function(col, skip = character(0)) {
  keep <- !(d[[col]] %in% skip)
  k <- tapply(d[[col]][keep], d$patient_nbr[keep], function(x) length(unique(x)))
  names(k)[k > 1]
}
one_each <- function(pats, col, skip = character(0)) unlist(lapply(head(pats, 3), function(p) {
  i <- which(d$patient_nbr == p & !(d[[col]] %in% skip)); i[!duplicated(d[[col]][i])] }))
pg <- conflict("gender"); pr <- conflict("race", "?")
add(g_id, "Same patient recorded with different genders", paste0(num(length(pg)), " patients"),
    one_each(pg, "gender"), c("patient_nbr", "gender", "age"), "One row is shown for each value recorded.", 9)
add(g_id, "Same patient recorded with different races", paste0(num(length(pr)), " patients"),
    one_each(pr, "race", "?"), c("patient_nbr", "race", "age"),
    "Rows with `?` are ignored. One row is shown for each value recorded, for three patients.", 12)

bands <- c("[0-10)", "[10-20)", "[20-30)", "[30-40)", "[40-50)", "[50-60)", "[60-70)", "[70-80)", "[80-90)", "[90-100)")
stopifnot(all(d$age %in% bands))
a <- match(d$age, bands)
order_note <- "The file has no dates, so rows are ordered by `encounter_id`. Whether that is time order is UNDOCUMENTED. Rows are shown in pairs: an encounter, then the same patient's next one."
hit <- a[nxt] < a[cur]
add(g_id, "Patient's age band goes down at the next encounter number", paste0(num(sum(hit)), " pairs of rows"),
    pairs_of(hit), c("patient_nbr", "age"),
    paste(order_note, "This matters for choosing a patient's \"first\" encounter."), 6)

# Implausible values
dead <- d$discharge_disposition_id %in% c("11", "19", "20", "21")
hit <- dead[cur]
add(g_val, "Encounter numbered after the one in which the patient died", paste0(num(sum(hit)), " pairs of rows"),
    pairs_of(hit), c("patient_nbr", "age", "discharge_disposition_id", "readmitted"),
    paste("Death is discharge code 11, 19, 20 or 21.", order_note), 6)
hit <- d$readmitted[cur] == "NO"
add(g_val, "Marked \"no record of readmission\" but the patient has a later-numbered encounter",
    paste0(num(sum(hit)), " rows"), pairs_of(hit),
    c("patient_nbr", "readmitted", "discharge_disposition_id"), order_note, 6)

light <- d$weight %in% c("[0-25)", "[25-50)", "[50-75)"); very_light <- d$weight %in% c("[0-25)", "[25-50)")
adult <- a >= 3; w <- sum(d$weight != "?")
add(g_val, "Adult weights that are implausible if read in pounds",
    paste0(num(sum(adult & light)), " rows under 75; ", num(sum(adult & very_light)), " of them under 50"),
    adult & very_light, c("age", "gender", "weight"),
    paste0("Adults here are age 20 and over. The dictionary says weight is in pounds. Only ", num(w),
           " rows have any weight. The examples are from the under-50 group."))
hit <- d$admission_type_id == "4" & a > 1
add(g_val, "Admission type \"Newborn\" for a patient aged 10 or over", paste0(num(sum(hit)), " rows (of ", sum(d$admission_type_id == "4"), " with this code)"),
    hit, c("age", "admission_type_id", "admission_source_id"))
hit <- d$admission_source_id %in% c("11", "12", "13", "14", "23", "24") & a > 1
add(g_val, "Admission source is a birth code for a patient aged 10 or over", paste0(num(sum(hit)), " rows"),
    hit, c("age", "admission_source_id", "admission_type_id"),
    "Codes 11 normal delivery, 12 premature delivery, 13 sick baby, 14 extramural birth, 23 and 24 born inside or outside this hospital.")
hit <- d$discharge_disposition_id == "10" & a > 1
add(g_val, "Discharged as a neonate (code 10) but aged 10 or over", paste0(num(sum(hit)), " rows"),
    hit, c("age", "discharge_disposition_id"))
dg <- as.matrix(d[diag_cols])
female_dx <- matrix(grepl("^(179|18[0-4]|61[4-9]|62[0-9])$", dg), ncol = 3)
hit <- (dg[, 1] != "?" & (dg[, 1] == dg[, 2] | dg[, 1] == dg[, 3])) | (dg[, 2] != "?" & dg[, 2] == dg[, 3])
add(g_val, "Same diagnosis code entered twice in one row", paste0(num(sum(hit)), " rows"), hit, diag_cols,
    "May be a side effect of codes being shortened to three digits.")
filled <- rowSums(dg != "?")
hit <- (dg[, 1] == "?" & rowSums(dg[, 2:3] != "?") > 0) | (dg[, 2] == "?" & dg[, 3] != "?")
add(g_val, "Diagnosis slot empty while a later slot is filled", paste0(num(sum(hit)), " rows"), hit, c(diag_cols, "number_diagnoses"),
    paste0("Of these, ", sum(dg[, 1] == "?" & rowSums(dg[, 2:3] != "?") > 0), " are missing the primary diagnosis, `diag_1`."))
hit <- int("number_diagnoses") > filled & filled < 3
add(g_val, "More diagnoses counted than shown, although a slot is empty", paste0(num(sum(hit)), " rows"), hit, c(diag_cols, "number_diagnoses"))
v <- int("num_procedures")
add(g_val, "Pile-up at the highest procedure count, 6",
    paste0(num(sum(v == 6)), " rows at 6, against ", num(sum(v == 5)), " at 5 and ", num(sum(v == 4)), " at 4; none above 6"),
    v == 6, c("num_procedures", "time_in_hospital", "diag_1"), "Whether the count was capped at 6 is UNDOCUMENTED. This is the project's numeric target.")
v <- int("number_diagnoses")
add(g_val, "Pile-up at 9 diagnoses", paste0(num(sum(v == 9)), " rows at 9; only ", num(sum(v > 9)), " rows above 9"),
    v == 9, c("number_diagnoses", diag_cols), "Why counts stop at 9 for most rows is UNDOCUMENTED.")
hit <- int("number_emergency") > 52 | int("number_outpatient") > 52 | int("number_inpatient") > 52
add(g_val, "More than 52 visits of one kind in the prior year", paste0(num(sum(hit)), " rows"),
    hit, c("patient_nbr", "number_outpatient", "number_emergency", "number_inpatient"),
    paste0("The cut-off, more than one a week, is the audit's own. Highest values: outpatient ", max(int("number_outpatient")),
           ", emergency ", max(int("number_emergency")), ", inpatient ", max(int("number_inpatient")), "."))
hit <- int("time_in_hospital") == 1 & int("num_medications") >= 40
add(g_val, "40 or more different medications in a one-day stay", paste0(num(sum(hit)), " rows"),
    hit, c("time_in_hospital", "num_medications", "num_procedures"), "The cut-off of 40 is the audit's own.")

# Missing values
q <- colSums(d == "?"); q <- sort(q[q > 0], decreasing = TRUE)
add(g_mis, "Columns with missing values marked `?`",
    paste0(length(q), " columns: ", paste0(code(names(q)), " ", num(q), " (", pct(q), ")", collapse = "; ")),
    rowSums(d == "?") >= 3, names(q), "The examples are rows with at least three `?` values.")
unk <- list(admission_type_id = c("5", "6", "8"), discharge_disposition_id = c("18", "25", "26"),
            admission_source_id = c("9", "15", "17", "20", "21"))
for (col in names(unk)) {
  t <- sapply(unk[[col]], function(k) sum(d[[col]] == k))
  add(g_mis, paste0("Several codes in `", col, "` that all mean \"not known\""),
      paste0(num(sum(t)), " rows (", pct(sum(t)), "): ", paste0(code(names(t)), " ", label_of(col, names(t)), " ", num(t), collapse = "; ")),
      pick(col, names(t)), col,
      "These are not marked `?`, so the missing shares in section 1 do not count them.")
}
labs <- c("max_glu_serum", "A1Cresult")
t <- sapply(labs, function(k) sum(d[[k]] == "None"))
add(g_mis, "Blood test results recorded as `None`", paste0(code(labs), " ", num(t), " (", pct(t), ")", collapse = "; "),
    d$max_glu_serum == "None" & d$A1Cresult == "None", labs,
    "The dictionary says `None` means the test was not taken, so it is a real category, not a lost value. It is not marked `?`, so section 1 shows 0% missing for these columns.")
add(g_mis, "Gender recorded as `Unknown/Invalid`", paste0(num(sum(d$gender == "Unknown/Invalid")), " rows"),
    d$gender == "Unknown/Invalid", c("gender", "age", "race"))
add(g_mis, "Specialty recorded as `PhysicianNotFound`", paste0(num(sum(d$medical_specialty == "PhysicianNotFound")), " rows"),
    d$medical_specialty == "PhysicianNotFound", "medical_specialty")

# Category spelling
sp <- function(title, vals, note) {
  t <- sapply(vals, function(k) sum(d$medical_specialty == k)); stopifnot(all(t > 0))
  add(g_cat, title, paste0(code(vals), " ", num(t), collapse = "; "),
      pick("medical_specialty", vals),
      "medical_specialty", note)
}
sp("Radiology under two names", c("Radiologist", "Radiology"), "One names the person, the other the field.")
sp("General surgery terms that may overlap", c("Surgery-General", "Surgeon", "SurgicalSpecialty"), "Whether these mean the same thing is UNDOCUMENTED.")
sp("Obstetrics and gynecology under several names", c("ObstetricsandGynecology", "Gynecology", "Obstetrics", "Obsterics&Gynecology-GynecologicOnco"),
   "The last one is also misspelled (\"Obsterics\"). Whether the others should be combined is a decision, not an error.")
sp("Endocrinology under two names", c("Endocrinology", "Endocrinology-Metabolism"), "Whether these mean the same thing is UNDOCUMENTED.")
sp("Cardiovascular and thoracic surgery labels that overlap", c("Surgery-Cardiovascular/Thoracic", "Surgery-Cardiovascular", "Surgery-Thoracic"),
   "The first label combines the other two.")

# Types
add(g_typ, "Category codes stored as numbers", paste0("3 columns, all ", num(n), " rows: ", paste(code(code_cols), collapse = ", ")),
    1:3, code_cols, "The numbers are labels, so averages of them mean nothing. `IDS_mapping.csv` gives their meanings.")
add(g_typ, "Identifiers stored as numbers", paste0("2 columns, all ", num(n), " rows: ", paste(code(id_cols), collapse = ", ")),
    1:3, id_cols, "They are labels, not quantities.")
add(g_typ, "Weight is a number in the dictionary but a text range in the file", paste0(num(w), " rows with a weight"),
    d$weight != "?", c("weight", "age"), "Table 1 of the paper calls it numeric; the UCI page calls it categorical.")
short <- matrix(grepl("^[0-9]{1,2}$", dg), ncol = 3)
add(g_typ, "Diagnosis codes that have lost their leading zeros",
    paste0(num(sum(short)), " codes in ", num(sum(rowSums(short) > 0)), " rows (", paste0(code(diag_cols), " ", num(colSums(short)), collapse = "; "), ")"),
    rowSums(short) > 0, diag_cols, "ICD-9 codes have three digits before the decimal point, so `8` stands for 008. This suggests the codes were once handled as numbers.")
dec <- matrix(grepl(".", dg, fixed = TRUE), ncol = 3)
add(g_typ, "Diagnosis codes with decimals, although the dictionary says three digits",
    paste0(num(sum(dec)), " codes in ", num(sum(rowSums(dec) > 0)), " rows; ", num(sum(dec & grepl("^250", dg))), " are diabetes codes (250.xx)"),
    rowSums(dec) > 0, diag_cols)

# Dictionary
add(g_dic, "`citoglipton` is not in the dictionary", paste0("1 column; all ", num(n), " rows are `No`"), 1:3, "citoglipton",
    "The paper lists \"sitagliptin\" in that position. Whether they are the same drug is UNDOCUMENTED.")
pay <- sort(table(d$payer_code[d$payer_code != "?"]), decreasing = TRUE)
add(g_dic, "`payer_code` abbreviations are not defined", paste0(length(pay), " codes in ", num(sum(pay)), " rows: ", paste0(code(names(pay)), " ", num(as.vector(pay)), collapse = "; ")),
    d$payer_code != "?", "payer_code", "The dictionary gives examples of payers but no list matching codes to names.")
odd <- c("DCPTEAM", "OutreachServices", "Resident", "Speech")
t <- sapply(odd, function(k) sum(d$medical_specialty == k))
add(g_dic, "`medical_specialty` labels with no explanation", paste0(paste0(code(odd), " ", num(t), collapse = "; ")),
    pick("medical_specialty", odd), "medical_specialty", "The dictionary does not list the specialties.")
add(g_dic, "`readmitted` does not say where exactly 30 days belongs", paste0(num(sum(d$readmitted != "NO")), " rows marked `<30` or `>30`"),
    d$readmitted != "NO", "readmitted", "The dictionary defines `<30` as less than 30 days and `>30` as more than 30.")
const <- sapply(med_cols, function(k) length(unique(d[[k]])) == 1)
users <- sapply(med_cols, function(k) sum(d[[k]] != "No"))
rare <- users > 0 & users < 100
add(g_dic, "Drug columns with one value only", paste0(sum(const), " columns: ", paste(code(med_cols[const]), collapse = ", "), "; all ", num(n), " rows are `No`"),
    1:3, med_cols[const], "They carry no information. Listed here because the dictionary does not mention it.")
add(g_dic, "Drugs used in fewer than 100 encounters", paste0(sum(rare), " columns: ", paste0(code(med_cols[rare]), " ", users[rare], collapse = "; ")),
    rowSums(d[med_cols[rare]] != "No") > 0, med_cols[rare], "The cut-off of 100 encounters is the audit's own.")

dict <- c(admission_type_id = 9, discharge_disposition_id = 29, admission_source_id = 21, payer_code = 23,
          medical_specialty = 84, diag_1 = 848, diag_2 = 923, diag_3 = 954)
dict_tab <- data.frame(Column = code(names(dict)), "Distinct values stated" = dict,
  "Distinct values in file (without `?`)" = sapply(names(dict), function(k) length(setdiff(unique(d[[k]]), "?"))), check.names = FALSE)

# ---- 3. Checks that found nothing -------------------------------------------
yes <- function(x) num(sum(x))
upd <- rowSums(d[med_cols] == "Up" | d[med_cols] == "Down") > 0
anymed <- rowSums(d[med_cols] != "No") > 0
preg <- matrix(grepl("^6[3-7][0-9]$", dg), ncol = 3)
male_dx <- matrix(grepl("^(18[5-7]|60[0-8])$", dg), ncol = 3)
variants <- sum(sapply(names(d), function(k) { u <- unique(d[[k]])
  if (length(u) > 100) 0 else sum(duplicated(tolower(gsub("[ _/&.-]", "", u)))) }))
checks <- data.frame(Check = c(
  "`encounter_id` values that repeat", "Rows that are identical in every column", "Rows identical in everything except `encounter_id`",
  "Blank cells, or values with extra spaces", "Negative values in numeric columns", "Stays outside the stated 1 to 14 days",
  "Rows with no lab tests or no medications (the dictionary says every row has both)",
  "Category labels that differ only in capital letters, spaces or punctuation (columns with up to 100 values)",
  "Id codes missing from `IDS_mapping.csv`", "`diabetesMed` disagreeing with the drug columns",
  "Dosage went up or down but `change` is `No`", "More diabetes drugs than `num_medications`", "Fewer diagnoses counted than shown",
  "Male patients with a pregnancy code (630-679)", "Male patients with a code for female organs (179-184, 614-629)", "Female patients with a code for male organs (185-187, 600-608)",
  "Patients who died but are marked readmitted"),
  "Rows found" = c(yes(duplicated(d$encounter_id)), yes(duplicated(d)), yes(duplicated(d[-1])),
  num(sum(sapply(d, function(x) sum(x == "" | x != trimws(x))))), num(sum(sapply(num_cols, function(k) sum(int(k) < 0)))),
  yes(!(int("time_in_hospital") %in% 1:14)), yes(int("num_lab_procedures") < 1 | int("num_medications") < 1), num(variants),
  num(sum(sapply(code_cols, function(k) sum(!(d[[k]] %in% map[[k]][[1]]))))), yes((d$diabetesMed == "Yes") != anymed),
  yes(upd & d$change == "No"), yes(rowSums(d[med_cols] != "No") > int("num_medications")), yes(int("number_diagnoses") < filled),
  yes(d$gender == "Male" & rowSums(preg) > 0), yes(d$gender == "Male" & rowSums(female_dx) > 0), yes(d$gender == "Female" & rowSums(male_dx) > 0), yes(dead & d$readmitted != "NO")),
  check.names = FALSE)

# ---- Write the report -------------------------------------------------------
groups <- unique(sapply(problems, `[[`, "group"))
for (i in seq_along(problems)) problems[[i]]$id <- paste0("P", i)
summary_tab <- do.call(rbind, lapply(problems, function(p)
  data.frame("No." = p$id, Kind = p$group, Problem = p$title, Count = p$count, check.names = FALSE)))
detail <- unlist(lapply(groups, function(g) c(paste("###", g), "",
  unlist(lapply(Filter(function(p) p$group == g, problems), function(p)
    c(paste0("**", p$id, ". ", p$title, "**"), "", paste0("Count: ", p$count, "."), "",
      if (nzchar(p$note)) c(p$note, ""), p$table, ""))))))

report <- c(
  "# Data audit (raw data, before cleaning)", "",
  "*Written by `scripts/02_audit_raw_data.R`; do not edit by hand. Report only: nothing was fixed, dropped or recoded, and no data file was saved.*", "",
  paste0("- File: `data/raw/diabetic_data.csv`, ", num(n), " rows and ", ncol(d), " columns."),
  paste0("- One row is one inpatient encounter, identified by `encounter_id` (", num(length(unique(d$encounter_id))), " distinct). `patient_nbr` identifies the patient (", num(length(visits)), " distinct)."),
  "- Dictionary: Table 1 of the introductory paper, the saved UCI page (which shows only the first 25 of the 50 variables) and `IDS_mapping.csv`.", "",
  "## 1. Profile of every column", "",
  "Missing means the value is `?`. Distinct values do not count `?`. Every percentage is out of all rows; counts are in brackets. Categorical columns show up to five most common values.", "",
  md_table(profile), "",
  "## 2. Problems found", "", md_table(summary_tab), "",
  "**Dates outside the stated period: cannot be checked.** The file has no date or year column, so nothing in it confirms that encounters fall in 1999-2008, or which of a patient's encounters came first.", "",
  "## 3. Example rows for each problem", "",
  "\"Row in file\" counts the header as row 1, so it matches the row number in a spreadsheet. Unless a note says otherwise, examples are the first ones in the file. Fewer than three are shown only where fewer exist.", "",
  detail,
  "**Distinct values stated in the dictionary and found in the file**", "",
  "This concerns whole columns, so there are no example rows.", "", md_table(dict_tab), "",
  "## 4. Checks that found nothing", "", md_table(checks), "",
  "The sex-specific code ranges come from ICD-9, not from the project's dictionary.", ""
)
con <- file(out_file, open = "wb", encoding = "UTF-8"); writeLines(report, con); close(con)
cat("Profiled", ncol(d), "columns and", n, "rows; listed", length(problems), "problems in", out_file, "\n")
