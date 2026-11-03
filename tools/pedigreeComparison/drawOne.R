## One drawing measurement in a fresh process (Phase 2, second session): load
## only the case's packages, build its input, then time the one drawing. Run
## from the project root (renv active), normally by runLimited() in
## timingHarness.R:
##   NPG_LIB=<scratch>/nlib CMP_LIB=<scratch>/rlib Rscript \
##     tools/pedigreeComparison/drawOne.R <case id> <pedigree name> <out dir> \
##     [<width> <height>]
## Writes <out dir>/<case id>_<pedigree name>.png or .html (canvas 3,600 x
## 1,500 pixels unless given). Prints "CALL START" just before the drawing and
## then one line, as timeOne.R:
##   TIMING seconds=<s> heapPeakMb=<Mb> preRssMb=<Mb> loaded=<packages>
args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% c(3L, 5L)) {
  stop("usage: drawOne.R <case id> <pedigree name> <out dir> [width height]")
}
here <- file.path("tools", "pedigreeComparison")
# nolint start: undesirable_function_linter.
source(file.path(here, "comparisonFormats.R"))
source(file.path(here, "timingHarness.R"))
source(file.path("tools", "perf", "harness.R"))
source(file.path(here, "drawingCapture.R"))
source(file.path(here, "drawingTiming.R"))
source(file.path(here, "drawingTimingCases.R"))
# nolint end
## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.
useTimingLibraries()
case <- Find(function(k) identical(k$id, args[[1L]]), drawingCases())
if (is.null(case)) stop("no drawing case '", args[[1L]], "'")
width <- if (length(args) == 5L) as.integer(args[[4L]]) else 3600L
height <- if (length(args) == 5L) as.integer(args[[5L]]) else 1500L
p <- readComparisonPedigree(file.path(here, "data", paste0(args[[2L]], ".csv")))
for (package in c(case$package, case$loads)) loadNamespace(package)
x <- case$prepare(p, width, height)
stem <- file.path(args[[3L]], paste0(case$id, "_", args[[2L]]))
pid <- Sys.getpid()
preRssMb <- as.numeric(system(paste("ps -o rss= -p", pid), intern = TRUE)) /
  1024.0
cat("CALL START\n")
flush(stdout())
m <- measure(case$call(x, stem, width, height))
four <- c("kinship2", "Pedixplorer", "ggpedigree", "nprcgenekeepr")
cat(sprintf(
  "TIMING seconds=%.4f heapPeakMb=%.1f preRssMb=%.1f loaded=%s\n",
  m$seconds, m$peakMb, preRssMb,
  paste(intersect(four, loadedNamespaces()), collapse = ",")
))
# nolint end
