## Tests of the helpers of .solveJointQP(): .separationConstraints(),
## .referenceNode() and .penaltyMatrix().

exampleIds <- c("A", "U", "B", "C", "D")

test_that("constraints run row by row, left to right, with their gaps", {
  out <- .separationConstraints(exampleIds, c(0.0, 0.5, 1.0, 0.0, 1.0),
                                c(0L, 0L, 0L, 1L, 1L),
                                c(FALSE, TRUE, FALSE, FALSE, FALSE), 1.0)
  expect_identical(out$left, c(1L, 2L, 4L))
  expect_identical(out$right, c(2L, 3L, 5L))
  expect_identical(out$gap, c(0.5, 0.5, 1.0))
})

test_that("rows are taken by increasing gen, whatever the row order", {
  out <- .separationConstraints(c("a", "b", "c", "d"), c(0.0, 1.0, 0.0, 1.0),
                                c(2.0, 2.0, 1.0, 1.0), rep(FALSE, 4L), 2L)
  expect_identical(out$left, c(3L, 1L))
  expect_identical(out$right, c(4L, 2L))
  expect_identical(out$gap, c(2.0, 2.0))
})

test_that("two union nodes are a quarter apart; ties go by byte order", {
  out <- .separationConstraints(c("b", "a", "B"), c(0.0, 0.0, 0.0),
                                c(0L, 0L, 0L), c(TRUE, TRUE, FALSE), 1.0)
  ## byte order: B, a, b
  expect_identical(out$left, c(3L, 2L))
  expect_identical(out$right, c(2L, 1L))
  expect_identical(out$gap, c(0.5, 0.25))
})

test_that("rows of one node have no constraint", {
  out <- .separationConstraints(c("a", "b"), c(0.0, 0.0), c(0L, 1L),
                                c(FALSE, FALSE), 1.0)
  expect_identical(nrow(out), 0L)
  expect_identical(out$left, integer(0L))
})

test_that("the reference node is the leftmost of the widest, first row", {
  expect_identical(.referenceNode(exampleIds, c(0.0, 0.5, 1.0, 0.0, 1.0),
                                  c(0L, 0L, 0L, 1L, 1L)), 1L)
  ## rows 1 and 0 tie on two nodes; row 0 wins; its leftmost is "d"
  expect_identical(.referenceNode(c("a", "b", "c", "d"),
                                  c(0.0, 1.0, 1.0, 0.0),
                                  c(1L, 1L, 0L, 0L)), 4L)
  expect_identical(.referenceNode("a", 3.0, 5L), 1L)
})

emptyDup <- data.frame(id = character(0L), realId = character(0L),
                       matingUnitId = character(0L))
exampleMu <- data.frame(id = "U", anchor = "A", nonAnchor = "B")
exampleEdges <- data.frame(from = c("U", "U"), to = c("C", "D"))

test_that("the example's penalty table has SPEC.md's five rows", {
  p <- .penaltyMatrix(exampleIds, exampleMu, emptyDup, exampleEdges, 1L,
                      2.0, 1.5, 2.0, 1.0)
  w <- sqrt(2.0^-1.5)
  want <- rbind(
    c(sqrt(2.0), 0.0, -sqrt(2.0), 0.0, 0.0),
    c(-sqrt(2.0) / 2.0, sqrt(2.0), -sqrt(2.0) / 2.0, 0.0, 0.0),
    c(-w / 2.0, 0.0, -w / 2.0, w, 0.0),
    c(-w / 2.0, 0.0, -w / 2.0, 0.0, w),
    c(1e-5, 0.0, 0.0, 0.0, 0.0)
  )
  expect_identical(dim(p), c(5L, 5L))
  expect_identical(unname(p), want)
})

test_that("unplaced matings and unknown offspring add no row", {
  mu <- data.frame(id = c("U", "V", "W"), anchor = c(NA, "A", "A"),
                   nonAnchor = c("B", "nobody", NA))
  p <- .penaltyMatrix(c("A", "U", "B", "V", "W"), mu, emptyDup,
                      data.frame(from = "U", to = "B"), 2L,
                      2.0, 1.5, 2.0, 1.0)
  expect_identical(nrow(p), 1L)
  expect_identical(p[1L, ], c(0.0, 1e-5, 0.0, 0.0, 0.0))
  ## an offspring that is not a node is not counted in k
  edges <- data.frame(from = c("U", "U"), to = c("C", "ghost"))
  q <- .penaltyMatrix(c("A", "U", "B", "C"), exampleMu, emptyDup, edges, 1L,
                      2.0, 1.5, 2.0, 1.0)
  expect_identical(nrow(q), 4L)
  expect_identical(q[3L, 4L], 1.0)
})

test_that("the other parent is the mating's duplicate when it has one", {
  ids <- c("A", "U", "B", "dB")
  dup <- data.frame(id = "dB", realId = "B", matingUnitId = "U")
  ## B is drawn with its parents (a to value), so the duplicate is not pulled
  edges <- data.frame(from = "X", to = "B")
  p <- .penaltyMatrix(ids, exampleMu, dup, edges, 1L, 4.0, 1.5, 1.0, 9.0)
  expect_identical(nrow(p), 3L)
  expect_identical(p[1L, ], c(2.0, 0.0, 0.0, -2.0))
  expect_identical(p[2L, ], c(-0.5, 1.0, 0.0, -0.5))
})

test_that("pulled duplicates add a row; others do not", {
  ids <- c("A", "dA", "B", "dB", "P", "dP")
  dup <- data.frame(id = c("dA", "dB", "dP", "dZ"),
                    realId = c("A", "B", "P", "Z"),
                    matingUnitId = c("x", "x", "x", "x"))
  ids <- c(ids, "dZ")
  ## B drawn with its parents; P a single known parent of K
  edges <- data.frame(from = c("V", "P"), to = c("B", "K"))
  mu <- data.frame(id = "V", anchor = NA_character_, nonAnchor = "Q")
  p <- .penaltyMatrix(c(ids, "V"), mu, dup, edges, 1L, 2.0, 1.5, 2.0, 4.0)
  expect_identical(nrow(p), 2L)
  expect_identical(p[1L, ], c(-2.0, 2.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0))
})

test_that("a weight of 0 keeps its rows, as zeros", {
  dup <- data.frame(id = "dA", realId = "A", matingUnitId = "x")
  p <- .penaltyMatrix(c("A", "dA"), exampleMu[0L, ], dup,
                      data.frame(from = character(0L), to = character(0L)),
                      1L, 2.0, 1.5, 2.0, 0.0)
  expect_identical(nrow(p), 2L)
  expect_identical(p[1L, ], c(0.0, 0.0))
})
