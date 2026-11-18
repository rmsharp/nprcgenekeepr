## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

# N1 (S1189; pedkindraw's docs/planning/gaps-and-shared-code-plan.md section
# 3.4, ruling R99): the dataset smallPed stored a gen column that differs from
# findGeneration()'s in 8 of its 17 animals (B, E, J, K, N and O are founders
# stored at 1 or 2; L and M sit below a parent stored at their own
# generation). kinship() computes a generation's animals in row order, so dam
# N, stored beside her son M but after him, reset M's kinship with her to 0.
#
# RED (S1189): the gen and kinship tests fail until the dataset is corrected
# and the help's structure() text shows the new column. The guards pass now
# and must keep passing: only gen changes.

ped <- nprcgenekeepr::smallPed

test_that("smallPed's gen is findGeneration()'s for all 17 animals (N1)", {
  expect_identical(
    as.integer(ped$gen),
    as.integer(findGeneration(ped$id, ped$sire, ped$dam))
  )
})

test_that("kinship() with smallPed's own gen gives son M and dam N 0.25 and N and her granddaughter P 0.125 (N1)", {
  kmat <- kinship(ped$id, ped$sire, ped$dam, ped$gen)
  expect_equal(kmat["M", "N"], 0.25)
  expect_equal(kmat["N", "P"], 0.125)
  expect_equal(
    kmat,
    kinship(ped$id, ped$sire, ped$dam,
            findGeneration(ped$id, ped$sire, ped$dam))
  )
})

test_that("smallPed's help shows the corrected gen column in its structure() text (N1)", {
  places <- helpPlaces("smallPed", "data.R")
  skipUnlessHelpInSourceTree(places)
  corrected <- findGeneration(ped$id, ped$sire, ped$dam)
  for (place in names(places)) {
    text <- places[[place]]()
    shown <- regmatches(text, regexpr("gen = c\\([^)]*\\)", text))
    expect_length(shown, 1L)
    numbers <- as.integer(strsplit(
      sub("^gen = c\\(([^)]*)\\)$", "\\1", shown), ",\\s*"
    )[[1L]])
    expect_identical(numbers, as.integer(corrected), info = place)
  }
})

test_that("smallPed keeps its other columns, its class and a double gen column (N1 guard)", {
  expect_identical(class(ped), "data.frame")
  expect_identical(
    names(ped), c("id", "sire", "dam", "sex", "gen", "population")
  )
  expect_identical(ped$id, LETTERS[1L:17L])
  expect_identical(
    ped$sire,
    c("Q", NA, "A", "A", NA, "D", "D", "A", "A", NA, NA, "C", "A", NA, NA,
      "M", NA)
  )
  expect_identical(
    ped$dam,
    c(NA, NA, "B", "B", NA, "E", "E", "B", "J", NA, NA, "K", "N", NA, NA,
      "O", NA)
  )
  expect_identical(
    ped$sex,
    c("M", "F", "M", "M", "F", "F", "F", "M", "F", "F", "F", "F", "M", "F",
      "F", "F", "M")
  )
  expect_identical(ped$population, rep(TRUE, 17L))
  expect_type(ped$gen, "double")
})
