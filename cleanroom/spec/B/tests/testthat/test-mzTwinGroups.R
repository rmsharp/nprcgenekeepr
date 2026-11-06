## Acceptance tests for mzTwinGroups() and the message constant beside it
## (SPEC.md). They read the inputs from ../../cases/mzTwinGroups.rds and the
## results from ../../expected/mzTwinGroups.rds, both named lists with the
## same names; each input is a list of arguments.

cases <- readRDS(file.path("..", "..", "cases", "mzTwinGroups.rds"))
expected <- readRDS(file.path("..", "..", "expected", "mzTwinGroups.rds"))
stopifnot(identical(names(expected), names(cases)))

test_that("the arguments are as SPEC.md states, none with a default", {
  arguments <- formals(mzTwinGroups)
  expect_named(arguments, c("first", "second", "n"))
  for (name in names(arguments)) {
    expect_identical(deparse(arguments[[name]]), "", info = name)
  }
})

for (name in names(cases)) {
  test_that(sprintf("case %s gives its expected groups, quietly", name), {
    run <- testthat::evaluate_promise(do.call(mzTwinGroups, cases[[name]]))
    expect_identical(
      run[c("output", "warnings", "messages")],
      list(output = "", warnings = character(0L), messages = character(0L))
    )
    expect_identical(run$result, expected[[name]])
  })
}

test_that("mzTwinIdsAbsentMessage is the twin message, word for word", {
  expect_identical(
    mzTwinIdsAbsentMessage,
    # nolint next: nonportable_path_linter. A message, not a path.
    "All twinRelations id1/id2 values must be present in id."
  )
})
