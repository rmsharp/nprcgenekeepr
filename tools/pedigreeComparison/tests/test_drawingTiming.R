## Tests for the Phase 2 drawing timing (docs/planning/standalone-pedigree-
## package-plan.md, Phase 2, second session; Mark's rulings S1125: sizes 300,
## 1,000, 2,000 and 3,000 plus rhesus375; a drawing counts only when R and
## the browser together finish within 120 s; the plotly versions are timed in
## Chrome). Each drawing case (drawingTimingCases.R) goes from a comparison
## pedigree to a picture file (PNG) or a web page (HTML); drawOne.R times one
## case in a fresh process; for a web page, timeBrowserDraw() (drawingTiming.R)
## times the browser from navigation to the first painted frame after the
## widget's own draw event, and reads the JavaScript heap. These test the
## harness, not the packages: the figures come from runDrawingTiming.R. Run
## from the project root:
##   CMP_LIB=<scratch>/rlib NPG_LIB=<scratch>/nlib Rscript -e 'testthat::
##     test_file("tools/pedigreeComparison/tests/test_drawingTiming.R")'
## Tests that draw need both scratch libraries, and the browser tests Chrome;
## they skip without them.

library(testthat) # nolint: undesirable_function_linter.

sourceComparisonScript("comparisonFormats.R")
sourceComparisonScript("timingHarness.R")
sourceComparisonScript("drawingCapture.R")
sourceComparisonScript("drawingTimingCases.R")
sourceComparisonScript("drawingTiming.R")

## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.

projectRoot <- normalizePath(file.path("..", "..", ".."))
readPed <- function(name) {
  readComparisonPedigree(file.path("..", "data", paste0(name, ".csv")))
}

## ---- one run: the R part and the browser part against the limit -----------

rRun <- function(seconds = 10.0, status = "ok", message = "") {
  list(
    status = status, message = message,
    seconds = if (identical(status, "ok")) seconds else NA_real_,
    heapPeakMb = 50.0, preRssMb = 300.0, maxRssBytes = 6.0e8,
    realSeconds = seconds + 2.0, loaded = "kinship2"
  )
}
browserRun <- function(seconds = 3.0, status = "ok", message = "") {
  list(
    status = status, message = message,
    seconds = if (identical(status, "ok")) seconds else NA_real_,
    jsHeapMb = if (identical(status, "ok")) 12.5 else NA_real_
  )
}

test_that("a static drawing's total is its R seconds", {
  d <- combineDrawRun(rRun(10.0), NULL, timeLimit = 120.0)
  expect_identical(d$status, "ok")
  expect_identical(d$rSeconds, 10.0)
  expect_identical(d$browserSeconds, NA_real_)
  expect_identical(d$totalSeconds, 10.0)
  expect_identical(d$jsHeapMb, NA_real_)
  expect_identical(d$maxRssBytes, 6.0e8)
})

test_that("a browser drawing's total is its R seconds plus the browser's", {
  d <- combineDrawRun(rRun(10.0), browserRun(3.0), timeLimit = 120.0)
  expect_identical(d$status, "ok")
  expect_identical(d$rSeconds, 10.0)
  expect_identical(d$browserSeconds, 3.0)
  expect_identical(d$totalSeconds, 13.0)
  expect_identical(d$jsHeapMb, 12.5)
})

test_that("a total over the limit is 'time', naming both parts' seconds", {
  d <- combineDrawRun(rRun(100.0), browserRun(30.0), timeLimit = 120.0)
  expect_identical(d$status, "time")
  expect_match(d$message, "100", fixed = TRUE)
  expect_match(d$message, "30", fixed = TRUE)
  expect_match(d$message, "120", fixed = TRUE)
  expect_identical(d$totalSeconds, 130.0)
})

test_that("a failed R run gives its status and message and no seconds", {
  failed <- rRun(status = "error", message = "subscript out of bounds")
  d <- combineDrawRun(failed, NULL, timeLimit = 120.0)
  expect_identical(d$status, "error")
  expect_identical(d$message, "subscript out of bounds")
  expect_identical(d$rSeconds, NA_real_)
  expect_identical(d$totalSeconds, NA_real_)
})

test_that("a failed browser run gives its status, keeping the R seconds", {
  d <- combineDrawRun(rRun(10.0),
    browserRun(status = "time", message = "no drawing within 110 s"),
    timeLimit = 120.0
  )
  expect_identical(d$status, "time")
  expect_match(d$message, "^browser: no drawing within 110 s$")
  expect_identical(d$rSeconds, 10.0)
  expect_identical(d$browserSeconds, NA_real_)
  expect_identical(d$totalSeconds, NA_real_)
})

## ---- one cell: the median of the measured runs -----------------------------

test_that("three good runs give the median of each figure", {
  runs <- list(
    combineDrawRun(rRun(10.0), browserRun(3.0), 120.0),
    combineDrawRun(rRun(12.0), browserRun(1.0), 120.0),
    combineDrawRun(rRun(11.0), browserRun(2.0), 120.0)
  )
  s <- summarizeDrawingRuns(runs)
  expect_identical(s$status, "ok")
  expect_identical(s$rSeconds, 11.0)
  expect_identical(s$browserSeconds, 2.0)
  expect_identical(s$totalSeconds, 13.0)
  expect_identical(s$jsHeapMb, 12.5)
  expect_identical(s$runs, 3L)
})

test_that("static runs give no browser figure and the median total", {
  runs <- lapply(c(4.0, 6.0, 5.0), function(x) {
    combineDrawRun(rRun(x), NULL, 120.0)
  })
  s <- summarizeDrawingRuns(runs)
  expect_identical(s$status, "ok")
  expect_identical(s$browserSeconds, NA_real_)
  expect_identical(s$totalSeconds, 5.0)
})

test_that("a failed run makes the cell fail with that run's status", {
  runs <- list(
    combineDrawRun(rRun(10.0), browserRun(3.0), 120.0),
    combineDrawRun(rRun(100.0), browserRun(30.0), 120.0),
    combineDrawRun(rRun(11.0), browserRun(2.0), 120.0)
  )
  s <- summarizeDrawingRuns(runs)
  expect_identical(s$status, "time")
  expect_match(s$message, "120", fixed = TRUE)
  expect_identical(s$totalSeconds, NA_real_)
  expect_identical(s$runs, 3L)
})

## ---- the drawing cases ---------------------------------------------------

## The last two: Pedixplorer with its parent alignment off (align_parents =
## FALSE, which its own warning suggests), as it refuses the synthetic
## colonies with it on (Mark's ruling, S1125).
caseIds <- c(
  "k2_static", "pdx_static", "pdx_plotly", "ggp_static", "ggp_plotly",
  "npg_widget", "pdx_static_unaligned", "pdx_plotly_unaligned"
)

test_that("there are eight cases, each with its fields", {
  cases <- drawingCases()
  ids <- vapply(cases, `[[`, "", "id")
  expect_identical(ids, caseIds)
  for (k in cases) {
    expect_named(k, c("id", "package", "kind", "loads", "prepare", "call"))
    expect_true(k$package %in% c(
      "kinship2", "Pedixplorer", "ggpedigree", "nprcgenekeepr"
    ), info = k$id)
    expect_type(k$loads, "character")
    expect_type(k$prepare, "closure")
    expect_type(k$call, "closure")
  }
  kinds <- vapply(cases, `[[`, "", "kind")
  expect_identical(
    kinds,
    c(
      "static", "static", "browser", "static", "browser", "browser",
      "static", "browser"
    )
  )
})

test_that("every package a case's code names is loaded before the clock", {
  named <- function(f) {
    code <- deparse1(f, collapse = "\n")
    m <- regmatches(code, gregexpr("[A-Za-z][A-Za-z0-9.]*(?=::)", code,
      perl = TRUE
    ))[[1L]]
    unique(m)
  }
  for (k in drawingCases()) {
    used <- union(named(k$prepare), named(k$call))
    allowed <- c(k$package, k$loads, "grDevices", "graphics")
    expect_true(all(used %in% allowed),
      info = paste(k$id, "names", toString(setdiff(used, allowed)))
    )
    if (identical(k$kind, "browser")) {
      expect_true("htmlwidgets" %in% k$loads, info = k$id)
    }
    if (endsWith(k$id, "_plotly")) {
      expect_true("plotly" %in% k$loads, info = k$id)
    }
  }
  npg <- Find(function(k) identical(k$id, "npg_widget"), drawingCases())
  expect_true("visNetwork" %in% npg$loads)
})

test_that("every case draws smallPed into a picture or a timed page", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  old <- useTimingLibraries()
  on.exit(.libPaths(old)) # nolint: undesirable_function_linter.
  p <- readPed("smallPed")
  dir <- tempfile("cases")
  dir.create(dir)
  for (k in drawingCases()) {
    x <- k$prepare(p, 1200L, 800L)
    file <- k$call(x, file.path(dir, k$id), 1200L, 800L)
    if (identical(k$kind, "static")) {
      expect_identical(file, file.path(dir, paste0(k$id, ".png")))
      expect_true(isPng(file), info = k$id)
    } else {
      expect_identical(file, file.path(dir, paste0(k$id, ".html")))
      expect_true(file.exists(file), info = k$id)
      page <- paste(readLines(file, warn = FALSE), collapse = "\n")
      expect_match(page, "__drawTiming", fixed = TRUE, info = k$id)
    }
  }
})

test_that("Pedixplorer's cases draw rhesus375 on its canvas", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  old <- useTimingLibraries()
  on.exit(.libPaths(old)) # nolint: undesirable_function_linter.
  p <- readPed("rhesus375")
  dir <- tempfile("pdx")
  dir.create(dir)
  pedixplorer <- Filter(function(k) identical(k$package, "Pedixplorer"),
                        drawingCases())
  for (k in pedixplorer) {
    file <- k$call(k$prepare(p, 3600L, 1500L), file.path(dir, k$id),
                   3600L, 1500L)
    expect_true(file.exists(file), info = k$id)
  }
})

test_that("Pedixplorer draws synthetic_300 only with its alignment off", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  old <- useTimingLibraries()
  on.exit(.libPaths(old)) # nolint: undesirable_function_linter.
  p <- readPed("synthetic_300")
  dir <- tempfile("unaligned")
  dir.create(dir)
  byId <- function(id) Find(function(k) identical(k$id, id), drawingCases())
  aligned <- byId("pdx_static")
  expect_error(
    aligned$call(aligned$prepare(p, 3600L, 1500L), file.path(dir, "a"),
                 3600L, 1500L),
    "subscript out of bounds"
  )
  unaligned <- byId("pdx_static_unaligned")
  file <- unaligned$call(unaligned$prepare(p, 3600L, 1500L),
                         file.path(dir, "u"), 3600L, 1500L)
  expect_true(isPng(file))
})

## ---- drawOne.R: one case in a fresh process ---------------------------------

drawOne <- function(case, ped, dir) {
  runLimited(normalizePath(file.path("..", "drawOne.R")),
    c(case, ped, dir, "1200", "800"),
    timeLimit = 60.0, memLimit = 8e9, wd = projectRoot
  )
}

test_that("drawOne.R draws a case and reports its figures", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  dir <- tempfile("one")
  dir.create(dir)
  r <- drawOne("npg_widget", "smallPed", dir)
  expect_identical(r$status, "ok", info = r$message)
  expect_gte(r$seconds, 0.0)
  expect_gte(r$heapPeakMb, 0.0)
  expect_gt(r$preRssMb, 0.0)
  expect_true("nprcgenekeepr" %in% r$loaded)
  expect_true(file.exists(file.path(dir, "npg_widget_smallPed.html")))
})

test_that("a kinship2 drawing loads none of the other three packages", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  dir <- tempfile("one")
  dir.create(dir)
  r <- drawOne("k2_static", "smallPed", dir)
  expect_identical(r$status, "ok", info = r$message)
  expect_identical(r$loaded, "kinship2")
  expect_true(isPng(file.path(dir, "k2_static_smallPed.png")))
})

test_that("an unknown case is an error naming it", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  r <- drawOne("no_such_case", "smallPed", tempdir())
  expect_identical(r$status, "error")
  expect_match(r$message, "no drawing case 'no_such_case'", fixed = TRUE)
})

## ---- the browser timer ---------------------------------------------------

browserReady <- function() libsReady() && chromeReady()
## A page of one case drawn from smallPed, in a fresh folder.
smallPage <- function(id) {
  old <- useTimingLibraries()
  on.exit(.libPaths(old)) # nolint: undesirable_function_linter.
  k <- Find(function(k) identical(k$id, id), drawingCases())
  dir <- tempfile("page")
  dir.create(dir)
  k$call(k$prepare(readPed("smallPed"), 1200L, 800L), file.path(dir, id),
         1200L, 800L)
}

test_that("nprcgenekeepr's page is timed to its first drawn frame", {
  skip_if_not(browserReady(), "scratch libraries or Chrome missing")
  b <- timeBrowserDraw(smallPage("npg_widget"), 1200L, 800L, timeLimit = 60.0)
  expect_identical(b$status, "ok", info = b$message)
  expect_gt(b$seconds, 0.0)
  expect_lt(b$seconds, 30.0)
  expect_gt(b$jsHeapMb, 0.0)
})

test_that("ggpedigree's plotly page is timed to its first drawn frame", {
  skip_if_not(browserReady(), "scratch libraries or Chrome missing")
  b <- timeBrowserDraw(smallPage("ggp_plotly"), 1200L, 800L, timeLimit = 60.0)
  expect_identical(b$status, "ok", info = b$message)
  expect_gt(b$seconds, 0.0)
  expect_lt(b$seconds, 30.0)
  expect_gt(b$jsHeapMb, 0.0)
})

test_that("a page that never draws is 'time' once the limit passes", {
  skip_if_not(chromeReady(), "no Chrome")
  page <- tempfile(fileext = ".html")
  writeLines("<html><body><p>no drawing here</p></body></html>", page)
  started <- proc.time()[["elapsed"]]
  b <- timeBrowserDraw(page, 800L, 600L, timeLimit = 2.0)
  expect_identical(b$status, "time")
  expect_match(b$message, "2 s", fixed = TRUE)
  expect_identical(b$seconds, NA_real_)
  expect_lt(proc.time()[["elapsed"]] - started, 15.0)
})

test_that("a missing page is an error naming it", {
  page <- file.path(tempdir(), "no_such_page.html")
  b <- timeBrowserDraw(page, 800L, 600L, timeLimit = 5.0)
  expect_identical(b$status, "error")
  expect_match(b$message, "no_such_page.html", fixed = TRUE)
  expect_identical(b$seconds, NA_real_)
})

test_that("the timer can photograph the drawn page", {
  skip_if_not(browserReady(), "scratch libraries or Chrome missing")
  shot <- tempfile(fileext = ".png")
  b <- timeBrowserDraw(smallPage("npg_widget"), 1200L, 800L,
    timeLimit = 60.0, screenshot = shot
  )
  expect_identical(b$status, "ok", info = b$message)
  expect_true(isPng(shot))
})

test_that("a zoomed picture of nprcgenekeepr's page differs from fitted", {
  skip_if_not(browserReady(), "scratch libraries or Chrome missing")
  page <- smallPage("npg_widget")
  fitted <- tempfile(fileext = ".png")
  zoomed <- tempfile(fileext = ".png")
  timeBrowserDraw(page, 1200L, 800L, timeLimit = 60.0, screenshot = fitted)
  zoomedVisScreenshot(page, zoomed, 1200L, 800L, scale = 2.0)
  expect_true(isPng(zoomed))
  expect_false(identical(
    tools::md5sum(fitted)[[1L]], tools::md5sum(zoomed)[[1L]]
  ))
})

test_that("a zoomed picture of a page with no vis network is an error", {
  skip_if_not(browserReady(), "scratch libraries or Chrome missing")
  expect_error(
    zoomedVisScreenshot(smallPage("ggp_plotly"), tempfile(fileext = ".png"),
                        1200L, 800L),
    "visNetwork"
  )
})

## ---- the 2,000-animal colony ---------------------------------------------

test_that("synthetic_2000 is saved and listed with the md5 of the file", {
  file <- file.path("..", "data", "synthetic_2000.csv")
  expect_true(file.exists(file))
  expect_identical(nrow(readPed("synthetic_2000")), 2000L)
  listed <- utils::read.csv(file.path("..", "results", "pedigreeFiles.csv"),
    stringsAsFactors = FALSE
  )
  row <- listed[listed$file == "synthetic_2000.csv", , drop = FALSE]
  expect_identical(nrow(row), 1L)
  expect_identical(row$rows, 2000L)
  expect_identical(row$md5, unname(tools::md5sum(file)))
  expect_identical(row$source, "generateColonyPedigree(n, seed = 1)")
})
# nolint end
