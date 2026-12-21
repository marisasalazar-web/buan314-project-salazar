# run_all.R: the master script. Runs every numbered script in scripts/ in order.
#
# Run it from the project folder, in RStudio or from a terminal:
#   source("run_all.R")      (RStudio console)
#   Rscript run_all.R        (terminal)
#
# Each numbered script runs in its own fresh R session (a new Rscript process), so
# no script can depend on objects left behind by another. The project's .Rprofile
# starts renv in each session, so the package versions recorded in renv.lock are used.
# The run stops at the first script that fails, names it, and shows its last lines of output.
# When every script has finished it prints the total time and every file the run
# wrote, and saves the same report to output/run_log.txt.
#
# Uses base R only.

local({
  if (!file.exists(file.path("scripts", "01_download_data.R")))
    stop("Run this from the project folder (the one that holds run_all.R and scripts/).")

  scripts <- sort(list.files("scripts", pattern = "^[0-9]{2}_.*\\.R$"))
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")

  # Snapshot of every project file (except Git's and renv's own folders) before the run.
  project_files <- function() {
    f <- list.files(".", recursive = TRUE, all.files = TRUE, no.. = TRUE)
    f <- f[!grepl("^(\\.git|renv|scratch)/", f)]
    setNames(file.mtime(f), f)
  }
  before <- project_files()
  started <- Sys.time()
  report <- c(sprintf("run_all.R started %s on R %s.%s (%s)", format(started, "%Y-%m-%d %H:%M:%S %Z"),
                      R.version$major, R.version$minor, R.version$platform),
              sprintf("%d numbered scripts to run.", length(scripts)), "")
  cat(report, sep = "\n")
  say <- function(...) { line <- sprintf(...); cat(line, "\n", sep = ""); flush.console(); report <<- c(report, line) }

  for (i in seq_along(scripts)) {
    s <- scripts[i]
    t0 <- Sys.time()
    say("[%2d/%d] %-32s running...", i, length(scripts), s)
    out <- suppressWarnings(system2(rscript, file.path("scripts", s), stdout = TRUE, stderr = TRUE))
    status <- attr(out, "status"); if (is.null(status)) status <- 0
    secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
    if (status != 0) {
      say("[%2d/%d] %-32s FAILED after %.1f s. Last lines of its output:", i, length(scripts), s, secs)
      for (l in tail(out, 15)) say("        %s", l)
      writeLines(report, file.path("output", "run_log.txt"))
      stop(sprintf("%s failed; the scripts after it were not run.", s), call. = FALSE)
    }
    say("[%2d/%d] %-32s done in %.1f s", i, length(scripts), s, secs)
  }

  total <- as.numeric(difftime(Sys.time(), started, units = "secs"))
  after <- project_files()
  written <- names(after)[is.na(before[names(after)]) | after > before[names(after)]]
  written <- setdiff(sort(written), "output/run_log.txt")
  say("")
  say("All %d scripts finished in %.1f seconds (%.1f minutes).", length(scripts), total, total / 60)
  say("Files written by this run (%d), plus output/run_log.txt:", length(written))
  for (f in written) say("  %s", f)
  writeLines(report, file.path("output", "run_log.txt"))
  invisible(written)
})
