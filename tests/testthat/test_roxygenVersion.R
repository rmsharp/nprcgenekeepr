## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## devtools::document() rewrites DESCRIPTION's Config/roxygen2/version line,
## and can re-lay out NAMESPACE and help pages, whenever the installed roxygen2
## differs from the version recorded there. S1134 found 8.1.1 installed and
## 8.0.0 recorded: each document() run rewrote 27 generated files, which had
## to be put back by hand (Mark adopted 8.1.1 at S1143). This test fails a
## local run as soon as the two differ, so a roxygen2 update is adopted in a
## commit of its own. It skips on CRAN and CI, which install their own
## roxygen2 or none, and where DESCRIPTION is absent (an installed copy).

descriptionPath <- testthat::test_path("..", "..", "DESCRIPTION")

test_that("DESCRIPTION records the installed roxygen2 version", {
  skip_on_cran()
  skip_on_ci()
  skip_if_not_installed("roxygen2")
  skip_if_not(file.exists(descriptionPath), "DESCRIPTION absent")
  recorded <- unname(
    read.dcf(descriptionPath, fields = "Config/roxygen2/version")[1L, 1L]
  )
  installed <- format(utils::packageVersion("roxygen2"))
  expect_identical(recorded, installed, info = paste0(
    "roxygen2 ", installed, " is installed but DESCRIPTION records ", recorded,
    ": install that version, or run devtools::document() and commit its",
    " output on its own."
  ))
})
