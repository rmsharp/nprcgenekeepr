## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Chunk-aware scan backing test_vignettes_no_deprecated_minParentAge.R.
## Only lines inside an executed R code chunk (between ```{r...}/```{R...}
## and its closing ```) are checked for a deprecated `minParentAge=` call;
## prose and inline backtick code spans outside chunks are ignored. The chunk
## lines come from chunkCodeLines() (helper-pageText.R, S1190), which keeps
## each in its place, so a hit's index is its line number.

findDeprecatedMinParentAgeOffenders <- function(file_path) {
  code <- chunkCodeLines(readLines(file_path, warn = FALSE))
  grep("minParentAge[[:space:]]*=[^=]", code)
}
