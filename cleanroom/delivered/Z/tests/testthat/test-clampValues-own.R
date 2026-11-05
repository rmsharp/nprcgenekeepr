## Implementer's own tests for clampValues(), beyond the acceptance tests.

test_that("NA and NaN keep their kind, wherever they sit", {
  result <- clampValues(c(NaN, NA, -1.0, NA, NaN), lower = 0.0, upper = 1.0)
  expect_identical(is.nan(result), c(TRUE, FALSE, FALSE, FALSE, TRUE))
  expect_identical(is.na(result), c(TRUE, TRUE, FALSE, TRUE, TRUE))
  expect_identical(result[3L], 0.0)
})

test_that("integer NA becomes double NA, not NaN", {
  result <- clampValues(c(1L, NA_integer_), lower = 0L, upper = 5L)
  expect_identical(result, c(1.0, NA_real_))
  expect_false(is.nan(result[2L]))
})

test_that("infinite values in x are clamped to finite limits", {
  expect_identical(
    clampValues(c(-Inf, Inf), lower = -2.0, upper = 2.0),
    c(-2.0, 2.0)
  )
})

test_that("infinite values in x stay when the limits are infinite", {
  expect_identical(clampValues(c(-Inf, 0.0, Inf)), c(-Inf, 0.0, Inf))
})

test_that("values exactly on a limit are kept", {
  expect_identical(clampValues(c(0.0, 1.0), 0.0, 1.0), c(0.0, 1.0))
})

test_that("mixed integer and double limits work", {
  expect_identical(clampValues(c(-3.5, 3.5), lower = -1L, upper = 1.5),
                   c(-1.0, 1.5))
  expect_identical(clampValues(c(-3L, 3L), lower = -1.5, upper = 2L),
                   c(-1.5, 2.0))
})

test_that("the result is always double", {
  expect_type(clampValues(1L), "double")
  expect_type(clampValues(integer(0L)), "double")
  expect_identical(clampValues(integer(0L)), double(0L))
  expect_type(clampValues(5L, lower = 1L, upper = 2L), "double")
})

test_that("a single value is clamped", {
  expect_identical(clampValues(10.0, upper = 3.0), 3.0)
  expect_identical(clampValues(-10.0, lower = -3.0), -3.0)
})

test_that("names are kept on integer x", {
  x <- c(a = 1L, b = 9L)
  expect_identical(clampValues(x, upper = 5L), c(a = 1.0, b = 5.0))
})

test_that("attributes other than names are dropped", {
  m <- matrix(c(1.0, 5.0, 9.0, -1.0), nrow = 2L)
  result <- clampValues(m, lower = 0.0, upper = 6.0)
  expect_null(attributes(result))
  expect_identical(result, c(1.0, 5.0, 6.0, 0.0))

  x <- structure(c(a = 1.0, b = 2.0), units = "cm", class = "myClass")
  expect_identical(attributes(clampValues(x)), list(names = c("a", "b")))
})

test_that("equal limits set every non-missing value, NaN kept", {
  expect_identical(
    is.nan(clampValues(c(NaN, 1.0), lower = 3.0, upper = 3.0)),
    c(TRUE, FALSE)
  )
  expect_identical(clampValues(c(-Inf, Inf), 3L, 3L), c(3.0, 3.0))
})

test_that("non-numeric x is refused with no call", {
  for (x in list(NULL, NA, "1", list(), complex(real = 1.0),
                 as.Date("2026-01-01"))) {
    condition <- tryCatch(clampValues(x), error = function(e) e)
    expect_s3_class(condition, "error")
    expect_identical(conditionMessage(condition), "x must be numeric")
    expect_null(conditionCall(condition))
  }
})

test_that("bad limits are refused with no call", {
  message <- "lower and upper must each be one number"
  for (bad in list(NaN, NA_integer_, NULL, TRUE, list(1.0), c(0.0, 1.0),
                   factor("1"))) {
    for (which in c("lower", "upper")) {
      arguments <- list(x = 1.0)
      arguments[which] <- list(bad)
      condition <- tryCatch(do.call(clampValues, arguments),
                            error = function(e) e)
      expect_s3_class(condition, "error")
      expect_identical(conditionMessage(condition), message, info = which)
      expect_null(conditionCall(condition))
    }
  }
})

test_that("lower above upper is refused, with infinite limits too", {
  for (limits in list(c(1.0, 0.0), c(Inf, -Inf), c(Inf, 5.0), c(2L, 1L))) {
    condition <- tryCatch(
      clampValues(1.0, lower = limits[1L], upper = limits[2L]),
      error = function(e) e
    )
    expect_identical(conditionMessage(condition),
                     "lower must not exceed upper")
    expect_null(conditionCall(condition))
  }
})

test_that("the limit check comes before the order check", {
  expect_error(clampValues(1.0, lower = 5.0, upper = c(1.0, 2.0)),
               "lower and upper must each be one number", fixed = TRUE)
})
