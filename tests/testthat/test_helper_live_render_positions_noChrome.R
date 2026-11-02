## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Found S1103: on a machine with no browser, such as CRAN's arm64 image, the
## tests that call getLiveRenderedPositions() stopped with "Invalid path to
## Chrome" instead of skipping, because their guards only ask whether the
## chromote package is installed. S1117: the helper asks for a browser itself.

test_that("getLiveRenderedPositions() skips when no browser can be found", {
  skip_if_not_installed("chromote")
  skip_if_not_installed("htmlwidgets")
  nodes <- data.frame(id = c("A", "B"), x = c(0, 120), y = c(0, 0),
                      stringsAsFactors = FALSE)
  edges <- data.frame(from = "A", to = "B", stringsAsFactors = FALSE)
  local_mocked_bindings(find_chrome = function() NULL, .package = "chromote")

  expect_condition(getLiveRenderedPositions(nodes, edges), class = "skip")
})

test_that("skip_if_no_chrome() does not skip a browser path that was named", {
  ## A named path that turns out wrong stays an error when the browser starts:
  ## someone asked for that browser, so a skip would hide the mistake.
  skip_if_not_installed("chromote")
  withr::local_envvar(CHROMOTE_CHROME = "/no/such/chrome")

  outcome <- tryCatch({
    skip_if_no_chrome()
    "ran"
  }, skip = function(s) "skipped")
  expect_identical(outcome, "ran")
})

test_that("skip_if_no_chrome() keeps chromote's not-found message quiet", {
  skip_if_not_installed("chromote")
  local_mocked_bindings(
    find_chrome = function() {
      message("no browser was found")
      NULL
    },
    .package = "chromote"
  )

  expect_no_message(
    outcome <- tryCatch({
      skip_if_no_chrome()
      "ran"
    }, skip = function(s) "skipped")
  )
  expect_identical(outcome, "skipped")
})
