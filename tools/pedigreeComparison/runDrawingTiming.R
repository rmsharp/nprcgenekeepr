## Phase 2's drawing timing (docs/planning/standalone-pedigree-package-plan.md,
## Phase 2, second session; Mark's rulings S1125: synthetic sizes 300,
## 1,000, 2,000 and 3,000 plus rhesus375; a drawing counts only when R and
## the browser together finish within 120 s; the plotly versions are timed in
## Chrome). For each case in drawingTimingCases.R and each synthetic size,
## smallest first: one warm-up run, which is also the capacity test, then
## three measured runs; a case stops at its first failing size; then
## rhesus375, the same way. A run is one fresh process for the R part
## (drawOne.R under runLimited(), 32 GB) and, for a web page, one fresh Chrome
## tab for the browser part (timeBrowserDraw(), given what is left of the
## 120 s). Before each run the script waits until at least half the CPU is
## idle (waitForQuiet(), Mark's ruling S1123). Run from the project root:
##   NPG_LIB=<scratch>/nlib CMP_LIB=<scratch>/rlib \
##   Rscript tools/pedigreeComparison/runDrawingTiming.R \
##     [--sizes=300,1000] [--out=<dir>] [--pictures=<dir>] [--append] \
##     [case id ...]
## --append keeps the other cases' rows in the two tables and adds these.
## Writes, after every run, <out>/drawingTimingRuns.csv (every run) and
## <out>/drawingTiming.csv (one row per case and pedigree: the median of the
## measured runs, or how it failed), and <out>/drawingTimingMachine.txt (the
## busiest processes at the start and the end); <out> defaults to results/
## beside this script. The warm-up's picture or page, a Chrome picture of each
## page and a picture of nprcgenekeepr's page at zoom 1 go to <pictures>
## (docs/research/pedigree-package-comparison-2026-11/timing/, git-ignored).
# nolint start: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "timingHarness.R"))
source(file.path("tools", "pedigreeComparison", "drawingTiming.R"))
source(file.path("tools", "pedigreeComparison", "drawingTimingCases.R"))
# nolint end
## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.
here <- file.path("tools", "pedigreeComparison")
args <- commandArgs(trailingOnly = TRUE)
option <- function(name, default) {
  hit <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(hit) == 0L) default else sub("^[^=]*=", "", hit[1L])
}
sizes <- as.integer(strsplit(option("sizes", "300,1000,2000,3000"), ",",
  fixed = TRUE
)[[1L]])
outDir <- option("out", file.path(here, "results"))
imgDir <- option("pictures", file.path(
  "docs", "research", "pedigree-package-comparison-2026-11", "timing"
))
wanted <- grep("^--", args, value = TRUE, invert = TRUE)
timeLimit <- 120.0
memLimit <- 32.0e9
idleFloor <- 50.0
measuredRuns <- 3L
width <- 3600L
height <- 1500L

cases <- drawingCases()
if (length(wanted) > 0L) {
  unknown <- setdiff(wanted, vapply(cases, `[[`, "", "id"))
  if (length(unknown) > 0L) stop("no drawing case: ", toString(unknown))
  cases <- Filter(function(k) k$id %in% wanted, cases)
}
script <- normalizePath(file.path(here, "drawOne.R"))
dir.create(outDir, showWarnings = FALSE)
dir.create(imgDir, showWarnings = FALSE, recursive = TRUE)
runDir <- tempfile("drawingRuns")
dir.create(runDir)
machineFile <- file.path(outDir, "drawingTimingMachine.txt")

rows <- new.env()
rows$runs <- list()
rows$cells <- list()
if ("--append" %in% args) {
  others <- function(name) {
    path <- file.path(outDir, name)
    if (!file.exists(path)) {
      return(list())
    }
    d <- utils::read.csv(path, stringsAsFactors = FALSE)
    list(d[!d$case %in% vapply(cases, `[[`, "", "id"), , drop = FALSE])
  }
  rows$runs <- others("drawingTimingRuns.csv")
  rows$cells <- others("drawingTiming.csv")
}
save <- function() {
  if (length(rows$runs) > 0L) {
    utils::write.csv(do.call(rbind, rows$runs),
      file.path(outDir, "drawingTimingRuns.csv"),
      row.names = FALSE
    )
  }
  if (length(rows$cells) > 0L) {
    utils::write.csv(do.call(rbind, rows$cells),
      file.path(outDir, "drawingTiming.csv"),
      row.names = FALSE
    )
  }
}
sizeOf <- function(ped) {
  if (identical(ped, "rhesus375")) 375L else as.integer(sub(".*_", "", ped))
}

## One run: the R part, then for a page the browser part. The warm-up keeps
## its picture or page, and photographs a page.
runOnce <- function(k, ped, kind) {
  quiet <- waitForQuiet(idleFloor)
  warm <- identical(kind, "warm-up")
  dir <- if (warm) imgDir else runDir
  r <- runLimited(script,
    c(k$id, ped, normalizePath(dir), as.character(c(width, height))),
    timeLimit = timeLimit, memLimit = memLimit
  )
  b <- NULL
  page <- file.path(dir, sprintf("%s_%s.html", k$id, ped))
  if (identical(k$kind, "browser") && identical(r$status, "ok")) {
    shot <- if (warm) sub("[.]html$", ".png", page) else NULL
    b <- timeBrowserDraw(page, width, height,
      timeLimit = max(timeLimit - r$seconds, 1.0), screenshot = shot
    )
  }
  d <- combineDrawRun(r, b, timeLimit)
  if (warm && identical(k$id, "npg_widget") && identical(d$status, "ok")) {
    zoomedVisScreenshot(page, sub("[.]html$", "_zoom1.png", page),
      width, height,
      scale = 1.0
    )
  }
  rows$runs[[length(rows$runs) + 1L]] <- data.frame(
    case = k$id, package = k$package, form = k$kind, pedigree = ped,
    size = sizeOf(ped), kind = kind, idle = quiet$idle, load = quiet$load,
    status = d$status, message = d$message, rSeconds = d$rSeconds,
    browserSeconds = d$browserSeconds, totalSeconds = d$totalSeconds,
    heapPeakMb = d$heapPeakMb, preRssMb = d$preRssMb,
    maxRssMb = d$maxRssBytes / 1048576.0, jsHeapMb = d$jsHeapMb,
    realSeconds = r$realSeconds, loaded = paste(r$loaded, collapse = ","),
    started = format(Sys.time(), "%Y-%m-%d %H:%M:%S")
  )
  save()
  d
}

## One cell: the warm-up, then the measured runs; TRUE when it drew.
cellFor <- function(k, ped) {
  warm <- runOnce(k, ped, "warm-up")
  s <- if (identical(warm$status, "ok")) {
    summarizeDrawingRuns(lapply(seq_len(measuredRuns), function(i) {
      runOnce(k, ped, "measured")
    }))
  } else {
    summarizeDrawingRuns(list(warm))
  }
  rows$cells[[length(rows$cells) + 1L]] <- data.frame(
    case = k$id, package = k$package, form = k$kind, pedigree = ped,
    size = sizeOf(ped), status = s$status, message = s$message,
    rSeconds = s$rSeconds, browserSeconds = s$browserSeconds,
    totalSeconds = s$totalSeconds, heapPeakMb = s$heapPeakMb,
    preRssMb = s$preRssMb, maxRssMb = s$maxRssBytes / 1048576.0,
    jsHeapMb = s$jsHeapMb, warmupTotalSeconds = warm$totalSeconds,
    runs = s$runs
  )
  save()
  cat(k$id, ped, s$status, if (identical(s$status, "ok")) s$totalSeconds,
    "\n")
  identical(s$status, "ok")
}

machineNote(if ("--append" %in% args) "start, appending" else "start",
  machineFile)
cat("start", format(Sys.time()), "idle", currentIdle(), "\n")
for (k in cases) {
  for (n in sizes) {
    if (!cellFor(k, sprintf("synthetic_%d", n))) break
  }
  cellFor(k, "rhesus375")
}
machineNote("end", machineFile)
cat("end", format(Sys.time()), "idle", currentIdle(), "\n")
# nolint end
