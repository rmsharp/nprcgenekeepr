## Acceptance tests for clampValues() (SPEC.md). They read the inputs from
## ../../cases/clampValues.rds and the results from
## ../../expected/clampValues.rds, both named lists with the same names.

cases <- readRDS(file.path("..", "..", "cases", "clampValues.rds"))
expected <- readRDS(file.path("..", "..", "expected", "clampValues.rds"))

test_that("the arguments and their defaults are as SPEC.md states", {
  arguments <- formals(clampValues)
  expect_named(arguments, c("x", "lower", "upper"))
  expect_identical(deparse(arguments$lower), "-Inf")
  expect_identical(deparse(arguments$upper), "Inf")
})

test_that("every case gives its expected result", {
  expect_named(expected, names(cases))
  for (name in names(cases)) {
    expect_identical(
      do.call(clampValues, cases[[name]]), expected[[name]],
      info = name
    )
  }
})

test_that("x that is not numeric is refused", {
  for (x in list("a", TRUE, list(1.0), factor("a"))) {
    expect_error(clampValues(x), "x must be numeric", fixed = TRUE)
  }
})

test_that("limits that are not single numbers are refused", {
  message <- "lower and upper must each be one number"
  expect_error(clampValues(1.0, lower = NA), message, fixed = TRUE)
  expect_error(clampValues(1.0, upper = NA_real_), message, fixed = TRUE)
  expect_error(clampValues(1.0, upper = c(1.0, 2.0)), message, fixed = TRUE)
  expect_error(clampValues(1.0, lower = numeric(0L)), message, fixed = TRUE)
  expect_error(clampValues(1.0, lower = "0"), message, fixed = TRUE)
})

test_that("a lower limit above the upper limit is refused", {
  expect_error(clampValues(1.0, lower = 2.0, upper = 1.0),
               "lower must not exceed upper", fixed = TRUE)
})

test_that("the checks run in the order SPEC.md gives", {
  expect_error(clampValues("a", lower = 2.0, upper = 1.0),
               "x must be numeric", fixed = TRUE)
  expect_error(clampValues(1.0, lower = NA, upper = -1.0),
               "lower and upper must each be one number", fixed = TRUE)
})

test_that("errors carry no call", {
  condition <- tryCatch(clampValues("a"), error = function(e) e)
  expect_null(conditionCall(condition))
})
