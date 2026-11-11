## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Issue #138, slice 1: makeColonyOverview() on the two shipped colonies gives
## the counts the design measured (docs/planning/colony-overview-design.md
## section 4, recounted from the raw files S1153). Each colony goes through
## qcStudbook(minSireAge = 0, minDamAge = 0), as the design's measurements
## did, so the pedigree holds the generated unknown-parent stand-ins the
## Diagram tab gets with Display Unknown IDs on.
##
## Issue #138, slice 2: getMaternalLinePedigree() on every drawn line of both
## colonies gives the drawing sizes the design measured (section 4,
## recounted S1154), and the two largest lines of each draw with Direct
## edges. The Diagram tab draws Rectilinear only up to 400 animals, and
## these four are over it (Rectilinear warns of edge collisions on them).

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

## Each drawn line's rows from getMaternalLinePedigree(), named by line.
.lineDrawings <- function(ped, overview) {
  stats::setNames(
    lapply(overview$lines$line,
           function(l) getMaternalLinePedigree(ped, l)),
    overview$lines$line
  )
}

## Checks that hold for every drawn line: its rows hold exactly the line's
## animals plus sires of those animals, and every parent named is a row.
.expectDrawingsConsistent <- function(ped, overview, drawings) {
  lineOf <- function(ids) {
    overview$animals$line[match(ids, overview$animals$id)]
  }
  for (l in names(drawings)) {
    rows <- drawings[[l]]
    members <- overview$animals$id[which(overview$animals$line == l)]
    others <- rows$id[!(rows$id %in% members)]
    expect_identical(sum(lineOf(rows$id) == l, na.rm = TRUE),
                     overview$lines$animals[overview$lines$line == l])
    expect_true(all(members %in% rows$id))
    expect_true(all(others %in% ped$sire[ped$id %in% members]))
    expect_true(all(stats::na.omit(c(rows$sire, rows$dam)) %in% rows$id))
  }
}

## The drawing sizes pinned for one colony.
.expectDrawingSizes <- function(drawings, largest, median) {
  sizes <- vapply(drawings, nrow, integer(1L))
  expect_length(sizes, 28L)
  expect_identical(sort(sizes, decreasing = TRUE)[1L:2L], largest)
  expect_identical(stats::median(sizes), median)
  expect_identical(sum(sizes > 400L), 2L)
  expect_identical(sum(sizes > 750L), 0L)
}

## The two largest drawings go through the diagram's two calls, Direct edges.
.expectDrawsDirect <- function(drawings, lines) {
  for (l in lines) {
    expect_no_warning(
      layout <- makePedigreeMatingLayout(drawings[[l]], edgeStyle = "direct")
    )
    expect_no_warning(
      widget <- drawPedigreeDiagram(layout, edgeStyle = "direct")
    )
    expect_s3_class(widget, "visNetwork")
    expect_true(all(drawings[[l]]$id %in% widget$x$nodes$id))
  }
}

.jmacColony <- function() {
  path <- jmacExamplePath()
  if (path == "") {
    return(NULL)
  }
  .qcColony(utils::read.csv(path, na.strings = c("", "NA"),
                            stringsAsFactors = FALSE))
}

test_that(
  "getMaternalLinePedigree() gives the design's drawing sizes on the example
   colony: largest 423, median 68, 2 over 400, none over 750", {
  ped <- .qcColony(nprcgenekeepr::examplePedigree)
  overview <- makeColonyOverview(ped)
  drawings <- .lineDrawings(ped, overview)
  .expectDrawingsConsistent(ped, overview, drawings)
  ## VE6WXY is the line with the most animals (226); VXTG4H's sires add more.
  .expectDrawingSizes(drawings, largest = c(VXTG4H = 423L, VE6WXY = 422L),
                      median = 68)
})

test_that(
  "getMaternalLinePedigree() gives the design's drawing sizes on the jmac
   colony: largest 473, median 70, 2 over 400, none over 750", {
  ped <- .jmacColony()
  skip_if(is.null(ped), "the jmac example pedigree is not installed")
  overview <- makeColonyOverview(ped)
  drawings <- .lineDrawings(ped, overview)
  .expectDrawingsConsistent(ped, overview, drawings)
  .expectDrawingSizes(drawings, largest = c(LY72I0 = 473L, `03GU1U` = 456L),
                      median = 70)
})

test_that(
  "the example colony's two largest line drawings go through
   makePedigreeMatingLayout() and drawPedigreeDiagram() with Direct edges,
   without a warning", {
  ped <- .qcColony(nprcgenekeepr::examplePedigree)
  drawings <- .lineDrawings(ped, makeColonyOverview(ped))
  .expectDrawsDirect(drawings, c("VXTG4H", "VE6WXY"))
})

test_that(
  "the jmac colony's two largest line drawings go through
   makePedigreeMatingLayout() and drawPedigreeDiagram() with Direct edges,
   without a warning", {
  ped <- .jmacColony()
  skip_if(is.null(ped), "the jmac example pedigree is not installed")
  drawings <- .lineDrawings(ped, makeColonyOverview(ped))
  .expectDrawsDirect(drawings, c("LY72I0", "03GU1U"))
})
