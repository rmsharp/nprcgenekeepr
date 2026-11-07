## Acceptance tests for .solveJointQP() (SPEC.md). They read the inputs from
## ../../cases/solveJointQP.rds and the results from
## ../../expected/solveJointQP.rds, two named lists with the same names; each
## input is a list of named arguments. A result keeps id and gen exactly,
## gives each x within 1e-4 of the saved one, and keeps the order and the
## gaps of SPEC.md's separation rules to within 1e-6. The arguments, the
## example of SPEC.md, the narrowest gaps, the duplicate rows, the call to
## quadprog and the gaps with the unknowns in another order are written out
## below.

## SPEC.md's tolerances: for the positions, and for the gaps.
positionTolerance <- 1e-4
gapTolerance <- 1e-6

readSolverSet <- function(set) {
  cases <- readRDS(file.path("..", "..", "cases", paste0(set, ".rds")))
  expected <- readRDS(file.path("..", "..", "expected", paste0(set, ".rds")))
  stopifnot(identical(names(expected), names(cases)))
  list(cases = cases, expected = expected)
}

solver <- readSolverSet("solveJointQP")

## The result of one call, and what it wrote, warned and said on the way.
quietSolve <- function(args) {
  # nolint next: object_usage_linter. The delivered code defines it.
  run <- testthat::evaluate_promise(do.call(.solveJointQP, args))
  run$silent <- identical(
    run[c("output", "warnings", "messages")],
    list(output = "", warnings = character(0L), messages = character(0L))
  )
  run
}

## The result of one call.
solved <- function(args) {
  # nolint next: object_usage_linter. The delivered code defines it.
  do.call(.solveJointQP, args)
}

## The neighbours of every row of the input, in the order of SPEC.md's
## separation rules: the row numbers of provisionalPos on the left and on
## the right, and the gap between them (minSep between two animal nodes,
## half of it with one union node, a quarter with two).
neighbours <- function(args) {
  pos <- args$provisionalPos
  minSep <- if (is.null(args$minSep)) 1.0 else args$minSep
  isUnion <- pos$id %in% args$matingUnits$id
  rows <- lapply(sort(unique(pos$gen)), function(g) {
    row <- which(pos$gen == g)
    row <- row[order(pos$x[row], pos$id[row], method = "radix")]
    left <- row[-length(row)]
    right <- row[-1L]
    data.frame(left = left, right = right,
               gap = minSep / c(1.0, 2.0, 4.0)[1L + isUnion[left] +
                                                 isUnion[right]])
  })
  do.call(rbind, rows)
}

## How far each pair of neighbours of a result falls short of its gap
## (negative where it is wider).
shortfalls <- function(args, result) {
  pairs <- neighbours(args)
  x <- result$x[match(args$provisionalPos$id, result$id)]
  pairs$gap - (x[pairs$right] - x[pairs$left])
}

test_that("the arguments and their defaults are as SPEC.md states", {
  # nolint next: object_usage_linter. The delivered code defines it.
  arguments <- as.list(formals(.solveJointQP))
  expect_named(arguments, c("provisionalPos", "matingUnits", "duplicates",
                            "childEdges", "wSpouse", "alignChild", "wUnion",
                            "wDup", "minSep"))
  for (name in names(arguments)[1L:4L]) {
    expect_identical(deparse(arguments[[name]]), "", info = name)
  }
  expect_identical(arguments$minSep, 1.0)
  expect_identical(arguments$wDup, 1.0)
  expect_identical(arguments$wUnion, 2.0)
  expect_identical(arguments$alignChild, 1.5)
  expect_identical(arguments$wSpouse, 2.0)
})

for (name in names(solver$cases)) {
  test_that(sprintf("case %s gives its expected positions, quietly", name), {
    args <- solver$cases[[name]]
    expected <- solver$expected[[name]]
    run <- quietSolve(args)
    expect_true(run$silent)
    result <- run$result
    expect_named(result, c("id", "x", "gen"))
    expect_identical(result[c("id", "gen")], expected[c("id", "gen")])
    expect_type(result$x, "double")
    expect_length(result$x, length(expected$x))
    expect_lte(max(abs(result$x - expected$x)), positionTolerance)
    expect_lte(max(c(-Inf, shortfalls(args, result))), gapTolerance)
  })
}

## ---- the example of SPEC.md ----

exampleArgs <- function(x) {
  list(
    provisionalPos = data.frame(id = c("A", "U", "B", "C", "D"), x = x,
                                gen = c(0L, 0L, 0L, 1L, 1L)),
    matingUnits = data.frame(id = "U", sire = "A", dam = "B", anchor = "A",
                             nonAnchor = "B", gen = 0L),
    duplicates = data.frame(id = character(0L), realId = character(0L),
                            matingUnitId = character(0L)),
    childEdges = data.frame(from = c("U", "U"), to = c("C", "D"))
  )
}

test_that("the example of SPEC.md gives its positions", {
  mates <- c(-0.49900198, 0.00099802, 0.50099802)
  first <- solved(exampleArgs(c(0.0, 0.5, 1.0, 0.0, 1.0)))
  expect_identical(first$id, c("A", "U", "B", "C", "D"))
  expect_lte(max(abs(first$x - c(mates, mates[c(1L, 3L)]))),
             positionTolerance)
  swapped <- solved(exampleArgs(c(0.0, 0.5, 1.0, 1.0, 0.0)))
  expect_lte(max(abs(swapped$x - c(mates, mates[c(3L, 1L)]))),
             positionTolerance)
})

## ---- the narrowest gaps and the duplicate rows ----

test_that("the narrowest gap between two animal nodes is minSep, exactly", {
  for (name in c("tests: trackC", "tests: trackBFull")) {
    args <- solver$cases[[name]]
    pairs <- neighbours(args)
    result <- solved(args)
    x <- result$x[match(args$provisionalPos$id, result$id)]
    animals <- pairs$gap == 1.0
    expect_gt(sum(animals), 0L)
    expect_lt(abs(min(x[pairs$right[animals]] - x[pairs$left[animals]]) - 1.0),
              gapTolerance, label = name)
  }
})

test_that("a duplicate of an animal drawn with its own parents adds no row", {
  one <- solved(solver$cases[["tests: spouseDupMarryIn, wDup 1"]])
  none <- solved(solver$cases[["tests: spouseDupMarryIn, wDup 0"]])
  expect_identical(one$id, none$id)
  expect_lte(max(abs(one$x - none$x)), 1e-7)
})

test_that("a pulled duplicate moves with wDup", {
  one <- solved(solver$cases[["tests: polygamyWideB1, wDup 1"]])
  none <- solved(solver$cases[["tests: polygamyWideB1, wDup 0"]])
  expect_gt(abs(one$x[one$id == "__dup_F_1"] -
                  none$x[none$id == "__dup_F_1"]), 0.1)
})

## ---- the call to quadprog ----

## The names of quadprog's two solvers, in the order .solveJointQP() called
## them while solving args. A call with any argument but the six SPEC.md
## names stops.
solversCalled <- function(args) {
  seen <- new.env()
  seen$called <- character(0L)
  compact <- quadprog::solve.QP.compact
  dense <- quadprog::solve.QP
  testthat::with_mocked_bindings(
    solved(args),
    solve.QP.compact = function(Dmat, dvec, Amat, Aind, bvec, meq = 0L) {
      seen$called <- c(seen$called, "solve.QP.compact")
      compact(Dmat, dvec, Amat, Aind, bvec, meq)
    },
    solve.QP = function(...) {
      seen$called <- c(seen$called, "solve.QP")
      dense(...)
    },
    .package = "quadprog"
  )
  seen$called
}

test_that("each case calls solve.QP.compact() once, and nothing else", {
  for (name in names(solver$cases)) {
    expect_identical(solversCalled(solver$cases[[name]]), "solve.QP.compact",
                     info = name)
  }
})

## Runs code with quadprog::solve.QP.compact() given the unknowns in the
## order of a seeded shuffle: the rows and columns of Dmat, the entries of
## dvec, and the unknown each constraint entry names, each column's entries
## put back in increasing order of their new numbers; the solution is put
## back in the first order. In exact arithmetic the answer is the same; only
## the rounding differs.
withShuffledUnknowns <- function(seed, code) {
  compact <- quadprog::solve.QP.compact
  seen <- new.env()
  seen$calls <- 0L
  shuffled <- function(Dmat, dvec, Amat, Aind, bvec, meq = 0L) {
    seen$calls <- seen$calls + 1L
    n <- nrow(Dmat)
    order1 <- withr::with_seed(seed, sample.int(n),
                               .rng_kind = "Mersenne-Twister",
                               .rng_normal_kind = "Inversion",
                               .rng_sample_kind = "Rejection")
    newNumber <- order(order1)
    for (j in seq_len(ncol(Aind))) {
      k <- seq_len(Aind[1L, j])
      moved <- newNumber[Aind[k + 1L, j]]
      inOrder <- order(moved)
      Aind[k + 1L, j] <- moved[inOrder]
      Amat[k, j] <- Amat[k, j][inOrder]
    }
    fit <- compact(Dmat[order1, order1, drop = FALSE], dvec[order1], Amat,
                   Aind, bvec, meq)
    solution <- numeric(n)
    solution[order1] <- fit$solution
    fit$solution <- solution
    fit
  }
  result <- testthat::with_mocked_bindings(
    code,
    solve.QP.compact = shuffled, .package = "quadprog"
  )
  testthat::expect_gt(seen$calls, 0L)
  result
}

test_that("the gaps hold when the solver gets the unknowns in another order", {
  args <- solver$cases[["tests: trackBFull"]]
  for (seed in c(75L, 187L, 253L)) {
    result <- withShuffledUnknowns(seed, solved(args))
    expect_lte(max(shortfalls(args, result)), gapTolerance,
               label = paste("seed", seed))
  }
})
