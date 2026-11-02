## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## BACKLOG.md: inst/_pkgdown.yml's curated Reference-page grouping is dead
## configuration -- pkgdown's config resolver only ever reads the root
## _pkgdown.yml (pkgdown::as_pkgdown()$meta), so inst/_pkgdown.yml's grouped
## structure was never used, and had drifted from NAMESPACE besides. These
## guards assert the root config carries a populated, current reference:
## block and that the shadowed duplicate file is gone.
##
## Scope: repo source tree only (root _pkgdown.yml and inst/_pkgdown.yml are
## both .Rbuildignore'd, so neither exists in a built/installed tree).

pkg_root <- testthat::test_path("..", "..")
pkgdown_yml <- file.path(pkg_root, "_pkgdown.yml")
no_pkgdown_yml_msg <- "_pkgdown.yml absent; guard not applicable"

## pkgdown::as_pkgdown() re-parses the package's Rd/NAMESPACE/config surface
## and is this file's dominant cost (~4.4s/call); the 3 tests below all parse
## the same unchanged pkg_root, so compute it once, lazily, after each test's
## own skip guards -- not at file scope, which would run it unconditionally.
.pkgdownConfigCache <- new.env(parent = emptyenv())
skip_if_no_quarto <- function() {
  skip_if_not_installed("quarto")
  ## The two places the quarto package itself looks. Calling its quarto_path()
  ## instead would have R CMD check ask for quarto in DESCRIPTION's Suggests.
  skip_if(!nzchar(Sys.getenv("QUARTO_PATH")) && !nzchar(Sys.which("quarto")),
          "The Quarto program is not installed")
}
getPkgdownConfig <- function() {
  skip_if_no_quarto()
  if (is.null(.pkgdownConfigCache$value)) {
    .pkgdownConfigCache$value <- pkgdown::as_pkgdown(pkg_root)
  }
  .pkgdownConfigCache$value
}

## Found S1103: pkgdown::as_pkgdown() reads each .qmd article through the quarto
## package and the Quarto program, so without either one these tests stopped
## with an error instead of skipping (CRAN's arm64 image has neither). This
## block stays first: the one below it loads quarto, which cannot then be hidden.
test_that("getPkgdownConfig() skips when the quarto package is missing", {
  skip_if_not(file.exists(pkgdown_yml), no_pkgdown_yml_msg)
  skip_if_not_installed("pkgdown")
  skip_if("quarto" %in% loadedNamespaces(),
          "quarto is already loaded, so it cannot be hidden")
  loadNamespace("pkgdown")
  noQuarto <- withr::local_tempdir()

  expect_condition(
    withr::with_libpaths(noQuarto, action = "replace", getPkgdownConfig()),
    class = "skip"
  )
})

test_that("getPkgdownConfig() skips when the Quarto program is missing", {
  skip_if_not(file.exists(pkgdown_yml), no_pkgdown_yml_msg)
  skip_if_not_installed("pkgdown")
  skip_if_not_installed("quarto")
  withr::local_envvar(QUARTO_PATH = NA, PATH = "")

  expect_condition(getPkgdownConfig(), class = "skip")
})

test_that("skip_if_no_quarto() does not skip when package and program exist", {
  skip_if_not_installed("quarto")
  withr::local_envvar(QUARTO_PATH = "/path/to/quarto", PATH = "")

  outcome <- tryCatch({
    skip_if_no_quarto()
    "ran"
  }, skip = function(s) "skipped")
  expect_identical(outcome, "ran")
})

test_that("skip_if_no_quarto() finds a Quarto program on the PATH alone", {
  skip_if_not_installed("quarto")
  skip_on_os("windows") ## Sys.which() there wants an .exe, not a stand-in file
  programDir <- withr::local_tempdir()
  program <- file.path(programDir, "quarto")
  file.create(program)
  Sys.chmod(program, "755")
  withr::local_envvar(QUARTO_PATH = NA, PATH = programDir)

  outcome <- tryCatch({
    skip_if_no_quarto()
    "ran"
  }, skip = function(s) "skipped")
  expect_identical(outcome, "ran")
})

test_that("root _pkgdown.yml has a populated reference: block", {
  skip_if_not(file.exists(pkgdown_yml), no_pkgdown_yml_msg)
  skip_if_not_installed("pkgdown")

  pkg <- getPkgdownConfig()
  expect_false(
    is.null(pkg$meta$reference),
    info = paste(
      "root _pkgdown.yml has no reference: key -- pkgdown falls back",
      "to a flat, ungrouped Reference page"
    )
  )
})

test_that("_pkgdown.yml reference: groups cover every current export", {
  skip_if_not(file.exists(pkgdown_yml), no_pkgdown_yml_msg)
  skip_if_not_installed("pkgdown")

  pkg <- getPkgdownConfig()
  grouped <- unique(unlist(lapply(pkg$meta$reference, function(g) {
    gsub("`", "", unlist(g$contents))
  })))
  current_exports <- getNamespaceExports("nprcgenekeepr")
  missing <- setdiff(current_exports, grouped)

  expect_identical(
    missing, character(0),
    info = paste0(
      length(missing), " exported function(s) not covered by any ",
      "_pkgdown.yml reference: group:\n", paste(missing, collapse = ", ")
    )
  )
})

test_that("\"Data objects\" group covers every data/ object", {
  skip_if_not(file.exists(pkgdown_yml), no_pkgdown_yml_msg)
  skip_if_not_installed("pkgdown")

  pkg <- getPkgdownConfig()
  data_group <- Filter(
    function(g) identical(g$title, "Data objects"), pkg$meta$reference
  )
  skip_if(length(data_group) == 0L, "no \"Data objects\" group found")

  grouped_data <- gsub("`", "", unlist(data_group[[1]]$contents))
  current_data <- data(package = "nprcgenekeepr")$results[, "Item"]
  missing <- setdiff(current_data, grouped_data)

  expect_identical(
    missing, character(0),
    info = paste0(
      length(missing), " data object(s) not covered by the ",
      "\"Data objects\" reference: group:\n",
      paste(missing, collapse = ", ")
    )
  )
})

test_that("_pkgdown.yml articles: contents covers every real article", {
  ## BACKLOG.md (found S584): vignettes/articles/pedigree-diagram.qmd landed in
  ## 2b3e8ef6 (S560) without a matching _pkgdown.yml articles: entry, so
  ## build_articles_index() aborts and the docs site never deploys. The
  ## reference:-coverage tests above catch a missing exported function; there
  ## was no equivalent guard for a missing article. pkg$vignettes$name is
  ## pkgdown's own ground-truth article list (partials like
  ## _ColonyManagerTutorial.Rmd are auto-excluded, matching pkgdown's own
  ## build behavior) -- compare it against what's actually configured.
  skip_if_not(file.exists(pkgdown_yml), no_pkgdown_yml_msg)
  skip_if_not_installed("pkgdown")

  pkg <- getPkgdownConfig()
  configured <- unique(unlist(lapply(
    pkg$meta$articles, function(g) g$contents
  )))
  real_articles <- pkg$vignettes$name
  missing <- setdiff(real_articles, configured)

  expect_identical(
    missing, character(0),
    info = paste0(
      length(missing), " article(s) not covered by any ",
      "_pkgdown.yml articles: contents list:\n",
      paste(missing, collapse = ", ")
    )
  )
})

test_that("inst/_pkgdown.yml (shadowed duplicate) no longer exists", {
  expect_false(
    file.exists(file.path(pkg_root, "inst", "_pkgdown.yml")),
    info = paste(
      "inst/_pkgdown.yml is dead configuration (never read by pkgdown",
      "when root _pkgdown.yml exists) and should be deleted, not left",
      "alongside the fixed root config"
    )
  )
})
