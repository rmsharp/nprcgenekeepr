## Acceptance tests for shrinkPedigree() (SPEC.md). They read the inputs from
## ../../cases/<set>.rds and the results from ../../expected/<set>.rds, each
## a named list with the same names; each input is a list of arguments.
## shrinkPedigree: results stored whole. shrinkPedigreeError: the message each
## input stops with. The inputs SPEC.md's checks 2 and 6 to 10 stop, with
## their messages, and two cases of the tie rule are written out below.

readSet <- function(set) {
  cases <- readRDS(file.path("..", "..", "cases", paste0(set, ".rds")))
  expected <- readRDS(file.path("..", "..", "expected", paste0(set, ".rds")))
  stopifnot(identical(names(expected), names(cases)))
  list(cases = cases, expected = expected)
}

## The result of one call, and what it wrote, warned and said on the way.
quietly <- function(args) {
  # nolint next: object_usage_linter. The delivered code defines it.
  run <- testthat::evaluate_promise(do.call(shrinkPedigree, args))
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
      do.call(shrinkPedigree, args)
      list(error = NA_character_, warnings = warnings)
    }, warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }),
    error = function(e) list(error = conditionMessage(e), warnings = warnings)
  )
}

whole <- readSet("shrinkPedigree")
stopping <- readSet("shrinkPedigreeError")

test_that("the arguments and their defaults are as SPEC.md states", {
  # nolint next: object_usage_linter. The delivered code defines it.
  arguments <- formals(shrinkPedigree)
  expect_named(arguments, c("ped", "genotyped", "affected", "maxBits"))
  for (name in c("ped", "genotyped")) {
    expect_identical(deparse(arguments[[name]]), "", info = name)
  }
  expect_null(arguments$affected)
  expect_identical(arguments$maxBits, 16L)
})

for (name in names(whole$cases)) {
  test_that(sprintf("case %s gives its expected result, quietly", name), {
    run <- quietly(whole$cases[[name]])
    expect_true(run$silent)
    expect_identical(run$result, whole$expected[[name]])
  })
}

for (name in names(stopping$cases)) {
  test_that(sprintf("case %s stops with its message, no warning", name), {
    expect_identical(stoppedWith(stopping$cases[[name]]),
                     list(error = stopping$expected[[name]],
                          warnings = character(0L)))
  })
}

## ---- SPEC.md's new checks (checks 2 and 6 to 10) ----

base <- whole$cases[["tests: an ungenotyped leaf"]]
ped <- base$ped
genotyped <- base$genotyped
affected <- base$affected

## The arguments of base with some replaced whole (a NULL replacement is kept
## as an argument that is NULL).
withArgs <- function(...) {
  args <- base
  changes <- list(...)
  args[names(changes)] <- changes
  args
}

## Each input with the message it must stop with, and no warning.
expectStops <- function(inputs, message) {
  for (name in names(inputs)) {
    # nolint next: object_usage_linter. testthat is attached by the run.
    expect_identical(stoppedWith(inputs[[name]]),
                     list(error = message, warnings = character(0L)),
                     info = name)
  }
}

test_that("check 2: a pedigree that is not a data frame stops", {
  expectStops(list(
    `a plain list` = withArgs(ped = as.list(ped)),
    `a list of other lengths` = withArgs(ped = list(id = "A", sire = NA,
                                                dam = c(NA, NA)),
                                     genotyped = TRUE, affected = NULL)
  ), "ped must be a data frame")
})

test_that("check 6: maxBits that is not one number stops", {
  expectStops(list(
    `maxBits NULL` = c(base, list(maxBits = NULL)),
    `maxBits twice` = withArgs(maxBits = c(1.0, 2.0)),
    `maxBits as text` = withArgs(maxBits = "16"),
    `maxBits NA` = withArgs(maxBits = NA_real_),
    `maxBits TRUE` = withArgs(maxBits = TRUE),
    `maxBits as a factor` = withArgs(maxBits = factor(16L))
  ), "maxBits must be one number")
})

test_that("check 7: a missing or empty id stops", {
  expectStops(list(
    `a missing id` = withArgs(ped = transform(ped, id = replace(id, 4L, NA))),
    `an empty id` = withArgs(ped = transform(ped, id = replace(id, 4L, ""))),
    `a missing factor id` = withArgs(ped = transform(
      ped, id = factor(replace(id, 4L, NA))
    ))
  ), "No id may be missing or empty")
})

test_that("check 8: a repeated id stops", {
  expectStops(list(
    `a repeated id` = withArgs(ped = transform(
      ped, id = replace(id, 4L, "C1")
    )),
    `a repeated number` = list(
      ped = data.frame(id = c(1.0, 1.0), sire = c(NA, NA), dam = c(NA, NA)),
      genotyped = c(TRUE, TRUE)
    )
  ), "No id may appear twice")
})

test_that("check 9: a sire or dam that is not an id stops", {
  expectStops(list(
    `a sire with no row` = withArgs(ped = transform(
      ped, sire = replace(sire, 3L, "nobody")
    )),
    `a dam with no row` = withArgs(ped = transform(
      ped, dam = replace(dam, 4L, "nobody")
    )),
    `an empty sire` = withArgs(ped = transform(
      ped, sire = replace(sire, 3L, "")
    )),
    `a parent of two founders' only offspring, with no row` = list(
      ped = data.frame(id = "C1", sire = "F1", dam = "F2"), genotyped = TRUE
    )
  ), "Every sire and dam must be NA or an id in ped")
})

test_that("check 10: an id that is both a sire and a dam stops", {
  expectStops(list(
    `a sire of one, the dam of another` = list(
      ped = data.frame(id = c("A", "B", "X", "C1", "C2"),
                       sire = c(NA, NA, NA, "X", "B"),
                       dam = c(NA, NA, NA, "A", "X")),
      genotyped = c(FALSE, FALSE, FALSE, TRUE, TRUE),
      affected = rep(TRUE, 5L)
    ),
    `both parents of one animal` = list(
      ped = data.frame(id = c("P", "C1"), sire = c(NA, "P"), dam = c(NA, "P")),
      genotyped = c(TRUE, TRUE)
    )
  ), "An animal cannot be both a sire and a dam")
})

test_that("the checks come first, in SPEC.md's order", {
  expectStops(list(
    `no dam column, not a data frame` = list(
      ped = list(id = "A", sire = NA), genotyped = TRUE
    )
  ), "Pedigree is missing dam")
  expectStops(list(
    `not a data frame, genotyped short` = withArgs(ped = as.list(ped),
                                               genotyped = TRUE)
  ), "ped must be a data frame")
  expectStops(list(
    `affected short, maxBits NULL` = c(withArgs(affected = TRUE),
                                       list(maxBits = NULL))
  ), "affected must be the same length as nrow(ped) (4)")
  expectStops(list(
    `maxBits NA, a missing id` = withArgs(
      ped = transform(ped, id = replace(id, 4L, NA)), maxBits = NA_real_
    )
  ), "maxBits must be one number")
  expectStops(list(
    `an empty id, a repeated id` = withArgs(
      ped = transform(ped, id = c("F1", "F1", "C1", ""))
    )
  ), "No id may be missing or empty")
  expectStops(list(
    `a repeated id, a sire with no row` = withArgs(
      ped = transform(ped, id = replace(id, 4L, "C1"),
                      sire = replace(sire, 3L, "nobody"))
    )
  ), "No id may appear twice")
  expectStops(list(
    `a dam with no row, a sire who is a dam` = withArgs(ped = transform(
      ped, sire = replace(sire, 4L, "F2"), dam = replace(dam, 3L, "nobody")
    ))
  ), "Every sire and dam must be NA or an id in ped")
})

## ---- the tie rule of the third trim (SPEC.md, "The third trim") ----

test_that("ties go to the first id in byte order, capitals first", {
  two <- shrinkPedigree(
    data.frame(id = c("F1", "F2", "a", "B"), sire = c(NA, NA, "F1", "F1"),
               dam = c(NA, NA, "F2", "F2")),
    c(TRUE, FALSE, TRUE, TRUE), affected = c(NA, NA, FALSE, FALSE),
    maxBits = 1.0
  )
  expect_identical(two$ped$id, c("F1", "F2", "a"))
  expect_identical(two$idList$affected, "B")
  expect_identical(two$bitSize, c(2L, 2L, 0L))
  three <- shrinkPedigree(
    data.frame(id = c("F1", "F2", "b1", "a2", "B1"),
               sire = c(NA, NA, "F1", "F1", "F1"),
               dam = c(NA, NA, "F2", "F2", "F2")),
    c(TRUE, FALSE, TRUE, TRUE, TRUE), affected = c(NA, NA, FALSE, FALSE, FALSE),
    maxBits = -1.0
  )
  expect_identical(three$idList$affected, c("B1", "a2", "b1", "F2", "F1"))
  expect_identical(three$bitSize, c(4L, 4L, 2L, 0L, 0L))
  expect_identical(nrow(three$ped), 0L)
})
