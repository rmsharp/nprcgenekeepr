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
  ## S1191: `se`, the standard error of the mean, is the last column, so code
  ## reading the first nine columns by position is unchanged.
  ## Read it with [["se"]]: a data frame's `$se` partially matches
  ## secondQuartile when `se` is absent, so `$` would hide a missing column.
  expect_equal(length(stats), 10L)
  expect_equal(names(stats), c(
    "id_1", "id_2", "min", "secondQuartile",
    "mean", "median", "thirdQuartile", "max", "sd", "se"
  ))
  expect_type(stats[["se"]], "double")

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
  ## S1191: the standard error of the mean over the 10 simulations, sd / sqrt(10)
  expect_equal(stats[["se"]][10L], 0.01909407, tolerance = 0.000001)
})

## S1191 (Mark's scope pick "Function column + vignette"): `se` is the
## standard error of each pair's mean over the simulations, sd / sqrt(n), where
## n is that pair's number of simulations (the sum of its kCounts).
test_that("summarizeKinshipValues gives se = sd / sqrt(number of simulations)", {
  ## numbers 0, 0, 0, 0.25: sd 0.125 over 4 simulations, so se 0.125 / 2
  counted <- list(
    kIds = list(c("X", "Y")),
    kValues = list(c(0, 0.25)),
    kCounts = list(c(3L, 1L))
  )
  out <- summarizeKinshipValues(counted)
  expect_equal(out$sd[1L], 0.125)
  expect_equal(out[["se"]][1L], 0.0625)
})

test_that("summarizeKinshipValues gives each pair the se of its own count", {
  ## The second pair has 9 simulations (eight 0s and one 0.5): sd 1/6, so
  ## se (1/6) / 3 = 1/18, not (1/6) / 2 as the first pair's 4 would give.
  counted <- list(
    kIds = list(c("X", "Y"), c("X", "Z")),
    kValues = list(c(0, 0.25), c(0, 0.5)),
    kCounts = list(c(3L, 1L), c(8L, 1L))
  )
  out <- summarizeKinshipValues(counted)
  expect_equal(out[["se"]], c(0.0625, 1 / 18))
})

test_that("summarizeKinshipValues gives se 0 when every simulation agrees", {
  counted <- list(
    kIds = list(c("X", "Y")),
    kValues = list(0.25),
    kCounts = list(5L)
  )
  out <- summarizeKinshipValues(counted)
  expect_identical(out$sd[1L], 0)
  expect_identical(out[["se"]][1L], 0)
})

test_that("summarizeKinshipValues gives se NA, not NaN, for one simulation", {
  ## The sample standard deviation of one value is NA (sd() in base R), so
  ## the standard error is NA too.
  counted <- list(
    kIds = list(c("X", "Y")),
    kValues = list(0.25),
    kCounts = list(1L)
  )
  out <- summarizeKinshipValues(counted)
  expect_identical(nrow(out), 1L)
  expect_true(is.na(out[["se"]][1L]))
  expect_false(is.nan(out[["se"]][1L]))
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
