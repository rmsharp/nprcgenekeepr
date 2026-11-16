## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## rankCombined() gives a script the Genetic Value tab's default "Combined
## (kinship - uniqueness)" order (S1167: the BACKLOG item filed S1164; Mark
## picked the form and name "rankCombined()" at the scope question and the
## RED plan as proposed). Its contract is the tab's own code before S1167
## (R/modGeneticValue.R:386-393 at 574a0478a): rank(indivMeanKin - gu), the
## animals reportGV() rates "Undetermined" moved last, then the rank
## renumbered 1 to n. Every expected order below was derived by hand and
## checked against that code before RED: equal scores keep their incoming
## order, and a missing mean kinship or genome uniqueness places the animal
## after every scored animal but before the Undetermined ones.
library(testthat)

combinedInput <- function() {
  ## Scores (indivMeanKin - gu): A -9.98, B -49.99, C 0.03, D -19.99, E -29.98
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

test_that("rankCombined orders by mean kinship minus genome uniqueness, smallest first, ranked 1 to n", {
  input <- combinedInput()
  input$value[4L] <- "High Value"
  result <- rankCombined(input)
  expect_s3_class(result, "data.frame")
  expect_identical(result$id, c("B", "E", "D", "A", "C"))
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
  expect_identical(result$id, c("B", "E", "D", "A", "C"))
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
## and equal scores in the order reportGV() left them. These rules fix the
## whole order, so two reports cover it: qcPed's has Undetermined founders but
## a genome uniqueness of 0 for all 280 animals (so it cannot see the sign of
## gu), and the tutorial's focal animals' has uniqueness from 0 to 77.5 at 20
## iterations but no founder (measured S1167; 0.22 s).
expectCombinedOrder <- function(report) {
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
    score <- result$indivMeanKin[block] - result$gu[block]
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

test_that("rankCombined orders a real report whose genome uniqueness varies by mean kinship minus uniqueness", {
  ped <- nprcgenekeepr::examplePedigree
  focal <- ped$id[!(is.na(ped$sire) & is.na(ped$dam)) & is.na(ped$exit)]
  ped <- trimPedigree(focal, setPopulation(ped, focal))
  set.seed(1L)
  report <- reportGV(ped, guIter = 20L)$report
  expect_gt(length(unique(report$gu)), 1L)
  expectCombinedOrder(report)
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
## exampleLines() reads the source tree's man page (helper-pageText.R) and
## skips on an installed package; the seed the example sets is put back.
runRankCombinedExample <- function() {
  code <- exampleLines("rankCombined")
  expect_gt(length(code), 0L)
  env <- new.env(parent = globalenv())
  withr::with_preserve_seed(eval(parse(text = code), envir = env))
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
