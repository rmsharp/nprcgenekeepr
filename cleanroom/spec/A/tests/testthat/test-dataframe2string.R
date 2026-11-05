## Acceptance tests for dataframe2string() (SPEC.md). They read the inputs
## from ../../cases/dataframe2string.rds and the results from
## ../../expected/dataframe2string.rds, both named lists with the same names;
## each input is a list of arguments.

cases <- readRDS(file.path("..", "..", "cases", "dataframe2string.rds"))
expected <- readRDS(file.path("..", "..", "expected", "dataframe2string.rds"))
stopifnot(identical(names(expected), names(cases)))

test_that("the arguments and their defaults are as SPEC.md states", {
  arguments <- formals(dataframe2string)
  expect_named(arguments, c("object", "...", "digits", "addRowNames"))
  expect_identical(deparse(arguments$object), "")
  expect_null(arguments$digits)
  expect_true(arguments$addRowNames)
})

for (name in names(cases)) {
  test_that(sprintf("case %s gives its expected text, quietly", name), {
    run <- function() do.call(dataframe2string, cases[[name]])
    expect_silent(run())
    expect_identical(run(), expected[[name]])
  })
}
