## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Issue #138, slice 1 (docs/planning/colony-overview-design.md sections 5.1
## and 5.2). makeColonyOverview(ped, minLineSize) puts each real animal in a
## maternal line: its dams followed back to the earliest real dam, the
## founding dam, who names the line. Lines of minLineSize or more animals are
## drawn; for them it counts animals, living animals and the links between
## lines (one line's sires fathering young in another). The rest are counted
## together as the smaller lines. Generated unknown-parent stand-ins belong to
## no line and are counted nowhere. The shipped colonies' counts are pinned in
## test_colonyOverviewColonies.R.

## Nineteen rows. With minLineSize = 3 three lines are drawn:
##  - D1 (5 animals, 3 living): D1, her daughters D1a and D1b, her son M1 and
##    her granddaughter D1a1;
##  - E1 (4 animals, 2 living): E1, her daughters E1a and E1b and her son M2;
##  - b1 (3 animals, none living): b1 and her daughters b1x and b1y.
## M1 (line D1) sired E1a and E1b (line E1) and D1a1 (his own line); M2
## (line E1) sired D1b (line D1) and S2 (a smaller line). So D1 and E1 share
## one link of 3 young: 2 in E1 by D1's sires and 1 in D1 by E1's sires.
## The five smaller lines are one animal each: S1 (no parent, no offspring,
## living), S2 (sire M2, no dam), S3 (no parents, the sire of M2 and G1), G1
## (dam the stand-in U0001, sire S3, living) and H1 (dam ZZ, who is not in
## the pedigree). U0001 and U0002 are stand-ins; U0002 is D1a's sire, so it
## makes no link. E1's sire XX is not in the pedigree.
.overviewPed <- function() {
  data.frame(
    id = c("D1", "D1a", "D1b", "D1a1", "M1", "E1", "E1a", "E1b", "M2",
           "b1", "b1x", "b1y", "S1", "S2", "S3", "G1", "H1",
           "U0001", "U0002"),
    sire = c(NA, "U0002", "M2", "M1", NA, "XX", "M1", "M1", "S3",
             NA, NA, NA, NA, "M2", NA, "S3", NA,
             NA, NA),
    dam = c(NA, "D1", "D1", "D1a", "D1", NA, "E1", "E1", "E1",
            NA, "b1", "b1", NA, NA, NA, "U0001", "ZZ",
            NA, NA),
    status = c("DECEASED", "ALIVE", "ALIVE", "ALIVE", "DECEASED",
               "DECEASED", "ALIVE", "DECEASED", "ALIVE",
               "DECEASED", "DECEASED", "DECEASED",
               "ALIVE", "DECEASED", "DECEASED", "ALIVE", "DECEASED",
               "UNKNOWN", "UNKNOWN"),
    stringsAsFactors = FALSE
  )
}

## Each row's line in .overviewPed(): the stand-ins have none.
.overviewPedLines <- c(rep("D1", 5L), rep("E1", 4L), rep("b1", 3L),
                       "S1", "S2", "S3", "G1", "H1", NA, NA)

.noLines <- function() {
  data.frame(line = character(), animals = integer(), living = integer(),
             linkedLines = integer(), stringsAsFactors = FALSE)
}

.noLinks <- function() {
  data.frame(line1 = character(), line2 = character(), young = integer(),
             young1in2 = integer(), young2in1 = integer(),
             stringsAsFactors = FALSE)
}

.smaller <- function(lines, animals, noRelatives, living) {
  data.frame(lines = lines, animals = animals, noRelatives = noRelatives,
             living = living)
}

test_that(
  "makeColonyOverview() returns the lines, links, animals, smaller lines and
   minLineSize, in that order", {
  overview <- makeColonyOverview(.overviewPed(), minLineSize = 3L)
  expect_type(overview, "list")
  expect_named(overview, c("lines", "links", "animals", "smallerLines",
                           "minLineSize"))
  expect_identical(overview$minLineSize, 3L)
})

test_that(
  "makeColonyOverview() gives one row per drawn line, sorted by founding dam
   id without regard to the locale (D1, E1, then b1)", {
  overview <- makeColonyOverview(.overviewPed(), minLineSize = 3L)
  ## A locale sort would put b1 first; the radix order puts capitals first.
  expect_identical(
    overview$lines,
    data.frame(line = c("D1", "E1", "b1"), animals = c(5L, 4L, 3L),
               living = c(3L, 2L, 0L), linkedLines = c(1L, 1L, 0L),
               stringsAsFactors = FALSE)
  )
})

test_that(
  "makeColonyOverview() links two lines when one line's sires fathered young
   in the other, counting each direction", {
  overview <- makeColonyOverview(.overviewPed(), minLineSize = 3L)
  ## M1 (D1) sired E1a and E1b; M2 (E1) sired D1b. M1's son D1a1 is in his
  ## own line, D1a's sire is a stand-in, M2's sire S3 and S2 are in smaller
  ## lines, and E1's sire XX is not in the pedigree: none of those links.
  expect_identical(
    overview$links,
    data.frame(line1 = "D1", line2 = "E1", young = 3L, young1in2 = 2L,
               young2in1 = 1L, stringsAsFactors = FALSE)
  )
})

test_that(
  "makeColonyOverview() gives every pedigree row its line, in the pedigree's
   order, and none to a stand-in", {
  ped <- .overviewPed()
  overview <- makeColonyOverview(ped, minLineSize = 3L)
  expect_identical(
    overview$animals,
    data.frame(id = ped$id, line = .overviewPedLines,
               stringsAsFactors = FALSE)
  )
})

test_that(
  "makeColonyOverview() counts the smaller lines, their animals, those with no
   recorded parent or offspring, and the living", {
  overview <- makeColonyOverview(.overviewPed(), minLineSize = 3L)
  ## S1 alone has no recorded parent and no offspring: a stand-in parent is
  ## not a recorded one (G1 has the real sire S3), and H1's dam ZZ is
  ## recorded though not in the pedigree.
  expect_identical(overview$smallerLines, .smaller(5L, 5L, 1L, 2L))
})

test_that(
  "makeColonyOverview() draws a line of exactly minLineSize animals and none
   smaller, and links only drawn lines", {
  four <- makeColonyOverview(.overviewPed(), minLineSize = 4L)
  expect_identical(four$lines$line, c("D1", "E1"))
  expect_identical(four$lines$linkedLines, c(1L, 1L))
  expect_identical(four$smallerLines, .smaller(6L, 8L, 1L, 2L))

  five <- makeColonyOverview(.overviewPed(), minLineSize = 5L)
  expect_identical(five$lines$line, "D1")
  ## E1 is a smaller line now, so D1's young by E1's sire make no link.
  expect_identical(five$lines$linkedLines, 0L)
  expect_identical(five$links, .noLinks())
})

test_that(
  "makeColonyOverview() returns no drawn line, and no link, when no line
   reaches minLineSize (10 by default)", {
  ped <- .overviewPed()
  overview <- makeColonyOverview(ped)
  expect_identical(overview$minLineSize, 10L)
  expect_identical(overview$lines, .noLines())
  expect_identical(overview$links, .noLinks())
  expect_identical(overview$animals$line, .overviewPedLines)
  expect_identical(overview$smallerLines, .smaller(8L, 17L, 1L, 7L))
})

test_that("makeColonyOverview() takes minLineSize as a whole double too", {
  expect_identical(makeColonyOverview(.overviewPed(), minLineSize = 3),
                   makeColonyOverview(.overviewPed(), minLineSize = 3L))
})

test_that(
  "makeColonyOverview() puts the line that sorts first by radix in line1", {
  ## Line B's son Bm sired a1 in line a. A locale sort puts a first; the radix
  ## order puts B first, so B is line1 and the young are young1in2.
  ped <- data.frame(id = c("B", "Bm", "a", "a1"),
                    sire = c(NA, NA, NA, "Bm"),
                    dam = c(NA, "B", NA, "a"),
                    stringsAsFactors = FALSE)
  overview <- makeColonyOverview(ped, minLineSize = 2L)
  expect_identical(overview$lines$line, c("B", "a"))
  expect_identical(
    overview$links,
    data.frame(line1 = "B", line2 = "a", young = 1L, young1in2 = 1L,
               young2in1 = 0L, stringsAsFactors = FALSE)
  )
})

test_that(
  "makeColonyOverview() reads factor id, sire, dam and status columns as
   text", {
  ped <- .overviewPed()
  factorPed <- ped
  for (col in c("id", "sire", "dam", "status")) {
    factorPed[[col]] <- factor(ped[[col]])
  }
  expect_identical(makeColonyOverview(factorPed, minLineSize = 3L),
                   makeColonyOverview(ped, minLineSize = 3L))
})

test_that(
  "makeColonyOverview() counts the living by exit date when there is no
   status column, never counting a stand-in", {
  ped <- .overviewPed()
  living <- ped$status == "ALIVE"
  ped$status <- NULL
  ## The stand-ins have no exit date, as qcStudbook() leaves them, so they
  ## read as living; they are in no line and must not be counted.
  ped$exit <- as.Date(ifelse(living | startsWith(ped$id, "U000"), NA,
                             "2020-01-01"))
  overview <- makeColonyOverview(ped, minLineSize = 3L)
  expect_identical(overview$lines$living, c(3L, 2L, 0L))
  expect_identical(overview$smallerLines, .smaller(5L, 5L, 1L, 2L))
})

test_that(
  "makeColonyOverview() counts every real animal as living when there is
   neither a status nor an exit column", {
  ped <- .overviewPed()
  ped$status <- NULL
  overview <- makeColonyOverview(ped, minLineSize = 3L)
  expect_identical(overview$lines$living, c(5L, 4L, 3L))
  expect_identical(overview$smallerLines, .smaller(5L, 5L, 1L, 5L))
})

test_that(
  "makeColonyOverview() takes qcStudbook()'s placeholder column over the id's
   shape when telling stand-ins from real animals", {
  ## U1234 has a stand-in's shape. Marked FALSE in a placeholder column it is
  ## a real dam whose line holds her two daughters; with no such column it is
  ## a stand-in, and each daughter founds her own line.
  ped <- data.frame(id = c("U1234", "K1", "K2"), sire = NA,
                    dam = c(NA, "U1234", "U1234"),
                    stringsAsFactors = FALSE)
  shape <- makeColonyOverview(ped, minLineSize = 1L)
  expect_identical(shape$lines$line, c("K1", "K2"))
  expect_identical(shape$animals$line, c(NA, "K1", "K2"))

  ped$placeholder <- c(FALSE, NA, NA)
  marked <- makeColonyOverview(ped, minLineSize = 1L)
  expect_identical(marked$lines$line, "U1234")
  expect_identical(marked$lines$animals, 3L)
  expect_identical(marked$animals$line, rep("U1234", 3L))
})

test_that("makeColonyOverview() returns empty tables for a pedigree with no rows", {
  ped <- data.frame(id = character(), sire = character(), dam = character(),
                    stringsAsFactors = FALSE)
  overview <- makeColonyOverview(ped)
  expect_identical(overview$lines, .noLines())
  expect_identical(overview$links, .noLinks())
  expect_identical(overview$animals,
                   data.frame(id = character(), line = character(),
                              stringsAsFactors = FALSE))
  expect_identical(overview$smallerLines, .smaller(0L, 0L, 0L, 0L))
})

test_that(
  "makeColonyOverview() stops on a loop in the dams, naming an animal in the
   loop", {
  ## C's dam is A, A's dam is B and B's dam is A: A and B are in the loop, C
  ## only leads into it.
  ped <- data.frame(id = c("C", "A", "B"), sire = NA,
                    dam = c("A", "B", "A"), stringsAsFactors = FALSE)
  message <- tryCatch(makeColonyOverview(ped),
                      error = function(e) conditionMessage(e))
  expect_match(message, "own maternal ancestor", fixed = TRUE)
  expect_true(grepl("\\bA\\b", message) || grepl("\\bB\\b", message))
  expect_false(grepl("\\bC\\b", message))

  self <- data.frame(id = "A", sire = NA, dam = "A",
                     stringsAsFactors = FALSE)
  expect_error(makeColonyOverview(self), "\\bA\\b.*own maternal ancestor")
})

test_that("makeColonyOverview() stops when ped is not a data frame", {
  message <- "requires 'ped' to be a data frame"
  expect_error(makeColonyOverview("ped"), message, fixed = TRUE)
  expect_error(makeColonyOverview(NULL), message, fixed = TRUE)
  expect_error(makeColonyOverview(list(id = "A", sire = NA, dam = NA)),
               message, fixed = TRUE)
  expect_error(makeColonyOverview(matrix("A", 1L, 3L,
                                         dimnames = list(NULL, c("id", "sire",
                                                                 "dam")))),
               message, fixed = TRUE)
})

test_that("makeColonyOverview() stops naming the id, sire or dam column missing", {
  expect_error(makeColonyOverview(data.frame(id = "A", sire = NA)),
               "missing: dam", fixed = TRUE)
  expect_error(makeColonyOverview(data.frame(id = "A")),
               "missing: sire, dam", fixed = TRUE)
  expect_error(makeColonyOverview(data.frame(sire = NA, dam = NA)),
               "missing: id", fixed = TRUE)
})

test_that("makeColonyOverview() stops unless minLineSize is one whole number of at least 1", {
  ped <- .overviewPed()
  message <- "requires 'minLineSize' to be one whole number of at least 1"
  for (bad in list("10", c(5L, 10L), NA_integer_, NA_real_, 0L, -1, 2.5,
                   TRUE, NULL, Inf, integer())) {
    expect_error(makeColonyOverview(ped, minLineSize = bad), message,
                 fixed = TRUE)
  }
})
