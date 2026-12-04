## Tests for the Phase 1 timing harness (docs/planning/
## standalone-pedigree-package-plan.md, Phase 1 steps 4-5): each measurement
## is one fresh Rscript (timeOne.R) run under /usr/bin/time -l, stopped past
## the time limit (counted from the call's start, not from loading) or the
## memory limit; the case list (timingCases.R); and the figures read back.
## They live beside the comparison scripts, not in the package suite (Mark's
## ruling, S1122). Run from the project root:
##   Rscript -e 'testthat::test_file(
##     "tools/pedigreeComparison/tests/test_timingHarness.R")'
## The last three tests need the scratch libraries: CMP_LIB (the comparators,
## installComparators.R) and NPG_LIB (nprcgenekeepr installed from HEAD); they
## skip without them.

library(testthat) # nolint: undesirable_function_linter.

sourceComparisonScript("comparisonFormats.R")
sourceComparisonScript("timingHarness.R")
## withSeed(), which timingCases.R uses.
# nolint next: undesirable_function_linter.
source(file.path("..", "..", "perf", "harness.R"))
sourceComparisonScript("timingCases.R")

## ---- reading the reports --------------------------------------------------

timeReport <- c(
  "        0.20 real         0.11 user         0.04 sys",
  "            67960832  maximum resident set size",
  "                   0  average shared memory size",
  "                8908  page reclaims"
)

test_that("time's report gives the real seconds and the peak memory in bytes", {
  r <- parseTimeOutput(c("[1] 2", timeReport))
  expect_identical(r$realSeconds, 0.20)
  expect_identical(r$maxRssBytes, 67960832.0)
})

test_that("a report without the peak-memory line is an error naming it", {
  expect_error(
    parseTimeOutput(timeReport[-2L]),
    "maximum resident set size"
  )
})

test_that("the TIMING line gives seconds, heap peak, memory and packages", {
  out <- c(
    "a message", "CALL START",
    "TIMING seconds=0.25 heapPeakMb=1.5 preRssMb=60.2 loaded=kinship2,BGmisc",
    "after"
  )
  r <- parseTimingLine(out)
  expect_identical(r$seconds, 0.25)
  expect_identical(r$heapPeakMb, 1.5)
  expect_identical(r$preRssMb, 60.2)
  expect_identical(r$loaded, c("kinship2", "BGmisc"))
  none <- parseTimingLine("TIMING seconds=1 heapPeakMb=0 preRssMb=50 loaded=")
  expect_identical(none$loaded, character())
})

test_that("output without a TIMING line gives NULL", {
  expect_null(parseTimingLine(c("CALL START", "Error: boom")))
})

test_that("the 1-minute load is read from GNU uptime's line", {
  line <- paste(
    "14:43:12  up 2 days 20:20,  7 users,",
    "load average: 15.82, 13.22, 9.64"
  )
  expect_identical(parseLoadAverage(line), 15.82)
})

test_that("the 1-minute load is read from macOS uptime's line", {
  line <- "14:43  up 2 days, 20:20, 7 users, load averages: 3.01 2.50 2.10"
  expect_identical(parseLoadAverage(line), 3.01)
})

## ---- the quiet rule ---------------------------------------------------------

## macOS's `memory_pressure -Q`.
memoryPressureText <- c(
  "The system has 103079215104 (6291456 pages with a page size of 16384).",
  "System-wide memory free percentage: 53%"
)

test_that("the free memory share is read from memory_pressure's report", {
  expect_identical(parseMemoryFree(memoryPressureText), 53.0)
})

test_that("a report without the free share is an error naming it", {
  expect_error(
    parseMemoryFree(memoryPressureText[1L]),
    "memory free percentage"
  )
})

## A reader that gives the next value of `values` at each call, then the last.
sequenceOf <- function(values) {
  state <- new.env()
  state$i <- 0L
  function() {
    state$i <- min(state$i + 1L, length(values))
    values[[state$i]]
  }
}
## A pause that only counts how often it was called.
countingPause <- function() {
  state <- new.env()
  state$n <- 0L
  list(
    pause = function() state$n <- state$n + 1L,
    count = function() state$n
  )
}
noPause <- function() stop("no pause expected")

test_that("a quiet machine is taken at once, with idle, memory and load", {
  q <- waitForQuiet(80.0, Inf,
    memFloor = 50.0, idleOf = function() 90.0,
    memOf = function() 60.0, loadOf = function() 1.5, pause = noPause
  )
  expect_true(q$quiet)
  expect_identical(q$idle, 90.0)
  expect_identical(q$memFree, 60.0)
  expect_identical(q$load, 1.5)
})

test_that("it waits while memory is short, though the CPU is idle", {
  p <- countingPause()
  q <- waitForQuiet(80.0, Inf,
    memFloor = 50.0, idleOf = function() 95.0,
    memOf = sequenceOf(c(40.0, 45.0, 55.0)), loadOf = function() 1.0,
    pause = p$pause
  )
  expect_identical(p$count(), 2L)
  expect_true(q$quiet)
  expect_identical(q$memFree, 55.0)
})

test_that("it waits while the CPU is busy, though memory is free", {
  p <- countingPause()
  q <- waitForQuiet(80.0, Inf,
    memFloor = 50.0, idleOf = sequenceOf(c(60.0, 70.0, 85.0)),
    memOf = function() 60.0, loadOf = function() 1.0, pause = p$pause
  )
  expect_identical(p$count(), 2L)
  expect_true(q$quiet)
  expect_identical(q$idle, 85.0)
})

test_that("past maxWait it stops waiting and says the machine was not quiet", {
  q <- waitForQuiet(80.0, -1.0,
    memFloor = 50.0, idleOf = function() 20.0,
    memOf = function() 60.0, loadOf = function() 9.0, pause = noPause
  )
  expect_false(q$quiet)
  expect_identical(q$idle, 20.0)
})

test_that("with no memory floor the memory is not read (S1123's rule)", {
  q <- waitForQuiet(50.0, Inf,
    idleOf = function() 60.0,
    memOf = function() stop("memory read"), loadOf = function() 1.0,
    pause = noPause
  )
  expect_true(q$quiet)
  expect_true(is.na(q$memFree))
})

test_that("S1123's defaults stay: half the CPU idle, at most 10 minutes", {
  f <- formals(waitForQuiet)
  expect_identical(f$idleFloor, 50.0)
  expect_identical(f$maxWait, 600.0)
  expect_identical(f$memFloor, 0.0)
})

## ---- one cell: three runs, and the size ladder ----------------------------

okRun <- function(seconds, heap, rss, pre = 60.0) {
  list(
    status = "ok", message = "", seconds = seconds, heapPeakMb = heap,
    preRssMb = pre, maxRssBytes = rss
  )
}

test_that("three good runs give the median of each figure", {
  s <- summarizeRuns(list(
    okRun(3.0, 10.0, 5.0e8, 61.0), okRun(1.0, 30.0, 7.0e8, 60.0),
    okRun(2.0, 20.0, 6.0e8, 62.0)
  ))
  expect_identical(s$status, "ok")
  expect_identical(s$seconds, 2.0)
  expect_identical(s$heapPeakMb, 20.0)
  expect_identical(s$maxRssBytes, 6.0e8)
  expect_identical(s$preRssMb, 61.0)
  expect_identical(s$runs, 3L)
})

test_that("a failed run makes the cell fail with that run's status", {
  bad <- list(
    status = "time", message = "over 120 s", seconds = NA_real_,
    heapPeakMb = NA_real_, preRssMb = NA_real_, maxRssBytes = 9.0e8
  )
  s <- summarizeRuns(list(
    okRun(1.0, 10.0, 5.0e8), bad, okRun(1.0, 10.0, 5.0e8)
  ))
  expect_identical(s$status, "time")
  expect_identical(s$message, "over 120 s")
  expect_true(is.na(s$seconds))
})

ladder <- function(size, status, message = "") {
  data.frame(
    size = size, status = status, message = message,
    stringsAsFactors = FALSE
  )
}

test_that("capacity is the largest size before the first failure", {
  cap <- capacityOf(ladder(
    c(300L, 1000L, 3000L), c("ok", "ok", "time"),
    c("", "", "over 120 s")
  ))
  expect_identical(cap$capacity, 1000L)
  expect_identical(cap$failedAt, 3000L)
  expect_identical(cap$failure, "time")
  expect_identical(cap$message, "over 120 s")
})

test_that("a failure at the smallest size gives no capacity", {
  cap <- capacityOf(ladder(300L, "memory", "vector memory limit"))
  expect_true(is.na(cap$capacity))
  expect_identical(cap$failedAt, 300L)
  expect_identical(cap$failure, "memory")
})

test_that("no failure gives the largest size and no failure", {
  cap <- capacityOf(ladder(c(300L, 1000L, 100000L), "ok"))
  expect_identical(cap$capacity, 100000L)
  expect_true(is.na(cap$failedAt))
  expect_true(is.na(cap$failure))
})

test_that("sizes are taken in size order, not row order", {
  cap <- capacityOf(ladder(
    c(3000L, 300L, 1000L), c("time", "ok", "ok"),
    c("over 120 s", "", "")
  ))
  expect_identical(cap$capacity, 1000L)
  expect_identical(cap$failedAt, 3000L)
})

## ---- the limited runner, on tiny real child processes ---------------------

childScript <- function(lines) {
  f <- tempfile(fileext = ".R")
  writeLines(lines, f)
  f
}
# nolint next: nonportable_path_linter.
startLine <- "cat('CALL START\\n'); flush(stdout())"
timedRun <- function(...) {
  t0 <- proc.time()[["elapsed"]]
  r <- runLimited(..., wd = tempdir()) # nolint: object_usage_linter.
  r$wall <- proc.time()[["elapsed"]] - t0
  r
}

test_that("a child that finishes is ok, with its figures and peak memory", {
  f <- childScript(c(
    startLine,
    paste0(
      "cat('TIMING seconds=0.25 heapPeakMb=1.5 preRssMb=60 ",
      "loaded=kinship2\\n')" # nolint: nonportable_path_linter.
    )
  ))
  r <- timedRun(f, timeLimit = 10.0, memLimit = 8e9)
  expect_identical(r$status, "ok")
  expect_identical(r$seconds, 0.25)
  expect_identical(r$heapPeakMb, 1.5)
  expect_identical(r$preRssMb, 60.0)
  expect_identical(r$loaded, "kinship2")
  expect_gt(r$maxRssBytes, 1.0e7)
  expect_gt(r$realSeconds, 0.0)
})

test_that("a call running past the time limit is stopped as 'time'", {
  r <- timedRun(childScript(c(startLine, "Sys.sleep(8)")),
    timeLimit = 1.0, memLimit = 8e9
  )
  expect_identical(r$status, "time")
  expect_lt(r$wall, 5.0)
})

test_that("time spent before the call starts does not count", {
  f <- childScript(c(
    "Sys.sleep(2)", startLine,
    # nolint next: nonportable_path_linter.
    "cat('TIMING seconds=0.01 heapPeakMb=0 preRssMb=50 loaded=\\n')"
  ))
  r <- timedRun(f, timeLimit = 1.0, memLimit = 8e9)
  expect_identical(r$status, "ok")
})

test_that("a child over R's memory cap is 'memory'", {
  r <- timedRun(childScript(c(startLine, "x <- numeric(3e8)")),
    timeLimit = 30.0, memLimit = 1.0e9
  )
  expect_identical(r$status, "memory")
  expect_match(r$message, "vector memory limit")
})

test_that("a child whose process memory passes the limit is stopped", {
  f <- childScript(c(startLine, "x <- numeric(1e8); x[] <- 1", "Sys.sleep(8)"))
  r <- timedRun(f, timeLimit = 30.0, memLimit = 3.0e8, heapCap = NULL)
  expect_identical(r$status, "memory")
  expect_lt(r$wall, 6.0)
})

test_that("an R error is 'error' with its message", {
  r <- timedRun(childScript(c(startLine, "stop('boom')")),
    timeLimit = 10.0, memLimit = 8e9
  )
  expect_identical(r$status, "error")
  expect_match(r$message, "boom")
})

## A run's launch (S1195): the clock time just before runLimited() starts the
## child, which runVersionTiming.R writes as the run's started.
test_that("runLimited() returns the clock time it launched the child", {
  f <- childScript(c(
    "Sys.sleep(2)", startLine,
    # nolint next: nonportable_path_linter.
    "cat('TIMING seconds=0.01 heapPeakMb=0 preRssMb=50 loaded=\\n')"
  ))
  before <- Sys.time()
  r <- timedRun(f, timeLimit = 10.0, memLimit = 8e9)
  after <- Sys.time()
  expect_identical(r$status, "ok")
  expect_s3_class(r$launched, "POSIXct")
  expect_gte(as.numeric(r$launched), as.numeric(before))
  ## The child slept 2 s, so it was launched at least 2 s before the call
  ## returned, and its realSeconds fit between its launch and the return.
  sinceLaunch <- as.numeric(after) - as.numeric(r$launched)
  expect_gte(sinceLaunch, 2.0)
  expect_gte(sinceLaunch, r$realSeconds - 0.05)
})

test_that("a stopped run and a failed run return their launch times too", {
  before <- Sys.time()
  stopped <- timedRun(childScript(c(startLine, "Sys.sleep(8)")),
    timeLimit = 1.0, memLimit = 8e9
  )
  failed <- timedRun(childScript(c(startLine, "stop('boom')")),
    timeLimit = 10.0, memLimit = 8e9
  )
  after <- Sys.time()
  expect_identical(c(stopped$status, failed$status), c("time", "error"))
  expect_s3_class(stopped$launched, "POSIXct")
  expect_s3_class(failed$launched, "POSIXct")
  ## In order: the second was launched after the first had been stopped.
  expect_gte(as.numeric(stopped$launched), as.numeric(before))
  expect_gte(as.numeric(failed$launched) - as.numeric(stopped$launched), 1.0)
  expect_lte(as.numeric(failed$launched), as.numeric(after))
})

## ---- the cases ------------------------------------------------------------

packages <- c("kinship2", "Pedixplorer", "BGmisc", "nprcgenekeepr")

test_that("each case has a unique id, computation, package and two functions", {
  cases <- timingCases()
  ids <- vapply(cases, `[[`, "", "id")
  expect_false(anyDuplicated(ids) > 0L)
  for (k in cases) {
    expect_true(nzchar(k$computation), info = k$id)
    expect_true(k$package %in% packages, info = k$id)
    expect_true(is.function(k$prepare), info = k$id)
    expect_true(is.function(k$call), info = k$id)
  }
})

test_that("each case's code names only its own package", {
  for (k in timingCases()) {
    used <- union(packagesNamed(k$prepare), packagesNamed(k$call))
    expect_true(all(used %in% k$package),
      info = paste(k$id, "names", toString(used))
    )
  }
})

## samplePed, not lacy1989Ped: Pedixplorer's shrink() refuses ("Invalid values
## for 'sex'") when an animal marked available has unknown sex, and in
## lacy1989Ped the one available animal, C, has none (S1123).
test_that("every case runs on samplePed and returns a value", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  old <- useTimingLibraries() # nolint: object_usage_linter.
  on.exit(.libPaths(old)) # nolint: undesirable_function_linter.
  p <- readComparisonPedigree(file.path("..", "data", "samplePed.csv"))
  for (k in timingCases()) {
    value <- k$call(k$prepare(p))
    expect_false(is.null(value), info = k$id)
  }
})

## runLimited() and projectRoot come from files lintr cannot see.
timeOne <- function(case, ped) {
  # nolint start: object_usage_linter.
  runLimited(normalizePath(file.path("..", "timeOne.R")), c(case, ped),
    timeLimit = 60.0, memLimit = 8e9, wd = projectRoot
  )
  # nolint end
}

test_that("timeOne.R runs an nprcgenekeepr case and reports its figures", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  r <- timeOne("npg_gen", "lacy1989Ped")
  expect_identical(r$status, "ok", info = r$message)
  expect_gte(r$seconds, 0.0)
  expect_gte(r$heapPeakMb, 0.0)
  expect_gt(r$preRssMb, 0.0)
  expect_true("nprcgenekeepr" %in% r$loaded)
})

test_that("a kinship2 case loads none of the other three packages", {
  skip_if_not(libsReady(), "CMP_LIB and NPG_LIB not set")
  r <- timeOne("k2_kin", "lacy1989Ped")
  expect_identical(r$status, "ok", info = r$message)
  expect_identical(r$loaded, "kinship2")
})
