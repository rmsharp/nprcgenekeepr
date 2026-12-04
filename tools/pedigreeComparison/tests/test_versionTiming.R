## Tests for the version comparison (S1141, Mark's request): nprcgenekeepr
## 3.0.0 against today's clean-room code, each installed in its own scratch
## library and timed in fresh processes by the Phase 1 harness
## (timingHarness.R). versionTiming.R holds the cases, the run order, the
## kept results and their comparison, and the side-by-side table; timeVersion.R
## is the child that times one call. They live beside the comparison scripts,
## not in the package suite (Mark's ruling, S1122). Run from the project root:
##   Rscript -e 'testthat::test_file(
##     "tools/pedigreeComparison/tests/test_versionTiming.R")'
## The last three tests need NPG_LIB, a scratch library holding an installed
## nprcgenekeepr; they skip without it.

library(testthat) # nolint: undesirable_function_linter.

sourceComparisonScript("comparisonFormats.R")
sourceComparisonScript("timingHarness.R")
## withSeed(), which timingCases.R uses.
# nolint next: undesirable_function_linter.
source(file.path("..", "..", "perf", "harness.R"))
sourceComparisonScript("timingCases.R")
sourceComparisonScript("versionTiming.R")

## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.

## ---- the cases ------------------------------------------------------------

ladderInputs <- sprintf("synthetic_%d", c(300L, 1000L, 3000L, 10000L, 30000L))

test_that("the six cases are the rewritten parts and two app paths", {
  ids <- vapply(versionCases(), `[[`, "", "id")
  expect_identical(ids, c(
    "npg_kin", "npg_kin_sparse", "npg_kinX", "npg_shrink", "npg_layout",
    "npg_reportGV"
  ))
})

test_that("every case is nprcgenekeepr's, with two functions and inputs", {
  for (k in versionCases()) {
    expect_identical(k$package, "nprcgenekeepr", info = k$id)
    expect_true(nzchar(k$computation), info = k$id)
    expect_true(is.function(k$prepare), info = k$id)
    expect_true(is.function(k$call), info = k$id)
    expect_true(is.character(k$inputs), info = k$id)
    expect_gt(length(k$inputs), 0L)
  }
})

test_that("kinship runs on the 300 to 30,000 ladder, shrinking to 3,000", {
  inputs <- lapply(versionCases(), `[[`, "inputs")
  names(inputs) <- vapply(versionCases(), `[[`, "", "id")
  expect_identical(inputs$npg_kin, ladderInputs)
  expect_identical(inputs$npg_kin_sparse, ladderInputs)
  expect_identical(inputs$npg_kinX, ladderInputs)
  expect_identical(inputs$npg_shrink, ladderInputs[1L:3L])
  expect_identical(inputs$npg_layout, "exampleTrim")
  expect_identical(inputs$npg_reportGV, "exampleTrim")
})

test_that("the four ladder cases are the S1123 timing cases unchanged", {
  old <- timingCases()
  names(old) <- vapply(old, `[[`, "", "id")
  for (k in versionCases()[1L:4L]) {
    expect_identical(deparse(k$prepare), deparse(old[[k$id]]$prepare),
      info = k$id
    )
    expect_identical(deparse(k$call), deparse(old[[k$id]]$call), info = k$id)
    expect_identical(k$computation, old[[k$id]]$computation, info = k$id)
  }
})

test_that("each case's code names only nprcgenekeepr", {
  for (k in versionCases()) {
    used <- union(packagesNamed(k$prepare), packagesNamed(k$call))
    expect_true(all(used == "nprcgenekeepr"),
      info = paste(k$id, "names", toString(used))
    )
  }
})

test_that("a ladder input is read from the comparison data folder", {
  p <- versionInput("synthetic_300", file.path("..", "data"))
  expect_identical(nrow(p), 300L)
  expect_true(all(c("id", "sire", "dam", "sex") %in% names(p)))
})

test_that("an unknown input is an error naming it", {
  expect_error(
    versionInput("noSuchPedigree", file.path("..", "data")),
    "noSuchPedigree"
  )
})

## ---- the run order ----------------------------------------------------------

test_that("each version warms up, then the versions alternate", {
  plan <- versionRunPlan(c("3.0.0", "new"), 3L)
  expect_identical(plan$version, c(
    "3.0.0", "new", "3.0.0", "new", "3.0.0", "new", "3.0.0", "new"
  ))
  expect_identical(plan$kind, c("warm-up", "warm-up", rep("measured", 6L)))
})

test_that("a version left alone still warms up and runs three times", {
  plan <- versionRunPlan("new", 3L)
  expect_identical(plan$version, rep("new", 4L))
  expect_identical(plan$kind, c("warm-up", rep("measured", 3L)))
})

test_that("a run plan needs at least one version and one measured run", {
  expect_error(versionRunPlan(character(), 3L), "at least one version")
  expect_error(versionRunPlan("new", 0L), "at least one measured run")
})

## ---- the kept results -------------------------------------------------------

test_that("a digest is the same for equal values and differs for any change", {
  a <- matrix(c(0.5, 0.25, 0.25, 0.5), 2L)
  expect_identical(valueDigest(a), valueDigest(a + 0.0))
  b <- a
  b[2L, 1L] <- 0.25 + 2.0^-40.0
  expect_false(identical(valueDigest(a), valueDigest(b)))
  expect_match(valueDigest(a), "^[0-9a-f]{16}$")
})

test_that("a value is kept with its digest when small enough", {
  stem <- tempfile()
  v <- matrix(1.0, 3L, 3L)
  k <- keepValue(v, stem, maxMb = 256.0)
  expect_true(k$kept)
  expect_identical(k$digest, valueDigest(v))
  expect_identical(readLines(paste0(stem, ".digest")), valueDigest(v))
  expect_identical(readRDS(paste0(stem, ".rds")), v)
})

test_that("a value over the size limit keeps only its digest", {
  stem <- tempfile()
  v <- matrix(1.0, 3L, 3L)
  k <- keepValue(v, stem, maxMb = 0.0)
  expect_false(k$kept)
  expect_identical(readLines(paste0(stem, ".digest")), valueDigest(v))
  expect_false(file.exists(paste0(stem, ".rds")))
})

## ---- comparing two results --------------------------------------------------

test_that("identical values are identical with no difference", {
  a <- matrix(c(0.5, 0.25, 0.25, 0.5), 2L, dimnames = list(1L:2L, 1L:2L))
  d <- outputDifference(a, a)
  expect_true(d$identical)
  expect_identical(d$maxAbsDiff, 0.0)
  expect_identical(d$differs, character())
})

test_that("a numeric difference gives the largest absolute difference", {
  a <- matrix(c(0.5, 0.25, 0.25, 0.5), 2L)
  b <- a
  b[1L, 2L] <- 0.25 + 2.0^-30.0
  b[2L, 2L] <- 0.5 - 2.0^-35.0
  d <- outputDifference(a, b)
  expect_false(d$identical)
  expect_identical(d$maxAbsDiff, 2.0^-30.0)
  expect_identical(d$differs, character())
})

test_that("data frame columns are compared by name, numbers by value", {
  a <- data.frame(id = c("A", "B"), x = c(1.0, 2.5), gen = 0L:1L)
  b <- a
  b$x[2L] <- 2.5 + 1e-6
  d <- outputDifference(a, b)
  expect_false(d$identical)
  expect_equal(d$maxAbsDiff, 1e-6, tolerance = 1e-9)
  expect_identical(d$differs, character())
})

test_that("a differing text part is named by its path", {
  a <- list(report = data.frame(id = c("A", "B"), label = c("p", "q")),
            kinship = diag(2L) / 2.0)
  b <- a
  b$report$label[1L] <- "r"
  d <- outputDifference(a, b)
  expect_false(d$identical)
  expect_identical(d$maxAbsDiff, 0.0)
  expect_identical(d$differs, "value$report$label")
})

test_that("a numeric part inside a list is found at any depth", {
  a <- list(nodes = data.frame(id = c("A", "B"), x = c(0.0, 1.0)),
            ids = c("A", "B"))
  b <- a
  b$nodes$x[2L] <- 1.0 + 1e-5
  d <- outputDifference(a, b)
  expect_equal(d$maxAbsDiff, 1e-5, tolerance = 1e-9)
  expect_identical(d$differs, character())
})

test_that("parts of different shape or names are named, not subtracted", {
  d <- outputDifference(matrix(1.0, 2L, 2L), matrix(1.0, 3L, 3L))
  expect_false(d$identical)
  expect_identical(d$differs, "value")
  e <- outputDifference(list(a = 1.0, b = 2.0), list(a = 1.0, c = 2.0))
  expect_identical(e$differs, "value")
})

test_that("a missing value against a number is a difference, not a number", {
  d <- outputDifference(c(1.0, NA), c(1.0, 2.0))
  expect_false(d$identical)
  expect_identical(d$differs, "value")
  same <- outputDifference(c(1.0, NA), c(1.0, NA))
  expect_true(same$identical)
})

test_that("the same numbers in another type are not identical, 0 apart", {
  d <- outputDifference(c(1L, 2L), c(1.0, 2.0))
  expect_false(d$identical)
  expect_identical(d$maxAbsDiff, 0.0)
  expect_identical(d$differs, character())
})

test_that("sparse matrices are compared by value", {
  a <- Matrix::Matrix(c(0.5, 0.0, 0.0, 0.5), 2L, 2L, sparse = TRUE)
  b <- a
  b[2L, 2L] <- 0.5 + 2.0^-30.0
  d <- outputDifference(a, b)
  expect_false(d$identical)
  expect_identical(d$maxAbsDiff, 2.0^-30.0)
})

## ---- the verdict for one case and input -------------------------------------

test_that("equal digests are 'identical' without loading the values", {
  expect_identical(outputVerdict("abc", "abc", NULL), "identical")
})

test_that("different digests of values not kept say so", {
  expect_identical(
    outputVerdict("abc", "abd", NULL),
    "differ (too large to keep, digests only)"
  )
})

test_that("a numeric-only difference gives the largest difference", {
  d <- list(identical = FALSE, maxAbsDiff = 2.0^-30.0, differs = character())
  expect_identical(
    outputVerdict("abc", "abd", d),
    sprintf("largest difference %.3g", 2.0^-30.0)
  )
})

test_that("same values with another type or attribute say so", {
  d <- list(identical = FALSE, maxAbsDiff = 0.0, differs = character())
  expect_identical(
    outputVerdict("abc", "abd", d),
    "same values, not identical (type or attributes)"
  )
})

test_that("differing parts are listed after the largest difference", {
  d <- list(
    identical = FALSE, maxAbsDiff = 1e-5,
    differs = c("value$report$label", "value$ids")
  )
  expect_identical(
    outputVerdict("abc", "abd", d),
    sprintf(
      "largest difference %.3g; differs in value$report$label, value$ids",
      1e-5
    )
  )
})

test_that("a version with no result gives no verdict", {
  expect_identical(outputVerdict(NA_character_, "abc", NULL), "no result")
})

## ---- the side-by-side table -------------------------------------------------

cellRow <- function(case, input, version, status = "ok", seconds = NA_real_,
                    heap = NA_real_, pre = NA_real_, maxRss = NA_real_) {
  data.frame(
    case = case, input = input, version = version, status = status,
    seconds = seconds, heapPeakMb = heap, preRssMb = pre, maxRssMb = maxRss,
    stringsAsFactors = FALSE
  )
}

test_that("one row per case and input: both versions' figures and ratios", {
  cells <- rbind(
    cellRow("npg_kin", "synthetic_300", "3.0.0", "ok", 2.0, 10.0, 250.0, 450.0),
    cellRow("npg_kin", "synthetic_300", "new", "ok", 1.0, 5.0, 260.0, 360.0)
  )
  outputs <- data.frame(
    case = "npg_kin", input = "synthetic_300", verdict = "identical"
  )
  t <- versionComparisonTable(cells, outputs)
  expect_identical(nrow(t), 1L)
  expect_identical(t$oldSeconds, 2.0)
  expect_identical(t$newSeconds, 1.0)
  expect_identical(t$speedRatio, 2.0)
  expect_identical(t$oldCallMb, 200.0)
  expect_identical(t$newCallMb, 100.0)
  expect_identical(t$memoryRatio, 0.5)
  expect_identical(t$oldHeapMb, 10.0)
  expect_identical(t$newHeapMb, 5.0)
  expect_identical(t$output, "identical")
})

test_that("a failed version keeps its status and gives no ratio", {
  cells <- rbind(
    cellRow("npg_shrink", "synthetic_3000", "3.0.0", "time"),
    cellRow(
      "npg_shrink", "synthetic_3000", "new", "ok", 30.0, 9.0, 255.0, 600.0
    )
  )
  t <- versionComparisonTable(cells, NULL)
  expect_identical(t$oldStatus, "time")
  expect_identical(t$newStatus, "ok")
  expect_true(is.na(t$oldSeconds))
  expect_identical(t$newSeconds, 30.0)
  expect_true(is.na(t$speedRatio))
  expect_true(is.na(t$memoryRatio))
  expect_true(is.na(t$output))
})

test_that("a version never run at an input shows as 'not run'", {
  cells <- cellRow("npg_kin", "synthetic_30000", "new", "ok", 20.0, 9.0,
                   255.0, 9000.0)
  t <- versionComparisonTable(cells, NULL)
  expect_identical(t$oldStatus, "not run")
  expect_true(is.na(t$oldSeconds))
})

test_that("rows keep the case order, then the order inputs first appear", {
  cells <- rbind(
    cellRow("npg_kin", "synthetic_1000", "3.0.0"),
    cellRow("npg_layout", "exampleTrim", "3.0.0"),
    cellRow("npg_kin", "synthetic_300", "3.0.0"),
    cellRow("npg_kin", "synthetic_1000", "new")
  )
  t <- versionComparisonTable(cells, NULL)
  expect_identical(t$case, c("npg_kin", "npg_kin", "npg_layout"))
  expect_identical(t$input, c("synthetic_1000", "synthetic_300", "exampleTrim"))
})

## ---- each run's row (S1195) -------------------------------------------------

## A run's row keeps the saved versionRuns.csv's columns, and its started is
## the time runLimited() launched the run, not the time the row was made
## (the run's end, in the files written before 2026-12-04).
savedRunColumns <- names(utils::read.csv(
  file.path("..", "results", "version", "versionRuns.csv"),
  nrows = 1L
))
launchedAt <- as.POSIXct("2026-11-23 12:00:00")
versionRun <- list(
  status = "ok", message = "", seconds = 0.25, heapPeakMb = 1.5,
  preRssMb = 60.0, maxRssBytes = 104857600.0, realSeconds = 1.4,
  loaded = c("nprcgenekeepr", "Matrix"), launched = launchedAt
)
quietAt <- list(idle = 85.5, memFree = 52.0, load = 2.9)
kinCase <- list(id = "npg_kin", computation = "Kinship")

test_that("versionRunRow() writes versionRuns.csv's columns", {
  row <- versionRunRow(kinCase, "synthetic_300", "3.0.0", "measured",
    quietAt, versionRun
  )
  expect_named(row, savedRunColumns)
  expect_identical(nrow(row), 1L)
  expect_identical(row$case, "npg_kin")
  expect_identical(row$computation, "Kinship")
  expect_identical(row$input, "synthetic_300")
  expect_identical(row$version, "3.0.0")
  expect_identical(row$kind, "measured")
  expect_identical(c(row$idle, row$memFree, row$load), c(85.5, 52.0, 2.9))
  expect_identical(row$seconds, 0.25)
  expect_identical(row$maxRssMb, 100.0)
  expect_identical(row$realSeconds, 1.4)
  expect_identical(row$loaded, "nprcgenekeepr,Matrix")
  expect_identical(row$started, "2026-11-23 12:00:00")
})

test_that("a failed run's row is started at its launch too", {
  failed <- modifyList(versionRun, list(
    status = "time", message = "over 120 s after the call started",
    seconds = NA_real_, heapPeakMb = NA_real_, preRssMb = NA_real_,
    loaded = character()
  ))
  row <- versionRunRow(kinCase, "synthetic_3000", "new", "warm-up", quietAt,
    failed
  )
  expect_identical(row$status, "time")
  expect_true(is.na(row$seconds))
  expect_identical(row$loaded, "")
  expect_identical(row$started, "2026-11-23 12:00:00")
})

test_that("runVersionTiming.R's rows come from versionRunRow()", {
  tokens <- utils::getParseData(parse(
    file.path("..", "runVersionTiming.R"),
    keep.source = TRUE
  ))
  calls <- tokens$text[tokens$token == "SYMBOL_FUNCTION_CALL"]
  arguments <- tokens$text[tokens$token == "SYMBOL_SUB"]
  expect_true("versionRunRow" %in% calls)
  expect_false("started" %in% arguments,
    label = "an argument named started in runVersionTiming.R"
  )
})

## ---- with an installed nprcgenekeepr (NPG_LIB) ------------------------------


test_that("the example input is the app's trim of examplePedigree", {
  skip_if_not(npgLibReady(), "NPG_LIB not set")
  old <- useTimingLibraries(cmpLib = character())
  on.exit(.libPaths(old)) # nolint: undesirable_function_linter.
  p <- versionInput("exampleTrim", file.path("..", "data"),
    perfHarness = file.path("..", "..", "perf", "harness.R")
  )
  expect_identical(nrow(p), 708L)
  expect_true(all(c("id", "sire", "dam", "gen", "population") %in% names(p)))
})

test_that("every case runs on a small input and returns a value", {
  skip_if_not(npgLibReady(), "NPG_LIB not set")
  old <- useTimingLibraries(cmpLib = character())
  on.exit(.libPaths(old)) # nolint: undesirable_function_linter.
  small <- readComparisonPedigree(file.path("..", "data", "samplePed.csv"))
  trim <- versionInput("exampleTrim", file.path("..", "data"),
    perfHarness = file.path("..", "..", "perf", "harness.R")
  )
  for (k in versionCases()) {
    p <- if (identical(k$inputs, "exampleTrim")) trim else small
    set.seed(1L)
    expect_false(is.null(k$call(k$prepare(p))), info = k$id)
  }
})

test_that("timeVersion.R times a case and keeps its result", {
  skip_if_not(npgLibReady(), "NPG_LIB not set")
  stem <- tempfile()
  r <- runLimited(normalizePath(file.path("..", "timeVersion.R")),
    c(Sys.getenv("NPG_LIB"), "npg_kin", "lacy1989Ped", stem),
    timeLimit = 60.0, memLimit = 8e9, wd = projectRoot
  )
  expect_identical(r$status, "ok", info = r$message)
  expect_gte(r$seconds, 0.0)
  expect_true("nprcgenekeepr" %in% r$loaded)
  v <- readRDS(paste0(stem, ".rds"))
  expect_true(is.matrix(v))
  expect_identical(readLines(paste0(stem, ".digest")), valueDigest(v))
})

# nolint end
