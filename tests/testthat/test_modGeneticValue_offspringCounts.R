## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Mark's rulings S1179 (BACKLOG.md "The Genetic Value tab counts offspring
## only among the analyzed animals and their ancestors"): the tab's Total
## Offspring and Living Offspring count each analyzed animal's offspring in
## the pedigree the tab received, not only in the analyzed animals and their
## ancestors it cuts that pedigree to before reportGV() (D1), by passing that
## pedigree to reportGV() as offspringPed (D2). The studbook is in
## helper-livingOffspring.R.
## Slow (reportGV); skip on CRAN, mirroring test_modGeneticValue.R.

testthat::skip_on_cran()

## The report modGeneticValueServer makes for ped (seed 1, 50 iterations).
offspringTabReport <- function(ped) {
  gv <- NULL
  withr::with_seed(1L, shiny::testServer(
    modGeneticValueServer,
    args = list(pedigree = shiny::reactive(ped)),
    {
      session$setInputs(nIterations = 50L)
      session$setInputs(runAnalysis = 1L)
      gv <<- fullResults()
    }
  ))
  gv
}

test_that("the Genetic Value tab counts offspring in the pedigree it received", {
  gv <- offspringTabReport(livingOffspringStudbook())
  rpt <- gv$report[match(livingOffspringProbands, gv$report$id), ]
  ## Today the tab counts in A, B, C, E and F only: 2, 1, 1, 0, 0 and
  ## 1, 0, 1, 0, 0, and the different living offspring 1.
  expect_identical(rpt$totalOffspring, livingOffspringTotalExpected)
  expect_identical(rpt$livingOffspring, livingOffspringExpected)
  expect_identical(gv$nLivingOffspring, 5L)
})

test_that("with no population column the tab counts a dead offspring nobody analyzed descends from", {
  ## The tab then analyzes the animals with no exit date, everyone but E, and
  ## cuts E away: E is dead and the parent of no one. A's offspring in the
  ## studbook are D, E, F, G and I, B's D, E and I; today the tab gives 4 and 2.
  ped <- livingOffspringStudbook()
  ped$population <- NULL
  gv <- offspringTabReport(ped)
  rpt <- gv$report[match(c("A", "B"), gv$report$id), ]
  expect_identical(rpt$totalOffspring, c(5L, 3L))
  expect_identical(rpt$livingOffspring, c(4L, 2L))
})
