## Phase 1 steps 4-5: timing, memory and capacity (docs/planning/
## standalone-pedigree-package-plan.md). For each case in timingCases.R and
## each synthetic size, smallest first: one warm-up run that is also the
## capacity test (120 s counted from the call's start, 32 GB), then three
## measured runs; every run is a fresh process (timeOne.R under runLimited()).
## A case stops at its first failing size. Before each run the script waits
## until at least half the CPU is idle (at most 10 minutes; Mark's ruling,
## S1123: macOS's own background work keeps the load average high with most
## cores free) and records the idle share and the 1-minute load average it
## started at. Run from the project root:
##   NPG_LIB=<scratch>/nlib CMP_LIB=<scratch>/rlib \
##   Rscript tools/pedigreeComparison/runTiming.R [--sizes=300,1000] \
##     [--out=<dir>] [case id ...]
## Writes, after every run, <out>/timingRuns.csv (every run) and
## <out>/timing.csv (one row per case and size: the median of the measured
## runs, or how the size failed), and <out>/timingMachine.txt (the busiest
## processes at the start and the end); <out> defaults to results/ beside this
## script.
# nolint start: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "timingHarness.R"))
source(file.path("tools", "pedigreeComparison", "timingCases.R"))
# nolint end
## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.
here <- file.path("tools", "pedigreeComparison")
args <- commandArgs(trailingOnly = TRUE)
option <- function(name, default) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit) == 0L) default else sub("^[^=]*=", "", hit[1L])
}
sizes <- as.integer(strsplit(
  option("sizes", "300,1000,3000,10000,30000,100000"), ",",
  fixed = TRUE
)[[1L]])
outDir <- option("out", file.path(here, "results"))
wanted <- grep("^--", args, value = TRUE, invert = TRUE)
timeLimit <- 120.0
memLimit <- 32.0e9
idleFloor <- 50.0
measuredRuns <- 3L

cases <- timingCases()
if (length(wanted) > 0L) {
  unknown <- setdiff(wanted, vapply(cases, `[[`, "", "id"))
  if (length(unknown) > 0L) stop("no timing case: ", toString(unknown))
  cases <- Filter(function(k) k$id %in% wanted, cases)
}
script <- normalizePath(file.path(here, "timeOne.R"))
dir.create(outDir, showWarnings = FALSE)

currentLoad <- function() parseLoadAverage(system("uptime", intern = TRUE))
## The idle share of CPU time (%), from the second of two top samples one
## second apart (the first covers the time since boot).
currentIdle <- function() {
  out <- system("top -l 2 -n 0 -s 1", intern = TRUE)
  line <- utils::tail(grep("^CPU usage", out, value = TRUE), 1L)
  as.numeric(sub("^.* ([0-9.]+)% idle.*$", "\\1", line))
}
waitForQuiet <- function(maxWait = 600.0) {
  t0 <- proc.time()[["elapsed"]]
  repeat {
    idle <- currentIdle()
    if (idle >= idleFloor || proc.time()[["elapsed"]] - t0 > maxWait) {
      return(list(idle = idle, load = currentLoad()))
    }
    Sys.sleep(15.0)
  }
}
machineNote <- function(label) {
  top <- system("ps -Ao pcpu,etime,comm -r", intern = TRUE)[1L:11L]
  cat(c(
    paste("##", label, format(Sys.time(), "%Y-%m-%d %H:%M:%S")),
    system("uptime", intern = TRUE), paste("idle", currentIdle(), "%"),
    top, ""
  ), file = file.path(outDir, "timingMachine.txt"), sep = "\n",
  append = !identical(label, "start"))
}

rows <- new.env()
rows$runs <- list()
rows$cells <- list()
save <- function() {
  if (length(rows$runs) > 0L) {
    utils::write.csv(do.call(rbind, rows$runs),
      file.path(outDir, "timingRuns.csv"),
      row.names = FALSE
    )
  }
  if (length(rows$cells) > 0L) {
    utils::write.csv(do.call(rbind, rows$cells),
      file.path(outDir, "timing.csv"),
      row.names = FALSE
    )
  }
}
runOnce <- function(k, n, kind) {
  quiet <- waitForQuiet()
  r <- runLimited(script, c(k$id, sprintf("synthetic_%d", n)),
    timeLimit = timeLimit, memLimit = memLimit
  )
  rows$runs[[length(rows$runs) + 1L]] <- data.frame(
    case = k$id, computation = k$computation, package = k$package,
    size = n, kind = kind, idle = quiet$idle, load = quiet$load,
    status = r$status,
    message = r$message, seconds = r$seconds, heapPeakMb = r$heapPeakMb,
    preRssMb = r$preRssMb, maxRssMb = r$maxRssBytes / 1048576.0,
    realSeconds = r$realSeconds,
    loaded = paste(r$loaded, collapse = ","),
    started = format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  )
  save()
  r
}
cell <- function(k, n, s, warm) {
  rows$cells[[length(rows$cells) + 1L]] <- data.frame(
    case = k$id, computation = k$computation, package = k$package,
    size = n, status = s$status, message = s$message, seconds = s$seconds,
    heapPeakMb = s$heapPeakMb, preRssMb = s$preRssMb,
    maxRssMb = s$maxRssBytes / 1048576.0, warmupSeconds = warm$seconds,
    runs = s$runs
  )
  save()
}

machineNote("start")
cat("start", format(Sys.time()), "idle", currentIdle(), "\n")
for (k in cases) {
  for (n in sizes) {
    warm <- runOnce(k, n, "warm-up")
    if (!identical(warm$status, "ok")) {
      cell(k, n, summarizeRuns(list(warm)), warm)
      cat(k$id, n, warm$status, "\n")
      break
    }
    measured <- lapply(seq_len(measuredRuns), function(i) {
      runOnce(k, n, "measured")
    })
    s <- summarizeRuns(measured)
    cell(k, n, s, warm)
    cat(k$id, n, s$status, if (identical(s$status, "ok")) s$seconds, "\n")
    if (!identical(s$status, "ok")) break
  }
}
machineNote("end")
cat("end", format(Sys.time()), "idle", currentIdle(), "\n")
# nolint end
