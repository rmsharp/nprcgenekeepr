## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Issue #138, slice 2 (docs/planning/colony-overview-design.md section 5.4;
## Mark's S1154 ruling D6: a third exported function). getMaternalLinePedigree(
## ped, line) returns the rows a click on a maternal line draws: every animal
## of the line plus the sires of those animals that have a row in ped
## (generated unknown-parent stand-ins included), in ped's row order. A sire or
## dam not among the returned rows becomes NA, so the rows stand alone; every
## other column, gen included, is kept as it is. Lines are found as
## makeColonyOverview() finds them (section 5.1). The shipped colonies' sizes
## are pinned in test_colonyOverviewColonies.R.

## Fourteen rows. The gen values treat the absent ZZ and XX as unknown
## parents (findGeneration() on these rows warns about them instead).
##  - Line D1 (D1, D1a, D1b, D1a1, M1): D1's dam ZZ is not in the pedigree, so
##    D1 founds the line. D1a's sire is the stand-in U0002; D1b's sire is M2
##    of line E1; D1a1's sire is M1 of her own line; M1's sire is S3.
##  - Line E1 (E1, E1a, E1b, M2): E1's sire XX is not in the pedigree; M1
##    sired E1a and E1b; M2's sire is S4.
##  - S3 and S4: males with no parents, each the founder of a one-animal line.
##  - G1: dam the stand-in U0001, so G1 founds her own line; sire S3.
##  - U0001 and U0002: stand-ins, in no line.
.linePed <- function() {
  data.frame(
    id = c("D1", "D1a", "D1b", "D1a1", "M1", "E1", "E1a", "E1b", "M2",
           "S3", "S4", "G1", "U0001", "U0002"),
    sire = c(NA, "U0002", "M2", "M1", "S3", "XX", "M1", "M1", "S4",
             NA, NA, "S3", NA, NA),
    dam = c("ZZ", "D1", "D1", "D1a", "D1", NA, "E1", "E1", "E1",
            NA, NA, "U0001", NA, NA),
    sex = c("F", "F", "F", "F", "M", "F", "F", "F", "M",
            "M", "M", "F", "F", "M"),
    gen = c(0L, 1L, 2L, 2L, 1L, 0L, 2L, 2L, 1L,
            0L, 0L, 1L, 0L, 0L),
    birth = as.Date("2000-01-01") + 30L * (0L:13L),
    stringsAsFactors = FALSE
  )
}

## The rows of .linePed() for ids, in the pedigree's order, with the given
## sire and dam columns and fresh row names.
.lineRows <- function(ids, sire, dam) {
  ped <- .linePed()
  rows <- ped[ped$id %in% ids, ]
  rows$sire <- sire
  rows$dam <- dam
  rownames(rows) <- NULL
  rows
}

test_that(
  "getMaternalLinePedigree() returns the line's animals and their sires in
   the pedigree's order, setting parents not among them to NA", {
  ## The sires added are U0002 (a stand-in), M2 (line E1) and S3; M1 is a
  ## sire too but is already in the line. D1's dam ZZ is not in the pedigree
  ## and M2's parents S4 and E1 are not among the rows, so they become NA.
  expect_identical(
    getMaternalLinePedigree(.linePed(), "D1"),
    .lineRows(
      c("D1", "D1a", "D1b", "D1a1", "M1", "M2", "S3", "U0002"),
      sire = c(NA, "U0002", "M2", "M1", "S3", NA, NA, NA),
      dam = c(NA, "D1", "D1", "D1a", "D1", NA, NA, NA)
    )
  )
})

test_that(
  "getMaternalLinePedigree() adds a sire from another line once, without his
   own parents, and drops a sire not in the pedigree", {
  ## M1 (line D1) sired E1a and E1b: one row, his sire S3 and dam D1 set to
  ## NA. E1's sire XX has no row, so it is not added and becomes NA.
  expect_identical(
    getMaternalLinePedigree(.linePed(), "E1"),
    .lineRows(
      c("M1", "E1", "E1a", "E1b", "M2", "S4"),
      sire = c(NA, NA, "M1", "M1", "S4", NA),
      dam = c(NA, NA, "E1", "E1", "E1", NA)
    )
  )
})

test_that(
  "getMaternalLinePedigree() adds sires only, so a stand-in dam outside the
   line is left out and set to NA", {
  expect_identical(
    getMaternalLinePedigree(.linePed(), "G1"),
    .lineRows(c("S3", "G1"), sire = c(NA, "S3"), dam = rep(NA_character_, 2L))
  )
})

test_that(
  "getMaternalLinePedigree() returns a one-animal line founded by a male with
   no parents as its one row", {
  expect_identical(
    getMaternalLinePedigree(.linePed(), "S3"),
    .lineRows("S3", sire = NA_character_, dam = NA_character_)
  )
})

test_that(
  "getMaternalLinePedigree() keeps every column but sire and dam as it is,
   gen included, and numbers the rows afresh", {
  ped <- .linePed()
  rows <- getMaternalLinePedigree(ped, "D1")
  expect_named(rows, names(ped))
  kept <- match(rows$id, ped$id)
  ## M2 keeps gen 1 though both his parents are now NA, as the focal trim
  ## keeps gen.
  expect_identical(rows$gen, ped$gen[kept])
  expect_identical(rows$sex, ped$sex[kept])
  expect_identical(rows$birth, ped$birth[kept])
  expect_identical(rownames(rows), as.character(seq_len(nrow(rows))))
})

test_that(
  "getMaternalLinePedigree() reads factor id, sire and dam columns and a
   factor line as text, keeping the columns factors", {
  ped <- .linePed()
  factorPed <- ped
  for (col in c("id", "sire", "dam", "sex")) {
    factorPed[[col]] <- factor(ped[[col]])
  }
  rows <- getMaternalLinePedigree(factorPed, "D1")
  expected <- getMaternalLinePedigree(ped, "D1")
  expect_s3_class(rows$id, "factor")
  expect_s3_class(rows$sire, "factor")
  expect_s3_class(rows$dam, "factor")
  expect_identical(as.character(rows$id), expected$id)
  expect_identical(as.character(rows$sire), expected$sire)
  expect_identical(as.character(rows$dam), expected$dam)
  expect_identical(getMaternalLinePedigree(ped, factor("D1")), expected)
})

test_that(
  "getMaternalLinePedigree() takes qcStudbook()'s placeholder column over the
   id's shape when telling stand-ins from real animals", {
  ## U1234 has a stand-in's shape. Marked FALSE in a placeholder column it is
  ## a real dam whose line holds her two daughters; with no such column it is
  ## a stand-in and founds no line.
  ped <- data.frame(id = c("U1234", "K1", "K2"), sire = NA_character_,
                    dam = c(NA, "U1234", "U1234"), sex = "F",
                    gen = c(0L, 1L, 1L), stringsAsFactors = FALSE)
  expect_error(getMaternalLinePedigree(ped, "U1234"),
               "'U1234' is a generated unknown-parent id", fixed = TRUE)

  ped$placeholder <- c(FALSE, NA, NA)
  expect_identical(getMaternalLinePedigree(ped, "U1234"), ped)
})

test_that(
  "getMaternalLinePedigree()'s rows stand alone: findGeneration() places
   every row without a warning", {
  ## On the whole of .linePed() it warns, since ZZ and XX have no row.
  expect_warning(
    findGeneration(.linePed()$id, .linePed()$sire, .linePed()$dam),
    "could not be assigned a generation", fixed = TRUE
  )
  for (line in c("D1", "E1", "G1", "S3")) {
    rows <- getMaternalLinePedigree(.linePed(), line)
    expect_no_warning(gen <- findGeneration(rows$id, rows$sire, rows$dam))
    expect_false(anyNA(gen))
  }
})

test_that(
  "getMaternalLinePedigree()'s rows draw with makePedigreeMatingLayout() and
   drawPedigreeDiagram() without a warning", {
  for (line in c("D1", "E1")) {
    rows <- getMaternalLinePedigree(.linePed(), line)
    expect_no_warning(layout <- makePedigreeMatingLayout(rows))
    expect_no_warning(widget <- drawPedigreeDiagram(layout))
    expect_s3_class(widget, "visNetwork")
    ## The layout adds nodes of its own (matings, repeated animals).
    expect_true(all(rows$id %in% widget$x$nodes$id))
  }
})

test_that("getMaternalLinePedigree() stops when ped is not a data frame", {
  message <- paste0("getMaternalLinePedigree() requires 'ped' to be a data ",
                    "frame with id, sire and dam columns.")
  expect_error(getMaternalLinePedigree("ped", "D1"), message, fixed = TRUE)
  expect_error(getMaternalLinePedigree(NULL, "D1"), message, fixed = TRUE)
  expect_error(getMaternalLinePedigree(list(id = "D1", sire = NA, dam = NA),
                                       "D1"),
               message, fixed = TRUE)
  expect_error(
    getMaternalLinePedigree(matrix("D1", 1L, 3L,
                                   dimnames = list(NULL,
                                                   c("id", "sire", "dam"))),
                            "D1"),
    message, fixed = TRUE
  )
})

test_that(
  "getMaternalLinePedigree() stops naming the id, sire or dam column
   missing", {
  expect_error(getMaternalLinePedigree(data.frame(id = "A", sire = NA), "A"),
               "missing: dam", fixed = TRUE)
  expect_error(getMaternalLinePedigree(data.frame(id = "A"), "A"),
               "missing: sire, dam", fixed = TRUE)
  expect_error(getMaternalLinePedigree(data.frame(sire = NA, dam = NA), "A"),
               "missing: id", fixed = TRUE)
})

test_that("getMaternalLinePedigree() stops unless line is one id", {
  ped <- .linePed()
  message <- "getMaternalLinePedigree() requires 'line' to be one id."
  for (bad in list(NA_character_, c("D1", "E1"), 1L, character(), NULL,
                   TRUE, list("D1"), factor(NA))) {
    expect_error(getMaternalLinePedigree(ped, bad), message, fixed = TRUE)
  }
})

test_that(
  "getMaternalLinePedigree() stops when line is not in the pedigree, saying
   so", {
  ped <- .linePed()
  message <- paste0("getMaternalLinePedigree() requires 'line' to be the id ",
                    "of a founding dam in 'ped': ")
  ## ZZ and XX are named as parents but have no row.
  for (absent in c("QQ", "ZZ", "XX", "")) {
    expect_error(getMaternalLinePedigree(ped, absent),
                 paste0(message, "'", absent, "' is not in 'ped'."),
                 fixed = TRUE)
  }
  noRows <- ped[0L, ]
  expect_error(getMaternalLinePedigree(noRows, "D1"),
               paste0(message, "'D1' is not in 'ped'."), fixed = TRUE)
})

test_that(
  "getMaternalLinePedigree() stops when line is a stand-in, which founds no
   line", {
  expect_error(
    getMaternalLinePedigree(.linePed(), "U0001"),
    paste0("getMaternalLinePedigree() requires 'line' to be the id of a ",
           "founding dam in 'ped': 'U0001' is a generated unknown-parent id."),
    fixed = TRUE
  )
})

test_that(
  "getMaternalLinePedigree() stops when line is an animal in another's line,
   naming that line", {
  message <- paste0("getMaternalLinePedigree() requires 'line' to be the id ",
                    "of a founding dam in 'ped': ")
  expect_error(getMaternalLinePedigree(.linePed(), "D1a"),
               paste0(message, "'D1a' is in the maternal line of 'D1'."),
               fixed = TRUE)
  ## D1a1's dam is D1a, whose dam is D1: the line is D1's, not D1a's.
  expect_error(getMaternalLinePedigree(.linePed(), "D1a1"),
               paste0(message, "'D1a1' is in the maternal line of 'D1'."),
               fixed = TRUE)
  expect_error(getMaternalLinePedigree(.linePed(), "M2"),
               paste0(message, "'M2' is in the maternal line of 'E1'."),
               fixed = TRUE)
})

test_that(
  "getMaternalLinePedigree() stops on a loop in the dams, naming itself and
   an animal in the loop", {
  ## C's dam is A, A's dam is B and B's dam is A.
  ped <- data.frame(id = c("C", "A", "B"), sire = NA,
                    dam = c("A", "B", "A"), stringsAsFactors = FALSE)
  message <- tryCatch(getMaternalLinePedigree(ped, "A"),
                      error = function(e) conditionMessage(e))
  expect_true(startsWith(message,
                         "getMaternalLinePedigree() found a loop in the dams"))
  expect_match(message, "own maternal ancestor", fixed = TRUE)
  expect_true(grepl("\\bA\\b", message) || grepl("\\bB\\b", message))
})
