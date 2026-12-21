# 13_interactive_data.R
# Builds, from the processed data, the data the interactive report needs and saves
# it inside docs/index.html, in the marked block between BEGIN PAGE DATA and END PAGE DATA.
# The views are those listed in documentation/interactive_plan.md: Figures 4, 5, 8, 9,
# 10, 11 and 12, the three model figures, and the explorer.
#
# The block also carries what the page's text needs: every number named in the page,
# and the result tables and equations. They are read from the files script 12 writes for
# the LaTeX report, so both reports show the same figures. The script stops if the page
# names a number or table that does not exist. Nothing else in index.html is touched.
#
# Only group totals are saved: no row of the file is a patient, and no identifier or
# code column is read into it. Totals are whole numbers (patients, procedures, patients
# not discharged home), so the page can work out any average or share exactly:
#   average procedures = procedures / patients      share not home = not_home / patients
#
# Also writes one marked block of documentation/wrangling_log.md that records how each
# view was summarized and rounded. The processed data are not changed.
#
# Uses jsonlite to write the file. Run from the project folder:
#   source("scripts/13_interactive_data.R")

d <- readRDS(file.path("data", "processed", "diabetes_first_stays.rds"))
page_file <- file.path("docs", "index.html")
static_dir <- file.path("report", "static")
log_file <- file.path("documentation", "wrangling_log.md")
not_drawn_below   <- 30    # groups smaller than this are left out of the age charts
small_group_below <- 100   # drawn, but marked as small
cor_digits <- 6            # the page shows 2; fewer here would round some values twice

# ---- Only the columns the views need ------------------------------------------
needed <- c("diagnosis_group", "admission_type", "age_band", "age_midpoint", "gender", "procedures", "not_home",
            "prior_outpatient_visits", "prior_emergency_visits", "prior_inpatient_visits")
d <- d[needed]
stopifnot(!anyNA(d))

# ---- Labels from the codebook ----------------------------------------------------
book  <- grep("^\\| `", readLines(file.path("documentation", "codebook.md"), encoding = "UTF-8"), value = TRUE)
cells <- strsplit(book, " | ", fixed = TRUE)
label <- setNames(sapply(cells, `[`, 2), gsub("[|` ]", "", sapply(cells, `[`, 1)))[needed]
stopifnot(!anyNA(label))

# ---- Group totals ------------------------------------------------------------------
totals <- function(vars) {      # one row per group or combination, empty ones included, in the data's order
  key <- expand.grid(rev(lapply(d[vars], levels)), stringsAsFactors = FALSE)[length(vars):1]
  names(key) <- vars
  id <- factor(do.call(paste, c(d[vars], sep = "|")), levels = do.call(paste, c(key, sep = "|")))
  cbind(key, patients = as.integer(table(id)),
        procedures = as.integer(tapply(d$procedures, id, sum, default = 0)),
        not_home = as.integer(tapply(d$not_home, id, sum, default = 0)),
        median_procedures = as.numeric(tapply(d$procedures, id, median)))
}
all_row <- list(patients = nrow(d), procedures = sum(d$procedures), not_home = sum(d$not_home))
with_all <- function(x) { a <- x[1, ]; a[1, 1] <- "All patients"; a[names(all_row)] <- all_row; rbind(x, a) }
mean_of  <- function(x) x$procedures / x$patients
share_of <- function(x) x$not_home / x$patients

dx <- totals("diagnosis_group"); age <- totals("age_band")
dx_age <- totals(c("diagnosis_group", "age_band")); dx_type <- totals(c("diagnosis_group", "admission_type"))
fig4 <- with_all(dx[order(-mean_of(dx)), ])[c("diagnosis_group", "patients", "procedures")]
fig5 <- with_all(dx[order(-share_of(dx)), ])[c("diagnosis_group", "patients", "not_home")]
fig8 <- with_all(age)[c("age_band", "patients", "not_home")]
fig10 <- dx_age[c("diagnosis_group", "age_band", "patients", "not_home")]
fig11 <- dx_type[c("diagnosis_group", "admission_type", "patients", "procedures", "median_procedures")]
fig12 <- dx_type[c("diagnosis_group", "admission_type", "patients", "procedures", "not_home")]
fig12$above_both <- as.integer(mean_of(dx_type) > all_row$procedures / all_row$patients &
                                 share_of(dx_type) > all_row$not_home / all_row$patients)

# Figure 9: same variables, order and coding as output/tables/q09e.
m_cols <- c("procedures", "not_home", "age_midpoint", "prior_outpatient_visits", "prior_emergency_visits",
            "prior_inpatient_visits", "gender")
m <- d[m_cols]; m$gender <- as.integer(m$gender == "Male")
fig9 <- round(unname(cor(m)), cor_digits)
m_labels <- unname(label[m_cols])
m_labels[m_cols == "not_home"] <- paste(m_labels[m_cols == "not_home"], "(1 = not home, 0 = home)")
m_labels[m_cols == "gender"]   <- paste(m_labels[m_cols == "gender"], "(1 = Male, 0 = Female)")

# Explorer: every combination that has patients, with a count for each number of procedures.
explorer <- totals(c("diagnosis_group", "admission_type", "age_band"))
k_values <- 0:max(d$procedures)
id <- function(x) paste(x$diagnosis_group, x$admission_type, x$age_band, sep = "|")
counts <- table(factor(id(d), levels = id(explorer)), factor(d$procedures, levels = k_values))
for (k in k_values) explorer[[paste0("patients_with_", k)]] <- as.integer(counts[, k + 1])
possible <- nrow(explorer)
explorer <- explorer[explorer$patients > 0, c("diagnosis_group", "admission_type", "age_band", "patients", "not_home",
                                              paste0("patients_with_", k_values))]

# Model figures: patients counted by predicted value in steps of 0.02. The two planned
# regressions (scripts 09 and 10) are refitted to get the predictions; the script stops
# if the refit does not match the saved estimates. A step holds values above its lower
# end, up to and including its upper end, as in the static report's histogram.
bin_width <- 0.02
planned <- function(target, reference, saved) {
  m <- d
  for (v in names(reference)) m[[v]] <- relevel(factor(as.character(m[[v]]), levels = levels(d[[v]])), ref = reference[[v]])
  fit <- lm(reformulate(c("diagnosis_group", "admission_type", "age_band", "prior_inpatient_visits",
                          "prior_outpatient_visits", "prior_emergency_visits"), target), data = m)
  e <- read.csv(file.path("output", "tables", saved)); b <- coef(fit)
  stopifnot(nobs(fit) == nrow(d), setequal(e$term, names(b)), all(abs(round(b[e$term], 4) - e$estimate) < 1e-9))
  unname(fitted(fit))
}
step_of <- function(x) as.integer(ceiling(x / bin_width - 1e-7)) - 1L      # 0 = the step from 0 to 0.02
p_proc <- planned("procedures", c(diagnosis_group = "Other", admission_type = "Emergency", age_band = "[40-50)"), "r01_procedures_estimates.csv")
p_home <- planned("not_home", c(diagnosis_group = "Circulatory", admission_type = "Emergency", age_band = "[40-50)"), "c01_not_home_estimates.csv")
model_proc <- as.data.frame(table(step = step_of(p_proc), procedures = d$procedures), responseName = "patients", stringsAsFactors = FALSE)
model_proc <- model_proc[model_proc$patients > 0, ]
model_proc[] <- lapply(model_proc, as.integer)
model_proc <- model_proc[order(model_proc$procedures, model_proc$step), ]
steps <- seq(min(step_of(p_home)), max(step_of(p_home)))
model_home <- data.frame(step = steps,
                         home = as.integer(table(factor(step_of(p_home[d$not_home == 0]), levels = steps))),
                         not_home = as.integer(table(factor(step_of(p_home[d$not_home == 1]), levels = steps))))
confusion <- read.csv(file.path("output", "tables", "c03_not_home_confusion.csv"))
stopifnot(sum(model_proc$patients) == nrow(d), sum(model_proc$patients * model_proc$procedures) == all_row$procedures,
          sum(model_home$home, model_home$not_home) == nrow(d),
          sum(model_home$home[steps >= 25]) == confusion[2, 2], sum(model_home$not_home[steps >= 25]) == confusion[2, 3])

# ---- Stop if a view does not add up to the whole data ----------------------------------
count_cols <- as.matrix(explorer[paste0("patients_with_", k_values)])
stopifnot(sum(fig10$patients) == nrow(d), sum(fig11$patients) == nrow(d), sum(fig12$not_home) == all_row$not_home,
          sum(fig11$procedures) == all_row$procedures, sum(explorer$patients) == nrow(d),
          sum(explorer$not_home) == all_row$not_home, all(rowSums(count_cols) == explorer$patients),
          sum(count_cols %*% k_values) == all_row$procedures)

# ---- Numbers, tables and equations named in the page -----------------------------------------
begin <- "<!-- BEGIN PAGE DATA (written by scripts/13_interactive_data.R; do not edit by hand) -->"
end   <- "<!-- END PAGE DATA -->"
html <- readLines(page_file, encoding = "UTF-8", warn = FALSE)
b <- which(html == begin); e <- which(html == end)
if (length(b) != 1 || length(e) != 1 || b > e) stop("The page-data markers in docs/index.html are missing or damaged.")
top <- html[seq_len(b)]; bottom <- html[seq(e, length(html))]
named <- function(attribute) {
  m <- regmatches(top, gregexpr(paste0(attribute, '="[^"]*"'), top))
  unique(sub('.*="(.*)"', "\\1", unlist(m)))
}
minus <- "\u2212"; dash <- "\u2013"
plain <- function(x) {          # LaTeX in the generated files to plain text
  x <- gsub("\\\\emph\\{([^}]*)\\}|\\\\text\\{([^}]*)\\}", "\\1\\2", x)
  x <- gsub("\\\\quad ?|\\\\,", " ", x)
  x <- gsub("$-", minus, x, fixed = TRUE); x <- gsub("$", "", x, fixed = TRUE)
  x <- gsub("--", dash, x, fixed = TRUE); x <- gsub("\\%", "%", x, fixed = TRUE)
  x <- trimws(gsub(" +", " ", x))
  if (any(grepl("[\\\\{}$]", x))) stop("Formatting left in: ", x[grepl("[\\\\{}$]", x)][1])
  x
}

tex <- grep("^\\\\defval", readLines(file.path(static_dir, "numbers.tex"), encoding = "UTF-8"), value = TRUE)
numbers <- setNames(plain(sub("^\\\\defval\\{[^}]*\\}\\{([^}]*)\\}.*", "\\1", tex)),
                    sub("^\\\\defval\\{([^}]*)\\}.*", "\\1", tex))
numbers <- sub("^-", minus, numbers)
wanted <- sort(named("data-v"))
if (length(setdiff(wanted, names(numbers)))) stop("The page names numbers that do not exist: ", paste(setdiff(wanted, names(numbers)), collapse = ", "))
numbers <- as.list(numbers[wanted])

read_table <- function(name) {  # a generated tabular: column names, then rows (one cell = a group heading)
  x <- paste(readLines(file.path(static_dir, "tables", paste0(name, ".tex")), encoding = "UTF-8")[-1], collapse = " ")
  x <- sub("^.*?\\\\toprule", "", x, perl = TRUE); x <- sub("\\\\\\\\\\\\bottomrule.*$", "", x)
  x <- gsub("\\\\midrule|\\\\multicolumn\\{[0-9]+\\}\\{@\\{\\}l\\}", "", x)
  rows <- lapply(strsplit(x, "\\\\", fixed = TRUE)[[1]], function(r) {
    r <- trimws(r); if (grepl("^\\{", r)) r <- sub("^\\{(.*)\\}$", "\\1", r)
    plain(strsplit(r, " *& *")[[1]])
  })
  k <- length(rows[[1]])
  stopifnot(all(lengths(rows) %in% c(1, k)))
  list(columns = as.list(rows[[1]]), rows = lapply(rows[-1], as.list))
}
read_md <- function(file, first) {   # a table in a documentation file, as rows of cells
  x <- readLines(file.path("documentation", file), encoding = "UTF-8", warn = FALSE)
  i <- grep(paste0("^\\| ", first, " \\|"), x)[1] + 2
  last <- i; while (last < length(x) && grepl("^\\|", x[last + 1])) last <- last + 1
  strsplit(gsub("^\\| | \\|$", "", x[i:last]), " | ", fixed = TRUE)
}
quotes <- function(x) gsub('"([^"]*)"', "\u201c\\1\u201d", x)
# Codebook: without the two identifier columns, whose names must not be in the page.
cb <- Filter(function(r) !r[1] %in% c("`encounter_id`", "`patient_id`"), read_md("codebook.md", "Name"))
stopifnot(length(cb) == as.integer(numbers$cols) - 2, all(lengths(cb) == 9))
cb <- lapply(cb, function(r) as.list(quotes(c(r[1:6], if (r[8] == "None") paste0(r[7], ", unchanged") else paste0(r[7], ". ", r[8]), r[9]))))
# Wrangling log: the cleaning steps; the identifier's name is replaced by what it is.
wl <- read_md("wrangling_log.md", "Step")
stopifnot(length(wl) == as.integer(numbers$steps), all(lengths(wl) == 6))
wl <- lapply(wl, function(r) as.list(quotes(gsub("`encounter_id`", "encounter number", r[1:5], fixed = TRUE))))
results <- c("procedures_distribution", "admission_type", "slopes_procedures", "slopes_not_home", "classification", "cases")
tables <- c(setNames(lapply(results, read_table), results), list(
  codebook = list(columns = as.list(c("Name", "Label", "Type", "Units", "Allowed values", "Missing", "Source column and change", "Notes")), rows = cb),
  wrangling_log = list(columns = as.list(c("Step", "What changed", "Why", "Rows before", "Rows after")), rows = wl)))
if (!setequal(named("data-table"), names(tables))) stop("The tables named in the page are not the tables built here.")

read_equation <- function(name, left) {
  x <- readLines(file.path(static_dir, "tables", paste0("equation_", name, ".tex")), encoding = "UTF-8")
  x <- paste(sub("^.*=\\{\\}&|^&", "", sub("\\\\\\\\$", "", grep("&", x, value = TRUE))), collapse = "")
  x <- plain(gsub("--", dash, x, fixed = TRUE))
  terms <- strsplit(gsub("([+-])([0-9])", "|\\1 \\2", x), "|", fixed = TRUE)[[1]]
  list(left = left, terms = as.list(trimws(sub("^-", minus, terms))))
}
equations <- list(procedures = read_equation("procedures", "Predicted procedures"),
                  not_home = read_equation("not_home", "Predicted P(not home)"))
stopifnot(setequal(named("data-equation"), names(equations)))

# ---- Write the data -------------------------------------------------------------------------
view <- function(x) list(columns = names(x), rows = unname(lapply(seq_len(nrow(x)), function(i) unname(as.list(x[i, ])))))
page <- list(
  source = "Diabetes 130-US Hospitals for Years 1999-2008, UCI Machine Learning Repository (Clore et al., 2014). First stay of each patient.",
  labels = c(as.list(label[c("diagnosis_group", "admission_type", "age_band", "procedures", "not_home")]),
             list(patients = "Patients (rows)", median_procedures = paste("Median:", label[["procedures"]]),
                  above_both = "Above the all-patient figure on both outcomes")),
  levels = lapply(d[c("diagnosis_group", "admission_type", "age_band")], levels),
  all_patients = all_row,
  limits = list(not_drawn_below = not_drawn_below, small_group_below = small_group_below, bin_width = bin_width, cutoff = 0.5),
  views = list(
    figure_4 = view(fig4), figure_5 = view(fig5), figure_8 = view(fig8),
    figure_9 = list(columns = m_labels, rows = lapply(seq_along(m_labels), function(i) as.list(fig9[i, ]))),
    figure_10 = view(fig10), figure_11 = view(fig11), figure_12 = view(fig12),
    model_procedures = view(model_proc), model_not_home = view(model_home), explorer = view(explorer)),
  numbers = numbers, tables = tables, equations = equations)
json <- as.character(jsonlite::toJSON(page, auto_unbox = TRUE, digits = NA, na = "null"))
if (grepl("_code\"", json)) stop("A code column reached the page data.")
if (any(grepl("encounter_id|patient_id|patient_nbr", c(json, top, bottom)))) stop("An identifier's name is in the page.")
json <- gsub("</", "<\\/", json, fixed = TRUE)                # nothing in the data can end the block early
json <- gsub('],[', '],\n[', json, fixed = TRUE)            # one record per line, easier to read
json <- gsub('("figure_|"model_|"explorer"|"numbers":|"tables":|"equations":)', "\n\\1", json)
save_text <- function(x, f) { con <- file(f, open = "wb"); writeLines(enc2utf8(x), con, sep = "\n", useBytes = TRUE); close(con) }
save_text(c(top, '<script id="page-data" type="application/json">', json, "</script>", bottom), page_file)

# ---- Record the summarizing and rounding in the wrangling log --------------------------------
int <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
drawn <- fig10$patients >= not_drawn_below
one <- sum(explorer$patients == 1); under <- explorer$patients < not_drawn_below
entry <- function(...) paste0("| ", paste(c(...), collapse = " | "), " |")
block <- c(begin, "## Data for the interactive report", "",
  sprintf("Written into the marked block of `docs/index.html` by scripts/13_interactive_data.R from the %s processed rows. These are summaries for display: the processed data keep the same rows and columns, so they are not cleaning steps. No sampling: every view uses all %s patients. No identifier or code column is included. The numbers, result tables and equations in the page's text are copied from the files script 12 writes for the LaTeX report, with the same rounding.", int(nrow(d)), int(nrow(d))), "",
  "| View | How it was summarized | Rounding | Rows used | Records saved |", "|---|---|---|---:|---:|",
  entry("Figure 4", "Patients and total procedures per `diagnosis_group`, ranked by average, plus all patients", "None: whole-number totals", int(nrow(d)), nrow(fig4)),
  entry("Figure 5", "Patients and patients not home per `diagnosis_group`, ranked by share, plus all patients", "None: whole-number totals", int(nrow(d)), nrow(fig5)),
  entry("Figure 8", "Patients and patients not home per `age_band`, plus all patients", "None: whole-number totals", int(nrow(d)), nrow(fig8)),
  entry("Figure 9", sprintf("Correlations between %d variables; `gender` coded 1 = Male, 0 = Female for this view only", length(m_cols)), sprintf("Correlations rounded to %d decimals", cor_digits), int(nrow(d)), length(m_cols)),
  entry("Figure 10", sprintf("Patients and patients not home per `diagnosis_group` and `age_band`; %d empty combinations kept with 0 patients. The page does not draw the %d combinations with 1 to %d patients (%d patients)", sum(fig10$patients == 0), sum(!drawn & fig10$patients > 0), not_drawn_below - 1, sum(fig10$patients[!drawn])), "None: whole-number totals", int(nrow(d)), nrow(fig10)),
  entry("Figure 11", "Patients, total and median procedures per `diagnosis_group` and `admission_type`", "None: totals are whole numbers and medians are exact", int(nrow(d)), nrow(fig11)),
  entry("Figure 12", "Patients, total procedures and patients not home per `diagnosis_group` and `admission_type`; above-both mark set from unrounded figures", "None: whole-number totals", int(nrow(d)), nrow(fig12)),
  entry("Report Figures 8 and 9 (procedures model)", "Patients per number of procedures and predicted value; the planned regression refitted and matched to its saved estimates. Steps with no patients are left out", sprintf("Predictions grouped into steps of %.2f", bin_width), int(nrow(d)), nrow(model_proc)),
  entry("Report Figure 10 (not-home model)", "Patients who went home and who did not, per predicted probability; the planned regression refitted and matched to its saved estimates", sprintf("Predictions grouped into steps of %.2f, the bars of the static figure", bin_width), int(nrow(d)), nrow(model_home)),
  entry("Explorer", sprintf("Patients, patients not home and patients with 0 to %d procedures per `diagnosis_group`, `admission_type` and `age_band`; %d of %d combinations have no patients and are left out. %d combinations have fewer than %d patients (%d patients), %d of them only 1", max(k_values), possible - nrow(explorer), possible, sum(under), not_drawn_below, sum(explorer$patients[under]), one), "None: whole-number counts", int(nrow(d)), nrow(explorer)),
  "", "The page works out averages, shares and differences from these totals and rounds them only when it shows them.", end)
log <- readLines(log_file, encoding = "UTF-8", warn = FALSE)
b <- which(log == begin); e <- which(log == end)
if (length(b) == 1 && length(e) == 1 && b < e) {
  log <- c(log[seq_len(b - 1)], block, log[seq_along(log) > e])
} else if (length(b) == 0 && length(e) == 0) {
  log <- c(log, "", block)
} else stop("The page-data markers in the wrangling log are damaged.")
save_text(log, log_file)

records <- vapply(page$views, function(v) length(v$rows), 1L)
cat(sprintf("%-17s %4d records\n", names(records), records), sep = "")
cat(sprintf("%d numbers, %d tables, %d equations for the text\n", length(numbers), length(tables), length(equations)))
cat(sprintf("%s: %s bytes\n", page_file, int(file.size(page_file))))
