## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
library(testthat)
library(lubridate)
library(stringi)

qcPed <- nprcgenekeepr::qcPed
ped <- qcPed[, c("id", "sire", "dam", "sex", "birth", "exit")]
ped <- getPyramidAgeDist(ped)
test_that("getPyramidAgeDist classifies and ages animals correctly", {
  expect_equal(as.numeric(table(ped$status)[[1L]]), 46L)
  expect_true(ped$age[ped$id == "YIAD2N"] > 19.0 &
    ped$age[ped$id == "YIAD2N"] < 20.0)
})
ped <- getPyramidAgeDist()
test_that("getPyramidAgeDist gets qcPed by default", {
  expect_equal(as.numeric(table(ped$status)[[1L]]), 46L)
  expect_true(ped$age[ped$id == "YIAD2N"] > 19.0 &
    ped$age[ped$id == "YIAD2N"] < 20.0)
})
ped <- qcPed[, c("id", "sire", "dam", "sex", "birth", "exit")]
charDatePed <- ped
charDatePed$birth <- format(charDatePed$birth, format = "%Y-%m-%d")
ped <- getPyramidAgeDist(charDatePed)
test_that("getPyramidAgeDist converts character based birth date", {
  expect_equal(as.numeric(table(ped$status)[[1L]]), 46L)
  expect_true(ped$age[ped$id == "YIAD2N"] > 19.0 &
    ped$age[ped$id == "YIAD2N"] < 20.0)
})
ped <- qcPed[, c("id", "sire", "dam", "sex", "birth", "exit")]
charDatePed <- ped
charDatePed$exit <- format(charDatePed$exit, format = "%Y-%m-%d")
charDatePed$exit[176L] <- "9999999999"
ped <- getPyramidAgeDist(charDatePed)
test_that(stri_c(
  "getPyramidAgeDist converts 9999999999 exit_date to NA and ",
  "makes status DECEASED"
), {
  expect_identical(ped$status[ped$id == charDatePed$id[176L]], "DECEASED")
  expect_true(is.na(ped$exit[ped$id == charDatePed$id[176L]]))
})
pedOne <- data.frame(
  id = c("s1", "d1", "s2", "d2", "o1", "o2", "o3", "o4"),
  sire = c(NA, NA, NA, NA, "s1", "s1", "s2", "s2"),
  dam = c(NA, NA, NA, NA, "d1", "d2", "d2", "d2"),
  sex = c("F", "M", "M", "F", "F", "F", "F", "M"),
  birth = mdy(
    paste0(
      sample(1L:12L, 8L, replace = TRUE), "-",
      sample(1L:28L, 8L, replace = TRUE), "-",
      sample(seq(0L, 15L, by = 3L), 8L, replace = TRUE) +
        2000L
    )
  ),
  stringsAsFactors = FALSE, check.names = FALSE
)
pedOne$exit <- pedOne$birth + days(5000L)
pedOne$age <- (now() - as.POSIXct(pedOne$birth)) / dyears(1L)

ped <- pedOne
ped$birth <- rep(TRUE, nrow(ped))
test_that("getPyramidAgeDist detect birth column of wrong type ", {
  expect_error(
    getPyramidAgeDist(ped),
    stri_c(
      "birth column must be of class 'Date', ",
      "'POSIXct', or 'character'"
    )
  )
})
ped <- pedOne
ped$exit <- rep(TRUE, nrow(ped))
test_that("getPyramidAgeDist detect exit column of wrong type ", {
  expect_error(
    getPyramidAgeDist(ped),
    stri_c(
      "exit_date column must be of class 'Date', ",
      "'POSIXct', or 'character'"
    )
  )
})

## S1186 (Mark's rulings D1 "Same rule as QC" and D2 "Yes, include it"):
## text birth and exit dates are read by convertDate(), as qcStudbook() reads
## them (YYYY-MM-DD or YYYYMMDD), a date it cannot read stops naming its row,
## and the status is set only after blank exit cells become missing. Before,
## anytime() turned an unreadable date into NA with no message, and a blank
## exit cell counted as an exit. textDatePed() holds the six columns as
## read.csv() reads them: text dates, blank cells where a date is missing.
datePed <- qcPed[, c("id", "sire", "dam", "sex", "birth", "exit")]
textDatePed <- function(dateFormat = "%Y-%m-%d") {
  ped <- datePed
  for (col in c("birth", "exit")) {
    ped[[col]] <- format(ped[[col]], format = dateFormat)
    ped[[col]][is.na(ped[[col]])] <- ""
  }
  ped
}

test_that("getPyramidAgeDist gives the same result for text and Date dates", {
  fromText <- getPyramidAgeDist(textDatePed())
  fromDates <- getPyramidAgeDist(datePed)
  cols <- c("id", "sire", "dam", "sex", "birth", "exit", "status")
  expect_identical(fromText[, cols], fromDates[, cols])
  expect_identical(sum(fromText$status == "ALIVE"), 46L)
  expect_equal(fromText$age, fromDates$age)
})

test_that("getPyramidAgeDist keeps animals with a blank text exit ALIVE", {
  ## Before S1186 every animal was DECEASED (0 of qcPed's 46 living ones
  ## ALIVE): the status was set while a blank exit was still "".
  ped <- datePed
  ped$exit <- format(ped$exit, format = "%Y-%m-%d")
  ped$exit[is.na(ped$exit)] <- ""
  expect_identical(sum(getPyramidAgeDist(ped)$status == "ALIVE"), 46L)
})

test_that("getPyramidAgeDist stops on a text birth it cannot read, naming the row", {
  ## Before S1186 the living animal GHH9LB was counted DECEASED, with no age.
  ped <- textDatePed()
  badRow <- which(ped$id == "GHH9LB")
  ped$birth[badRow] <- "13/45/1990"
  expect_error(
    getPyramidAgeDist(ped),
    paste0("Column 'birth' has invalid dates on row(s) ", badRow, "."),
    fixed = TRUE
  )
})

test_that("getPyramidAgeDist stops on a text exit it cannot read, naming the row", {
  ## Before S1186 81KHJN was aged to today (63.85 years), not to its exit
  ## (22.95 years).
  ped <- textDatePed()
  badRow <- which(ped$id == "81KHJN")
  ped$exit[badRow] <- "13/45/2010"
  expect_error(
    getPyramidAgeDist(ped),
    paste0("Column 'exit' has invalid dates on row(s) ", badRow, "."),
    fixed = TRUE
  )
})

test_that("getPyramidAgeDist stops on text births not in YYYY-MM-DD form", {
  ped <- datePed
  ped$birth <- format(ped$birth, format = "%m-%d-%Y")
  expect_error(
    getPyramidAgeDist(ped),
    "Column 'birth' has invalid dates on row(s) ",
    fixed = TRUE
  )
})
