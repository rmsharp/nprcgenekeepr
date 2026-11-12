## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## BACKLOG.md (Housekeeping, found S533): .Rbuildignore is a list of perl
## regexes matched against build-tree paths; a typo'd pattern silently drops
## its coverage (no error, no warning) and only surfaces later as a
## devtools::check() top-level-files NOTE for whatever file it was meant to
## exclude. This guard exercises the currently-known real case directly, so
## a future re-typo of this pattern is caught by the test suite instead of
## only by a NOTE someone has to notice and trace back.

## R CMD build matches each pattern case-insensitively ("Writing R
## Extensions", 1.3.2), so a "must not match" check has to as well.
anyPatternMatches <- function(patterns, path) {
  any(vapply(patterns, function(p) {
    isTRUE(tryCatch(grepl(p, path, perl = TRUE, ignore.case = TRUE),
                    error = function(e) FALSE))
  }, logical(1)))
}

test_that(".Rbuildignore covers the real methodology_trim.py at the repo root", {
  patterns <- readRbuildignorePatterns()
  expect_true(
    anyPatternMatches(patterns, "methodology_trim.py"),
    info = paste(
      "no .Rbuildignore pattern matches the real file \"methodology_trim.py\" --",
      "a typo'd pattern (e.g. \"methodolog_trim\") silently stops excluding it,",
      "surfacing later as devtools::check()'s top-level-files NOTE"
    )
  )
})

## The repo-root .gitattributes (S804) keeps a shipped example's line endings
## plain on a Windows checkout. It is git configuration, not package content,
## so it stays out of the tarball, as .gitignore does; the pattern must not be
## so broad that it drops the example file it protects.
test_that(".Rbuildignore keeps the repo-root .gitattributes out of the tarball", {
  patterns <- readRbuildignorePatterns()
  expect_true(
    anyPatternMatches(patterns, ".gitattributes"),
    info = "no .Rbuildignore pattern matches the repo-root \".gitattributes\""
  )
  expect_false(
    anyPatternMatches(patterns, "inst/extdata/examples/ExamplePedigree.txt")
  )
})

## The methodology files live under methodology/ (bin/migrate-layout). R CMD build
## reads the filesystem, so a directory no pattern covers ships whole.
test_that(".Rbuildignore keeps the methodology/ directory out of the tarball", {
  expect_true(anyPatternMatches(readRbuildignorePatterns(), "methodology"))
})

## S1161 (Mark's pick; methodology/ROADMAP.md, Quarto Slice 4): the 2020
## manual leaves the CRAN package and stays on the website. R CMD build skips
## every path .Rbuildignore matches, while pkgdown builds the site from the
## source tree's vignettes/, so the manual keeps its page there. Its local knit
## leftovers are git-ignored but sit in the working tree a submission is built
## from, so they must be matched too, or they would ship as stray files.
test_that(".Rbuildignore keeps the 2020 manual and its parts out of the tarball", {
  patterns <- readRbuildignorePatterns()
  manualPaths <- c(
    file.path("vignettes", paste0("a3manual.", c("Rmd", "html", "md", "R"))),
    "vignettes/manual_components",
    "vignettes/manual_components/_introduction.Rmd"
  )
  for (path in manualPaths) {
    expect_true(anyPatternMatches(patterns, path), info = path)
  }
})

test_that(".Rbuildignore still ships the other three vignettes", {
  patterns <- readRbuildignorePatterns()
  pages <- c("a2interactive.Rmd", "gvaConvergence.Rmd", "simulatedKValues.Rmd")
  for (page in pages) {
    expect_false(anyPatternMatches(patterns, file.path("vignettes", page)),
                 info = page)
  }
  ## A pattern matching the folder itself would drop every vignette.
  expect_false(anyPatternMatches(patterns, "vignettes"))
})

test_that("the website still builds the 2020 manual from vignettes/", {
  root <- testthat::test_path("..", "..")
  pkgdownConfig <- file.path(root, "_pkgdown.yml")
  skip_if_not(file.exists(pkgdownConfig), "_pkgdown.yml not present")
  expect_true(file.exists(file.path(root, "vignettes", "a3manual.Rmd")))
  expect_true(dir.exists(file.path(root, "vignettes", "manual_components")))
  expect_true(any(grepl("^\\s*-\\s*a3manual\\s*$",
                        readLines(pkgdownConfig, warn = FALSE))))
})
