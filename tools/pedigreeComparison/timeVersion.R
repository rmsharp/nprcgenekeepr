## One timing measurement of one nprcgenekeepr version (S1141) in a fresh
## process: load nprcgenekeepr from the library given, build the case's input
## (versionInput()), time the one call, and, when a stem is given, keep the
## result (keepValue(): <stem>.digest, and <stem>.rds when small enough). Run
## from the project root (renv active), normally by runLimited() in
## timingHarness.R:
##   Rscript tools/pedigreeComparison/timeVersion.R <library> <case id> \
##     <input> [<value stem>]
## Prints "CALL START" just before the call and then the TIMING line of
## reportTimedCall(); the result is kept after that line, outside the timed
## window.
args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% 3L:4L) {
  stop("usage: timeVersion.R <library> <case id> <input> [<value stem>]")
}
here <- file.path("tools", "pedigreeComparison")
# nolint start: undesirable_function_linter.
source(file.path(here, "comparisonFormats.R"))
source(file.path(here, "timingHarness.R"))
source(file.path("tools", "perf", "harness.R"))
source(file.path(here, "timingCases.R"))
source(file.path(here, "versionTiming.R"))
# nolint end
## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.
useTimingLibraries(npgLib = args[[1L]], cmpLib = character())
case <- Find(function(k) identical(k$id, args[[2L]]), versionCases())
if (is.null(case)) stop("no version case '", args[[2L]], "'")
## nprcgenekeepr loads Matrix on first use; load both here, so that no timed
## call includes loading a package.
loadNamespace("Matrix")
loadNamespace("nprcgenekeepr")
x <- case$prepare(versionInput(args[[3L]], file.path(here, "data")))
set.seed(1L)
m <- reportTimedCall(case$call(x), "nprcgenekeepr")
if (length(args) == 4L) keepValue(m$value, args[[4L]])
# nolint end
