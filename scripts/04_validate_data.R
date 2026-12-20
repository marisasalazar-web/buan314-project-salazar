# 04_validate_data.R
# Checks the processed data against the codebook and the wrangling log.
#
# CHECK ONLY: it reads files and prints results. It writes and changes nothing.
# Every test runs, the full list is printed, and then the script stops with an
# error naming the failed tests, if there are any.
#
# Ranges and allowed values are read from documentation/codebook.md, so this
# script and the codebook cannot drift apart. If a test fails, find out why;
# do not loosen the test.
#
# Uses base R only. Run from the project folder:
#   source("scripts/04_validate_data.R")

csv_file  <- file.path("data", "processed", "diabetes_first_stays.csv")
rds_file  <- file.path("data", "processed", "diabetes_first_stays.rds")
raw_file  <- file.path("data", "raw", "diabetic_data.csv")
map_file  <- file.path("data", "raw", "IDS_mapping.csv")
book_file <- file.path("documentation", "codebook.md")
log_file  <- file.path("documentation", "wrangling_log.md")
expected_rows <- 67169L

# ---- Helpers ----------------------------------------------------------------
num <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
read_text <- function(f) read.csv(f, colClasses = "character", check.names = FALSE,
                                  na.strings = character(0))
results <- list()
test <- function(group, name, ok, detail) {
  results[[length(results) + 1]] <<- data.frame(group = group, name = name,
                                                pass = isTRUE(ok), detail = detail)
}
# Rows of the first markdown table whose header starts with the given name.
read_table <- function(file, first) {
  x <- readLines(file, encoding = "UTF-8")
  h <- grep(paste0("^\\| ", first, " \\|"), x)
  if (length(h) != 1) stop("Cannot find one table starting with '", first, "' in ", file, call. = FALSE)
  end <- h; while (end < length(x) && startsWith(x[end + 1], "|")) end <- end + 1
  cells <- function(l) trimws(strsplit(sub("\\|\\s*$", "", sub("^\\|", "", l)), "|", fixed = TRUE)[[1]])
  body <- lapply(x[(h + 2):end], cells)
  if (any(lengths(body) != length(cells(x[h])))) stop("A table row in ", file, " has the wrong number of cells.", call. = FALSE)
  setNames(as.data.frame(do.call(rbind, body)), cells(x[h]))
}
to_int <- function(x) as.integer(gsub(",", "", x))
show_bad <- function(bad) if (!length(bad)) "" else
  paste0("; unexpected: ", paste(head(unique(bad), 5), collapse = ", "), " (", num(length(bad)), " rows)")

d    <- read_text(csv_file)
book <- read_table(book_file, "Name")
book$Name <- gsub("`", "", book$Name)
steps <- read_table(log_file, "Step")
before <- to_int(steps[["Rows before"]]); after <- to_int(steps[["Rows after"]])

# ---- 1. Identifier ----------------------------------------------------------
for (col in c("encounter_id", "patient_id")) {
  extra <- sum(duplicated(d[[col]])); blank <- sum(d[[col]] == "")
  test("Identifier", paste0(col, " is unique"), !is.null(d[[col]]) && extra == 0 && blank == 0,
       paste0(num(length(unique(d[[col]]))), " distinct, ", num(extra), " repeated, ", num(blank), " blank"))
}

# ---- 2. Row count and columns -----------------------------------------------
test("Row count", paste("row count equals", num(expected_rows)), nrow(d) == expected_rows, paste(num(nrow(d)), "rows"))
test("Codebook", "codebook lists exactly the columns in the file", setequal(book$Name, names(d)) && !anyDuplicated(book$Name),
     paste(nrow(book), "codebook rows,", ncol(d), "columns"))

# ---- 3 and 4. Ranges and allowed values, from the codebook ------------------
map <- read_text(map_file)[[1]]
h <- c(0, which(map %in% c("discharge_disposition_id", "admission_source_id")), length(map) + 1)
map_codes <- lapply(1:3, function(i) { v <- map[seq_len(h[i + 1] - h[i] - 1) + h[i]]; v[v != ""] })
names(map_codes) <- c("admission_type_id", "discharge_disposition_id", "admission_source_id")

for (i in seq_len(nrow(book))) {
  col <- book$Name[i]; rule <- book[["Allowed values"]][i]; type <- book$Type[i]
  if (!(col %in% names(d)) || rule == "One value per row") next   # identifiers: tested above
  x <- d[[col]]; x <- x[x != ""]
  if (startsWith(type, "Whole number")) {
    whole <- grepl("^-?[0-9]+$", x); v <- as.integer(x[whole])
    if (grepl("^-?[0-9]+ to -?[0-9]+", rule)) {                   # "0 to 6 in this file"
      lim <- as.integer(regmatches(rule, gregexpr("-?[0-9]+", rule))[[1]][1:2])
      ok <- v >= lim[1] & v <= lim[2]; stated <- paste(lim[1], "to", lim[2])
    } else if (grepl("^0 = .*; 1 = ", rule)) {                    # "0 = ...; 1 = ..."
      ok <- v %in% 0:1; stated <- "0 or 1"
    } else if (grepl("^[0-9]+, [0-9]+, \\.\\.\\. [0-9]+$", rule)) { # "5, 15, ... 95"
      s <- as.integer(regmatches(rule, gregexpr("[0-9]+", rule))[[1]])
      ok <- v %in% seq(s[1], s[3], by = s[2] - s[1]); stated <- rule
    } else { ok <- FALSE; stated <- paste("a rule this script cannot read:", rule) }
    test("Numeric range", paste0(col, " is within ", stated), length(v) > 0 && all(whole) && all(ok),
         paste0("found ", min(v), " to ", max(v), show_bad(c(x[!whole], v[!ok]))))
  } else {
    if (rule == "[0-10), [10-20), ... [90-100)") {
      ok <- x %in% paste0("[", 0:9 * 10, "-", 1:10 * 10, ")"); stated <- "the 10 codebook bands"
    } else if (grepl("^Codes [0-9]+ to [0-9]+$", rule)) {
      lim <- as.integer(regmatches(rule, gregexpr("[0-9]+", rule))[[1]])
      ok <- x %in% as.character(lim[1]:lim[2]); stated <- paste("codes", lim[1], "to", lim[2])
    } else if (startsWith(rule, "Codes listed in `IDS_mapping.csv`")) {
      not <- if (grepl("except", rule)) regmatches(sub(".*except", "", rule), gregexpr("[0-9]+", sub(".*except", "", rule)))[[1]] else character(0)
      ok <- x %in% setdiff(map_codes[[gsub("`", "", book$From[i])]], not)
      stated <- paste0("codes in IDS_mapping.csv", if (length(not)) paste(" except", paste(not, collapse = ", ")))
    } else if (rule == "ICD-9 codes") {
      ok <- grepl("^([0-9]{1,3}(\\.[0-9]{1,2})?|V[0-9]{2}|E[0-9]{3})$", x); stated <- "ICD-9 code format"
    } else {
      ok <- x %in% strsplit(rule, ", ", fixed = TRUE)[[1]]
      stated <- paste("the", length(strsplit(rule, ", ", fixed = TRUE)[[1]]), "codebook values")
    }
    test("Categorical values", paste0(col, " takes only ", stated), length(x) > 0 && all(ok),
         paste0(length(unique(x)), " distinct values found", show_bad(x[!ok])))
  }
}

# Missing values: the number in the codebook's brackets.
stated_missing <- to_int(sub(".*\\(([0-9,]+)\\).*", "\\1", book$Missing))
found_missing <- sapply(book$Name, function(k) sum(d[[k]] == ""))
test("Missing values", "missing counts equal the codebook's", all(found_missing == stated_missing),
     paste0(if (any(found_missing > 0)) paste(names(found_missing)[found_missing > 0], num(found_missing[found_missing > 0]), collapse = ", ") else "none", " missing; no other column"))

# ---- 5. Row accounting ------------------------------------------------------
raw_rows <- nrow(read_text(raw_file)); removed <- before - after
test("Row accounting", "log starts at the raw file's row count", before[1] == raw_rows, paste0("log ", num(before[1]), ", raw file ", num(raw_rows)))
test("Row accounting", "each step starts where the one before ended", all(before[-1] == after[-length(after)]), paste(nrow(steps), "steps"))
test("Row accounting", "no step adds rows", all(removed >= 0), paste(sum(removed > 0), "steps remove rows"))
test("Row accounting", "raw rows minus removed rows equals processed rows", raw_rows - sum(removed) == nrow(d),
     paste0(num(raw_rows), " - ", paste(num(removed[removed > 0]), collapse = " - "), " = ", num(raw_rows - sum(removed)), "; file has ", num(nrow(d))))

# ---- 6. The .rds copy -------------------------------------------------------
r <- readRDS(rds_file)
r[] <- lapply(r, function(x) { x <- as.character(x); x[is.na(x)] <- ""; x })
test("Copies", "the .rds file holds the same data as the .csv", identical(names(r), names(d)) && nrow(r) == nrow(d) && all(mapply(identical, r, d)),
     paste(num(nrow(r)), "rows,", ncol(r), "columns"))

# ---- Results ----------------------------------------------------------------
results <- do.call(rbind, results)
cat(sprintf("%2d  %s  %-18s  %s  [%s]\n", seq_len(nrow(results)), ifelse(results$pass, "PASS", "FAIL"),
            results$group, results$name, results$detail), sep = "")
failed <- which(!results$pass)
cat("\n", sum(results$pass), " of ", nrow(results), " tests passed.\n", sep = "")
if (length(failed)) stop("VALIDATION FAILED: ", paste0("test ", failed, " (", results$name[failed], ": ", results$detail[failed], ")", collapse = "; "), call. = FALSE)
cat("All tests passed. Nothing was changed.\n")
