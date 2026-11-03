## Shared set-up for the Phase 1 comparison scripts. Run each script from the
## project root (renv active) with CMP_LIB naming the scratch library that
## installComparators.R filled. The comparators are read from CMP_LIB, after
## renv's library; nothing here installs or writes to any library.
cmpLib <- Sys.getenv("CMP_LIB")
if (!nzchar(cmpLib) || !dir.exists(cmpLib)) {
  stop("Set CMP_LIB to the scratch library filled by installComparators.R")
}
## renv hides R's own library behind a sandbox, and the comparators' other
## dependencies (tidyr, ggplot2, ...) were found there at install time, so it
## goes last.
## Each script is its own Rscript process, so these changes end with it.
## useTimingLibraries() with no nprcgenekeepr library builds that path.
# nolint next: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "timingHarness.R"))
useTimingLibraries(npgLib = character(), cmpLib = cmpLib)
Sys.setenv(NOT_CRAN = "true") # nolint: undesirable_function_linter.
suppressMessages(pkgload::load_all(".", quiet = TRUE))
for (p in c("kinship2", "Pedixplorer", "BGmisc", "ggpedigree")) {
  if (!requireNamespace(p, quietly = TRUE)) {
    stop(p, " is not installed in CMP_LIB")
  }
}
comparisonVersions <- function() {
  p <- c("nprcgenekeepr", "kinship2", "Pedixplorer", "ggpedigree", "BGmisc")
  v <- vapply(p, function(x) as.character(utils::packageVersion(x)), "")
  c(v, R = paste(R.version$major, R.version$minor, sep = "."),
    commit = system("git rev-parse --short HEAD", intern = TRUE))
}
