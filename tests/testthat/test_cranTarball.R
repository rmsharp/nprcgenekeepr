## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## S1161 (Mark's pick) took the 2020 manual out of the CRAN package with two
## .Rbuildignore lines, and Mark asked for tests covering the change end to
## end. test_rbuildignore.R checks the patterns as R reads them; this file
## builds the package with R CMD build and reads the tarball: no file of the
## manual, and exactly the three CRAN vignettes (cranVignettes,
## helper-rbuildignore.R) in inst/doc and in vignettes/.
##
## Two builds (Mark's pick, S1163): a copy of the tracked files, which is what
## a fresh clone gives, and the working tree as it is, which devtools::check()
## and a CRAN submission build from. Only the working tree holds the manual's
## git-ignored knit files (a3manual.html, .md and .R). Each build took 25-27 s
## on this Mac (S1163), so the file runs only when NPRC_RUN_BUILD is "true",
## and only from the source git repository:
##   Sys.setenv(NOT_CRAN = "true", NPRC_RUN_BUILD = "true")
##   testthat::test_file("tests/testthat/test_cranTarball.R")

pkgRoot <- normalizePath(testthat::test_path("..", ".."), mustWork = FALSE)

skipUnlessBuildRequested <- function() {
  skip_on_cran()
  skip_if_not(identical(Sys.getenv("NPRC_RUN_BUILD"), "true"),
              "set NPRC_RUN_BUILD=true to build the package")
  skip_if_not(file.exists(file.path(pkgRoot, ".git")) &&
                nzchar(Sys.which("git")),
              "not run from the source git repository")
}

## Copies the tracked files, as they are in the working tree, into `dest` and
## returns the copy's folder. A tracked file not yet committed is copied too,
## so an edit to .Rbuildignore is built before it is committed (S1161's clean
## export, PROJECT_LEARNINGS.md Learning 1126).
trackedFilesCopy <- function(dest) {
  tracked <- system2("git", c("-C", shQuote(pkgRoot), "-c",
                              "core.quotePath=false", "ls-files"),
                     stdout = TRUE)
  ## A tracked file deleted from the working tree is not built either.
  tracked <- tracked[file.exists(file.path(pkgRoot, tracked))]
  src <- file.path(dest, "nprcgenekeepr")
  for (folder in unique(dirname(file.path(src, tracked)))) {
    dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  }
  copied <- file.copy(file.path(pkgRoot, tracked), file.path(src, tracked))
  if (!all(copied)) {
    stop("could not copy: ", toString(tracked[!copied]))
  }
  src
}

## Builds the package in `src` with R CMD build and returns the paths inside
## the tarball. R CMD build installs the package to build its vignettes, so the
## R it starts gets this R's libraries (renv's, in this repository).
builtTarballFiles <- function(src) {
  out <- withr::local_tempdir()
  log <- file.path(out, "build.log")
  withr::local_envvar(R_LIBS = paste(.libPaths(),
                                     collapse = .Platform$path.sep))
  withr::local_dir(out)
  status <- system2(file.path(R.home("bin"), "R"),
                    c("CMD", "build", shQuote(src)),
                    stdout = log, stderr = log)
  tarball <- list.files(out, pattern = "\\.tar\\.gz$", full.names = TRUE)
  if (!identical(status, 0L) || length(tarball) != 1L) {
    stop("R CMD build of ", src, " failed (status ", status, "):\n",
         paste(utils::tail(readLines(log), 20L), collapse = "\n"))
  }
  utils::untar(tarball, list = TRUE)
}

## The paths in `files` that belong to the 2020 manual.
manualPathsIn <- function(files) {
  grep("a3manual|manual_components", files, value = TRUE)
}

## The vignette names in one folder of the tarball (`files` start with the
## package's own folder), from the vignette sources and pages there.
vignetteNamesIn <- function(files, folder) {
  pattern <- paste0("^[^/]+/", folder, "/[^/]+\\.(Rmd|Rnw|qmd|html|pdf)$")
  pages <- grep(pattern, files, value = TRUE)
  sort(unique(tools::file_path_sans_ext(basename(pages))))
}

expectCranContents <- function(files, built) {
  expect_identical(manualPathsIn(files), character(0),
                   info = paste("manual files in the package built from", built))
  expect_identical(vignetteNamesIn(files, "inst/doc"), sort(cranVignettes),
                   info = paste("inst/doc of the package built from", built))
  expect_identical(vignetteNamesIn(files, "vignettes"), sort(cranVignettes),
                   info = paste("vignettes/ of the package built from", built))
}

test_that("the package built from the tracked files has no manual and three vignettes", {
  skipUnlessBuildRequested()
  src <- trackedFilesCopy(withr::local_tempdir())
  expectCranContents(builtTarballFiles(src), "a copy of the tracked files")
})

test_that("the package built from the working tree has no manual and three vignettes", {
  skipUnlessBuildRequested()
  expectCranContents(builtTarballFiles(pkgRoot), "the working tree")
})
