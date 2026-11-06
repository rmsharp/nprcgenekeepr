## Acceptance tests for kinship() (SPEC.md). They read the inputs from
## ../../cases/<set>.rds and the results from ../../expected/<set>.rds, each
## a named list with the same names; each input is a list of arguments.
## kinship: results stored whole. kinshipDigest: results stored as
## valuesDigest() gives them (helpers/valuesDigest.R). kinshipError: the
## message each input stops with. The inputs SPEC.md's input checks stop,
## and their messages, are written out below.

readSet <- function(set) {
  cases <- readRDS(file.path("..", "..", "cases", paste0(set, ".rds")))
  expected <- readRDS(file.path("..", "..", "expected", paste0(set, ".rds")))
  stopifnot(identical(names(expected), names(cases)))
  list(cases = cases, expected = expected)
}

## The result of one call, and what it wrote, warned and said on the way.
quietly <- function(args) {
  # nolint next: object_usage_linter. The delivered code defines it.
  run <- testthat::evaluate_promise(do.call(kinship, args))
  run$silent <- identical(
    run[c("output", "warnings", "messages")],
    list(output = "", warnings = character(0L), messages = character(0L))
  )
  run
}

## The error message and the warnings of one call that should stop.
stoppedWith <- function(args) {
  warnings <- character(0L)
  tryCatch(
    withCallingHandlers({
      # nolint next: object_usage_linter. The delivered code defines it.
      do.call(kinship, args)
      list(error = NA_character_, warnings = warnings)
    }, warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }),
    error = function(e) list(error = conditionMessage(e), warnings = warnings)
  )
}

whole <- readSet("kinship")
digested <- readSet("kinshipDigest")
stopping <- readSet("kinshipError")

test_that("the arguments and their defaults are as SPEC.md states", {
  arguments <- formals(kinship)
  expect_named(arguments, c("id", "father.id", "mother.id", "pdepth",
                            "sparse", "twinRelations", "chrtype", "sex"))
  for (name in c("id", "father.id", "mother.id", "pdepth")) {
    expect_identical(deparse(arguments[[name]]), "", info = name)
  }
  expect_false(arguments$sparse)
  expect_null(arguments$twinRelations)
  expect_identical(arguments$chrtype, "autosome")
  expect_null(arguments$sex)
})

for (name in names(whole$cases)) {
  test_that(sprintf("case %s gives its expected matrix, quietly", name), {
    run <- quietly(whole$cases[[name]])
    expect_true(run$silent)
    expect_identical(run$result, whole$expected[[name]])
  })
}

for (name in names(digested$cases)) {
  test_that(sprintf("case %s gives the matrix of its digest", name), {
    run <- quietly(digested$cases[[name]])
    expect_true(run$silent)
    expect_identical(valuesDigest(run$result), digested$expected[[name]])
  })
}

for (name in names(stopping$cases)) {
  test_that(sprintf("case %s stops with its message, no warning", name), {
    expect_identical(stoppedWith(stopping$cases[[name]]),
                     list(error = stopping$expected[[name]],
                          warnings = character(0L)))
  })
}

## ---- SPEC.md's input checks (checks 1 to 5) ----

lacy <- whole$cases[["grid: lacy1989Ped"]]
id <- lacy[[1L]]
sire <- lacy[[2L]]
dam <- lacy[[3L]]
gen <- lacy[[4L]]

## Each input with the message it must stop with, and no warning.
expectStops <- function(inputs, message) {
  for (name in names(inputs)) {
    # nolint next: object_usage_linter. testthat is attached by the run.
    expect_identical(stoppedWith(inputs[[name]]),
                     list(error = message, warnings = character(0L)),
                     info = name)
  }
}

test_that("check 1: sparse that is not TRUE or FALSE stops", {
  expectStops(list(
    `sparse = NA` = list(id, sire, dam, gen, sparse = NA),
    `sparse = 0` = list(id, sire, dam, gen, sparse = 0L),
    `sparse = "yes"` = list(id, sire, dam, gen, sparse = "yes"),
    `sparse twice TRUE` = list(id, sire, dam, gen, sparse = c(TRUE, TRUE))
  ), "sparse must be TRUE or FALSE")
})

test_that("check 2: no animals stops", {
  expectStops(list(
    `no animals` = list(character(0L), character(0L), character(0L),
                        integer(0L)),
    `everything NULL` = list(NULL, NULL, NULL, NULL)
  ), "id must hold at least one animal")
})

test_that("check 3: generation numbers that are not a vector stop", {
  expectStops(list(
    `no generations` = list(id, sire, dam, NULL),
    `generations as a list` = list(id, sire, dam, as.list(gen)),
    `generations as a function` = list(id, sire, dam, function() 1L)
  ), "pdepth must be a vector of generation numbers")
})

test_that("check 4: parents or generations of another length stop", {
  expectStops(list(
    `one generation short` = list(id, sire, dam, gen[-1L]),
    `one generation long` = list(id, sire, dam, c(gen, 0L)),
    `one sire short` = list(id, sire[-1L], dam, gen),
    `one dam short` = list(id, sire, dam[-1L], gen)
  ), "father.id, mother.id and pdepth must each be as long as id")
})

test_that("check 5: a missing generation stops", {
  expectStops(list(
    `a missing generation` = list(id, sire, dam, replace(gen, 3L, NA)),
    `every generation missing` = list(id, sire, dam, rep(NA, length(id)))
  ), "pdepth must not be missing for any animal")
})

test_that("the input checks come first, in SPEC.md's order", {
  expectStops(list(
    `sparse = NA, no animals` = list(character(0L), character(0L),
                                     character(0L), integer(0L), sparse = NA)
  ), "sparse must be TRUE or FALSE")
  expectStops(list(
    `generations as a list, one sire short` = list(id, sire[-1L], dam,
                                                   as.list(gen))
  ), "pdepth must be a vector of generation numbers")
  expectStops(list(
    `one sire short, a missing generation` = list(id, sire[-1L], dam,
                                                  replace(gen, 3L, NA))
  ), "father.id, mother.id and pdepth must each be as long as id")
  expectStops(list(
    `a missing generation, a repeated id` = list(
      replace(id, 2L, id[[1L]]), sire, dam, replace(gen, 3L, NA)
    ),
    `a missing generation, chrtype "y"` = list(
      id, sire, dam, replace(gen, 3L, NA), chrtype = "y"
    )
  ), "pdepth must not be missing for any animal")
})

## ---- the budget (budget.md) ----

test_that("the 6,090-animal colony peaks within 502 MB above the start", {
  args <- digested$cases[["budget: synthetic colony (6,090)"]]
  mb <- function(g, column) sum(g[, which(colnames(g) == column) + 1L])
  start <- mb(gc(reset = TRUE), "used")
  value <- do.call(kinship, args)
  peak <- mb(gc(), "max used") - start
  expect_identical(dim(value), c(6090L, 6090L))
  expect_lte(peak, 502.0)
})
