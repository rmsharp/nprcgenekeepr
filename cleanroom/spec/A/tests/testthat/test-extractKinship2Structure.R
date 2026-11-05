## Acceptance tests for .extractKinship2Structure() (SPEC.md). They read the
## inputs from ../../cases/extractKinship2Structure.rds and the results from
## ../../expected/extractKinship2Structure.rds, both named lists with the
## same names; each input is a list of arguments.

cases <- readRDS(file.path("..", "..", "cases",
                           "extractKinship2Structure.rds"))
expected <- readRDS(file.path("..", "..", "expected",
                              "extractKinship2Structure.rds"))
stopifnot(identical(names(expected), names(cases)))

test_that("the arguments and their defaults are as SPEC.md states", {
  arguments <- formals(.extractKinship2Structure)
  expect_named(arguments, c("pedLike", "displayedIds"))
  expect_identical(deparse(arguments$pedLike), "")
  expect_identical(deparse(arguments$displayedIds), "pedLike$id")
})

for (name in names(cases)) {
  test_that(sprintf("case %s gives its expected structure, quietly", name), {
    run <- function() do.call(.extractKinship2Structure, cases[[name]])
    expect_silent(run())
    expect_identical(run(), expected[[name]])
  })
}
