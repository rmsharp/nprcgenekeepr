## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Issue #138, slice 1: makeColonyOverview() on the two shipped colonies gives
## the counts the design measured (docs/planning/colony-overview-design.md
## section 4, recounted from the raw files S1153). Each colony goes through
## qcStudbook(minSireAge = 0, minDamAge = 0), as the design's measurements
## did, so the pedigree holds the generated unknown-parent stand-ins the
## Diagram tab gets with Display Unknown IDs on.

.qcColony <- function(ped) {
  suppressWarnings(suppressMessages(
    qcStudbook(ped, minSireAge = 0, minDamAge = 0)
  ))
}

## Checks that hold for any overview: lines in radix order, each link's
## line1 sorting before its line2, young adding up, links only between drawn
## lines, and linkedLines counting each line's links.
.expectOverviewConsistent <- function(overview) {
  lines <- overview$lines$line
  links <- overview$links
  expect_identical(lines, sort(lines, method = "radix"))
  expect_true(all(links$line1 != links$line2))
  expect_identical(
    links$line1,
    vapply(seq_len(nrow(links)), function(i) {
      sort(c(links$line1[[i]], links$line2[[i]]), method = "radix")[[1L]]
    }, character(1L))
  )
  expect_identical(links$young, links$young1in2 + links$young2in1)
  expect_true(all(c(links$line1, links$line2) %in% lines))
  expect_identical(
    overview$lines$linkedLines,
    vapply(lines, function(l) sum(links$line1 == l | links$line2 == l),
           integer(1L), USE.NAMES = FALSE)
  )
}

## The figures pinned for one colony.
.expectColonyCounts <- function(overview, rows, real, lines, animals, living,
                                grey, unlinked, mostLinked, links, links5,
                                links10, young, largest, largestAnimals,
                                smallerLines) {
  expect_identical(nrow(overview$animals), rows)
  expect_identical(sum(!is.na(overview$animals$line)), real)
  expect_identical(nrow(overview$lines), lines)
  expect_identical(sum(overview$lines$animals), animals)
  expect_identical(sum(overview$lines$living), living)
  expect_identical(sum(overview$lines$living == 0L), grey)
  expect_identical(sum(overview$lines$linkedLines == 0L), unlinked)
  expect_identical(max(overview$lines$linkedLines), mostLinked)
  expect_identical(nrow(overview$links), links)
  expect_identical(sum(overview$links$young >= 5L), links5)
  expect_identical(sum(overview$links$young >= 10L), links10)
  expect_identical(sum(overview$links$young), young)
  expect_identical(
    overview$lines$line[[which.max(overview$lines$animals)]], largest
  )
  expect_identical(max(overview$lines$animals), largestAnimals)
  expect_identical(overview$smallerLines, smallerLines)
}

test_that(
  "makeColonyOverview() gives the design's counts on the example colony:
   28 lines, 115 links, 9 grey lines", {
  ped <- .qcColony(nprcgenekeepr::examplePedigree)
  expect_identical(nrow(ped), 3694L)
  overview <- makeColonyOverview(ped)
  .expectOverviewConsistent(overview)
  .expectColonyCounts(
    overview, rows = 3694L, real = 2322L, lines = 28L, animals = 2028L,
    living = 328L, grey = 9L, unlinked = 8L, mostLinked = 17L, links = 115L,
    links5 = 42L, links10 = 21L, young = 617L, largest = "VE6WXY",
    largestAnimals = 226L,
    smallerLines = data.frame(lines = 270L, animals = 294L,
                              noRelatives = 255L, living = 4L)
  )
})

test_that(
  "makeColonyOverview() gives the design's counts on the jmac colony:
   28 lines, 126 links, 10 grey lines", {
  path <- jmacExamplePath()
  skip_if(path == "", "the jmac example pedigree is not installed")
  raw <- utils::read.csv(path, na.strings = c("", "NA"),
                         stringsAsFactors = FALSE)
  ped <- .qcColony(raw)
  expect_identical(nrow(ped), 4055L)
  overview <- makeColonyOverview(ped)
  .expectOverviewConsistent(overview)
  .expectColonyCounts(
    overview, rows = 4055L, real = 2592L, lines = 28L, animals = 2278L,
    living = 338L, grey = 10L, unlinked = 8L, mostLinked = 17L, links = 126L,
    links5 = 54L, links10 = 28L, young = 771L, largest = "LY72I0",
    largestAnimals = 255L,
    smallerLines = data.frame(lines = 288L, animals = 314L,
                              noRelatives = 270L, living = 1L)
  )
})
