## Unit tests for .extractKinship2Structure(), from SPEC.md.

edges <- function(child, parent, role) {
  data.frame(child = child, parent = parent, role = role)
}
pairs <- function(parent1, parent2, nChildren) {
  data.frame(parent1 = parent1, parent2 = parent2, nChildren = nChildren)
}

test_that("the SPEC.md example holds", {
  ids <- c("P1", "P2", "P3", "C1", "C2", "C3", "C4")
  ped <- list(id = ids, findex = c(0, 0, 0, 1, 1, 1, 1),
              mindex = c(0, 0, 0, 2, 2, 3, 2))
  result <- .extractKinship2Structure(ped)
  expect_named(result, c("parentChildEdges", "matePairs", "individuals"))
  expect_identical(
    result$parentChildEdges,
    edges(c("C1", "C2", "C3", "C4", "C1", "C2", "C3", "C4"),
          c("P1", "P1", "P1", "P1", "P2", "P2", "P3", "P2"),
          rep(c("father", "mother"), each = 4L))
  )
  expect_identical(result$matePairs,
                   pairs(c("P1", "P1"), c("P2", "P3"), c(3L, 1L)))
  expect_identical(result$individuals, ids)
})

test_that("an empty pedigree gives empty data frames with typed columns", {
  ped <- list(id = character(0), findex = integer(0), mindex = integer(0))
  result <- .extractKinship2Structure(ped)
  expect_identical(result$parentChildEdges,
                   edges(character(0), character(0), character(0)))
  expect_identical(result$matePairs,
                   pairs(character(0), character(0), integer(0)))
  expect_identical(result$individuals, character(0))
})

test_that("founders only give no edges and no pairs", {
  ped <- list(id = c("A", "B"), findex = c(0L, 0L), mindex = c(0L, 0L))
  result <- .extractKinship2Structure(ped)
  expect_identical(result$parentChildEdges,
                   edges(character(0), character(0), character(0)))
  expect_identical(result$matePairs,
                   pairs(character(0), character(0), integer(0)))
})

test_that("one known parent gives an edge but no pair", {
  ped <- list(id = c("A", "B"), findex = c(0, 1), mindex = c(0, 0))
  result <- .extractKinship2Structure(ped)
  expect_identical(result$parentChildEdges, edges("B", "A", "father"))
  expect_identical(result$matePairs,
                   pairs(character(0), character(0), integer(0)))
})

test_that("pairs are ordered, so swapped roles give two rows", {
  ped <- list(id = c("A", "B", "C", "D"), findex = c(0, 0, 1, 2),
              mindex = c(0, 0, 2, 1))
  result <- .extractKinship2Structure(ped)
  expect_identical(result$matePairs,
                   pairs(c("A", "B"), c("B", "A"), c(1L, 1L)))
})

test_that("pairs follow first occurrence, not sorted order", {
  ped <- list(id = c("C1", "M", "F2", "F1", "C2", "C3"),
              findex = c(3, 0, 0, 0, 4, 3), mindex = c(2, 0, 0, 0, 2, 2))
  result <- .extractKinship2Structure(ped)
  expect_identical(result$matePairs,
                   pairs(c("F2", "F1"), c("M", "M"), c(2L, 1L)))
  expect_identical(result$parentChildEdges$child,
                   c("C1", "C2", "C3", "C1", "C2", "C3"))
})

test_that("factor ids give factor columns with all levels", {
  ids <- factor(c("A", "B", "C"), levels = c("C", "B", "A", "Z"))
  ped <- list(id = ids, findex = c(0, 0, 1), mindex = c(0, 0, 2))
  result <- .extractKinship2Structure(ped)
  expect_identical(result$parentChildEdges,
                   edges(ids[c(3L, 3L)], ids[c(1L, 2L)],
                         c("father", "mother")))
  expect_identical(result$matePairs, pairs(ids[1L], ids[2L], 1L))
  expect_identical(result$individuals, c("A", "B", "C"))
  empty <- .extractKinship2Structure(list(id = ids, findex = c(0, 0, 0),
                                          mindex = c(0, 0, 0)))
  expect_identical(levels(empty$parentChildEdges$child), levels(ids))
  expect_identical(levels(empty$matePairs$parent2), levels(ids))
})

test_that("number ids stay numbers and are converted for individuals", {
  ped <- list(id = c(100000, 2, 3), findex = c(0L, 0L, 1L),
              mindex = c(0L, 0L, 2L))
  result <- .extractKinship2Structure(ped)
  expect_identical(result$matePairs, pairs(100000, 2, 1L))
  expect_identical(result$individuals, c("1e+05", "2", "3"))
})

test_that("displayedIds sets the individuals, NULL giving none", {
  ped <- list(id = c("A", "B", "C"), findex = c(0, 0, 1),
              mindex = c(0, 0, 2))
  expect_identical(
    .extractKinship2Structure(ped, displayedIds = NULL)$individuals,
    character(0)
  )
  expect_identical(
    .extractKinship2Structure(ped, factor(c("C", "A")))$individuals,
    c("C", "A")
  )
})

test_that("a data frame with extra columns works like the list", {
  ped <- list(id = c("A", "B", "C"), findex = c(0, 0, 1),
              mindex = c(0, 0, 2))
  frame <- data.frame(ped, sex = c("M", "F", "F"))
  expect_identical(.extractKinship2Structure(frame),
                   .extractKinship2Structure(ped))
})

test_that("it runs quietly", {
  ped <- list(id = c("A", "B", "C"), findex = c(0, 0, 1),
              mindex = c(0, 0, 2))
  expect_silent(.extractKinship2Structure(ped))
})
