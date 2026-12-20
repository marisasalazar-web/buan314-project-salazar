# 05_explore.R
# Computes the summary tables that answer the sub-questions in
# documentation/eda_plan.md and saves them in output/tables.
#
# File names start with the sub-question number (q01 to q12). A letter is added
# when a sub-question needs more than one table. Numbers only: no charts and no
# interpretation.
#
# Headings use the variable labels in documentation/codebook.md. Every table
# gives the count behind each mean, median and percentage, and marks groups with
# fewer than 30 rows. Means and shares are rounded only when saved; comparisons
# with the overall figures use the unrounded numbers.
#
# Uses base R only. Run from the project folder:
#   source("scripts/05_explore.R")

d <- readRDS(file.path("data", "processed", "diabetes_first_stays.rds"))
stopifnot(nrow(d) == 67169, !anyNA(d[names(d) != "race"]))
out_dir <- file.path("output", "tables")

# ---- Labels from the codebook -----------------------------------------------
book <- grep("^\\| `", readLines(file.path("documentation", "codebook.md"), encoding = "UTF-8"), value = TRUE)
cells <- strsplit(book, " | ", fixed = TRUE)
label <- setNames(sapply(cells, `[`, 2), gsub("[|` ]", "", sapply(cells, `[`, 1)))
stopifnot(setequal(names(label), names(d)))

# ---- Helpers ----------------------------------------------------------------
small_n <- 30
n_head <- "Patients (rows)"
flag   <- function(n) ifelse(n < small_n, "Yes", "")
pct    <- function(x, n) { n <- rep_len(n, length(x)); ifelse(n > 0, 100 * x / n, NA) }
saved  <- character(0)
save_table <- function(x, name, digits = 2) {
  num <- sapply(x, is.double)
  x[num] <- lapply(x[num], round, digits)
  write.csv(x, file.path(out_dir, paste0(name, ".csv")), row.names = FALSE, na = "")
  saved <<- c(saved, name)
  cat(sprintf("%-45s %3d rows\n", paste0(name, ".csv"), nrow(x)))
}
proc <- label[["procedures"]]; home <- label[["not_home"]]
h_yes   <- paste("Count of yes:", home)
h_share <- paste("Share of yes (%):", home)
h_small <- paste("Fewer than", small_n, "rows")

# Both outcomes for any set of rows.
outcomes <- function(x) data.frame(n = nrow(x),
  mean = if (nrow(x)) mean(x$procedures) else NA_real_,
  median = if (nrow(x)) as.double(median(x$procedures)) else NA_real_,
  q1 = if (nrow(x)) quantile(x$procedures, .25, names = FALSE) else NA_real_,
  q3 = if (nrow(x)) quantile(x$procedures, .75, names = FALSE) else NA_real_,
  yes = sum(x$not_home), share = pct(sum(x$not_home), nrow(x)))
# One row per group, or per combination of groups (empty combinations included).
by_group <- function(x, vars) {
  keys <- expand.grid(rev(lapply(x[vars], levels)), stringsAsFactors = FALSE)[length(vars):1]
  names(keys) <- vars
  parts <- lapply(seq_len(nrow(keys)), function(i) {
    hit <- rep(TRUE, nrow(x)); for (v in vars) hit <- hit & x[[v]] == keys[i, v]
    outcomes(x[hit, ]) })
  cbind(keys, do.call(rbind, parts))
}
all_rows <- outcomes(d)
every <- function(var, text = "All patients", from = all_rows) cbind(setNames(data.frame(text), var), from)

# ---- 1. Distribution of procedures ------------------------------------------
t <- table(factor(d$procedures, levels = 0:6))
save_table(setNames(data.frame(0:6, as.integer(t), pct(as.integer(t), nrow(d)), cumsum(pct(as.integer(t), nrow(d))), flag(t)),
  c(proc, n_head, "Share of patients (%)", "Running share (%)", h_small)), "q01a_procedures_distribution")
p <- d$procedures
save_table(setNames(data.frame(length(p), mean(p), as.double(median(p)), sd(p), all_rows$q1, all_rows$q3, min(p), max(p), sum(p == 6), pct(sum(p == 6), length(p))),
  c(n_head, paste("Mean:", proc), "Median", "Standard deviation", "Lower quartile", "Upper quartile", "Minimum", "Maximum", "Patients at 6", "Share at 6 (%)")),
  "q01b_procedures_summary")

# ---- 2. Share not discharged home -------------------------------------------
hh <- sum(d$discharge_code == "6"); yes <- sum(d$not_home)
save_table(setNames(data.frame(c("Discharged home (code 1)", "Not discharged home (project rule)", "Not discharged home, if home health (code 6) counted as home"),
  nrow(d), c(nrow(d) - yes, yes, yes - hh), pct(c(nrow(d) - yes, yes, yes - hh), nrow(d))),
  c(home, "Patients in total (rows)", "Patients counted", "Share of all patients (%)")), "q02a_not_home_share")
map <- read.csv(file.path("data", "raw", "IDS_mapping.csv"), colClasses = "character", na.strings = character(0))
s <- which(map[[1]] == "discharge_disposition_id"); e <- which(map[[1]] == "admission_source_id")
map <- map[(s + 1):(e - 1), ]
t <- sort(table(d$discharge_code), decreasing = TRUE); n <- as.integer(t)
save_table(setNames(data.frame(names(t), trimws(map[[2]][match(names(t), map[[1]])]), ifelse(names(t) == "1", "No", "Yes"), n,
  pct(n, nrow(d)), ifelse(names(t) == "1", NA, pct(n, yes)), flag(n)),
  c(label[["discharge_code"]], "Meaning", home, n_head, paste0("Share of all patients (%), out of ", nrow(d)), paste0("Share of those not discharged home (%), out of ", yes), h_small)),
  "q02b_not_home_by_destination")

# ---- 3. Patients in each group ----------------------------------------------
drivers <- c("diagnosis_group", "admission_type", "age_band")
save_table(do.call(rbind, lapply(drivers, function(v) { n <- as.integer(table(d[[v]]))
  setNames(data.frame(label[[v]], levels(d[[v]]), n, pct(n, nrow(d)), flag(n)),
           c("Variable", "Group", n_head, paste0("Share of patients (%), out of ", nrow(d)), h_small)) })), "q03_patients_per_group")

# ---- 4 and 5. Each outcome by diagnosis group -------------------------------
g <- by_group(d, "diagnosis_group")
x <- rbind(g[order(-g$mean), ], every("diagnosis_group"))
save_table(setNames(data.frame(x$diagnosis_group, x$n, x$mean, x$median, x$q1, x$q3, x$mean - all_rows$mean, flag(x$n)),
  c(label[["diagnosis_group"]], n_head, paste("Mean:", proc), paste("Median:", proc), "Lower quartile", "Upper quartile", "Mean minus overall mean", h_small)),
  "q04_procedures_by_diagnosis")
x <- rbind(g[order(-g$share), ], every("diagnosis_group"))
save_table(setNames(data.frame(x$diagnosis_group, x$n, x$yes, x$share, x$share - all_rows$share, flag(x$n)),
  c(label[["diagnosis_group"]], n_head, h_yes, h_share, "Share minus overall share (percentage points)", h_small)), "q05_not_home_by_diagnosis")

# ---- 6. Both outcomes by admission type -------------------------------------
x <- rbind(by_group(d, "admission_type"), every("admission_type"),
           every("admission_type", "All patients except Not recorded", outcomes(d[d$admission_type != "Not recorded", ])))
save_table(setNames(data.frame(x$admission_type, x$n, x$mean, x$median, x$yes, x$share, flag(x$n)),
  c(label[["admission_type"]], n_head, paste("Mean:", proc), paste("Median:", proc), h_yes, h_share, h_small)), "q06_outcomes_by_admission_type")

# ---- 7 and 8. Each outcome by age band --------------------------------------
g <- by_group(d, "age_band"); x <- rbind(g, every("age_band"))
save_table(setNames(data.frame(x$age_band, x$n, x$mean, x$median, flag(x$n)),
  c(label[["age_band"]], n_head, paste("Mean:", proc), paste("Median:", proc), h_small)), "q07a_procedures_by_age")
save_table(setNames(data.frame(proc, label[["age_midpoint"]], nrow(d), cor(d$procedures, d$age_midpoint)),
  c("First variable", "Second variable", n_head, "Correlation")), "q07b_procedures_age_correlation", 3)
save_table(setNames(data.frame(x$age_band, x$n, x$yes, x$share, c(NA, diff(g$share), NA), flag(x$n)),
  c(label[["age_band"]], n_head, h_yes, h_share, "Change from the band before (percentage points)", h_small)), "q08_not_home_by_age")

# ---- 9. Correlations and prior-year visits ----------------------------------
visits <- c("prior_outpatient_visits", "prior_emergency_visits", "prior_inpatient_visits")
nums <- c("procedures", "not_home", "age_midpoint", visits)
cor_table <- function(x) { m <- cor(x[nums]); dimnames(m) <- NULL
  setNames(data.frame(unname(label[nums]), nrow(x), m), c("Correlation between", n_head, label[nums])) }
save_table(cor_table(d), "q09a_correlation_matrix", 3)
few <- rowSums(d[visits] > 10) == 0
save_table(cor_table(d[few, ]), "q09b_correlation_matrix_no_high_visits", 3)
d$proc_group <- factor(d$procedures, levels = 0:6)
x <- rbind(by_group(d, "proc_group"), every("proc_group"))
save_table(setNames(data.frame(x$proc_group, x$n, x$yes, x$share, flag(x$n)), c(proc, n_head, h_yes, h_share, h_small)), "q09c_not_home_by_procedures")
x <- do.call(rbind, lapply(visits, function(v) { d$any <- factor(ifelse(d[[v]] == 0, "0", "1 or more"))
  g <- by_group(d, "any"); cbind(variable = label[[v]], g) }))
save_table(setNames(data.frame(x$variable, x$any, x$n, x$mean, x$median, x$yes, x$share, flag(x$n)),
  c("Variable", "Visits", n_head, paste("Mean:", proc), paste("Median:", proc), h_yes, h_share, h_small)), "q09d_outcomes_by_any_prior_visit")

# ---- 10. Not home by age band within diagnosis group ------------------------
dx_age <- by_group(d, c("diagnosis_group", "age_band"))
save_table(setNames(data.frame(dx_age$diagnosis_group, dx_age$age_band, dx_age$n, dx_age$yes, dx_age$share, flag(dx_age$n)),
  c(label[["diagnosis_group"]], label[["age_band"]], n_head, h_yes, h_share, h_small)), "q10_not_home_by_diagnosis_and_age")

# ---- 11. Procedures by diagnosis group within admission type ----------------
dx_type <- by_group(d, c("diagnosis_group", "admission_type"))
save_table(setNames(data.frame(dx_type$diagnosis_group, dx_type$admission_type, dx_type$n, dx_type$mean, dx_type$median, flag(dx_type$n)),
  c(label[["diagnosis_group"]], label[["admission_type"]], n_head, paste("Mean:", proc), paste("Median:", proc), h_small)), "q11_procedures_by_diagnosis_and_type")

# ---- 12. Groups above the overall figure on both outcomes -------------------
above <- function(x) data.frame(x$n, x$mean, x$yes, x$share,
  ifelse(!is.na(x$mean) & x$mean > all_rows$mean, "Yes", "No"), ifelse(!is.na(x$share) & x$share > all_rows$share, "Yes", "No"),
  ifelse(!is.na(x$mean) & x$mean > all_rows$mean & x$share > all_rows$share, "Yes", "No"), flag(x$n))
h_above <- c(n_head, paste("Mean:", proc), h_yes, h_share, sprintf("Mean above overall (%.2f)", all_rows$mean),
             sprintf("Share above overall (%.2f%%)", all_rows$share), "Above on both", h_small)
save_table(do.call(rbind, lapply(drivers, function(v) { g <- by_group(d, v)
  setNames(cbind(label[[v]], g[[v]], above(g)), c("Variable", "Group", h_above)) })), "q12a_both_outcomes_single_groups")
save_table(setNames(cbind(dx_type$diagnosis_group, dx_type$admission_type, above(dx_type)),
  c(label[["diagnosis_group"]], label[["admission_type"]], h_above)), "q12b_both_outcomes_diagnosis_and_type")
save_table(setNames(cbind(dx_age$diagnosis_group, dx_age$age_band, above(dx_age)),
  c(label[["diagnosis_group"]], label[["age_band"]], h_above)), "q12c_both_outcomes_diagnosis_and_age")

# ---- 9 (continued). Full correlation matrix and heat map --------------------
# Every numeric column, plus every two-category column coded 0 and 1.
# Identifier and code columns are left out. Gender is the only two-category
# column besides not_home; for this matrix only it is coded Male = 1,
# Female = 0 (recorded in the codebook). The processed data are not changed.
two_cat <- names(d)[sapply(d, function(x) is.factor(x) && nlevels(x) == 2)]
stopifnot(identical(two_cat, "gender"), identical(levels(d$gender), c("Female", "Male")))
skip <- c("encounter_id", "patient_id", grep("_code$", names(d), value = TRUE))
numeric_cols <- setdiff(names(d)[sapply(d, is.numeric)], c(skip, "proc_group"))
m_cols <- c(numeric_cols, two_cat)
m_data <- d[m_cols]
m_data$gender <- as.integer(m_data$gender == "Male")
stopifnot(!anyNA(m_data), all(m_data$not_home %in% 0:1))
m <- cor(m_data)
m_labels <- unname(label[m_cols])
m_labels[m_cols == "gender"] <- "Gender (1 = Male, 0 = Female)"
m_labels[m_cols == "not_home"] <- "Whether the patient was not discharged home (1 = not home, 0 = home)"
tab <- data.frame(m_labels, nrow(m_data), unname(m)); names(tab) <- c("Correlation between", n_head, m_labels)
save_table(tab, "q09e_correlation_matrix_all_numeric", 3)

# Pairs with a correlation of 0.2 or more in absolute value, strongest first.
up <- which(upper.tri(m), arr.ind = TRUE)
pairs <- data.frame(a = m_labels[up[, 1]], b = m_labels[up[, 2]], r = m[up])
pairs <- pairs[abs(pairs$r) >= 0.2, ]; pairs <- pairs[order(-abs(pairs$r)), ]
save_table(setNames(data.frame(pairs$a, pairs$b, rep(nrow(m_data), nrow(pairs)), pairs$r),
  c("First variable", "Second variable", n_head, "Correlation")), "q09f_pairs_at_least_0.2", 3)

# Heat map: value printed in each cell; colors centered on zero.
# Drawn in the shared project style (scripts/figure_style.R) at report width.
# The full codebook labels are on the left, numbered; the columns use the same numbers.
source(file.path("scripts", "figure_style.R"))
wrap <- function(x) vapply(x, function(s) paste(strwrap(s, 34), collapse = "\n"), "")
lv <- paste0(seq_along(m_labels), "  ", wrap(m_labels))
lv <- gsub("\n", "\n     ", lv)                        # indent wrapped lines under the text
long <- data.frame(row = factor(rep(lv, times = length(lv)), levels = rev(lv)),
                   col = factor(rep(seq_along(lv), each = length(lv))), r = as.vector(m))
p <- ggplot(long, aes(col, row, fill = r)) +
  geom_tile(colour = "white", linewidth = 0.6) +
  # "+ 0" below turns -0.00 into 0.00
  geom_text(aes(label = sprintf("%.2f", round(r, 2) + 0), colour = abs(r) > 0.6), size = 3.3, show.legend = FALSE) +
  scale_colour_manual(values = c("FALSE" = ink, "TRUE" = "white")) +
  scale_fill_correlation() +
  scale_x_discrete(position = "top") +
  guides(fill = guide_colourbar(barwidth = unit(5, "cm"), barheight = unit(0.35, "cm"), title.vjust = 0.8)) +
  labs(title = "Correlations between numeric and 0/1 variables",
       subtitle = paste0("First stays of diabetic patients; ", format(nrow(m_data), big.mark = ","), " rows"),
       x = NULL, y = NULL) +
  theme(panel.grid.major = element_blank(), axis.text.y = element_text(hjust = 0, size = rel(0.85)),
        legend.position = "bottom")
save_figure(p, "q09e_correlation_heatmap", width = fig_width, height = 6)

cat("\nSaved", length(saved), "tables in", out_dir, "\n")
