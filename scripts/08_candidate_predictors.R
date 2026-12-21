# Evidence for candidate predictors of the two targets.
# Fits no model. For each predictor the problem statement allows, it measures how
# strongly the predictor goes with each target, and how strongly the candidates
# go with each other. Reads the processed data and changes nothing in it.
#
# Allowed predictors (documentation/proposal.md): age (age_band or age_midpoint),
# gender, admission_type, admission_source, the three prior-year visit counts and
# diagnosis_group. Race, ids, *_code columns and the other target are not used.
#
# Measures
#   Numeric predictor: Pearson correlation with the target.
#   Category predictor: the average (procedures) or share (not_home) in each group,
#     the gap between the highest and lowest group with 30 or more patients, and the
#     correlation ratio (eta): the square root of the share of the target's variation
#     that lies between the group averages. Eta runs from 0 to 1 and is on the same
#     footing as the size of a correlation, so numeric and category candidates can be
#     compared.
#   Pairs of candidates: correlation (two numbers), eta (number and category) or
#     Cramer's V (two categories), all from 0 to 1 in size. Pairs above 0.8 are flagged.

d <- readRDS(file.path("data", "processed", "diabetes_first_stays.rds"))
n_rows <- nrow(d)
targets <- c("procedures", "not_home")
numeric_preds  <- c("age_midpoint", "prior_outpatient_visits", "prior_emergency_visits", "prior_inpatient_visits")
category_preds <- c("age_band", "gender", "admission_type", "admission_source", "diagnosis_group")
candidates <- c(category_preds[1], numeric_preds[1], category_preds[-1], numeric_preds[-1])
stopifnot(!anyNA(d[c(targets, candidates)]))

eta <- function(y, g) {
  m <- ave(y, g); sqrt(sum((m - mean(y))^2) / sum((y - mean(y))^2))
}
cramers_v <- function(a, b) {
  t <- table(a, b); e <- outer(rowSums(t), colSums(t)) / sum(t)
  sqrt(sum((t - e)^2 / e) / (sum(t) * (min(dim(t)) - 1)))
}
scale_factor <- c(procedures = 1, not_home = 100)            # not_home shown as a percentage
unit_name    <- c(procedures = "procedures", not_home = "percentage points")

# ---- 1. Each candidate against each target ----------------------------------
evidence <- list(); groups <- list()
for (tg in targets) {
  y <- d[[tg]]
  for (p in candidates) {
    if (p %in% numeric_preds) {
      evidence[[length(evidence) + 1]] <- data.frame(
        target = tg, predictor = p, kind = "Number", measure = "Correlation",
        value = round(cor(y, d[[p]]), 3), size_0_to_1 = round(abs(cor(y, d[[p]])), 3),
        highest_group = "", lowest_group = "", gap = NA, gap_unit = "", patients = n_rows)
    } else {
      g <- d[[p]]
      a <- aggregate(y, list(group = g), function(v) c(n = length(v), avg = mean(v)))
      a <- data.frame(target = tg, predictor = p, group = as.character(a$group),
                      patients = a$x[, "n"], average = round(a$x[, "avg"] * scale_factor[[tg]], 2))
      groups[[length(groups) + 1]] <- a
      big <- a[a$patients >= 30, ]
      hi <- big[which.max(big$average), ]; lo <- big[which.min(big$average), ]
      e <- eta(y, g)
      evidence[[length(evidence) + 1]] <- data.frame(
        target = tg, predictor = p, kind = "Category", measure = "Correlation ratio (eta)",
        value = round(e, 3), size_0_to_1 = round(e, 3),
        highest_group = sprintf("%s (%s, n = %d)", hi$group, format(hi$average, nsmall = 2), hi$patients),
        lowest_group  = sprintf("%s (%s, n = %d)", lo$group, format(lo$average, nsmall = 2), lo$patients),
        gap = round(hi$average - lo$average, 2), gap_unit = unit_name[[tg]], patients = n_rows)
    }
  }
}
evidence <- do.call(rbind, evidence)
evidence <- evidence[order(evidence$target, -evidence$size_0_to_1), ]
groups <- do.call(rbind, groups)

# ---- 2. Candidates against each other ---------------------------------------
pr <- combn(candidates, 2); pairs <- list()
for (k in seq_len(ncol(pr))) {
  a <- pr[1, k]; b <- pr[2, k]
  if (a %in% numeric_preds && b %in% numeric_preds) { m <- "Correlation"; v <- cor(d[[a]], d[[b]]) }
  else if (a %in% numeric_preds) { m <- "Correlation ratio (eta)"; v <- eta(d[[a]], d[[b]]) }
  else if (b %in% numeric_preds) { m <- "Correlation ratio (eta)"; v <- eta(d[[b]], d[[a]]) }
  else { m <- "Cramer's V"; v <- cramers_v(d[[a]], d[[b]]) }
  pairs[[k]] <- data.frame(first = a, second = b, measure = m, value = round(v, 3),
                           above_0.8 = ifelse(abs(v) > 0.8, "yes", ""), patients = n_rows)
}
pairs <- do.call(rbind, pairs)
pairs <- pairs[order(-abs(pairs$value)), ]

# ---- Save and print ---------------------------------------------------------
dir.create(file.path("output", "tables"), showWarnings = FALSE)
write.csv(evidence, file.path("output", "tables", "m01_candidate_evidence.csv"), row.names = FALSE, na = "")
write.csv(groups,   file.path("output", "tables", "m02_candidate_group_averages.csv"), row.names = FALSE)
write.csv(pairs,    file.path("output", "tables", "m03_candidate_pairs.csv"), row.names = FALSE)

options(width = 200)
cat("Rows:", n_rows, "\n\nEach candidate against each target (strongest first):\n")
print(evidence, row.names = FALSE)
cat("\nGroup averages (procedures: average; not_home: % not home):\n"); print(groups, row.names = FALSE)
cat("\nPairs of candidates:\n"); print(pairs, row.names = FALSE)
