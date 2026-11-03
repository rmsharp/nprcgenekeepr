## Tests for the Phase 2 drawing checks (docs/planning/standalone-pedigree-
## package-plan.md, Phase 2): read every drawn line of a pedigree drawing the
## way a reader does and compare the parents it shows with the pedigree.
## Need no comparator package. Run from the project root:
##   Rscript -e 'testthat::test_file(
##     "tools/pedigreeComparison/tests/test_drawingTrace.R")'
##
## A drawing is two tables: `symbols` (id, x, y, w, h: each drawn animal's
## centre, with y growing toward later generations, and its drawn width and
## height, 0 for a point) and `segments` (x0, y0, x1, y1, dashed: each drawn
## straight line). An animal drawn twice has two rows with the same id.

library(testthat) # nolint: undesirable_function_linter.

sourceComparisonScript("drawingTrace.R")

sym <- function(id, x, y, w = 0.0, h = 0.0) {
  data.frame(id = id, x = x, y = y, w = w, h = h, stringsAsFactors = FALSE)
}
seg <- function(x0, y0, x1, y1, dashed = FALSE) {
  data.frame(x0 = x0, y0 = y0, x1 = x1, y1 = y1, dashed = dashed)
}
parentsOf <- function(links, child) {
  sort(links$parents[links$child == child])
}

## kinship2's and Pedixplorer's geometry: boxes 0.4 wide and 0.2 tall whose
## top is at the row's y; the marriage line runs between the spouses' sides
## half a box down, a drop falls from its midpoint to the sibship bar, and
## each child's line rises from the top of its box to the bar.
boxW <- 0.4
boxH <- 0.2
box <- function(id, x, top) sym(id, x, top + boxH / 2.0, boxW, boxH)
oneFamilyBoxes <- function() {
  list(
    symbols = rbind(
      box("A", 0.0, 1.0), box("B", 1.0, 1.0),
      box("C", 0.0, 2.0), box("D", 1.0, 2.0)
    ),
    segments = rbind(
      seg(0.2, 1.1, 0.8, 1.1), # marriage line, A's side to B's side
      seg(0.5, 1.75, 0.5, 1.1), # drop to the marriage line's midpoint
      seg(0.0, 1.75, 1.0, 1.75), # sibship bar
      seg(0.0, 2.0, 0.0, 1.75), # C's line, from the top of its box
      seg(1.0, 2.0, 1.0, 1.75) # D's line
    )
  )
}

## ggpedigree's and nprcgenekeepr's geometry: every line ends at an animal's
## centre, drawn as a point.
oneFamilyPoints <- function() {
  list(
    symbols = rbind(
      sym("A", 0.0, 1.0), sym("B", 1.0, 1.0),
      sym("C", 0.0, 2.0), sym("D", 1.0, 2.0)
    ),
    segments = rbind(
      seg(0.0, 1.0, 1.0, 1.0), # spouse line, centre to centre
      seg(0.5, 1.5, 0.5, 1.0), # drop, ending inside the spouse line
      seg(0.0, 1.5, 1.0, 1.5), # sibship bar
      seg(0.0, 1.5, 0.0, 2.0), # down to C's centre
      seg(1.0, 1.5, 1.0, 2.0) # down to D's centre
    )
  )
}

## ---- drawnParentLinks() ----------------------------------------------------

test_that("a family drawn with boxes shows each child's two parents", {
  d <- oneFamilyBoxes()
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(parentsOf(links, "D"), "A,B")
  expect_identical(nrow(links), 2L)
})

test_that("a family drawn with points shows each child's two parents", {
  d <- oneFamilyPoints()
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(parentsOf(links, "D"), "A,B")
})

test_that("the result has one row per child line, ids as text", {
  d <- oneFamilyPoints()
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_named(links, c("child", "parents"))
  expect_type(links$child, "character")
  expect_type(links$parents, "character")
})

test_that("parents are named in sorted order, whatever the drawing order", {
  d <- oneFamilyPoints()
  d$symbols$id <- c("Z", "B", "C", "D")
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "B,Z")
})

## ggpedigree draws smallPed this way (S1124): A's spouse line to N runs
## straight through J, and the drop to M meets it between J and N, so a
## reader sees M as J and N's offspring although its parents are A and N.
test_that("a line that crosses an animal is read as ending there", {
  symbols <- rbind(
    sym("A", 0.0, 1.0), sym("J", 1.0, 1.0), sym("N", 2.0, 1.0),
    sym("I", 0.5, 2.0), sym("M", 1.5, 2.0)
  )
  segments <- rbind(
    seg(0.0, 1.0, 1.0, 1.0), # A to J
    seg(0.0, 1.0, 2.0, 1.0), # A to N, through J's centre
    seg(0.5, 1.5, 0.5, 1.0), seg(0.5, 1.5, 0.5, 2.0), # I's drop and line
    seg(1.5, 1.5, 1.5, 1.0), seg(1.5, 1.5, 1.5, 2.0) # M's drop and line
  )
  links <- drawnParentLinks(symbols, segments)
  expect_identical(parentsOf(links, "I"), "A,J")
  expect_identical(parentsOf(links, "M"), "J,N")
})

test_that("lines that meet at an animal are not joined through it", {
  symbols <- rbind(
    sym("B", 0.0, 1.0), sym("A", 1.0, 1.0), sym("J", 2.0, 1.0),
    sym("C", 0.5, 2.0), sym("D", 1.5, 2.0)
  )
  segments <- rbind(
    seg(0.0, 1.0, 1.0, 1.0), seg(1.0, 1.0, 2.0, 1.0), # B-A, A-J
    seg(0.5, 1.5, 0.5, 1.0), seg(0.5, 1.5, 0.5, 2.0),
    seg(1.5, 1.5, 1.5, 1.0), seg(1.5, 1.5, 1.5, 2.0)
  )
  links <- drawnParentLinks(symbols, segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(parentsOf(links, "D"), "A,J")
})

test_that("a dashed line is not read as a family line", {
  d <- oneFamilyPoints()
  d$symbols <- rbind(d$symbols, sym("E", 3.0, 2.0))
  ## A dashed line up from E to the end of the sibship bar.
  d$segments <- rbind(d$segments, seg(3.0, 2.0, 1.0, 1.5, dashed = TRUE))
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_false("E" %in% links$child)
  expect_identical(nrow(links), 2L)
})

## kinship2's deceased slash: from below the box's lower left corner to
## above its upper right corner, its midpoint at the box's centre.
test_that("a mark across a symbol is not read as a line", {
  d <- oneFamilyBoxes()
  d$segments <- rbind(
    d$segments,
    seg(-0.24, 2.22, 0.24, 1.98)
  )
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(nrow(links), 2L)
})

## nprcgenekeepr's MZ twin connector: a solid line between the twins.
test_that("a line between two siblings adds no parents", {
  d <- oneFamilyPoints()
  d$segments <- rbind(d$segments, seg(0.0, 2.0, 1.0, 2.0))
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(parentsOf(links, "D"), "A,B")
  expect_identical(nrow(links), 2L)
})

## kinship2's twins: both lines rise to one point on the bar, with the MZ
## bar between them.
test_that("twins' slanted lines to one point still show both parents", {
  symbols <- rbind(
    box("A", 0.0, 1.0), box("B", 1.0, 1.0),
    box("C", 0.0, 2.0), box("D", 1.0, 2.0)
  )
  segments <- rbind(
    seg(0.2, 1.1, 0.8, 1.1),
    seg(0.5, 1.75, 0.5, 1.1),
    seg(0.0, 2.0, 0.5, 1.75), seg(1.0, 2.0, 0.5, 1.75),
    seg(0.25, 1.875, 0.75, 1.875) # MZ bar
  )
  links <- drawnParentLinks(symbols, segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(parentsOf(links, "D"), "A,B")
})

test_that("an animal drawn twice is named by its id at each appearance", {
  symbols <- rbind(
    box("P", 0.0, 1.0), box("Q", 1.0, 1.0),
    box("A", 0.5, 2.0), # A under its parents
    box("A", 3.0, 2.0), box("B", 4.0, 2.0), # A again, beside its mate
    box("C", 3.5, 3.0)
  )
  segments <- rbind(
    seg(0.2, 1.1, 0.8, 1.1), seg(0.5, 1.1, 0.5, 2.0),
    seg(3.2, 2.1, 3.8, 2.1), seg(3.5, 2.1, 3.5, 3.0),
    seg(0.5, 2.2, 3.0, 2.2, dashed = TRUE) # joins the two A's
  )
  links <- drawnParentLinks(symbols, segments)
  expect_identical(parentsOf(links, "A"), "P,Q")
  expect_identical(parentsOf(links, "C"), "A,B")
})

## nprcgenekeepr's one known parent: Q's line runs to a mating-unit point,
## not to a second animal.
test_that("a child under one drawn parent shows that one parent", {
  symbols <- rbind(sym("Q", 0.0, 1.0), sym("A", 0.5, 2.0))
  segments <- rbind(
    seg(0.0, 1.0, 0.5, 1.0), seg(0.5, 1.0, 0.5, 1.5),
    seg(0.5, 1.5, 0.5, 2.0)
  )
  links <- drawnParentLinks(symbols, segments)
  expect_identical(parentsOf(links, "A"), "Q")
})

test_that("a child line that reaches no animal shows no parents", {
  symbols <- sym("Z", 5.0, 2.0)
  links <- drawnParentLinks(symbols, seg(5.0, 1.5, 5.0, 2.0))
  expect_identical(parentsOf(links, "Z"), "")
})

## Pedixplorer cuts a child's line into several pieces, one of them of no
## length.
test_that("a line drawn in pieces reads the same as one line", {
  d <- oneFamilyBoxes()
  d$segments <- rbind(
    d$segments[-4L, ],
    seg(0.0, 2.0, 0.0, 1.9), seg(0.0, 1.9, 0.0, 1.9),
    seg(0.0, 1.9, 0.0, 1.75)
  )
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(parentsOf(links, "D"), "A,B")
})

## Pedixplorer's rhesus375 drawing (S1124): a branch line from the marriage
## line to the sibship bar passes exactly through the corner of a box, and
## was read as that animal's own line.
test_that("a line that only grazes a box's corner is not cut there", {
  d <- oneFamilyBoxes()
  d$symbols <- rbind(d$symbols, sym("Z", 0.9, 1.32, boxW, boxH))
  d$segments <- rbind(
    d$segments[-2L, ],
    seg(0.5, 1.1, 0.5, 1.2), # down from the marriage line's midpoint
    seg(0.5, 1.2, 1.0, 1.75) # a branch through Z's lower left corner
  )
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(parentsOf(links, "D"), "A,B")
  expect_false("Z" %in% links$child)
})

## Pedixplorer rounds its coordinates to 3 decimals, so its branch lines
## also clip a sliver, about a pixel, off a parent's box corner (S1124: 45 of
## its 70 rhesus375 'wrong' rows). Under 5% of the box inside is no cut.
test_that("a line that clips only a sliver of a box's corner is not cut", {
  d <- oneFamilyBoxes()
  ## Z's lower left corner 1% of its width left of the graze case's, so the
  ## branch runs 0.006 inside it.
  d$symbols <- rbind(d$symbols, sym("Z", 0.896, 1.32, boxW, boxH))
  d$segments <- rbind(
    d$segments[-2L, ],
    seg(0.5, 1.1, 0.5, 1.2),
    seg(0.5, 1.2, 1.0, 1.75)
  )
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_identical(parentsOf(links, "D"), "A,B")
  expect_false("Z" %in% links$child)
})

## Pedixplorer's KS2ZNP on rhesus375 (S1124): a branch line runs about 8% of
## the box's width inside its corner, under a pixel at that canvas size, far
## from its centre. A line goes through an animal only near its centre.
test_that("a line across a box's corner, far from its centre, is not cut", {
  d <- oneFamilyBoxes()
  ## Z 0.02 further left than the sliver case: the branch runs 0.03 inside
  ## its corner and passes 0.2 from its centre.
  d$symbols <- rbind(d$symbols, sym("Z", 0.88, 1.32, boxW, boxH))
  d$segments <- rbind(
    d$segments[-2L, ],
    seg(0.5, 1.1, 0.5, 1.2),
    seg(0.5, 1.2, 1.0, 1.75)
  )
  links <- drawnParentLinks(d$symbols, d$segments)
  expect_identical(parentsOf(links, "C"), "A,B")
  expect_false("Z" %in% links$child)
})

## kinship2's smallPed drawing (S1124): A's marriage line to N runs through
## J's box, so M reads as J and N's offspring.
test_that("a line through the inside of a box is cut there", {
  symbols <- rbind(
    box("A", 0.0, 1.0), box("J", 1.0, 1.0), box("N", 2.0, 1.0),
    box("M", 1.5, 2.0)
  )
  segments <- rbind(
    seg(0.2, 1.1, 1.8, 1.1), # A's side to N's side, through J
    seg(1.5, 1.1, 1.5, 2.0)
  )
  links <- drawnParentLinks(symbols, segments)
  expect_identical(parentsOf(links, "M"), "J,N")
})

test_that("a drawing with no lines shows no parents", {
  d <- oneFamilyPoints()
  links <- drawnParentLinks(d$symbols, d$segments[0L, ])
  expect_identical(nrow(links), 0L)
  expect_named(links, c("child", "parents"))
})

## ---- compareDrawnLinks() ---------------------------------------------------

ped <- data.frame(
  id = c("A", "B", "C", "D", "E", "F", "G", "H", "K"),
  sire = c(NA, NA, "A", "A", NA, "A", NA, "A", "A"),
  dam = c(NA, NA, "B", "B", NA, NA, NA, "B", "B"),
  stringsAsFactors = FALSE
)
statusOf <- function(result, id) result$status[result$id == id]

test_that("each animal gets one row: expected and drawn parents, status", {
  links <- data.frame(child = "C", parents = "A,B", stringsAsFactors = FALSE)
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_named(r, c("id", "expected", "drawn", "status"))
  expect_identical(r$id, ped$id)
  expect_identical(r$expected[r$id == "C"], "A,B")
  expect_identical(r$drawn[r$id == "C"], "A,B")
})

test_that("drawn parents that match the pedigree are right", {
  links <- data.frame(
    child = c("C", "F"), parents = c("A,B", "A"),
    stringsAsFactors = FALSE
  )
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_identical(statusOf(r, "C"), "right")
  expect_identical(statusOf(r, "F"), "right")
})

test_that("the order of the drawn parents does not matter", {
  links <- data.frame(child = "C", parents = "B,A", stringsAsFactors = FALSE)
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_identical(statusOf(r, "C"), "right")
})

test_that("drawn parents that differ from the pedigree are wrong", {
  links <- data.frame(child = "D", parents = "B,E", stringsAsFactors = FALSE)
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_identical(statusOf(r, "D"), "wrong")
  expect_identical(r$drawn[r$id == "D"], "B,E")
})

test_that("a drawn animal with parents but no drawn parents is missing", {
  links <- data.frame(child = "H", parents = "", stringsAsFactors = FALSE)
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_identical(statusOf(r, "D"), "missing")
  expect_identical(statusOf(r, "H"), "missing")
})

test_that("an animal with parents that is not drawn at all is not drawn", {
  r <- compareDrawnLinks(
    data.frame(child = character(), parents = character()),
    ped,
    drawnIds = setdiff(ped$id, "C")
  )
  expect_identical(statusOf(r, "C"), "not drawn")
})

test_that("a founder drawn with parents is extra; without, has none", {
  links <- data.frame(child = "E", parents = "A,B", stringsAsFactors = FALSE)
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_identical(statusOf(r, "E"), "extra")
  expect_identical(statusOf(r, "G"), "no parents")
})

test_that("an animal drawn twice is right only if no appearance is wrong", {
  links <- data.frame(
    child = c("C", "C", "K", "K"),
    parents = c("A,B", "A,E", "A,B", ""),
    stringsAsFactors = FALSE
  )
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_identical(statusOf(r, "C"), "wrong")
  expect_identical(r$drawn[r$id == "C"], "A,B | A,E")
  expect_identical(statusOf(r, "K"), "right")
})

## nprcgenekeepr's rhesus375 drawing (S1124): WCPXHD's lines to two mates
## leave its symbol on top of each other, so its two families' lines join.
test_that("true parents reached with other animals are 'plus others'", {
  links <- data.frame(child = "C", parents = "A,B,E", stringsAsFactors = FALSE)
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_identical(statusOf(r, "C"), "plus others")
  expect_identical(r$drawn[r$id == "C"], "A,B,E")
})

test_that("'plus others' needs every appearance to reach the true parents", {
  links <- data.frame(
    child = c("C", "C", "K", "K"),
    parents = c("A,B,E", "A,E", "A,B,E", "A,B"),
    stringsAsFactors = FALSE
  )
  r <- compareDrawnLinks(links, ped, drawnIds = ped$id)
  expect_identical(statusOf(r, "C"), "wrong")
  expect_identical(statusOf(r, "K"), "plus others")
})

## ---- featurePedigree() -----------------------------------------------------

## Called inside each test, so that before featurePedigree() exists (RED)
## each test fails on its own.
featPed <- function() featurePedigree()$ped # nolint: object_usage_linter.
featTwins <- function() featurePedigree()$twins # nolint: object_usage_linter.

test_that("the feature pedigree has its columns and a twins table", {
  fp <- featPed()
  tw <- featTwins()
  expect_named(
    fp, c("id", "sire", "dam", "sex", "affected1", "affected2", "deceased")
  )
  expect_named(tw, c("id1", "id2", "code"))
  expect_type(fp$affected1, "logical")
  expect_type(fp$affected2, "logical")
  expect_type(fp$deceased, "logical")
})

test_that("every animal has both parents or neither, each with a row", {
  fp <- featPed()
  known <- !is.na(fp$sire)
  expect_identical(known, !is.na(fp$dam))
  expect_true(all(c(fp$sire[known], fp$dam[known]) %in% fp$id))
  expect_true(all(fp$sex[match(fp$sire[known], fp$id)] == "M"))
  expect_true(all(fp$sex[match(fp$dam[known], fp$id)] == "F"))
  expect_false(anyDuplicated(fp$id) > 0L)
})

test_that("it has all four sex codes", {
  fp <- featPed()
  expect_setequal(unique(fp$sex), c("M", "F", "U", "H"))
})

test_that("it has each condition alone, both together, and deceased", {
  fp <- featPed()
  expect_true(any(fp$affected1 & !fp$affected2))
  expect_true(any(!fp$affected1 & fp$affected2))
  expect_true(any(fp$affected1 & fp$affected2))
  expect_true(any(fp$deceased))
})

test_that("it has an MZ pair of one sex and a DZ pair, each full siblings", {
  fp <- featPed()
  tw <- featTwins()
  expect_setequal(tw$code, c("MZ twin", "DZ twin"))
  for (k in seq_len(nrow(tw))) {
    a <- match(tw$id1[k], fp$id)
    b <- match(tw$id2[k], fp$id)
    expect_identical(fp$sire[a], fp$sire[b])
    expect_identical(fp$dam[a], fp$dam[b])
    expect_false(is.na(fp$sire[a]))
  }
  mz <- tw[tw$code == "MZ twin", ]
  expect_identical(
    fp$sex[match(mz$id1, fp$id)], fp$sex[match(mz$id2, fp$id)]
  )
})

test_that("it has a mating between animals that share a parent", {
  fp <- featPed()
  pairs <- unique(fp[!is.na(fp$sire), c("sire", "dam")])
  parentsOfId <- function(x) {
    unlist(fp[match(x, fp$id), c("sire", "dam")], use.names = FALSE)
  }
  related <- vapply(seq_len(nrow(pairs)), function(k) {
    s <- stats::na.omit(parentsOfId(pairs$sire[k]))
    d <- stats::na.omit(parentsOfId(pairs$dam[k]))
    length(intersect(s, d)) > 0L
  }, logical(1L))
  expect_true(any(related))
})

test_that("it has a male with three mates", {
  fp <- featPed()
  mates <- tapply(fp$dam, fp$sire, function(d) length(unique(d)))
  expect_true(any(mates >= 3L))
})

## Pedixplorer::Pedigree() refuses an id that contains an underscore (S1124).
test_that("no id contains an underscore", {
  fp <- featPed()
  expect_false(any(grepl("_", fp$id, fixed = TRUE)))
})
