## The clean-room image's R package checks
## (docs/planning/cleanroom-rewrite-plan.md section 4.3), used by the
## Dockerfile at build and by selfcheck.sh's line 1:
##   Rscript packages.R record <forbidden.txt> <out>
##     stops when a forbidden package is installed, else writes the list of
##     installed packages ("<package> <version>", sorted) to out;
##   Rscript packages.R check <forbidden.txt> <recorded>
##     exits 1, saying why, when the installed list differs from recorded or
##     a forbidden package is installed.
## Tests: tools/cleanroom/test_container.R (its Docker block).

## Every installed package with its version, sorted.
installedList <- function() {
  ip <- utils::installed.packages()
  sort(unique(paste(ip[, "Package"], ip[, "Version"])), method = "radix")
}

## The forbidden packages that are installed.
forbiddenInstalled <- function(forbiddenFile) {
  forbidden <- readLines(forbiddenFile, warn = FALSE)
  forbidden <- forbidden[nzchar(forbidden) & !startsWith(forbidden, "#")]
  intersect(forbidden, utils::installed.packages()[, "Package"])
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) != 3L || !args[[1L]] %in% c("record", "check")) {
    message(
      "usage: packages.R record <forbidden.txt> <out>\n",
      "       packages.R check <forbidden.txt> <recorded>"
    )
    quit(status = 2L)
  }
  forbidden <- forbiddenInstalled(args[[2L]])
  if (args[[1L]] == "record") {
    if (length(forbidden)) {
      stop("forbidden packages installed: ", toString(forbidden))
    }
    writeLines(installedList(), args[[3L]])
  } else {
    problems <- character(0L)
    if (!identical(installedList(), readLines(args[[3L]], warn = FALSE))) {
      problems <- sprintf("R packages differ from %s", args[[3L]])
    }
    if (length(forbidden)) {
      problems <- c(problems, sprintf("forbidden: %s", toString(forbidden)))
    }
    if (length(problems)) {
      cat(paste(problems, collapse = "; "), "\n")
      quit(status = 1L)
    }
  }
}
