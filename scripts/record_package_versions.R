# record_package_versions.R
# Writes documentation/package_versions.txt: a plain-text copy of the versions in
# renv.lock (the file renv uses to reinstall them), limited to the packages the
# project uses. Run it again after any renv::snapshot().
#
# It also checks that every package the scripts load is in renv.lock, and stops if
# one is missing. Not numbered and not run by run_all.R: it records the software,
# not the analysis.
# Run from the project folder:  source("scripts/record_package_versions.R")

lock <- jsonlite::read_json("renv.lock")
ip   <- installed.packages()
base <- rownames(ip)[ip[, "Priority"] %in% "base"]

# Packages the analysis loads, found by renv's scan of run_all.R and the analysis
# scripts (this record-keeping script is left out of the scan).
analysis <- c("run_all.R", setdiff(list.files("scripts", pattern = "\\.R$", full.names = TRUE),
                                   file.path("scripts", "record_package_versions.R")))
scan   <- renv::dependencies(analysis, quiet = TRUE)
loaded <- sort(unique(scan$Package))
direct <- setdiff(loaded, c(base, "renv"))                # base packages (e.g. tools) come with R itself
deps   <- setdiff(unique(unlist(tools::package_dependencies(direct, db = ip,
                  which = c("Depends", "Imports", "LinkingTo"), recursive = TRUE))), c(base, direct))
missing <- setdiff(c(direct, deps, "renv"), names(lock$Packages))
if (length(missing)) stop("Not in renv.lock: ", paste(missing, collapse = ", "), ". Run renv::snapshot().")
extra <- setdiff(names(lock$Packages), c(direct, deps, "renv"))   # in renv.lock but not used

row <- function(p, why) {
  x <- lock$Packages[[p]]
  sprintf("  %-14s %-10s %-6s %s", p, x$Version, x$Source %||% "", why)
}
`%||%` <- function(a, b) if (is.null(a)) b else a
used_by <- function(p) paste(unique(sub(".*/", "", scan$Source[scan$Package == p])), collapse = ", ")

out <- c(
  "Package versions used by this project",
  sprintf("Written %s by scripts/record_package_versions.R from renv.lock.", format(Sys.Date())),
  "",
  sprintf("R %s (renv.lock); package source repository: %s", lock$R$Version,
          paste(vapply(lock$R$Repositories, function(r) r$URL, ""), collapse = ", ")),
  "",
  "How to restore these versions:",
  "Open buan314-project-salazar.Rproj in RStudio, where renv starts by itself from .Rprofile, and run renv::restore() in the Console.",
  "renv reads renv.lock and installs exactly the versions below into the project's own library, leaving other R projects untouched.",
  "",
  "Base R packages the scripts load (they come with R; no separate version):",
  vapply(intersect(loaded, base), function(p) sprintf("  %-14s used by %s", p, used_by(p)), ""),
  "",
  "Packages the scripts load:          name, version, source, used by",
  vapply(direct, function(p) row(p, used_by(p)), ""),
  "",
  "Packages those depend on (installed with them):",
  vapply(sort(deps), function(p) row(p, ""), ""),
  "",
  "Package manager:",
  row("renv", "records and restores these versions"),
  "",
  sprintf("Total: %d loaded + %d dependencies + renv = %d packages, all in renv.lock.",
          length(direct), length(deps), length(direct) + length(deps) + 1),
  sprintf("Packages in renv.lock that the project does not use: %s.", if (length(extra)) paste(extra, collapse = ", ") else "none"))
writeLines(out, file.path("documentation", "package_versions.txt"))
cat(out, sep = "\n")
