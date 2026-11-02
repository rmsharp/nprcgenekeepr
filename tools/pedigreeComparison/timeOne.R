## One timing measurement in a fresh process (Phase 1 step 4): load only the
## case's package, build its inputs, then time the one call. Run from the
## project root (renv active), normally by runLimited() in timingHarness.R:
##   NPG_LIB=<scratch>/nlib CMP_LIB=<scratch>/rlib \
##   Rscript tools/pedigreeComparison/timeOne.R <case id> <pedigree name>
## NPG_LIB holds nprcgenekeepr installed from HEAD (byte-compiled like the
## comparators); CMP_LIB the comparators (installComparators.R). Prints
## "CALL START" just before the call and then one line:
##   TIMING seconds=<s> heapPeakMb=<Mb> preRssMb=<Mb> loaded=<packages>
## seconds and heapPeakMb come from measure() in tools/perf/harness.R (R's
## heap high-water mark above the starting point, a lower bound); preRssMb is
## the process's resident memory just before the call.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) stop("usage: timeOne.R <case id> <pedigree name>")
here <- file.path("tools", "pedigreeComparison")
# nolint start: undesirable_function_linter.
.libPaths(c(
  Sys.getenv("NPG_LIB"), .libPaths(), Sys.getenv("CMP_LIB"),
  R.home("library")
))
source(file.path(here, "comparisonFormats.R"))
source(file.path(here, "timingCases.R"))
source(file.path("tools", "perf", "harness.R"))
# nolint end
## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.
case <- Find(function(k) identical(k$id, args[[1L]]), timingCases())
if (is.null(case)) stop("no timing case '", args[[1L]], "'")
p <- readComparisonPedigree(file.path(here, "data", paste0(args[[2L]], ".csv")))
## The three comparators load Matrix with their own namespace;
## nprcgenekeepr loads it on first use. Load it here for every case, so that
## no timed call includes loading a package.
loadNamespace("Matrix")
loadNamespace(case$package)
x <- case$prepare(p)
set.seed(1L)
pid <- Sys.getpid()
preRssMb <- as.numeric(system(paste("ps -o rss= -p", pid), intern = TRUE)) /
  1024.0
cat("CALL START\n")
flush(stdout())
m <- measure(case$call(x))
four <- c("kinship2", "Pedixplorer", "BGmisc", "nprcgenekeepr")
cat(sprintf(
  "TIMING seconds=%.4f heapPeakMb=%.1f preRssMb=%.1f loaded=%s\n",
  m$seconds, m$peakMb, preRssMb,
  paste(intersect(four, loadedNamespaces()), collapse = ",")
))
# nolint end
