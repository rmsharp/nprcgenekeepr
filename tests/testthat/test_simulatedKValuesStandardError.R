## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## S1191 (Mark's scope pick "Function column + vignette"): the simulatedKValues
## vignette shows the standard error of each pair's mean kinship, the `se`
## column of summarizeKinshipValues() (sd / sqrt(n)). Its comparison tables
## carry both runs' standard errors for the same pair, so a reader can tell a
## gap between two runs' means from simulation noise.
##
## The vignette sits outside an installed package, so each block skips there
## and runs from the source tree (sourceLines(), helper-pageText.R).

simulatedKValuesLines <- function() {
  sourceLines("vignettes", "simulatedKValues.Rmd")
}

## Made-up summaries shaped as summarizeKinshipValues() returns them. The two
## runs list their pairs in different orders, so a table that matched rows by
## position instead of by pair would show the wrong standard errors.
madeUpStats <- function(id1, id2, se) {
  data.frame(
    id_1 = id1, id_2 = id2, min = 0, secondQuartile = 0,
    mean = seq_along(se) / 10, median = 0, thirdQuartile = 0.25, max = 0.25,
    sd = 3 * se, se = se
  )
}
shortRun <- madeUpStats(c("A", "A", "B"), c("B", "C", "C"),
                        c(0.01, 0.02, 0.03))
longRun <- madeUpStats(c("B", "A", "A"), c("C", "B", "C"),
                       c(0.003, 0.001, 0.002))
shortSE <- c("A B" = 0.01, "A C" = 0.02, "B C" = 0.03)
longSE <- c("A B" = 0.001, "A C" = 0.002, "B C" = 0.003)

## Runs the vignette chunk `label` on the made-up runs, the short one under the
## name `shortName`, with kable() replaced by a stand-in that keeps the table
## and the digits it is given. NULL when the vignette has no such chunk.
comparisonTable <- function(label, shortName) {
  code <- chunkCode(simulatedKValuesLines(), label)
  if (is.null(code)) return(NULL)
  kept <- new.env()
  env <- new.env(parent = globalenv())
  assign(shortName, shortRun, envir = env)
  env$stats_500 <- longRun
  env$stri_c <- stringi::stri_c
  env$kable <- function(x, ..., digits = NULL) {
    kept$table <- x
    kept$digits <- digits
    x
  }
  env$kable_styling <- function(kable_input, ...) kable_input
  eval(parse(text = code), envir = env)
  list(table = kept$table, digits = kept$digits)
}

test_that("each simulatedKValues comparison table shows both runs' standard
           errors for the same pair", {
  chunks <- c("comparison-10-500" = "stats_10", "comparison-100-500" = "stats_100")
  for (label in names(chunks)) {
    shown <- comparisonTable(label, chunks[[label]])
    expect_false(is.null(shown), info = label)
    table <- shown$table
    expect_true(all(c("seKin_short", "seKin_long") %in% names(table)),
                info = label)
    pair <- paste(table[["id_1"]], table[["id_2"]])
    expect_setequal(pair, names(shortSE))
    expect_equal(table[["seKin_short"]], unname(shortSE[pair]), info = label)
    expect_equal(table[["seKin_long"]], unname(longSE[pair]), info = label)
    ## kable() takes one digits entry per column
    expect_length(shown$digits, ncol(table))
  }
})

test_that("simulatedKValues's text names the standard error of the mean
           kinship", {
  prose <- paste(proseLinesOf(simulatedKValuesLines()), collapse = " ")
  expect_true(grepl("standard error", prose, ignore.case = TRUE))
})
