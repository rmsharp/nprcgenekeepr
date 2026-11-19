## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## rankCombined() gives a script the Genetic Value tab's default "Combined
## (kinship - uniqueness)" order (S1167: the BACKLOG item filed S1164; Mark
## picked the form and name "rankCombined()" at the scope question and the
## RED plan as proposed). S1167 took the tab's own code as the contract,
## rank(indivMeanKin - gu); but gu is a percentage (0-100) and indivMeanKin a
## coefficient (about 0.002-0.03), so that order was exactly "highest gu
## first, lowest mean kinship breaking ties" (measured S1167 and S1184 on
## three colonies). Mark's ruling S1184 ("z-scores"): each value is measured
## in standard deviations from the average of every animal in the report,
## the Undetermined ones too, as reportGV()'s zScores column is for kinship;
## the score is the kinship z-score minus the uniqueness z-score, and a column
## whose values are all equal counts 0. The animals reportGV() rates
## "Undetermined" still go last and the rank is renumbered 1 to n. Every
## expected order below was derived by hand and checked with a scratch
## calculation before RED: equal scores keep their incoming order, and a
## missing mean kinship or genome uniqueness places the animal after every
## scored animal but before the Undetermined ones.
library(testthat)

## The ruled score, written out: a value's distance from the column's
## average in standard deviations, over the animals that have one; 0 for
## every animal when the column has no spread (all equal, or one animal).
zScoreOrZero <- function(x) {
  spread <- stats::sd(x, na.rm = TRUE)
  if (is.na(spread) || spread == 0) {
    return(ifelse(is.na(x), NA_real_, 0))
  }
  (x - mean(x, na.rm = TRUE)) / spread
}

combinedInput <- function() {
  ## Scores (z-score of indivMeanKin minus z-score of gu, over all five):
  ## A 0.86, B -2.41, C 2.58, D -0.85, E -0.18
  data.frame(
    id = c("A", "B", "C", "D", "E"),
    indivMeanKin = c(0.02, 0.01, 0.03, 0.01, 0.02),
    gu = c(10.0, 50.0, 0.0, 20.0, 30.0),
    value = c("High Value", "High Value", "Low Value", "Undetermined",
              "High Value"),
    rank = c(3L, 1L, 4L, NA_integer_, 2L),
    stringsAsFactors = FALSE
  )
}

test_that("rankCombined orders by mean kinship minus genome uniqueness, each in standard deviations, smallest first, ranked 1 to n", {
  ## D (kinship 0.01, uniqueness 20) now comes before E (0.02, 30): the
  ## raw difference put E first on its higher uniqueness alone (S1184).
  input <- combinedInput()
  input$value[4L] <- "High Value"
  result <- rankCombined(input)
  expect_s3_class(result, "data.frame")
  expect_identical(result$id, c("B", "D", "E", "A", "C"))
  expect_identical(result$rank, 1L:5L)
})

test_that("rankCombined puts the Undetermined animals last, in score order among themselves", {
  result <- rankCombined(combinedInput())
  expect_identical(result$id, c("B", "E", "A", "C", "D"))
  expect_identical(result$rank, 1L:5L)

  input <- rbind(combinedInput(), data.frame(
    id = "F", indivMeanKin = 0.01, gu = 60.0, value = "Undetermined",
    rank = NA_integer_, stringsAsFactors = FALSE
  ))
  result <- rankCombined(input)
  expect_identical(result$id, c("B", "E", "A", "C", "F", "D"))
  expect_identical(result$rank, 1L:6L)
})

test_that("rankCombined moves no animal last when the report has no value column", {
  input <- combinedInput()
  input$value <- NULL
  result <- rankCombined(input)
  expect_identical(result$id, c("B", "D", "E", "A", "C"))
  expect_identical(result$rank, 1L:5L)
})

test_that("rankCombined does not move an animal whose value is missing", {
  input <- combinedInput()
  input$value[2L] <- NA_character_
  result <- rankCombined(input)
  expect_identical(result$id, c("B", "E", "A", "C", "D"))
})

test_that("rankCombined keeps the incoming order of animals with equal scores", {
  input <- data.frame(
    id = c("X1", "X2", "X3", "X4"),
    indivMeanKin = c(0.01, 0.01, 0.01, 0.01),
    gu = c(1.0, 2.0, 1.0, 2.0),
    value = "Low Value",
    stringsAsFactors = FALSE
  )
  result <- rankCombined(input)
  expect_identical(result$id, c("X2", "X4", "X1", "X3"))
  expect_identical(result$rank, 1L:4L)
})

test_that("rankCombined places a missing mean kinship or genome uniqueness after the scored animals and before the Undetermined ones", {
  input <- data.frame(
    id = c("P", "Q", "R", "S", "T"),
    indivMeanKin = c(0.01, NA, 0.02, 0.01, 0.03),
    gu = c(5.0, 1.0, NA, 100.0, 0.0),
    value = c("High Value", "High Value", "Low Value", "Undetermined",
              "Low Value"),
    stringsAsFactors = FALSE
  )
  result <- rankCombined(input)
  expect_identical(result$id, c("P", "T", "Q", "R", "S"))
  expect_identical(result$rank, 1L:5L)
})

test_that("rankCombined gives the same order whatever units mean kinship and genome uniqueness are in", {
  ## S1184: genome uniqueness as a fraction (gu / 100) or mean kinship as a
  ## percentage must not change the order. The raw difference ranked these
  ## four K2, K1, K4, K3, and K1, K4, K2, K3 once either column was rescaled.
  input <- data.frame(
    id = c("K1", "K2", "K3", "K4"),
    indivMeanKin = c(0.010, 0.030, 0.020, 0.005),
    gu = c(2.0, 3.0, 0.0, 1.0),
    value = "High Value",
    stringsAsFactors = FALSE
  )
  expected <- c("K1", "K4", "K2", "K3")
  expect_identical(rankCombined(input)$id, expected)

  asFraction <- input
  asFraction$gu <- asFraction$gu / 100.0
  expect_identical(rankCombined(asFraction)$id, expected)

  asPercent <- input
  asPercent$indivMeanKin <- asPercent$indivMeanKin * 100.0
  expect_identical(rankCombined(asPercent)$id, expected)
})

test_that("rankCombined measures both values against every animal in the report, the Undetermined ones too", {
  ## U's genome uniqueness of 100 counts in the column's average and spread,
  ## as reportGV()'s zScores column counts every animal's kinship (S1184).
  ## Scores over all four: A -0.42, B 1.29, C 0.56 (U -1.43, but last).
  ## Over A, B and C alone the order would be A, B, C; the raw difference
  ## gave B, C, A.
  input <- data.frame(
    id = c("A", "B", "C", "U"),
    indivMeanKin = c(0.010, 0.030, 0.020, 0.020),
    gu = c(10.0, 40.0, 20.0, 100.0),
    value = c("High Value", "High Value", "Low Value", "Undetermined"),
    stringsAsFactors = FALSE
  )
  result <- rankCombined(input)
  expect_identical(result$id, c("A", "C", "B", "U"))
  expect_identical(result$rank, 1L:4L)
})

test_that("rankCombined orders by mean kinship alone when every genome uniqueness is equal", {
  ## A column with no spread counts 0 (S1184), so the order is mean kinship,
  ## lowest first; a plain standard score would be NaN for every animal and
  ## leave them in their incoming order.
  input <- data.frame(
    id = c("G1", "G2", "G3", "G4"),
    indivMeanKin = c(0.030, 0.010, 0.020, 0.015),
    gu = 5.0,
    value = "High Value",
    stringsAsFactors = FALSE
  )
  result <- rankCombined(input)
  expect_identical(result$id, c("G2", "G4", "G3", "G1"))
  expect_identical(result$rank, 1L:4L)
})

test_that("rankCombined changes only the order and the rank column", {
  input <- combinedInput()
  input$extra <- c("a", "b", "c", "d", "e")
  result <- rankCombined(input)
  expect_named(result, names(input))
  back <- result[match(input$id, result$id), setdiff(names(input), "rank")]
  rownames(back) <- NULL
  expect_identical(back, input[, setdiff(names(input), "rank")])
})

test_that("rankCombined adds the rank column last when the report has none", {
  input <- combinedInput()
  input$rank <- NULL
  result <- rankCombined(input)
  expect_named(result, c(names(input), "rank"))
  expect_identical(result$rank, 1L:5L)
})

test_that("rankCombined returns an empty report with an integer rank column", {
  result <- rankCombined(combinedInput()[0L, ])
  expect_s3_class(result, "data.frame")
  expect_identical(nrow(result), 0L)
  expect_identical(result$rank, integer(0L))
})

test_that("rankCombined ranks a one-animal report 1", {
  result <- rankCombined(combinedInput()[3L, ])
  expect_identical(result$id, "C")
  expect_identical(result$rank, 1L)
})

test_that("rankCombined stops with a message naming each missing column", {
  input <- combinedInput()
  expect_error(rankCombined(input[, names(input) != "gu"]), "\\bgu\\b")
  expect_error(rankCombined(input[, names(input) != "indivMeanKin"]),
               "indivMeanKin")
  msg <- tryCatch(
    rankCombined(input[, c("id", "value")]),
    error = conditionMessage
  )
  expect_match(msg, "indivMeanKin", fixed = TRUE)
  expect_match(msg, "\\bgu\\b")
})

test_that("rankCombined stops with a message naming a column that is not numeric", {
  input <- combinedInput()
  input$gu <- as.character(input$gu)
  expect_error(rankCombined(input), "\\bgu\\b.*numeric|numeric.*\\bgu\\b")
  input <- combinedInput()
  input$indivMeanKin <- as.character(input$indivMeanKin)
  expect_error(rankCombined(input),
               "indivMeanKin.*numeric|numeric.*indivMeanKin")
})

test_that("rankCombined stops and points to $report when given reportGV()'s whole result", {
  expect_error(rankCombined(list(report = combinedInput())), "\\$report")
  expect_error(rankCombined(NULL), "data frame")
})

## The order rankCombined() must give a real report: every animal once, rank
## 1 to n, the Undetermined animals last, the score rising within each part
## and equal scores in the order reportGV() left them. The score is the ruled
## one (S1184), each column's z-score taken over the whole report. These rules
## fix the whole order, so two reports cover it: qcPed's has Undetermined
## founders but a genome uniqueness of 0 for all 280 animals (so it cannot see
## the sign of gu, and its order is mean kinship alone), and the tutorial's
## focal animals' has uniqueness from 0 to 77.5 at 20 iterations but no
## founder (measured S1167; 0.22 s).
expectCombinedOrder <- function(report) {
  zScore <- stats::setNames(
    zScoreOrZero(report$indivMeanKin) - zScoreOrZero(report$gu),
    report$id
  )
  result <- rankCombined(report)
  expect_identical(nrow(result), nrow(report))
  expect_setequal(result$id, report$id)
  expect_identical(result$rank, seq_len(nrow(report)))

  undetermined <- !is.na(result$value) & result$value == "Undetermined"
  nUndetermined <- sum(!is.na(report$value) &
                         report$value == "Undetermined")
  expect_identical(which(undetermined),
                   seq_len(nUndetermined) + (nrow(result) - nUndetermined))

  incoming <- match(result$id, report$id)
  for (block in list(!undetermined, undetermined)) {
    score <- unname(zScore[result$id[block]])
    expect_false(is.unsorted(score))
    position <- incoming[block]
    tied <- c(FALSE, diff(score) == 0)
    expect_true(all(diff(position)[tied[-1L]] > 0L))
  }
}

test_that("rankCombined orders a real reportGV() report: Undetermined last, scores rising, ties as reportGV() left them", {
  set.seed(1L)
  report <- reportGV(nprcgenekeepr::qcPed, guIter = 20L)$report
  expect_gt(sum(!is.na(report$value) & report$value == "Undetermined"), 0L)
  expectCombinedOrder(report)
})

## The example pedigree's living animals with a known parent, 327 of them,
## analyzed at 20 iterations: genome uniqueness 0 to 77.5, no founder.
varyingGuReport <- function() {
  ped <- nprcgenekeepr::examplePedigree
  focal <- ped$id[!(is.na(ped$sire) & is.na(ped$dam)) & is.na(ped$exit)]
  ped <- trimPedigree(probands = focal, ped = setPopulation(ped, focal))
  set.seed(1L)
  reportGV(ped, guIter = 20L)$report
}

test_that("rankCombined orders a real report whose genome uniqueness varies by mean kinship minus uniqueness", {
  report <- varyingGuReport()
  expect_gt(length(unique(report$gu)), 1L)
  expectCombinedOrder(report)
})

test_that("rankCombined's order on a real report is not simply highest genome uniqueness first", {
  ## The raw difference gave exactly this order on all three colonies Mark
  ## was shown (S1184): uniqueness alone, mean kinship only breaking ties.
  report <- varyingGuReport()
  undetermined <- !is.na(report$value) & report$value == "Undetermined"
  uniquenessFirst <- report$id[order(undetermined, -report$gu,
                                     report$indivMeanKin)]
  expect_false(identical(rankCombined(report)$id, uniquenessFirst))
})

test_that("rankCombined is exported", {
  ns <- readLines(system.file("NAMESPACE", package = "nprcgenekeepr"))
  expect_true("export(rankCombined)" %in% ns)
})

## rankCombined()'s help example (S1172, the BACKLOG item filed S1167; Mark's
## pick "Real analysis": reportGV() on the shipped 327 focal animals at 200
## iterations, then rankCombined()). Before S1172 the example ranked
## pedWithGenotypeReport$report, whose genome uniqueness is 0 for all 280
## animals, so the six rows it prints were a plain mean-kinship order.
## exampleLines() reads the source tree's man page and skips on an installed
## package; runExampleCode() puts back the seed the example sets (both in
## helper-pageText.R).
runRankCombinedExample <- function() {
  code <- exampleLines("rankCombined")
  expect_gt(length(code), 0L)
  env <- new.env(parent = globalenv())
  runExampleCode(code, env)
  env
}

## The rows the example prints: head() of its ranked report, `combined`.
printedRows <- function(env) {
  expect_s3_class(env$combined, "data.frame")
  head(env$combined)
}

test_that("the rows rankCombined()'s example prints hold more than one genome uniqueness", {
  shown <- printedRows(runRankCombinedExample())
  expect_gt(length(unique(shown$gu)), 1L)
})

test_that("the rows rankCombined()'s example prints are not a plain mean-kinship order", {
  shown <- printedRows(runRankCombinedExample())
  expect_true(is.unsorted(shown$indivMeanKin))
})

test_that("rankCombined()'s example runs with no warning", {
  expect_no_warning(runRankCombinedExample())
})
