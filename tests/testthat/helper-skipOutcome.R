## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Say whether code skipped the calling test or ran to its end
#'
#' Tests of a skip check (S1117: skip_if_no_chrome(), skip_if_no_quarto())
#' read the outcome themselves: expect_no_condition(class = "skip") let an
#' always-skip mutant through, since the skip ended the test instead.
#'
#' @param code Code that may call a testthat skip.
#' @return "skipped" when `code` signalled a skip, otherwise "ran".
skip_outcome <- function(code) {
  tryCatch({
    force(code)
    "ran"
  }, skip = function(s) "skipped")
}
