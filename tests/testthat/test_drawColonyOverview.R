## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Issue #138, slice 1 (docs/planning/colony-overview-design.md section 5.3).
## drawColonyOverview(overview, onClick) draws what makeColonyOverview()
## returns as a visNetwork widget, built the way drawPedigreeDiagram() builds
## the Diagram: one circle per drawn maternal line at a position fixed in R
## (the lines on a circle, the first at the top, clockwise), sized by its
## animals, blue when it has a living animal and grey when it has none; one
## straight, semi-transparent grey link per pair of linked lines, wider for
## more young; hover text on both; pointing at a circle fades the rest; the
## Export Overview (PNG) button. Mark's S1153 ruling: the hover text says
## "Click to draw this line" only when the app passes its click code
## (onClick), since a click does nothing in a script or a saved page.

## A hand-built overview, shaped as makeColonyOverview() returns it: `line`
## names the drawn lines by founding dam, `animals` and `living` count them,
## and `links` gives line1, line2, young1in2 and young2in1.
.handOverview <- function(line, animals, living = animals, links = NULL,
                          minLineSize = 10L) {
  if (is.null(links)) {
    links <- data.frame(line1 = character(), line2 = character(),
                        young1in2 = integer(), young2in1 = integer(),
                        stringsAsFactors = FALSE)
  }
  links <- data.frame(line1 = links$line1, line2 = links$line2,
                      young = as.integer(links$young1in2 + links$young2in1),
                      young1in2 = as.integer(links$young1in2),
                      young2in1 = as.integer(links$young2in1),
                      stringsAsFactors = FALSE)
  linked <- vapply(line, function(l) sum(links$line1 == l | links$line2 == l),
                   integer(1L), USE.NAMES = FALSE)
  list(
    lines = data.frame(line = line, animals = as.integer(animals),
                       living = as.integer(living), linkedLines = linked,
                       stringsAsFactors = FALSE),
    links = links,
    animals = data.frame(id = line, line = line, stringsAsFactors = FALSE),
    smallerLines = data.frame(lines = 0L, animals = 0L, noRelatives = 0L,
                              living = 0L),
    minLineSize = as.integer(minLineSize)
  )
}

## Three lines: D1 (5 animals, 3 living) and E1 (4, 2 living) share a link
## of 3 young, 2 in E1 by D1's sires and 1 in D1 by E1's; b1 (3, none living)
## is linked to no line.
.threeLines <- function() {
  .handOverview(c("D1", "E1", "b1"), animals = c(5L, 4L, 3L),
                living = c(3L, 2L, 0L),
                links = data.frame(line1 = "D1", line2 = "E1",
                                   young1in2 = 2L, young2in1 = 1L,
                                   stringsAsFactors = FALSE),
                minLineSize = 3L)
}

## `n` lines named L01, L02, ... with the given animals.
.manyLines <- function(animals) {
  .handOverview(sprintf("L%02d", seq_along(animals)), animals = animals)
}

## Where the circles are: the distance from the middle and the clockwise
## angle from the top, on a screen whose y grows downward.
.nodeGeometry <- function(widget) {
  nodes <- widget$x$nodes
  list(x = nodes$x, y = nodes$y, size = nodes$size,
       radius = sqrt(nodes$x^2 + nodes$y^2),
       angle = atan2(nodes$x, -nodes$y) %% (2 * pi))
}

.handler <- "function(params) { console.log(params.nodes); }"

test_that(
  "drawColonyOverview() returns a visNetwork widget with one circle per drawn
   line, in the overview's order, at fixed positions with straight links", {
  widget <- drawColonyOverview(.threeLines())
  expect_s3_class(widget, "visNetwork")
  expect_s3_class(widget, "htmlwidget")
  expect_identical(widget$x$nodes$id, c("D1", "E1", "b1"))
  expect_identical(widget$x$nodes$shape, rep("dot", 3L))
  expect_false(widget$x$options$physics$enabled)
  expect_false(widget$x$options$nodes$physics)
  expect_false(widget$x$options$edges$smooth)
})

test_that(
  "drawColonyOverview() puts the lines on a circle, the first at the top and
   the rest evenly spaced clockwise", {
  for (n in c(3L, 7L, 28L)) {
    g <- .nodeGeometry(drawColonyOverview(
      .manyLines(seq(10L, by = 9L, length.out = n))
    ))
    expect_gt(g$radius[[1L]], 0)
    expect_equal(g$radius, rep(g$radius[[1L]], n), tolerance = 1e-6)
    expect_identical(g$x[[1L]], 0)
    expect_lt(g$y[[1L]], 0)
    expect_gt(g$x[[2L]], 0)
    expect_equal(g$angle, (seq_len(n) - 1L) * 2 * pi / n, tolerance = 1e-6)
  }
})

test_that(
  "drawColonyOverview() keeps every two circles apart, however many lines and
   however large", {
  cases <- list(c(10L, 10L), c(226L, 223L, 188L), rep(255L, 28L),
                c(226L, 10L, 226L, 10L), rep(500L, 60L),
                c(473L, rep(10L, 27L)))
  for (animals in cases) {
    g <- .nodeGeometry(drawColonyOverview(.manyLines(animals)))
    pairs <- utils::combn(length(animals), 2L)
    i <- pairs[1L, ]
    j <- pairs[2L, ]
    apart <- sqrt((g$x[i] - g$x[j])^2 + (g$y[i] - g$y[j])^2)
    expect_true(all(apart >= g$size[i] + g$size[j]))
  }
})

test_that("drawColonyOverview() widens the circle as the number of lines grows", {
  radiusOf <- function(n) {
    .nodeGeometry(drawColonyOverview(.manyLines(rep(50L, n))))$radius[[1L]]
  }
  expect_lt(radiusOf(10L), radiusOf(28L))
  expect_lt(radiusOf(28L), radiusOf(60L))
})

test_that("drawColonyOverview() draws one line alone without error", {
  widget <- drawColonyOverview(.handOverview("A", 10L))
  expect_identical(widget$x$nodes$id, "A")
  expect_identical(NROW(widget$x$edges), 0L)
})

test_that("drawColonyOverview() sizes each circle by its line's animals", {
  size <- drawColonyOverview(
    .handOverview(c("A", "B", "C", "D"), c(300L, 10L, 50L, 50L))
  )$x$nodes$size
  expect_true(all(size > 0))
  expect_gt(size[[1L]], size[[3L]])
  expect_identical(size[[3L]], size[[4L]])
  expect_gt(size[[3L]], size[[2L]])
})

test_that(
  "drawColonyOverview() colors a line with a living animal blue and a line
   with none grey", {
  expect_identical(drawColonyOverview(.threeLines())$x$nodes$color,
                   c("#0072B2", "#0072B2", "#999999"))
})

test_that(
  "drawColonyOverview() labels each circle in three lines: founding dam, its
   animals and its living animals", {
  expect_identical(
    drawColonyOverview(.threeLines())$x$nodes$label,
    c("D1\n5 animals\n3 living", "E1\n4 animals\n2 living",
      "b1\n3 animals\n0 living")
  )
  one <- .handOverview("S1", animals = 1L, living = 1L, minLineSize = 1L)
  expect_identical(drawColonyOverview(one)$x$nodes$label,
                   "S1\n1 animal\n1 living")
})

test_that(
  "drawColonyOverview()'s hover text on a circle names the line, its animals,
   living animals and linked lines", {
  expect_identical(
    drawColonyOverview(.threeLines())$x$nodes$title,
    c("Maternal line of D1<br>5 animals, 3 living<br>Linked to 1 line",
      "Maternal line of E1<br>4 animals, 2 living<br>Linked to 1 line",
      "Maternal line of b1<br>3 animals, 0 living<br>Linked to 0 lines")
  )
  chain <- .handOverview(c("A", "B", "C"), rep(10L, 3L),
                         links = data.frame(line1 = c("A", "B"),
                                            line2 = c("B", "C"),
                                            young1in2 = c(1L, 2L),
                                            young2in1 = c(0L, 3L),
                                            stringsAsFactors = FALSE))
  expect_identical(
    drawColonyOverview(chain)$x$nodes$title[[2L]],
    "Maternal line of B<br>10 animals, 10 living<br>Linked to 2 lines"
  )
  one <- .handOverview("S1", animals = 1L, living = 1L, minLineSize = 1L)
  expect_identical(
    drawColonyOverview(one)$x$nodes$title,
    "Maternal line of S1<br>1 animal, 1 living<br>Linked to 0 lines"
  )
})

test_that(
  "drawColonyOverview() adds \"Click to draw this line\" to the hover text only
   when onClick is given (Mark's S1153 ruling)", {
  plain <- drawColonyOverview(.threeLines())$x$nodes$title
  expect_false(any(grepl("Click", plain, fixed = TRUE)))
  expect_identical(
    drawColonyOverview(.threeLines(), onClick = .handler)$x$nodes$title,
    paste0(plain, "<br>Click to draw this line")
  )
})

test_that(
  "drawColonyOverview() escapes ids in the hover text and shows them as typed
   in the labels", {
  odd <- .handOverview(c("<i>&", "E1"), c(10L, 10L),
                       links = data.frame(line1 = "<i>&", line2 = "E1",
                                          young1in2 = 1L, young2in1 = 0L,
                                          stringsAsFactors = FALSE))
  widget <- drawColonyOverview(odd)
  expect_identical(
    widget$x$nodes$title[[1L]],
    "Maternal line of &lt;i&gt;&amp;<br>10 animals, 10 living<br>Linked to 1 line"
  )
  expect_identical(widget$x$nodes$label[[1L]], "<i>&\n10 animals\n10 living")
  expect_identical(
    widget$x$edges$title,
    paste0("&lt;i&gt;&amp; sires fathered 1 young in E1; ",
           "E1 sires fathered 0 in &lt;i&gt;&amp;")
  )
})

test_that(
  "drawColonyOverview() draws one link per linked pair, with hover text giving
   both directions", {
  edges <- drawColonyOverview(.threeLines())$x$edges
  expect_identical(nrow(edges), 1L)
  expect_identical(edges$from, "D1")
  expect_identical(edges$to, "E1")
  expect_identical(edges$title,
                   "D1 sires fathered 2 young in E1; E1 sires fathered 1 in D1")
})

test_that("drawColonyOverview() draws a link wider for more young", {
  ## young: A-B 1, A-C 30, B-D 3, C-D 3.
  linked <- .handOverview(
    c("A", "B", "C", "D"), rep(10L, 4L),
    links = data.frame(line1 = c("A", "A", "B", "C"),
                       line2 = c("B", "C", "D", "D"),
                       young1in2 = c(1L, 10L, 3L, 0L),
                       young2in1 = c(0L, 20L, 0L, 3L),
                       stringsAsFactors = FALSE)
  )
  width <- drawColonyOverview(linked)$x$edges$width
  expect_true(all(width >= 1))
  expect_lt(width[[1L]], width[[3L]])
  expect_identical(width[[3L]], width[[4L]])
  expect_lt(width[[3L]], width[[2L]])
})

test_that("drawColonyOverview() draws the links in a semi-transparent grey", {
  color <- drawColonyOverview(.threeLines())$x$edges$color
  expect_match(color, "^rgba\\(")
  parts <- as.numeric(strsplit(gsub("rgba\\(|\\)|\\s", "", color), ",")[[1L]])
  expect_length(parts, 4L)
  expect_identical(parts[[1L]], parts[[2L]])
  expect_identical(parts[[2L]], parts[[3L]])
  expect_gt(parts[[4L]], 0)
  expect_lt(parts[[4L]], 1)
})

test_that("drawColonyOverview() draws no link when no lines are linked", {
  widget <- drawColonyOverview(.handOverview(c("A", "B"), c(10L, 12L)))
  expect_identical(widget$x$nodes$id, c("A", "B"))
  expect_identical(NROW(widget$x$edges), 0L)
})

test_that(
  "drawColonyOverview() fades what a hovered circle does not touch, one step
   out, and has no 'Select by id' box", {
  widget <- drawColonyOverview(.threeLines())
  expect_true(widget$x$highlight$enabled)
  expect_true(widget$x$highlight$hoverNearest)
  expect_equal(widget$x$highlight$degree, 1)
  expect_false(isTRUE(widget$x$idselection$enabled))
})

test_that("drawColonyOverview() gives the Export Overview (PNG) button", {
  export <- drawColonyOverview(.threeLines())$x$export
  expect_identical(export$type, "png")
  expect_identical(export$name, "colony_overview.png")
  expect_identical(export$label, "Export Overview (PNG)")
})

test_that("drawColonyOverview() wires a click handler only when onClick is given", {
  expect_null(drawColonyOverview(.threeLines())$x$events$click)
  expect_identical(
    as.character(
      drawColonyOverview(.threeLines(), onClick = .handler)$x$events$click
    ),
    .handler
  )
})

test_that("drawColonyOverview() draws what makeColonyOverview() returns", {
  ## Two lines of 10: A and her nine young, B and her nine young. A's son A01
  ## is the sire of B01, so A's sires fathered one young in B.
  ped <- data.frame(
    id = c("A", sprintf("A%02d", 1:9), "B", sprintf("B%02d", 1:9)),
    sire = c(rep(NA, 11L), "A01", rep(NA, 8L)),
    dam = c(NA, rep("A", 9L), NA, rep("B", 9L)),
    stringsAsFactors = FALSE
  )
  widget <- drawColonyOverview(makeColonyOverview(ped))
  expect_identical(widget$x$nodes$id, c("A", "B"))
  expect_identical(
    widget$x$nodes$title[[1L]],
    "Maternal line of A<br>10 animals, 10 living<br>Linked to 1 line"
  )
  expect_identical(widget$x$edges$title,
                   "A sires fathered 1 young in B; B sires fathered 0 in A")
})

test_that(
  "drawColonyOverview() stops when overview is not what makeColonyOverview()
   returns", {
  message <- "requires 'overview' to be the list makeColonyOverview() returns"
  good <- .threeLines()
  expect_error(drawColonyOverview("overview"), message, fixed = TRUE)
  expect_error(drawColonyOverview(NULL), message, fixed = TRUE)
  expect_error(drawColonyOverview(good$lines), message, fixed = TRUE)
  expect_error(drawColonyOverview(good["lines"]), message, fixed = TRUE)
  noYoung <- good
  noYoung$links$young <- NULL
  expect_error(drawColonyOverview(noYoung), message, fixed = TRUE)
  noLiving <- good
  noLiving$lines$living <- NULL
  expect_error(drawColonyOverview(noLiving), message, fixed = TRUE)
  noSize <- good
  noSize$minLineSize <- NULL
  expect_error(drawColonyOverview(noSize), message, fixed = TRUE)
})

test_that(
  "drawColonyOverview() stops when no maternal line has minLineSize or more
   animals", {
  expect_error(
    drawColonyOverview(.handOverview(character(), integer())),
    "No maternal line has 10 or more animals", fixed = TRUE
  )
  expect_error(
    drawColonyOverview(.handOverview(character(), integer(),
                                     minLineSize = 25L)),
    "No maternal line has 25 or more animals", fixed = TRUE
  )
  small <- data.frame(id = "A", sire = NA, dam = NA, stringsAsFactors = FALSE)
  expect_error(drawColonyOverview(makeColonyOverview(small)),
               "No maternal line has 10 or more animals", fixed = TRUE)
})

test_that("drawColonyOverview() stops on an onClick that is not one string", {
  expect_error(drawColonyOverview(.threeLines(), onClick = c("a", "b")),
               "requires 'onClick'", fixed = TRUE)
  expect_error(drawColonyOverview(.threeLines(), onClick = 1),
               "requires 'onClick'", fixed = TRUE)
  expect_error(drawColonyOverview(.threeLines(), onClick = NA_character_),
               "requires 'onClick'", fixed = TRUE)
})
