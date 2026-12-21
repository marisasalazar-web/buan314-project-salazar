# Everything the LaTeX report takes from the analysis, written into report/static:
#   numbers.tex   one named value per number used in the text (\val{name} prints it)
#   tables/*.tex  the result tables, the two equations, the codebook and the wrangling log
#   figures/*.png copies of the figures the report uses
# No number in the report is typed by hand: to change one, change the analysis and
# rerun. The files it writes should not be edited by hand.
#
# Sources: output/tables, documentation/codebook.md, wrangling_log.md and
# data_provenance.md, renv.lock. The two planned regressions are refitted only to
# settle rounding (the saved estimates have 4 decimals, so 0.0535 could be 5.3 or 5.4
# points) and to get the largest and smallest errors; the refit must match the saved
# estimates or the script stops.
# It also checks statements the report makes in words ("in all nine groups").

tab <- function(name) read.csv(file.path("output", "tables", name), check.names = FALSE,
                               stringsAsFactors = FALSE, na.strings = "NA")
out_dir <- file.path("report", "static")
dir.create(file.path(out_dir, "tables"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(out_dir, "figures"), recursive = TRUE, showWarnings = FALSE)

# ---- Formatting ---------------------------------------------------------------
fx  <- function(x, d) sprintf(paste0("%.", d, "f"), sign(x) * floor(abs(x) * 10^d + 0.5 + 1e-9) / 10^d)
int <- function(x) formatC(round(x), format = "d", big.mark = ",")
pct <- function(a, b) fx(100 * a / b, 1)
slug <- function(x) gsub("(^-|-$)", "", gsub("[^a-z0-9]+", "-", tolower(x)))
age_key   <- function(b) sub("^\\[(\\d+)-.*", "\\1", b)
age_label <- function(b) {
  lo <- as.integer(age_key(b))
  ifelse(lo == 90, "90 and over", paste0(lo, "--", lo + 9))
}

vals <- list(); srcs <- list()
add <- function(key, value, src) {
  if (!is.null(vals[[key]])) stop("Value defined twice: ", key)
  if (length(value) != 1 || is.na(value) || grepl("NA|NaN|Inf", value)) stop("No value for: ", key)
  vals[[key]] <<- as.character(value); srcs[[key]] <<- src
}
claims <- 0
claim <- function(text, ok) {
  if (!isTRUE(ok)) stop("The report says something the files do not show: ", text)
  claims <<- claims + 1
}

# ---- Source tables --------------------------------------------------------------
q01a <- tab("q01a_procedures_distribution.csv"); names(q01a)[1:3] <- c("k", "n", "share")
q01b <- tab("q01b_procedures_summary.csv")
q02a <- tab("q02a_not_home_share.csv")
q02b <- tab("q02b_not_home_by_destination.csv"); names(q02b)[c(1, 2, 4)] <- c("code", "meaning", "n")
q04  <- tab("q04_procedures_by_diagnosis.csv"); names(q04)[1:7] <- c("g", "n", "mean", "median", "lq", "uq", "diff")
q05  <- tab("q05_not_home_by_diagnosis.csv"); names(q05)[1:5] <- c("g", "n", "yes", "share", "diff")
q06  <- tab("q06_outcomes_by_admission_type.csv"); names(q06)[1:6] <- c("g", "n", "mean", "median", "yes", "share")
q07a <- tab("q07a_procedures_by_age.csv"); names(q07a)[1:3] <- c("g", "n", "mean")
q08  <- tab("q08_not_home_by_age.csv"); names(q08)[1:5] <- c("g", "n", "yes", "share", "step")
q09d <- tab("q09d_outcomes_by_any_prior_visit.csv"); names(q09d)[c(1, 2, 3, 6)] <- c("v", "visits", "n", "yes")
q09e <- tab("q09e_correlation_matrix_all_numeric.csv")
f_name <- list.files(file.path("output", "tables"), pattern = "^q09f_pairs_at_least_")
q09f <- tab(f_name)
q12b <- tab("q12b_both_outcomes_diagnosis_and_type.csv")
names(q12b)[1:9] <- c("g", "t", "n", "mean", "yes", "share", "m_up", "s_up", "both")
q12c <- tab("q12c_both_outcomes_diagnosis_and_age.csv")
names(q12c)[1:10] <- c("g", "a", "n", "mean", "yes", "share", "m_up", "s_up", "both", "small")
q12a <- tab("q12a_both_outcomes_single_groups.csv"); names(q12a)[c(1, 2, 9)] <- c("v", "g", "both")
m02 <- tab("m02_candidate_group_averages.csv"); m03 <- tab("m03_candidate_pairs.csv")
r01 <- tab("r01_procedures_estimates.csv"); r02 <- tab("r02_procedures_fit.csv")
c01 <- tab("c01_not_home_estimates.csv");   c02 <- tab("c02_not_home_fit.csv")
c03 <- tab("c03_not_home_confusion.csv");   p01 <- tab("p01_case_predictions.csv")
fit <- function(t, m) { v <- t$value[t$measure == m]; stopifnot(length(v) == 1); v }

# ---- Counts, cleaning steps, codebook, provenance, versions -----------------------
read_md_rows <- function(path, first_header) {
  l <- readLines(path, encoding = "UTF-8", warn = FALSE)
  at <- grep(paste0("^\\| ", first_header, " \\|"), l)[1]
  rows <- list(); i <- at + 2
  while (i <= length(l) && grepl("^\\|", l[i])) {
    cells <- strsplit(sub("\\|\\s*$", "", sub("^\\|", "", l[i])), " \\| ")[[1]]
    rows[[length(rows) + 1]] <- trimws(cells); i <- i + 1
  }
  if (length(unique(lengths(rows))) != 1) stop("Uneven table in ", path)
  do.call(rbind, rows)
}
log_rows <- read_md_rows("documentation/wrangling_log.md", "Step")
codebook <- read_md_rows("documentation/codebook.md", "Name")
num <- function(x) as.numeric(gsub(",", "", x))
provenance <- paste(readLines("documentation/data_provenance.md", encoding = "UTF-8", warn = FALSE), collapse = "\n")
grab <- function(text, pattern, what) {
  m <- regmatches(text, regexec(pattern, text, perl = TRUE))[[1]]
  if (length(m) < 2) stop("Not found: ", what)
  m[-1]
}

N <- fit(r02, "Rows used")
stopifnot(N == fit(c02, "Rows used"), N == num(log_rows[nrow(log_rows), 5]))
yes_all <- q02a[2, 3]; home_all <- q02a[1, 3]
add("n", int(N), "r02")
raw <- num(grab(provenance, "\\| diabetic_data\\.csv \\|[^|]*\\|[^|]*\\| ([\\d,]+) \\| (\\d+) \\|", "raw file size"))
add("raw.rows", int(raw[1]), "data_provenance.md"); add("raw.cols", int(raw[2]), "data_provenance.md")
add("cols", nrow(codebook), "codebook.md")
dl <- as.Date(grab(provenance, "Downloaded by Marisa on (\\d{4}-\\d{2}-\\d{2})", "download date"))
add("download.date", paste0(month.name[as.integer(format(dl, "%m"))], " ", as.integer(format(dl, "%d")), ", ", format(dl, "%Y")),
    "data_provenance.md")
days <- grab(provenance, "a stay of (\\d+) to (\\d+) days", "length of stay limits")
add("stay.min", days[1], "data_provenance.md"); add("stay.max", days[2], "data_provenance.md")
add("steps", nrow(log_rows), "wrangling_log.md")
for (i in seq_len(nrow(log_rows))) {
  s <- log_rows[i, 1]
  add(paste0("step.", s, ".after"), log_rows[i, 5], "wrangling_log.md")
  add(paste0("step.", s, ".removed"), int(num(log_rows[i, 4]) - num(log_rows[i, 5])), "wrangling_log.md")
}
add("unknown.pct", pct(num(vals[["step.4.removed"]]), num(vals[["step.3.after"]])), "wrangling_log.md, steps 3 and 4")
add("order.signs", grab(log_rows[2, 2], "\\((\\d+) remain", "patients with unclear order"), "wrangling_log.md, step 2")
cb <- function(name, col) codebook[codebook[, 1] == paste0("`", name, "`"), col]
add("race.missing", grab(cb("race", 6), "\\(([\\d,]+)\\)", "missing race"), "codebook.md")
for (v in c("inpatient", "outpatient", "emergency")) {
  r <- grab(cb(paste0("prior_", v, "_visits"), 5), "^(\\d+) to (\\d+)", "visit range")
  add(paste0(v, ".min"), r[1], "codebook.md"); add(paste0(v, ".max"), r[2], "codebook.md")
}
lock <- paste(readLines("renv.lock", warn = FALSE), collapse = "\n")
add("r.version", grab(lock, '"R": \\{\\s*"Version": "([0-9.]+)"', "R version"), "renv.lock")
add("ggplot2.version", grab(lock, '"ggplot2": \\{\\s*"Package": "ggplot2",\\s*"Version": "([0-9.]+)"', "ggplot2 version"), "renv.lock")

# ---- The two outcomes -------------------------------------------------------------
add("mean", fx(q01b[1, 2], 2), "q01b"); add("median", q01b[1, 3], "q01b"); add("sd", fx(q01b[1, 4], 2), "q01b")
add("proc.min", q01b[1, 7], "q01b"); add("proc.max", q01b[1, 8], "q01b"); add("at.max.n", int(q01b[1, 9]), "q01b")
add("before.max", q01b[1, 8] - 1, "q01b")
for (i in seq_len(nrow(q01a))) add(paste0("proc.", q01a$k[i], ".pct"), pct(q01a$n[i], N), "q01a")
add("yes.n", int(yes_all), "q02a"); add("yes.pct", pct(yes_all, N), "q02a"); add("home.pct", pct(home_all, N), "q02a")
add("hh.as.home.pct", pct(q02a[3, 3], N), "q02a"); add("not.hh.n", int(q02a[3, 3]), "q02a")
dest <- function(code) q02b$n[q02b$code == code]
add("snf.n", int(dest(3)), "q02b"); add("hh.n", int(dest(6)), "q02b"); add("ama.n", int(dest(7)), "q02b")
add("hospice.n", int(sum(q02b$n[grepl("^Hospice", q02b$meaning)])), "q02b")

# ---- Groups --------------------------------------------------------------------------
dx <- q04$g[q04$g != "All patients"]
add("dx.count", length(dx), "q04")
for (g in dx) {
  a <- q04[q04$g == g, ]; b <- q05[q05$g == g, ]; k <- paste0("dx.", slug(g))
  add(paste0(k, ".n"), int(a$n), "q04"); add(paste0(k, ".mean"), fx(a$mean, 2), "q04")
  add(paste0(k, ".yes"), pct(b$yes, b$n), "q05"); add(paste0(k, ".of.all"), pct(a$n, N), "q04")
  add(paste0(k, ".yes.round"), fx(100 * b$yes / b$n, 0), "q05"); add(paste0(k, ".over"), fx(b$diff, 0), "q05")
  add(paste0(k, ".median"), a$median, "q04"); add(paste0(k, ".uq"), a$uq, "q04")
}
types <- c("Emergency", "Urgent", "Elective", "Not recorded")
for (t in types) {
  a <- q06[q06$g == t, ]; k <- paste0("type.", slug(t))
  add(paste0(k, ".n"), int(a$n), "q06"); add(paste0(k, ".mean"), fx(a$mean, 2), "q06")
  add(paste0(k, ".yes"), pct(a$yes, a$n), "q06"); add(paste0(k, ".of.all"), pct(a$n, N), "q06")
}
rec <- q06[q06$g %in% types[1:3], ]
add("type.gap", fx(max(100 * rec$yes / rec$n) - min(100 * rec$yes / rec$n), 1), "q06")
ages <- q08$g[q08$g != "All patients"]
add("age.count", length(ages), "q08")
for (a in ages) {
  b <- q08[q08$g == a, ]; k <- paste0("age.", age_key(a))
  add(paste0(k, ".n"), int(b$n), "q08"); add(paste0(k, ".yes.n"), int(b$yes), "q08")
  add(paste0(k, ".yes"), pct(b$yes, b$n), "q08"); add(paste0(k, ".mean"), fx(q07a$mean[q07a$g == a], 2), "q07a")
}
share <- function(a) { b <- q08[q08$g == a, ]; 100 * b$yes / b$n }
add("age.step.80", fx(share("[80-90)") - share("[70-80)"), 1), "q08")
add("under30.n", int(sum(q08$n[q08$g %in% c("[0-10)", "[10-20)", "[20-30)")])), "q08")
add("combos", nrow(q12b), "q12b")
for (i in seq_len(nrow(q12b))) {
  b <- q12b[i, ]; k <- paste0("dt.", slug(b$g), ".", slug(b$t))
  add(paste0(k, ".n"), int(b$n), "q12b"); add(paste0(k, ".mean"), fx(b$mean, 2), "q12b")
  add(paste0(k, ".yes"), pct(b$yes, b$n), "q12b"); add(paste0(k, ".home"), pct(b$n - b$yes, b$n), "q12b")
}
for (i in which(q12c$n > 0)) {
  b <- q12c[i, ]; k <- paste0("da.", slug(b$g), ".", age_key(b$a))
  add(paste0(k, ".n"), int(b$n), "q12c"); add(paste0(k, ".mean"), fx(b$mean, 2), "q12c")
  add(paste0(k, ".yes"), pct(b$yes, b$n), "q12c")
}
cell <- function(g, t, what) q12b[q12b$g == g & q12b$t == t, what]
type_gap <- function(g) cell(g, "Elective", "mean") - cell(g, "Emergency", "mean")
add("gap.circulatory", fx(type_gap("Circulatory"), 2), "q12b"); add("gap.respiratory", fx(type_gap("Respiratory"), 2), "q12b")
add("smallest.combo", int(min(q12b$n)), "q12b")
min_cell <- as.integer(grab(names(tab("q10_not_home_by_diagnosis_and_age.csv"))[6], "Fewer than (\\d+)", "smallest cell"))
add("min.cell", min_cell, "q10")
up <- q12b[q12b$both == "Yes", ]
add("both.count", nrow(up), "q12b"); add("both.n", int(sum(up$n)), "q12b"); add("both.pct", pct(sum(up$n), N), "q12b")
add("both.unrecorded.n", int(sum(up$n[up$t == "Not recorded"])), "q12b")
up_age <- q12c[q12c$both == "Yes" & q12c$n >= min_cell, ]
add("both.age.count", nrow(up_age), "q12c")

# ---- Correlations, gender ----------------------------------------------------------------
cm <- as.matrix(q09e[, -(1:2)]); dimnames(cm) <- NULL   # order: procedures, not home, age, outpatient, emergency, inpatient, gender
add("cor.proc.home", fx(cm[1, 2], 2), "q09e"); add("cor.age.home", fx(cm[2, 3], 2), "q09e")
add("cor.inp.home", fx(cm[2, 6], 2), "q09e"); add("cor.proc.age", fx(cm[1, 3], 2), "q09e")
add("cor.floor", sub("^q09f_pairs_at_least_(.*)\\.csv$", "\\1", f_name), "q09f")
inp <- q09d[grepl("inpatient", q09d$v), ]
add("inp.some.n", int(inp$n[2]), "q09d"); add("inp.some.yes", pct(inp$yes[2], inp$n[2]), "q09d")
add("inp.none.yes", pct(inp$yes[1], inp$n[1]), "q09d")
gen <- function(target, group) m02$average[m02$target == target & m02$predictor == "gender" & m02$group == group]
for (g in c("Male", "Female")) {
  add(paste0("gender.", slug(g), ".mean"), fx(gen("procedures", g), 2), "m02")
  add(paste0("gender.", slug(g), ".yes"), fx(gen("not_home", g), 1), "m02")
}
add("cramer.v", fx(m03$value[m03$first == "admission_type" & m03$second == "admission_source"], 3), "m03")

# ---- Models ----------------------------------------------------------------------------------
d <- readRDS(file.path("data", "processed", "diabetes_first_stays.rds"))
refit <- function(target, dx_ref, saved) {
  z <- d
  z$age_band <- relevel(factor(as.character(z$age_band)), ref = "[40-50)")
  z$diagnosis_group <- relevel(factor(as.character(z$diagnosis_group)), ref = dx_ref)
  z$admission_type <- relevel(factor(as.character(z$admission_type)), ref = "Emergency")
  m <- lm(reformulate(c("age_band", "diagnosis_group", "admission_type", "prior_inpatient_visits",
                        "prior_outpatient_visits", "prior_emergency_visits"), target), data = z)
  b <- coef(m)[saved$term]
  if (anyNA(b) || any(abs(b - saved$estimate) > 0.000051)) stop("Refit does not match the saved estimates: ", target)
  list(b = b, m = m)
}
mp <- refit("procedures", "Other", r01); mh <- refit("not_home", "Circulatory", c01)
term_key <- function(e) {
  ifelse(e$variable == "(Intercept)", "int",
  ifelse(e$variable == "age_band", paste0("age.", age_key(e$category)),
  ifelse(grepl("^prior_", e$variable), sub("^prior_(.*)_visits$", "\\1", e$variable), slug(e$category))))
}
kp <- term_key(r01); kh <- term_key(c01)
names(mp$b) <- kp; names(mh$b) <- kh
for (i in seq_along(kp)) {
  add(paste0("p.", kp[i]), fx(abs(mp$b[i]), 2), "r01"); add(paste0("p3.", kp[i]), fx(abs(mp$b[i]), 3), "r01")
  add(paste0("p4.", kp[i]), fx(r01$estimate[i], 4), "r01")
}
for (i in seq_along(kh)) {
  add(paste0("h.", kh[i]), fx(100 * abs(mh$b[i]), 1), "c01"); add(paste0("h3.", kh[i]), fx(abs(mh$b[i]), 3), "c01")
  add(paste0("h4.", kh[i]), fx(c01$estimate[i], 4), "c01")
}
add("p.pvalue.60", fx(r01$p_value[kp == "age.60"], 2), "r01")
visits <- c("inpatient", "outpatient", "emergency")
add("p.visit.limit", fx(ceiling(max(abs(mp$b[visits])) / 0.05) * 0.05, 2), "r01, rounded up")
add("h.type.limit", ceiling(100 * max(abs(mh$b[c("urgent", "elective", "not-recorded")]))), "c01, rounded up")
r2p <- fit(r02, "R-squared"); r2h <- fit(c02, "R-squared"); rmse <- fit(r02, "Root mean squared error (procedures)")
add("p.r2", fx(r2p, 3), "r02"); add("p.r2.pct", fx(100 * r2p, 1), "r02")
add("h.r2", fx(r2h, 3), "c02"); add("h.r2.pct", fx(100 * r2h, 1), "c02")
add("unexplained.floor", floor(100 * (1 - max(r2p, r2h)) / 10) * 10, "r02 and c02, rounded down")
add("p.rmse", fx(rmse, 2), "r02"); add("p.rmse.cut", fx(100 * (1 - rmse / q01b[1, 4]), 0), "r02 and q01b")
add("p.fit.limit", ceiling(max(fitted(mp$m))), "refit, rounded up")
add("p.err.max", fx(max(resid(mp$m)), 0), "refit"); add("p.err.min", fx(min(resid(mp$m)), 0), "refit")
add("cutoff", fit(c02, "Cutoff for predicting yes (not home)"), "c02")
tn <- c03[1, 2]; fn <- c03[1, 3]; fp <- c03[2, 2]; tp <- c03[2, 3]
stopifnot(tn + fn + fp + tp == N, fn + tp == yes_all)
add("right.n", int(tn + tp), "c03"); add("right.pct", pct(tn + tp, N), "c03")
add("gain", fx(100 * (tn + tp - home_all) / N, 1), "c03 and q02a")
add("flag.n", int(fp + tp), "c03"); add("flag.pct", pct(fp + tp, N), "c03"); add("tp.n", int(tp), "c03")
add("flag.right", pct(tp, fp + tp), "c03"); add("found", pct(tp, yes_all), "c03")
add("missed", pct(fn, yes_all), "c03"); add("missed.n", int(fn), "c03")
lo <- fit(c02, "Predictions below 0"); hi <- fit(c02, "Predictions above 1")
add("prob.min", fx(fit(c02, "Smallest predicted probability"), 3), "c02"); add("prob.max", fx(fit(c02, "Largest predicted probability"), 3), "c02")
add("below.n", int(lo), "c02"); add("below.pct", fx(100 * lo / N, 2), "c02")
add("above.n", int(hi), "c02"); add("above.pct", fx(100 * hi / N, 2), "c02"); add("outside.pct", fx(100 * (lo + hi) / N, 2), "c02")
for (i in 1:3) {
  add(paste0("case.", i, ".proc"), fx(p01$predicted_procedures[i], 2), "p01")
  add(paste0("case.", i, ".prob"), fx(p01$predicted_probability_not_home[i], 2), "p01")
  add(paste0("case.", i, ".same.all"), int(p01$patients_same_on_all_six_predictors[i]), "p01")
}
add("case.3.visits", fx(100 * p01$prior_inpatient_visits[3] * mh$b["inpatient"], 1), "c01 and p01")

# ---- The referral rule: everyone 80 or over, plus injury and musculoskeletal at 60 to 79 ----------
rule <- q12c$a %in% c("[80-90)", "[90-100)") |
  (q12c$g %in% c("Injury", "Musculoskeletal") & q12c$a %in% c("[60-70)", "[70-80)"))
rn <- sum(q12c$n[rule]); ry <- sum(q12c$yes[rule])
add("rule.n", int(rn), "q12c"); add("rule.pct", pct(rn, N), "q12c"); add("rule.yes.n", int(ry), "q12c")
add("rule.right", pct(ry, rn), "q12c"); add("rule.found", pct(ry, yes_all), "q12c")

# ---- Statements made in words -----------------------------------------------------------------------
claim("elective above emergency in all nine diagnosis groups", all(sapply(dx, type_gap) > 0) && length(dx) == 9)
claim("counts fall steadily, then rise at the maximum", all(diff(q01a$n)[1:5] < 0) && diff(q01a$n)[6] > 0)
claim("the two largest destinations are skilled nursing and home health",
      setequal(head(q02b$code[q02b$code != "1"][order(-q02b$n[q02b$code != "1"])], 2), c("3", "6")))
claim("neoplasms and circulatory have the most procedures and are below average on not home",
      setequal(dx[order(-q04$mean[match(dx, q04$g)])][1:2], c("Neoplasms", "Circulatory")) &&
        all(q05$diff[q05$g %in% c("Neoplasms", "Circulatory")] < 0))
above <- pmax(q04$diff, 0) * q04$n
claim("circulatory is most of the volume above average", above[q04$g == "Circulatory"] > sum(above) / 2)
claim("elective is about twice emergency", abs(q06$mean[3] / q06$mean[1] - 2) < 0.1)
claim("elective circulatory is the heaviest combination, then urgent circulatory, then elective neoplasms",
      identical(with(q12b[order(-q12b$mean), ][1:3, ], paste(g, t)), c("Circulatory Elective", "Circulatory Urgent", "Neoplasms Elective")))
claim("procedures peak at 60 to 69", q07a$g[which.max(replace(q07a$mean, q07a$g == "All patients", 0))] == "[60-70)")
s <- sapply(ages, share)
claim("not home rises in every band; largest step is 70s to 80s; passes average in the 70s",
      all(diff(s) > 0) && which.max(diff(s)) == 8 && s[7] < 100 * yes_all / N && s[8] > 100 * yes_all / N)
shown <- q12c[q12c$n >= min_cell, ]; shown$lo <- as.integer(age_key(shown$a)); shown$s <- 100 * shown$yes / shown$n
claim("from the 40s up the share climbs in every diagnosis group",
      all(sapply(dx, function(g) all(diff(shown$s[shown$g == g & shown$lo >= 40]) > 0))))
crossing <- sapply(dx, function(g) min(shown$lo[shown$g == g & shown$s > 100 * yes_all / N & shown$lo >= 40]))
claim("ages at which groups cross the average", crossing["Injury"] == 50 && crossing["Musculoskeletal"] == 50 &&
        crossing["Diabetes"] == 60 && all(crossing[c("Respiratory", "Digestive")] == 80) &&
        all(crossing[setdiff(dx, c("Injury", "Musculoskeletal", "Diabetes", "Respiratory", "Digestive"))] == 70))
claim("only injury and musculoskeletal are above both by diagnosis",
      setequal(q12a$g[q12a$both == "Yes" & grepl("diagnosis", q12a$v)], c("Injury", "Musculoskeletal")))
claim("emergency injury has the second-highest share", rank(-q12b$yes / q12b$n)[q12b$g == "Injury" & q12b$t == "Emergency"] == 2)
claim("four of the groups above both are Not recorded", sum(up$t == "Not recorded") == 4)
claim("largest age group above both is circulatory in the 70s; musculoskeletal and injury in 50s to 70s qualify",
      up_age$g[which.max(up_age$n)] == "Circulatory" && up_age$a[which.max(up_age$n)] == "[70-80)" &&
        all(outer(c("Injury", "Musculoskeletal"), c("[50-60)", "[60-70)", "[70-80)"), paste) %in% paste(up_age$g, up_age$a)))
claim("only one correlation reaches the floor; inpatient and not home is the largest for visits",
      nrow(q09f) == 1 && which.max(abs(c(cm[1, 4:6], cm[2, 4:6]))) == 6)
claim("one patient in nine has no recorded type", round(N / q06$n[4]) == 9)
claim("no rows lost to missing values", fit(r02, "Rows left out for missing values") == 0 && fit(c02, "Rows left out for missing values") == 0)
claim("most musculoskeletal stays are elective", cell("Musculoskeletal", "Elective", "n") > q04$n[q04$g == "Musculoskeletal"] / 2)
claim("diabetes patients are younger on average than circulatory, and higher within each band from the 40s", {
  avg <- function(g) with(q12c[q12c$g == g, ], sum(n * (as.integer(age_key(a)) + 5)) / sum(n))
  sh <- function(g) shown$s[shown$g == g & shown$lo >= 40]
  avg("Diabetes") < avg("Circulatory") && all(sh("Diabetes") > sh("Circulatory"))
})
claim("the circulatory elective gap is nearly twice the model's elective slope",
      abs(type_gap("Circulatory") / mp$b["elective"] - 2) < 0.2)
claim("five patients would return if deaths were removed first",
      grepl("let 5 patients back in", paste(readLines("documentation/proposal.md", encoding = "UTF-8", warn = FALSE), collapse = " ")))
claim("only seven patients match case 3", p01$patients_same_on_all_six_predictors[3] == 7)

# ---- LaTeX writers ------------------------------------------------------------------------------------
note <- "% Written by scripts/12_report_inputs.R from the saved results. Do not edit by hand."
save_tex <- function(name, lines) writeLines(c(note, lines), file.path(out_dir, "tables", paste0(name, ".tex")), useBytes = TRUE)
tex <- function(x) {                       # Markdown table cell to LaTeX
  part <- strsplit(x, "`", fixed = TRUE)[[1]]
  esc <- function(s) gsub("([&%$#_])", "\\\\\\1", s)
  for (i in seq_along(part)) {
    if (i %% 2 == 0) part[i] <- paste0("\\texttt{", gsub("\\_", "\\_\\allowbreak{}", esc(part[i]), fixed = TRUE), "}")
    else part[i] <- gsub("[", "{[}", gsub('"([^"]*)"', "``\\1''", esc(part[i])), fixed = TRUE)
  }
  r <- paste(part, collapse = "")
  if (grepl("[^ -~]", r)) stop("Character LaTeX may not print: ", r)
  r
}

save_tex("procedures_distribution", c(
  sprintf("\\begin{tabular}{@{}l%s@{}}\\toprule", strrep("r", nrow(q01a))),
  paste0("Procedures & ", paste(q01a$k, collapse = " & "), "\\\\\\midrule"),
  paste0("Patients & ", paste(int(q01a$n), collapse = " & "), "\\\\"),
  paste0("Share & ", paste0(pct(q01a$n, N), "\\%", collapse = " & "), "\\\\\\bottomrule"),
  "\\end{tabular}"))

row6 <- function(g, end) { a <- q06[q06$g == g, ]
  sprintf("%s & %s & %s & %s & %s\\%%\\\\%s", g, int(a$n), fx(a$mean, 2), int(a$yes), pct(a$yes, a$n), end) }
save_tex("admission_type", c(
  "\\begin{tabular}{@{}lrrrr@{}}\\toprule",
  "Admission type & Patients & Average procedures & Not home (count) & Not home (share)\\\\\\midrule",
  row6("Emergency", ""), row6("Urgent", ""), row6("Elective", ""), row6("Not recorded", "\\midrule"),
  row6("All patients", "\\bottomrule"), "\\end{tabular}"))

save_tex("classification", c(
  "\\begin{tabular}{@{}lrrr@{}}\\toprule",
  " & Actually home & Actually not home & Total\\\\\\midrule",
  sprintf("Predicted home & %s & %s & %s\\\\", int(tn), int(fn), int(tn + fn)),
  sprintf("Predicted not home & %s & %s & %s\\\\\\midrule", int(fp), int(tp), int(fp + tp)),
  sprintf("Total & %s & %s & %s\\\\\\bottomrule", int(tn + fp), int(fn + tp), int(N)), "\\end{tabular}"))

word <- c("one", "two", "three", "four", "five", "six")
case_text <- function(i) {
  r <- p01[i, ]
  many <- function(n, one) if (n == 0) NULL else paste0(word[n], " ", one, if (n > 1) "s" else "")
  v <- c(many(r$prior_inpatient_visits, "prior inpatient stay"), many(r$prior_outpatient_visits, "outpatient visit"),
         many(r$prior_emergency_visits, "emergency visit"))
  sprintf("%d. %s, %s, aged %s, %s", i, r$diagnosis_group, tolower(r$admission_type), age_label(r$age_band),
          if (is.null(v)) "no prior visits" else paste(v, collapse = " and "))
}
save_tex("cases", c(
  "\\begin{tabular}{@{}L{2.9in}rrr@{}}\\toprule",
  "Case & Procedures & P(not home) & Similar patients\\\\\\midrule",
  sapply(1:3, function(i) sprintf("%s & %s & %s & %s\\\\%s", case_text(i), vals[[paste0("case.", i, ".proc")]],
         vals[[paste0("case.", i, ".prob")]], int(p01$patients_same_age_diagnosis_admission[i]), if (i == 3) "\\bottomrule" else "")),
  "\\end{tabular}"))

heading <- c(diagnosis_group = "Diagnosis group", admission_type = "Admission type", age_band = "Age band")
slopes <- function(name, e, b, meaning) {
  l <- c("\\begin{tabular}{@{}lrrl@{}}\\toprule",
         "Predictor & Slope & Std. error & Meaning, other predictors held fixed\\\\\\midrule")
  last <- ""
  for (i in which(e$variable != "(Intercept)")) {
    v <- e$variable[i]; prior <- grepl("^prior_", v); block <- if (prior) "prior" else v
    ref <- if (v == "age_band") age_label(e$compared_with[i]) else e$compared_with[i]
    if (block != last) l <- c(l, sprintf("\\multicolumn{4}{@{}l}{\\emph{%s}}\\\\",
      if (prior) "Prior-year visits, per additional visit" else paste0(heading[[v]], ", compared with ", ref)))
    last <- block
    label <- if (prior) { x <- sub("^prior_(.*)_visits$", "\\1", v); paste0(toupper(substr(x, 1, 1)), substring(x, 2), " visits") }
             else if (v == "age_band") age_label(e$category[i]) else e$category[i]
    l <- c(l, sprintf("\\quad %s & $%s$ & %s & %s\\\\", label, fx(e$estimate[i], 4), fx(e$std_error[i], 4),
      if (e$p_value[i] >= 0.05) paste("No clear difference from", ref)
      else paste(meaning(b[i]), if (prior) "per visit" else paste("than", ref))))
  }
  l[length(l)] <- paste0(l[length(l)], "\\bottomrule")
  save_tex(name, c(l, "\\end{tabular}"))
}
slopes("slopes_procedures", r01, mp$b, function(b) paste(fx(abs(b), 2), if (b > 0) "more procedures" else "fewer procedures"))
slopes("slopes_not_home", c01, mh$b, function(b) paste(fx(100 * abs(b), 1), "points", if (b > 0) "higher" else "lower"))

equation <- function(name, left, e) {
  term <- function(i) {
    v <- e$variable[i]
    what <- if (grepl("^prior_", v)) paste0("\\text{", gsub("_", " ", v), "}")
            else if (v == "age_band") paste0("[\\text{Age ", age_label(e$category[i]), "}]") else paste0("[\\text{", e$category[i], "}]")
    paste0(if (e$estimate[i] < 0) "-" else "+", fx(abs(e$estimate[i]), 4), "\\,", what)
  }
  t <- sapply(which(e$variable != "(Intercept)"), term)
  l <- tapply(t, ceiling(seq_along(t) / 3), paste, collapse = "")
  l <- paste0("&", l, c(rep("\\\\", length(l) - 1), ""))
  save_tex(name, c("{\\small\\begin{align*}", sprintf("%s={}&%s\\\\", left, fx(e$estimate[e$variable == "(Intercept)"], 4)), l, "\\end{align*}}"))
}
equation("equation_procedures", "\\widehat{\\text{Procedures}}", r01)
equation("equation_not_home", "\\widehat{P}(\\text{not home})", c01)

long_table <- function(name, label, cols, head, rows) {
  h <- paste0("\\toprule ", paste0("\\textbf{", head, "}", collapse = " & "), "\\\\\\midrule")
  save_tex(name, c("{\\footnotesize\\setlength{\\tabcolsep}{3pt}", sprintf("\\begin{longtable}{@{}%s@{}}", cols),
    sprintf("\\caption{\\longcaption}\\label{%s}\\\\", label), h, "\\endfirsthead", h, "\\endhead", "\\bottomrule\\endfoot",
    paste0(apply(rows, 1, paste, collapse = " & "), "\\\\[2pt]"), "\\end{longtable}}"))
}
cb_from <- ifelse(codebook[, 8] == "None", paste0(codebook[, 7], ", unchanged"), paste0(codebook[, 7], ". ", codebook[, 8]))
cb_rows <- cbind(codebook[, 1:6], cb_from, codebook[, 9])
cb_rows[] <- vapply(cb_rows, tex, "")
long_table("codebook", "tab:codebook", "L{1.4in}L{1.25in}L{0.65in}L{0.7in}L{1.1in}L{0.55in}L{1.3in}L{1.4in}",
           c("Name", "Label", "Type", "Units", "Allowed values", "Missing", "Source column and change", "Notes"), cb_rows)
stopifnot(all(log_rows[, 6] == "scripts/03_clean_data.R"))   # the appendix says so in a sentence instead of a column
lg <- log_rows[, 1:5]; lg[] <- vapply(lg, tex, "")
long_table("wrangling_log", "tab:log", "L{0.4in}L{4.1in}L{2.7in}L{0.6in}L{0.6in}",
           c("Step", "What changed", "Why", "Rows before", "Rows after"), lg)

# ---- Values and figures the report's own files ask for ---------------------------------------------------
section_files <- list.files(file.path(out_dir, "sections"), pattern = "\\.tex$", full.names = TRUE)
used <- names(vals)
if (length(section_files) > 0) {
  text <- unlist(lapply(c(section_files, file.path(out_dir, "references.bib")), readLines, encoding = "UTF-8", warn = FALSE))
  find <- function(pattern) unique(sub(pattern, "\\1", unlist(regmatches(text, gregexpr(pattern, text)))))
  used <- sort(find("\\\\val\\{([^}]*)\\}"))
  missing <- setdiff(used, names(vals))
  if (length(missing) > 0) stop("The report asks for values that do not exist: ", paste(missing, collapse = ", "))
  figs <- find("\\\\fig(?:\\[[^]]*\\])?\\{([^}]*)\\}")
  figs <- sub("^\\\\fig(\\[[^]]*\\])?\\{", "", sub("\\}$", "", figs))
  src <- file.path("output", "figures", paste0(figs, ".png"))
  if (!all(file.exists(src))) stop("Missing figure: ", paste(src[!file.exists(src)], collapse = ", "))
  stopifnot(file.copy(src, file.path(out_dir, "figures"), overwrite = TRUE))
  cat(length(figs), "figures copied\n")
}
writeLines(c(note, sprintf("\\defval{%s}{%s}%% %s", used, unlist(vals[used]), unlist(srcs[used]))),
           file.path(out_dir, "numbers.tex"), useBytes = TRUE)
cat(length(used), "values written to numbers.tex;", claims, "statements in words checked;",
    length(list.files(file.path(out_dir, "tables"))), "table and equation files written\n")
