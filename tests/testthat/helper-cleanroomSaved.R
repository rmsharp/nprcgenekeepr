## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

## The results tools/cleanroom/makeAcceptanceData.R saved from today's code
## before a clean-room batch replaced it (docs/planning/cleanroom-rewrite-
## plan.md, Mark's ruling C3), in cleanroom/spec/<batch>/cases/<set>.rds (the
## inputs) and expected/<set>.rds (the results), two named lists with the
## same names. The tests that compare the new code with them read them here.
## cleanroom/ is not in the built package, so those tests skip without it.

## The folder of a batch's saved results.
savedCleanroomDir <- function(batch) {
  file.path(testthat::test_path("..", ".."), "cleanroom", "spec", batch)
}

skipUnlessSavedCleanroom <- function(batch) {
  skip_on_cran()
  skip_if_not(dir.exists(savedCleanroomDir(batch)),
              "no cleanroom/: not the source tree")
}

## The cases of a batch's saved set whose names start with prefix, and their
## results.
savedCleanroomSet <- function(batch, set, prefix) {
  read <- function(folder) {
    readRDS(file.path(savedCleanroomDir(batch), folder, paste0(set, ".rds")))
  }
  cases <- read("cases")
  expected <- read("expected")
  keep <- startsWith(names(cases), prefix)
  list(cases = cases[keep], expected = expected[keep])
}
