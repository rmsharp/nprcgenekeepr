## Own tests for mzTwinGroups() and mzTwinIdsAbsentMessage (SPEC.md).

test_that("the SPEC.md examples give their groups", {
  expect_identical(mzTwinGroups(c(3, 1, 2), c(4, 2, 3), 5),
                   c(1L, 1L, 1L, 1L, 5L))
  expect_identical(mzTwinGroups(c(4, 1, 2), c(5, 3, 5), 6),
                   c(1L, 2L, 1L, 2L, 2L, 6L))
  expect_identical(mzTwinGroups(integer(0L), integer(0L), 3), 1:3)
  expect_identical(mzTwinGroups(integer(0L), integer(0L), 0), integer(0L))
})

test_that("integer and double positions give the same integer result", {
  expect_identical(mzTwinGroups(c(2L, 4L), c(1L, 3L), 4L),
                   c(1L, 1L, 3L, 3L))
  expect_identical(mzTwinGroups(c(2, 4), c(1, 3), 4),
                   c(1L, 1L, 3L, 3L))
})

test_that("a position paired with itself is a group of its own", {
  expect_identical(mzTwinGroups(c(2, 3), c(2, 3), 3), 1:3)
})

test_that("the order of the pairs does not change the result", {
  first <- c(6, 5, 4, 3, 2, 9)
  second <- c(5, 4, 3, 2, 1, 8)
  want <- c(1L, 1L, 1L, 1L, 1L, 1L, 7L, 8L, 8L)
  expect_identical(mzTwinGroups(first, second, 9), want)
  expect_identical(mzTwinGroups(rev(second), rev(first), 9), want)
  # Two groups joined by the last pair.
  expect_identical(mzTwinGroups(c(5, 2, 3, 4), c(6, 4, 6, 6), 6),
                   c(1L, 2L, 2L, 2L, 2L, 2L))
})

test_that("the result has no names and no warning", {
  expect_silent(res <- mzTwinGroups(c(a = 1), c(b = 2), 2))
  expect_null(names(res))
})

test_that("mzTwinIdsAbsentMessage is the twin message", {
  expect_identical(
    mzTwinIdsAbsentMessage,
    # nolint next: nonportable_path_linter. A message, not a path.
    "All twinRelations id1/id2 values must be present in id."
  )
})
