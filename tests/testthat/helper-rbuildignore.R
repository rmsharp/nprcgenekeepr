## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## The patterns in the source tree's .Rbuildignore; skips where it is absent (an
## installed package). Comments start a line with "#"; blank lines carry no
## pattern.
readRbuildignorePatterns <- function() {
  path <- testthat::test_path("..", "..", ".Rbuildignore")
  skip_if_not(file.exists(path), ".Rbuildignore not present")
  lines <- readLines(path, warn = FALSE)
  lines[nzchar(lines) & !grepl("^#", lines)]
}

## R CMD build drops a path when any pattern matches the path itself or one of
## its parent directories; patterns are perl regexes matched case-insensitively
## ("Writing R Extensions", 1.3.2). Moved here from test_workflowPathsIgnore.R
## (S1161) so every .Rbuildignore test uses this one matcher.
rbuildignoreExcludes <- function(patterns, path) {
  parts <- strsplit(path, "/", fixed = TRUE)[[1]]
  prefixes <- Reduce(function(a, b) paste0(a, "/", b), parts, accumulate = TRUE)
  any(vapply(patterns, function(p) {
    isTRUE(tryCatch(
      any(grepl(p, prefixes, perl = TRUE, ignore.case = TRUE)),
      error = function(e) FALSE
    ))
  }, logical(1)))
}

## The vignettes the CRAN package ships. S1161: the 2020 manual (a3manual)
## left the set; pkgdown still builds it for the website.
cranVignettes <- c("a2interactive", "gvaConvergence", "simulatedKValues")
