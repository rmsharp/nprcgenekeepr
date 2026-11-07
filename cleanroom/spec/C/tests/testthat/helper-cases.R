## Used by both acceptance test files of this batch: a case set's inputs and
## saved results, and one call's result with what it wrote, warned and said.

## The inputs from ../../cases/<set>.rds and the results from
## ../../expected/<set>.rds, two named lists with the same names.
readSet <- function(set) {
  cases <- readRDS(file.path("..", "..", "cases", paste0(set, ".rds")))
  expected <- readRDS(file.path("..", "..", "expected", paste0(set, ".rds")))
  stopifnot(identical(names(expected), names(cases)))
  list(cases = cases, expected = expected)
}

## The result of f on one input (a list of arguments), and what it wrote,
## warned and said on the way; silent is TRUE when it did none of these.
quietly <- function(f, args) {
  run <- testthat::evaluate_promise(do.call(f, args))
  run$silent <- identical(
    run[c("output", "warnings", "messages")],
    list(output = "", warnings = character(0L), messages = character(0L))
  )
  run
}
