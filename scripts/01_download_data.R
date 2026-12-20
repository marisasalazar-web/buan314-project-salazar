# 01_download_data.R
# Obtains the raw data for the project and records its file facts.
#
# What it does, in order:
#   1. If data/raw already holds diabetic_data.csv and IDS_mapping.csv with the
#      expected fingerprints (MD5 checksums), it does not download anything.
#   2. Otherwise it downloads the zip file from the UCI Machine Learning
#      Repository, unzips the two CSV files into data/raw, and checks their
#      fingerprints. It stops with an error if they do not match.
#   3. It rewrites the "File facts" block in documentation/data_provenance.md
#      (between the BEGIN/END FILE FACTS markers) with each file's size,
#      checksum, rows and columns. Nothing else in that file is changed.
#
# Uses base R only, so no packages are needed.
# Run from the project folder:  source("scripts/01_download_data.R")

landing_page <- "https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008"
zip_url      <- "https://archive.ics.uci.edu/static/public/296/diabetes+130-us+hospitals+for+years+1999-2008.zip"
raw_dir      <- file.path("data", "raw")
prov_file    <- file.path("documentation", "data_provenance.md")

expected_md5 <- c(
  "diabetic_data.csv" = "502f0cc004e4cf71536ec2e61596e42f",
  "IDS_mapping.csv"   = "e17b3b3ffa348d0a47a9bb3c92b218b3"
)

dir.create(raw_dir, showWarnings = FALSE, recursive = TRUE)
paths <- file.path(raw_dir, names(expected_md5))

files_ok <- function() {
  all(file.exists(paths)) &&
    all(unname(tools::md5sum(paths)) == unname(expected_md5))
}

if (files_ok()) {
  message("Raw files already present with the expected checksums; no download needed.")
} else {
  if (any(file.exists(paths))) {
    stop("A raw file exists but its checksum differs from the expected one. ",
         "data/raw must never be edited; investigate before re-downloading.")
  }
  message("Downloading ", zip_url)
  tmp_zip <- tempfile(fileext = ".zip")
  download.file(zip_url, tmp_zip, mode = "wb")
  unzip(tmp_zip, files = names(expected_md5), exdir = raw_dir, junkpaths = TRUE)
  unlink(tmp_zip)
  if (!files_ok()) {
    stop("Downloaded files do not match the expected checksums. ",
         "The publisher may have changed the data; record this in the provenance file.")
  }
  message("Download complete and checksums match.")
}

# ---- File facts -------------------------------------------------------------
facts <- lapply(paths, function(p) {
  d <- read.csv(p, header = TRUE, check.names = FALSE,
                colClasses = "character", na.strings = character(0))
  data.frame(
    file    = basename(p),
    bytes   = file.size(p),
    md5     = unname(tools::md5sum(p)),
    rows    = nrow(d),
    columns = ncol(d)
  )
})
facts <- do.call(rbind, facts)
print(facts, row.names = FALSE)

block <- c(
  "<!-- BEGIN FILE FACTS (written by scripts/01_download_data.R; do not edit by hand) -->",
  paste0("Last verified: ", format(Sys.time(), "%Y-%m-%d %H:%M %Z"),
         " · Source zip: ", zip_url),
  "",
  "| File | Size (bytes) | MD5 checksum | Rows (excluding header) | Columns |",
  "|---|---:|---|---:|---:|",
  sprintf("| %s | %s | `%s` | %s | %s |", facts$file,
          format(facts$bytes, big.mark = ","), facts$md5,
          format(facts$rows, big.mark = ","), facts$columns),
  "<!-- END FILE FACTS -->"
)

prov  <- readLines(prov_file, warn = FALSE)
start <- grep("BEGIN FILE FACTS", prov, fixed = TRUE)
end   <- grep("END FILE FACTS", prov, fixed = TRUE)
if (length(start) == 1 && length(end) == 1 && end > start) {
  prov <- c(prov[seq_len(start - 1)], block, prov[-seq_len(end)])
} else {
  prov <- c(prov, "", "## File facts", "", block)
}
writeLines(prov, prov_file)
message("File facts written to ", prov_file)
