## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## get_html_safe() (tests/testthat/helper-shinytest2.R) reads an element's HTML
## for the browser tests. A DT table fetches its rows in a request of its own,
## after the module's data-ready signal, so a read in that gap sees the header
## and an empty body: the scheduled shinytest2 run of 2026-11-13 (43383618502)
## failed that way at test-e2e-genetic-value-tutorial.R:129. S1168 (Mark's pick
## at the scope question, "get_html_safe() waits") makes the one reader wait
## while a table in the element is still fetching its rows, for every browser
## test that reads through it.
##
## These checks need no browser: the stand-in below answers get_html_safe()'s
## page check ("is a table in this element still fetching its rows?", TRUE or
## FALSE) and serves the empty body until the table has drawn. The real-browser
## check is the "Value Designation" block of test-e2e-genetic-value-tutorial.R,
## which holds the table's rows request back.
library(testthat)

emptyTableHtml <- paste0(
  "<div id=\"geneticValue-rankingsTable\"><table><thead><tr><th>id</th>",
  "</tr></thead><tbody></tbody></table></div>"
)
drawnTableHtml <- paste0(
  "<div id=\"geneticValue-rankingsTable\"><table><thead><tr><th>id</th>",
  "</tr></thead><tbody><tr><td>High Value</td></tr></tbody></table></div>"
)

## A stand-in for the shinytest2 AppDriver whose element holds a table that
## finishes drawing after `drawingPolls` page checks (Inf: never; 0: drawn
## from the start). `htmlFails` makes get_html() stop as for a missing element;
## `jsFails` makes get_js() stop as for a closed browser session.
standInDriver <- function(drawingPolls, htmlFails = FALSE, jsFails = FALSE) {
  polls <- 0L
  scripts <- character(0L)
  drawn <- function() polls >= drawingPolls
  list(
    get_js = function(script) {
      scripts <<- c(scripts, script)
      if (jsFails) stop("the browser session has closed")
      stillDrawing <- !drawn()
      polls <<- polls + 1L
      stillDrawing
    },
    get_html = function(selector) {
      if (htmlFails) stop("no element matches ", selector)
      if (drawn()) drawnTableHtml else emptyTableHtml
    },
    scripts = function() scripts,
    polls = function() polls
  )
}

secondsSince <- function(start) {
  as.numeric(difftime(Sys.time(), start, units = "secs"))
}

test_that("get_html_safe waits while a table in the element is still fetching its rows, then reads the drawn table", {
  driver <- standInDriver(drawingPolls = 3L)
  html <- get_html_safe(driver, "#geneticValue-rankingsTable")
  expect_identical(html, drawnTableHtml)
})

test_that("get_html_safe asks the page about the element its selector names", {
  driver <- standInDriver(drawingPolls = 0L)
  get_html_safe(driver, "#geneticValue-rankingsTable")
  expect_length(driver$scripts(), 1L)
  expect_match(driver$scripts(), "#geneticValue-rankingsTable", fixed = TRUE)
  expect_match(driver$scripts(), "dataTables_processing", fixed = TRUE)
})

test_that("get_html_safe stops waiting at its time limit and returns what the element holds, without an error", {
  ## A lost time limit must fail this block, not hang the suite.
  setTimeLimit(elapsed = 10, transient = TRUE)
  on.exit(setTimeLimit(elapsed = Inf), add = TRUE)
  driver <- standInDriver(drawingPolls = Inf)
  start <- Sys.time()
  html <- get_html_safe(driver, "#geneticValue-rankingsTable",
                        timeout = 300, poll_interval = 50)
  elapsed <- secondsSince(start)
  expect_identical(html, emptyTableHtml)
  expect_gte(elapsed, 0.3)
  expect_lt(elapsed, 3)
})

test_that("get_html_safe reads at once when no table in the element is still drawing", {
  driver <- standInDriver(drawingPolls = 0L)
  start <- Sys.time()
  html <- get_html_safe(driver, "#geneticValue-rankingsTable")
  elapsed <- secondsSince(start)
  expect_identical(html, drawnTableHtml)
  expect_lte(driver$polls(), 1L)
  expect_lt(elapsed, 1)
})

test_that("get_html_safe returns an empty string when the element cannot be read", {
  driver <- standInDriver(drawingPolls = 0L, htmlFails = TRUE)
  expect_identical(get_html_safe(driver, "#noSuchElement"), "")
})

test_that("get_html_safe reads the element at once when the page cannot be asked about its tables", {
  driver <- standInDriver(drawingPolls = 0L, jsFails = TRUE)
  start <- Sys.time()
  html <- get_html_safe(driver, "#geneticValue-rankingsTable")
  elapsed <- secondsSince(start)
  expect_identical(html, drawnTableHtml)
  expect_lt(elapsed, 1)
})
