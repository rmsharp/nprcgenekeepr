## Install the Phase 1 comparators into a scratch library (plan:
## docs/planning/standalone-pedigree-package-plan.md, Phase 1 step 1).
##
## Never into renv or the personal library (S1111). Run from any directory
## outside the project, so renv does not activate:
##   CMP_LIB=<scratch>/rlib R_LIBS_USER=<scratch>/rlib R_LIBS= \
##   RENV_CONFIG_AUTOLOADER_ENABLED=false Rscript --vanilla \
##   <repo>/tools/pedigreeComparison/installComparators.R
## The guard stops before any install unless CMP_LIB is first on the path and
## neither renv nor the personal library is on it.
lib <- normalizePath(Sys.getenv("CMP_LIB"), mustWork = TRUE)
lp <- normalizePath(.libPaths()) # nolint: undesirable_function_linter.
if (!identical(lp[1L], lib)) stop("guard: CMP_LIB is not first on .libPaths()")
if (any(grepl("renv|Library/R/", lp))) {
  stop("guard: renv or personal library on the path")
}
## A stand-alone script: the session ends after it, so set options for good.
# nolint next: undesirable_function_linter.
options(repos = c(CRAN = "https://cloud.r-project.org"), Ncpus = 8L)
install.packages(c("BiocManager", "kinship2", "ggpedigree"), lib = lib)
BiocManager::install("Pedixplorer", lib = lib, update = FALSE, ask = FALSE)
cat("Bioconductor", as.character(BiocManager::version()), "\n")
for (p in c("kinship2", "Pedixplorer", "ggpedigree", "BGmisc")) {
  cat(p, as.character(utils::packageVersion(p, lib.loc = lib)), "\n")
}
