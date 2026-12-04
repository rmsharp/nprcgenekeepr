## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

## Tests that use mockery skip where it is not installed (S1194, Mark's picks
## "All 15 in 6 files" and "Check that reads test files"). mockery is in
## Suggests, and testthat 3.3.2 turns a missing package into a skip only on
## CRAN (the packageNotFoundError handler in testthat:::test_code()), so
## elsewhere a test that calls mockery with no skip_if_not_installed("mockery")
## before the call errors instead of skipping. mockeryTests()
## (helper-mockerySkips.R) reads test files and lists each top-level
## test_that() that uses mockery: through mockery::, or through a function
## that does, defined at the top of a helper file or of the same test file. A
## test is guarded when the skip comes before its first use of mockery, inside
## the test or at the top of the file above it.
##
## RED phase (S1194): every test here fails, since mockeryTests() does not
## exist yet. With it, the suite test fails on 15 tests in 6 files:
## test_isAddedRecord.R's five (pedkindraw S95, recorded S1193) and ten more
## counted S1194, each confirmed by a run with mockery hidden. A second RED
## step (S1194, Mark's pick "Add a test, then fix the checker") adds the test
## that a function which skips before its own use of mockery guards the tests
## that call it: the first checker flagged the two callers of elapsedText()
## (test_docsAuditSlice6eMinorFixes.R), which skip there with mockery hidden.

## A temporary R file holding `lines`, removed when the calling test ends.
fixtureFile <- function(lines, env = parent.frame()) {
  withr::local_tempfile(lines = lines, fileext = ".R", .local_envir = env)
}

suiteTestFiles <- list.files(testthat::test_path(),
                             pattern = "^test.*[.]R$", full.names = TRUE)
suiteHelperFiles <- list.files(testthat::test_path(),
                               pattern = "^helper.*[.]R$", full.names = TRUE)

test_that("mockeryTests() flags a test that uses mockery with no skip", {
  path <- fixtureFile(c(
    "test_that(\"a\", {",
    "  m <- mockery::mock(1L)",
    "})"
  ))
  found <- mockeryTests(path)
  expect_identical(found$file, basename(path))
  expect_identical(found$line, 1L)
  expect_false(found$guarded)
})

test_that("mockeryTests() passes a test whose skip comes first", {
  path <- fixtureFile(c(
    "x <- 1L",
    "test_that(\"a\", {",
    "  skip_if_not_installed(\"mockery\")",
    "  m <- mockery::mock(1L)",
    "})"
  ))
  found <- mockeryTests(path)
  expect_identical(found$line, 2L)
  expect_true(found$guarded)
})

test_that("mockeryTests() flags a test whose skip comes after its first use", {
  path <- fixtureFile(c(
    "test_that(\"a\", {",
    "  m <- mockery::mock(1L)",
    "  skip_if_not_installed(\"mockery\")",
    "  mockery::expect_called(m, 0L)",
    "})"
  ))
  expect_false(mockeryTests(path)$guarded)
})

test_that("mockeryTests() accepts a skip at the top of the file", {
  path <- fixtureFile(c(
    "skip_if_not_installed(\"mockery\")",
    "test_that(\"a\", {",
    "  mockery::mock(1L)",
    "})",
    "test_that(\"b\", {",
    "  mockery::mock(2L)",
    "})"
  ))
  found <- mockeryTests(path)
  expect_identical(found$line, c(2L, 5L))
  expect_identical(found$guarded, c(TRUE, TRUE))
})

test_that("a skip at the top of the file guards only the tests below it", {
  path <- fixtureFile(c(
    "test_that(\"a\", {",
    "  mockery::mock(1L)",
    "})",
    "skip_if_not_installed(\"mockery\")",
    "test_that(\"b\", {",
    "  mockery::mock(2L)",
    "})"
  ))
  found <- mockeryTests(path)
  expect_identical(found$line, c(1L, 5L))
  expect_identical(found$guarded, c(FALSE, TRUE))
})

test_that("mockeryTests() does not count a skip for another package", {
  path <- fixtureFile(c(
    "test_that(\"a\", {",
    "  skip_if_not_installed(\"withr\")",
    "  mockery::mock(1L)",
    "})"
  ))
  expect_false(mockeryTests(path)$guarded)
})

test_that("mockeryTests() accepts the skip with pkg = or single quotes", {
  path <- fixtureFile(c(
    "test_that(\"a\", {",
    "  skip_if_not_installed(pkg = \"mockery\")",
    "  mockery::mock(1L)",
    "})",
    "test_that(\"b\", {",
    "  skip_if_not_installed('mockery')",
    "  mockery::mock(2L)",
    "})"
  ))
  expect_identical(mockeryTests(path)$guarded, c(TRUE, TRUE))
})

test_that("mockeryTests() ignores mockery named in a comment or a string", {
  path <- fixtureFile(c(
    "test_that(\"a\", {",
    "  ## mockery::mock() is not called here",
    "  x <- \"mockery::stub\"",
    "  expect_identical(x, \"mockery::stub\")",
    "})"
  ))
  expect_identical(nrow(mockeryTests(path)), 0L)
})

test_that("mockeryTests() leaves out a test that does not use mockery", {
  path <- fixtureFile(c(
    "test_that(\"a\", {",
    "  expect_true(TRUE)",
    "})"
  ))
  found <- mockeryTests(path)
  expect_identical(nrow(found), 0L)
  expect_named(found, c("file", "line", "guarded"))
})

test_that("mockeryTests() counts a call to a helper-file function using mockery", {
  helper <- fixtureFile(c(
    "expectCalledOnce <- function(m) {",
    "  mockery::expect_called(m, 1L)",
    "}",
    "plainHelper <- function(x) x"
  ))
  path <- fixtureFile(c(
    "test_that(\"a\", {",
    "  expectCalledOnce(m)",
    "})",
    "test_that(\"b\", {",
    "  skip_if_not_installed(\"mockery\")",
    "  expectCalledOnce(m)",
    "})",
    "test_that(\"c\", {",
    "  plainHelper(1L)",
    "})"
  ))
  found <- mockeryTests(path, helperFiles = helper)
  expect_identical(found$line, c(1L, 4L))
  expect_identical(found$guarded, c(FALSE, TRUE))
})

test_that("mockeryTests() counts a call to a same-file function using mockery", {
  path <- fixtureFile(c(
    "stubIt <- function() mockery::mock(1L)",
    "test_that(\"a\", {",
    "  stubIt()",
    "})"
  ))
  found <- mockeryTests(path)
  expect_identical(found$line, 2L)
  expect_false(found$guarded)
})

test_that("a same-file function counts only in the file that defines it", {
  first <- fixtureFile(c(
    "stubIt <- function() mockery::mock(1L)",
    "test_that(\"a\", {",
    "  skip_if_not_installed(\"mockery\")",
    "  stubIt()",
    "})"
  ))
  second <- fixtureFile(c(
    "stubIt <- function() 1L",
    "test_that(\"b\", {",
    "  stubIt()",
    "})"
  ))
  found <- mockeryTests(c(first, second))
  expect_identical(found$file, basename(first))
  expect_true(found$guarded)
})

test_that("a function that skips before it uses mockery guards its callers", {
  helper <- fixtureFile(c(
    "stubShared <- function() {",
    "  skip_if_not_installed(\"mockery\")",
    "  mockery::mock(1L)",
    "}"
  ))
  path <- fixtureFile(c(
    "stubHere <- function() {",
    "  skip_if_not_installed(\"mockery\")",
    "  mockery::mock(2L)",
    "}",
    "test_that(\"a\", {",
    "  stubHere()",
    "})",
    "test_that(\"b\", {",
    "  stubShared()",
    "})"
  ))
  found <- mockeryTests(path, helperFiles = helper)
  expect_identical(found$line, c(5L, 8L))
  expect_identical(found$guarded, c(TRUE, TRUE))
})

test_that("the scan finds the suite's own mockery tests", {
  found <- mockeryTests(suiteTestFiles, helperFiles = suiteHelperFiles)
  expect_true("test_isAddedRecord.R" %in% found$file)
})

test_that("every test that uses mockery skips first where it is missing", {
  found <- mockeryTests(suiteTestFiles, helperFiles = suiteHelperFiles)
  unguarded <- found[!found$guarded, ]
  ## sprintf(), not paste0(): with no rows paste0() still gives ":". As one
  ## string, a failure names each test as file:line.
  expect_identical(toString(sprintf("%s:%d", unguarded$file, unguarded$line)),
                   "")
})
