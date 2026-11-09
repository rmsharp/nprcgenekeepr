## The version comparison's runs (S1141, Mark's request): nprcgenekeepr 3.0.0
## against today's clean-room code. For each case in versionCases() and each
## of its inputs, smallest first: one warm-up run per version, which keeps the
## result (keepValue()) and is the capacity test (120 s counted from the
## call's start, 32 GB, as in S1123), then three measured runs with the
## versions alternating (versionRunPlan()); every run is a fresh process
## (timeVersion.R under runLimited()). A version stops at its first failing
## input; a case ends when both have. Before each run the script waits, with
## no time limit, until the machine is quiet: at least 80% of the CPU idle and
## at least 50% of memory free (Mark, S1141: "wait for a largely idle
## machine"). Run from the project root, each library holding one installed
## version (R CMD INSTALL --no-docs of a git archive copy):
##   OLD_LIB=<scratch>/lib-3.0.0 NEW_LIB=<scratch>/lib-head \
##   VALUES_DIR=<scratch>/values \
##   Rscript tools/pedigreeComparison/runVersionTiming.R [--out=<dir>] \
##     [case id ...]
## Writes, after every run, <out>/versionRuns.csv (every run),
## <out>/versionCells.csv (one row per case, input and version: the median of
## the measured runs, or how the input failed) and <out>/versionOutputs.csv
## (each case and input's two digests and the verdict), and
## <out>/versionMachine.txt (the busiest processes at the start and the end).
## <out> defaults to results/version/ beside this script; the kept results go
## to VALUES_DIR, outside the repository.
# nolint start: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "comparisonFormats.R"))
source(file.path("tools", "pedigreeComparison", "timingHarness.R"))
source(file.path("tools", "perf", "harness.R"))
source(file.path("tools", "pedigreeComparison", "timingCases.R"))
source(file.path("tools", "pedigreeComparison", "versionTiming.R"))
# nolint end
## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.
here <- file.path("tools", "pedigreeComparison")
args <- commandArgs(trailingOnly = TRUE)
option <- function(name, default) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit) == 0L) default else sub("^[^=]*=", "", hit[1L])
}
libs <- c(`3.0.0` = Sys.getenv("OLD_LIB"), new = Sys.getenv("NEW_LIB"))
valuesDir <- Sys.getenv("VALUES_DIR")
if (!all(nzchar(libs)) || !all(dir.exists(libs))) {
  stop("Set OLD_LIB and NEW_LIB to the two scratch libraries")
}
if (!nzchar(valuesDir)) stop("Set VALUES_DIR to a scratch folder")
dir.create(valuesDir, showWarnings = FALSE, recursive = TRUE)
outDir <- option("out", file.path(here, "results", "version"))
dir.create(outDir, showWarnings = FALSE, recursive = TRUE)
wanted <- grep("^--", args, value = TRUE, invert = TRUE)
timeLimit <- 120.0
memLimit <- 32.0e9
idleFloor <- 80.0
memFloor <- 50.0
measuredRuns <- 3L

cases <- versionCases()
if (length(wanted) > 0L) {
  unknown <- setdiff(wanted, vapply(cases, `[[`, "", "id"))
  if (length(unknown) > 0L) stop("no version case: ", toString(unknown))
  cases <- Filter(function(k) k$id %in% wanted, cases)
}
script <- normalizePath(file.path(here, "timeVersion.R"))
machineFile <- file.path(outDir, "versionMachine.txt")

rows <- new.env()
rows$runs <- list()
rows$cells <- list()
rows$outputs <- list()
save <- function() {
  for (part in c("runs", "cells", "outputs")) {
    if (length(rows[[part]]) > 0L) {
      file <- paste0("version", toupper(substr(part, 1L, 1L)),
                     substring(part, 2L), ".csv")
      utils::write.csv(do.call(rbind, rows[[part]]), file.path(outDir, file),
        row.names = FALSE
      )
    }
  }
}
stemOf <- function(k, input, version) {
  file.path(valuesDir, paste(k$id, input, version, sep = "_"))
}
runOnce <- function(k, input, version, kind) {
  quiet <- waitForQuiet(idleFloor, Inf, memFloor = memFloor)
  extra <- if (identical(kind, "warm-up")) stemOf(k, input, version)
  ## A warm-up that fails must not leave an earlier run's result behind.
  if (!is.null(extra)) unlink(paste0(extra, c(".digest", ".rds")))
  r <- runLimited(script, c(libs[[version]], k$id, input, extra),
    timeLimit = timeLimit, memLimit = memLimit
  )
  rows$runs[[length(rows$runs) + 1L]] <- data.frame(
    case = k$id, computation = k$computation, input = input,
    version = version, kind = kind, idle = quiet$idle,
    memFree = quiet$memFree, load = quiet$load, status = r$status,
    message = r$message, seconds = r$seconds, heapPeakMb = r$heapPeakMb,
    preRssMb = r$preRssMb, maxRssMb = r$maxRssBytes / 1048576.0,
    realSeconds = r$realSeconds, loaded = paste(r$loaded, collapse = ","),
    started = format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  )
  save()
  r
}
cell <- function(k, input, version, s, warm) {
  rows$cells[[length(rows$cells) + 1L]] <- data.frame(
    case = k$id, computation = k$computation, input = input,
    version = version, status = s$status, message = s$message,
    seconds = s$seconds, heapPeakMb = s$heapPeakMb, preRssMb = s$preRssMb,
    maxRssMb = s$maxRssBytes / 1048576.0, warmupSeconds = warm$seconds,
    runs = s$runs
  )
  save()
}
## The two warm-ups' digests, and the kept results' difference when both
## were small enough to keep.
output <- function(k, input) {
  digestOf <- function(v) {
    f <- paste0(stemOf(k, input, v), ".digest")
    if (file.exists(f)) readLines(f) else NA_character_
  }
  d <- vapply(names(libs), digestOf, "")
  rds <- paste0(vapply(names(libs), function(v) stemOf(k, input, v), ""),
                ".rds")
  diff <- NULL
  if (!identical(d[[1L]], d[[2L]]) && all(file.exists(rds))) {
    diff <- outputDifference(readRDS(rds[[1L]]), readRDS(rds[[2L]]))
  }
  rows$outputs[[length(rows$outputs) + 1L]] <- data.frame(
    case = k$id, input = input, oldDigest = d[[1L]], newDigest = d[[2L]],
    verdict = outputVerdict(d[[1L]], d[[2L]], diff)
  )
  save()
}

machineNote("start", machineFile)
cat("start", format(Sys.time()), "\n")
for (k in cases) {
  failed <- character()
  for (input in k$inputs) {
    live <- setdiff(names(libs), failed)
    if (length(live) == 0L) break
    plan <- versionRunPlan(live, measuredRuns)
    warm <- list()
    measured <- list()
    for (i in seq_len(nrow(plan))) {
      v <- plan$version[i]
      if (v %in% failed) next
      r <- runOnce(k, input, v, plan$kind[i])
      if (identical(plan$kind[i], "warm-up")) {
        warm[[v]] <- r
        if (!identical(r$status, "ok")) {
          cell(k, input, v, summarizeRuns(list(r)), r)
          failed <- c(failed, v)
          cat(k$id, input, v, r$status, "\n")
        }
      } else {
        measured[[v]] <- c(measured[[v]], list(r))
      }
    }
    for (v in intersect(live, names(measured))) {
      s <- summarizeRuns(measured[[v]])
      cell(k, input, v, s, warm[[v]])
      cat(k$id, input, v, s$status,
          if (identical(s$status, "ok")) s$seconds, "\n")
      if (!identical(s$status, "ok")) failed <- c(failed, v)
    }
    output(k, input)
  }
}
machineNote("end", machineFile)
cat("end", format(Sys.time()), "\n")
# nolint end
