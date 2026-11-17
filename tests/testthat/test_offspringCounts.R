## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
library(testthat)

## Mark's rulings S1178 (BACKLOG.md "What `livingOffspring` and "Live
## Offspring" count"): offspringCounts(considerPop = TRUE) adds a
## livingOffspring column that counts each proband's offspring that are alive
## (isLivingAnimal()), whether or not they were analyzed (D1, D3), and the
## shipped example results carry those counts (D4). The studbook and the two
## counters are in helper-livingOffspring.R.

test_that("the helper's counter gives the studbook's designed counts", {
  ped <- livingOffspringStudbook()
  expect_identical(countLivingOffspring(livingOffspringProbands, ped),
                   livingOffspringExpected)
  expect_identical(countDistinctLivingOffspring(livingOffspringProbands, ped),
                   5L)
})

test_that("offspringCounts() counts each proband's living offspring, analyzed or not", {
  ped <- livingOffspringStudbook()
  counts <- offspringCounts(livingOffspringProbands, ped, considerPop = TRUE)
  expect_named(counts, c("totalOffspring", "livingOffspring"))
  expect_identical(rownames(counts), livingOffspringProbands)
  expect_identical(unname(counts$totalOffspring), livingOffspringTotalExpected)
  ## Today's rule gives 2, 1, 1, 0, 0: the offspring among the analyzed
  ## animals (E, dead, counted; D, G, I and J, alive, not counted).
  expect_identical(unname(counts$livingOffspring), livingOffspringExpected)
})

test_that("a status column decides who is alive, before the exit date", {
  ped <- livingOffspringStudbook()
  ## D and I died with no exit date recorded; E left alive (its exit date
  ## stays). With status, A's living offspring are E, F and G; B's is E.
  ped$status <- "ALIVE"
  ped$status[ped$id %in% c("D", "I")] <- "DECEASED"
  counts <- offspringCounts(livingOffspringProbands, ped, considerPop = TRUE)
  expect_identical(unname(counts$livingOffspring), c(3L, 1L, 2L, 0L, 1L))
  ## A missing status is not alive, as in isLivingAnimal().
  ped$status[ped$id == "J"] <- NA_character_
  counts <- offspringCounts(livingOffspringProbands, ped, considerPop = TRUE)
  expect_identical(unname(counts$livingOffspring), c(3L, 1L, 2L, 0L, 0L))
})

test_that("considerPop = TRUE adds the living count with no population column", {
  ped <- livingOffspringStudbook()
  ped$population <- NULL
  counts <- offspringCounts(livingOffspringProbands, ped, considerPop = TRUE)
  expect_named(counts, c("totalOffspring", "livingOffspring"))
  expect_identical(unname(counts$livingOffspring), livingOffspringExpected)
})

test_that("with no status or exit column every offspring counts as living", {
  ped <- livingOffspringStudbook()
  ped$exit <- NULL
  counts <- offspringCounts(livingOffspringProbands, ped, considerPop = TRUE)
  expect_identical(unname(counts$livingOffspring),
                   unname(counts$totalOffspring))
})

test_that("considerPop = FALSE gives only totalOffspring", {
  ped <- livingOffspringStudbook()
  counts <- offspringCounts(livingOffspringProbands, ped)
  expect_named(counts, "totalOffspring")
  expect_identical(unname(counts$totalOffspring), livingOffspringTotalExpected)
})

test_that("the shipped genetic value results count living offspring", {
  ## Both were made from all 280 animals of their pedigree; 89 are alive.
  cases <- list(
    qcPedGvReport = list(gv = nprcgenekeepr::qcPedGvReport,
                         ped = nprcgenekeepr::qcPed),
    pedWithGenotypeReport = list(gv = nprcgenekeepr::pedWithGenotypeReport,
                                 ped = nprcgenekeepr::pedWithGenotype)
  )
  for (name in names(cases)) {
    rpt <- cases[[name]]$gv$report
    ped <- cases[[name]]$ped
    expect_identical(rpt$livingOffspring, countLivingOffspring(rpt$id, ped),
                     info = name)
    expect_identical(cases[[name]]$gv$nLivingOffspring,
                     countDistinctLivingOffspring(rpt$id, ped), info = name)
    expect_identical(cases[[name]]$gv$nLivingOffspring, 44L, info = name)
  }
})

test_that("finalRpt's three tables count living offspring", {
  ## finalRpt holds qcPed's 280 animals; its offspring counts are doubles.
  for (part in names(nprcgenekeepr::finalRpt)) {
    rpt <- nprcgenekeepr::finalRpt[[part]]
    expect_identical(rpt$livingOffspring,
                     as.numeric(countLivingOffspring(rpt$id,
                                                     nprcgenekeepr::qcPed)),
                     info = part)
  }
})
