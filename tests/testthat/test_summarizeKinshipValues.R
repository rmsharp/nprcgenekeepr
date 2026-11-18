## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
library(testthat)
ped <- nprcgenekeepr::smallPed
# nolint start: object_name_linter.
simParent_1 <- list(
  id = "A",
  sires = c("s1_1", "s1_2", "s1_3"),
  dams = c("d1_1", "d1_2", "d1_3", "d1_4")
)
simParent_2 <- list(
  id = "B",
  sires = c("s1_1", "s1_2", "s1_3"),
  dams = c("d1_1", "d1_2", "d1_3", "d1_4")
)
simParent_3 <- list(
  id = "E",
  sires = c("A", "C", "s1_1"),
  dams = c("d3_1", "B")
)
simParent_4 <- list(
  id = "J",
  sires = c("A", "C", "s1_1"),
  dams = c("d3_1", "B")
)
simParent_5 <- list(
  id = "K",
  sires = c("A", "C", "s1_1"),
  dams = c("d3_1", "B")
)
simParent_6 <- list(
  id = "N",
  sires = c("A", "C", "s1_1"),
  dams = c("d3_1", "B")
)
allSimParents <- list(
  simParent_1, simParent_2, simParent_3,
  simParent_4, simParent_5, simParent_6
)

extractKinship <- function(simKinships, id1, id2, simulation) {
  ids <- dimnames(simKinships[[simulation]])[[1L]]
  simKinships[[simulation]][
    seq_along(ids)[ids == id1],
    seq_along(ids)[ids == id2]
  ]
}

extractKValue <- function(kValue, id1, id2, simulation) {
  kValue[kValue$id_1 == id1 & kValue$id_2 == id2, paste0("sim_", simulation)]
}

set_seed(seed = 1L)
n <- 10L
simKinships <- createSimKinships(ped, allSimParents, pop = ped$id, n = n)
kValues <- kinshipMatricesToKValues(simKinships)
counts <- countKinshipValues(kValues)
stats <- summarizeKinshipValues(counts)

test_that("summarizeKinshipValues makes correct structure", {
  expect_equal(length(stats), 9L)
  expect_equal(names(stats), c(
    "id_1", "id_2", "min", "secondQuartile",
    "mean", "median", "thirdQuartile", "max", "sd"
  ))

  expect_equal(length(stats$id_1), 153)
})
# nolint end: object_name_linter.

test_that("summarizeKinshipValues summarizes kinship values correctly", {
  expect_identical(stats$id_1[10L], "A")
  expect_identical(stats$id_2[10L], "J")
  ## Re-baselined S277: makeSimPed now preserves A's known sire Q (#31).
  ## Re-baselined S1189 (N1, pedkindraw ruling R99): generations are
  ## recomputed after each draw (checked against kinship2 in
  ## test_simulateKinship.R), so J's drawn sire C, A's son, makes (A, J) kin
  ## 0.125 in 3 of the 10 sims; before, J was computed before C and stayed 0.
  expect_equal(stats$min[10L], 0L)
  expect_equal(stats$secondQuartile[10L], 0L)
  expect_equal(stats$mean[10L], 0.0375, tolerance = 0.000001)
  expect_equal(stats$median[10L], 0L)
  expect_equal(stats$thirdQuartile[10L], 0.125)
  expect_equal(stats$max[10L], 0.125)
  expect_equal(stats$sd[10L], 0.06038074, tolerance = 0.00001)
})

test_that("summarizeKinshipValues second quartile is the lower hinge, not the minimum (NEW-16)", {
  # fivenum() returns c(min, lower-hinge, median, upper-hinge, max). The
  # secondQuartile column must be the lower hinge (fivenum[2]), NOT a duplicate
  # of min (fivenum[1]). Synthetic counts give numbers = c(1, 2, 3, 4, 5), whose
  # five-number summary is exactly 1, 2, 3, 4, 5 -- so the lower hinge (2)
  # differs from the minimum (1) and the mislabel is detectable.
  counted <- list(
    kIds = list(c("X", "Y")),
    kValues = list(c(1, 2, 3, 4, 5)),
    kCounts = list(c(1L, 1L, 1L, 1L, 1L))
  )
  out <- summarizeKinshipValues(counted)
  expect_equal(out$min[1L], 1) # fivenum[1]
  expect_equal(out$secondQuartile[1L], 2) # fivenum[2] (lower hinge)
  expect_equal(out$median[1L], 3) # fivenum[3]
  expect_equal(out$thirdQuartile[1L], 4) # fivenum[4] (upper hinge)
  expect_equal(out$max[1L], 5) # fivenum[5]
  expect_false(isTRUE(all.equal(out$secondQuartile[1L], out$min[1L])))
})

## Issue #111 coverage backfill: the wrong-object guard (line 95), the NA-skip
## `next` (line 106), and the all-skipped empty-data.frame() restore (line 126)
## were never exercised because existing fixtures are well-formed and non-NA.
test_that("summarizeKinshipValues rejects a wrongly-shaped object", {
  expect_error(summarizeKinshipValues(list(bad = 1)),
               "wrong object")
})

test_that("summarizeKinshipValues returns an empty data.frame when all NA", {
  counted <- list(
    kIds = list(c("X", "Y")),
    kValues = list(NA_real_),
    kCounts = list(1L)
  )
  out <- summarizeKinshipValues(counted)
  expect_true(is.data.frame(out))
  expect_identical(nrow(out), 0L)
})
