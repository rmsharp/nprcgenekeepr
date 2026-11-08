## Tests of the helpers of shrinkPedigree(): .bitSize() and .removalPass().
## Pedigrees are given as integer parent positions over the original rows.

test_that(".bitSize() counts 2 per non-founder less 1 per founder", {
  expect_identical(.bitSize(c(NA, NA, 1L, 1L), c(NA, NA, 2L, 2L),
                            rep(TRUE, 4L)), 2L)
  ## one known parent makes a non-founder
  expect_identical(.bitSize(c(NA, 1L), c(NA, NA), c(TRUE, TRUE)), 1L)
  ## only present rows count
  expect_identical(.bitSize(c(NA, NA, 1L), c(NA, NA, 2L),
                            c(TRUE, TRUE, FALSE)), -2L)
  expect_identical(.bitSize(integer(0L), integer(0L), logical(0L)), 0L)
})

test_that(".removalPass() removes unavailable leaves until none is left", {
  ## F1, F2 founders; C child; G grandchild of C (dam unknown)
  out <- .removalPass(c(NA, NA, 1L, 3L), c(NA, NA, 2L, NA),
                      rep(TRUE, 4L), c(TRUE, TRUE, FALSE, FALSE))
  ## G goes, then C, then F1 and F2 are childless founders
  expect_identical(out$removed, c(4L, 3L, 1L, 2L))
  expect_identical(out$present, rep(FALSE, 4L))
})

test_that(".removalPass() keeps available leaves and their parents", {
  out <- .removalPass(c(NA, NA, 1L), c(NA, NA, 2L), rep(TRUE, 3L),
                      c(TRUE, TRUE, TRUE))
  expect_identical(out$removed, integer(0L))
  expect_identical(out$present, rep(TRUE, 3L))
})

test_that(".removalPass() promotes the child of an unavailable couple", {
  ## C has a child G (dam unknown), so the promoted C is kept
  out <- .removalPass(c(NA, NA, 1L, 3L), c(NA, NA, 2L, NA), rep(TRUE, 4L),
                      c(FALSE, FALSE, TRUE, TRUE))
  expect_identical(out$removed, c(1L, 2L))
  expect_identical(out$present, c(FALSE, FALSE, TRUE, TRUE))
  expect_identical(out$sireIdx[3L], NA_integer_)
  expect_identical(out$damIdx[3L], NA_integer_)
})

test_that(".removalPass() leaves a couple with an available parent", {
  out <- .removalPass(c(NA, NA, 1L), c(NA, NA, 2L), rep(TRUE, 3L),
                      c(TRUE, FALSE, TRUE))
  expect_identical(out$removed, integer(0L))
})

test_that("a couple with two offspring, or a sire with two mates, stays", {
  two <- .removalPass(c(NA, NA, 1L, 1L), c(NA, NA, 2L, 2L), rep(TRUE, 4L),
                      c(FALSE, FALSE, TRUE, TRUE))
  expect_identical(two$removed, integer(0L))
  ## S with mates D1 and D2, one child each
  mates <- .removalPass(c(NA, NA, NA, 1L, 1L), c(NA, NA, NA, 2L, 3L),
                        rep(TRUE, 5L), c(FALSE, FALSE, FALSE, TRUE, TRUE))
  expect_identical(mates$removed, integer(0L))
})

test_that("a removed sire stays named by a child with one known parent", {
  ## S x D -> C; S -> H (dam unknown); all but S and D available
  out <- .removalPass(c(NA, NA, 1L, 1L), c(NA, NA, 2L, NA), rep(TRUE, 4L),
                      c(FALSE, FALSE, TRUE, TRUE))
  ## C, promoted and childless, then goes as a childless founder
  expect_identical(out$removed, c(1L, 2L, 3L))
  expect_identical(out$sireIdx[4L], 1L)
  expect_identical(out$present, c(FALSE, FALSE, FALSE, TRUE))
})

test_that("couples in a chain are promoted one after another", {
  ## A x B -> X; C x D -> Y; X x Y -> Z; only Z available. X and Y are not
  ## founders until their couples are promoted, which come first.
  sire <- c(NA, NA, NA, NA, 1L, 3L, 5L)
  dam <- c(NA, NA, NA, NA, 2L, 4L, 6L)
  avail <- c(rep(FALSE, 6L), TRUE)
  out <- .removalPass(sire, dam, rep(TRUE, 7L), avail)
  ## Z, promoted last and childless, goes as a childless founder
  expect_identical(out$removed, 1L:7L)
  expect_identical(out$present, rep(FALSE, 7L))
})

test_that("a later couple is not promoted back in the order", {
  ## X x Y -> Z listed first, then A x B -> X and C x D -> Y: when X x Y is
  ## judged, X and Y are not founders yet.
  ## rows: Z, A, B, C, D, X, Y
  sire <- c(6L, NA, NA, NA, NA, 2L, 4L)
  dam <- c(7L, NA, NA, NA, NA, 3L, 5L)
  avail <- c(TRUE, rep(FALSE, 6L))
  out <- .removalPass(sire, dam, rep(TRUE, 7L), avail)
  expect_identical(out$removed, c(2L, 3L, 4L, 5L))
  expect_identical(out$present, c(TRUE, FALSE, FALSE, FALSE, FALSE, TRUE,
                                  TRUE))
})

test_that("childless founders go even when available, after couples", {
  out <- .removalPass(c(NA, NA, NA, 1L), c(NA, NA, NA, 2L), rep(TRUE, 4L),
                      c(TRUE, TRUE, TRUE, TRUE))
  expect_identical(out$removed, 3L)
})

test_that("an animal that is its own sire is a parent, not a leaf", {
  out <- .removalPass(c(1L, NA), c(2L, NA), c(TRUE, TRUE), c(FALSE, FALSE))
  expect_identical(out$removed, integer(0L))
})

test_that("absent rows are ignored", {
  out <- .removalPass(c(NA, NA, 1L), c(NA, NA, 2L), c(TRUE, TRUE, FALSE),
                      c(TRUE, TRUE, TRUE))
  expect_identical(out$removed, c(1L, 2L))
})
