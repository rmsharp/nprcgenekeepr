## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

# Issue #138, slice 1: the colony overview, drawn by one function a script
# can call (docs/planning/colony-overview-design.md section 5.3)

#' Draw a colony's maternal lines and the links between them
#'
#' Returns a picture of a whole colony, as a \code{visNetwork} widget, for an
#' overview made by \code{\link{makeColonyOverview}}: one circle per drawn
#' maternal line, set around a ring in the overview's order (the first at the
#' top, then clockwise), and one link between two lines when a sire in one
#' fathered young in the other.
#'
#' A circle's size grows with its line's number of animals. A line with a
#' living animal is blue and one with none is gray. Each circle is labeled
#' with its founding dam's id, its number of animals and its number of
#' living animals. A link is wider for more young. Pointing at a circle or a
#' link shows its figures, and pointing at a circle fades every circle and
#' link it does not touch. The \strong{Export Overview (PNG)} button saves
#' the picture.
#'
#' The widget shows wherever an \code{htmlwidget} does: in the RStudio viewer,
#' in an R Markdown or Quarto document, or in a web page saved with
#' \code{htmlwidgets::saveWidget()}.
#'
#' @param overview the list returned by \code{\link{makeColonyOverview}},
#'   with at least one drawn line.
#' @param onClick \code{NULL} (the default), or a JavaScript function, as a
#'   character string, that runs when the overview is clicked. Only then does
#'   the text shown when pointing at a circle end with \dQuote{Click to draw
#'   this line}, since a click does nothing without it.
#' @return A \code{visNetwork} widget, 800 pixels tall.
#' @seealso \code{\link{makeColonyOverview}}
#' @examples
#' library(nprcgenekeepr)
#' overview <- makeColonyOverview(nprcgenekeepr::examplePedigree)
#' picture <- drawColonyOverview(overview)
#' ## Print `picture` in an interactive session to see it, or save it as a
#' ## web page with htmlwidgets::saveWidget(picture, "colony.html").
#' @export
drawColonyOverview <- function(overview, onClick = NULL) {
  if (!.isColonyOverview(overview)) {
    stop("drawColonyOverview() requires 'overview' to be the list ",
         "makeColonyOverview() returns.")
  }
  if (!is.null(onClick) &&
        (!is.character(onClick) || length(onClick) != 1L || is.na(onClick))) {
    stop("drawColonyOverview() requires 'onClick' to be NULL or one ",
         "JavaScript function, as a character string.")
  }
  lines <- overview[["lines"]]
  if (nrow(lines) == 0L) {
    stop("drawColonyOverview() has nothing to draw. No maternal line has ",
         overview[["minLineSize"]], " or more animals.")
  }
  size <- .overviewCircleSize(lines$animals)
  label <- sprintf("%s\n%s\n%d living", lines$line,
                   .countOf(lines$animals, "animal"), lines$living)
  position <- .overviewPositions(
    size, max(nchar(unlist(strsplit(label, "\n", fixed = TRUE))))
  )
  clickLine <- if (is.null(onClick)) "" else "<br>Click to draw this line"
  nodes <- data.frame(
    id = lines$line,
    label = label,
    title = paste0("Maternal line of ", .escapeHtml(lines$line), "<br>",
                   .countOf(lines$animals, "animal"), ", ", lines$living,
                   " living<br>Linked to ",
                   .countOf(lines$linkedLines, "line"), clickLine),
    shape = "dot",
    size = size,
    color = ifelse(lines$living > 0L, .overviewColors[["living"]],
                   .overviewColors[["noLiving"]]),
    x = position$x,
    y = position$y,
    stringsAsFactors = FALSE
  )
  links <- overview[["links"]]
  edges <- if (nrow(links) == 0L) {
    NULL
  } else {
    data.frame(
      from = links$line1,
      to = links$line2,
      width = sqrt(links$young),
      color = .overviewColors[["link"]],
      title = sprintf(paste0("%s sires fathered %d young in %s; ",
                             "%s sires fathered %d in %s"),
                      .escapeHtml(links$line1), links$young1in2,
                      .escapeHtml(links$line2), .escapeHtml(links$line2),
                      links$young2in1, .escapeHtml(links$line1)),
      stringsAsFactors = FALSE
    )
  }
  visNetwork::visNetwork(nodes, edges, height = "800px") |>
    visNetwork::visPhysics(enabled = FALSE) |>
    visNetwork::visNodes(physics = FALSE,
                         font = list(size = .overviewFontSize)) |>
    visNetwork::visEdges(smooth = FALSE) |>
    visNetwork::visEvents(click = onClick) |>
    visNetwork::visExport(type = "png", name = "colony_overview",
                          label = "Export Overview (PNG)") |>
    visNetwork::visOptions(
      highlightNearest = list(enabled = TRUE, hover = TRUE, degree = 1L,
                              algorithm = "all")
    )
}

#' The colony overview's colors
#'
#' Okabe-Ito blue for a line with a living animal and gray for one with
#' none, as the Diagram's other colors are Okabe-Ito; links in a
#' semi-transparent gray, so the many crossing in the middle stay readable.
#' @noRd
.overviewColors <- c(living = "#0072B2", noLiving = "#999999",
                     link = "rgba(120, 120, 120, 0.35)")

#' Is this what makeColonyOverview() returns?
#'
#' @param overview any object.
#' @return \code{TRUE} or \code{FALSE}.
#' @noRd
.isColonyOverview <- function(overview) {
  is.list(overview) && !is.data.frame(overview) &&
    is.data.frame(overview[["lines"]]) &&
    all(c("line", "animals", "living", "linkedLines") %in%
          names(overview[["lines"]])) &&
    is.data.frame(overview[["links"]]) &&
    all(c("line1", "line2", "young", "young1in2", "young2in1") %in%
          names(overview[["links"]])) &&
    is.numeric(overview[["minLineSize"]]) &&
    length(overview[["minLineSize"]]) == 1L
}

#' Each circle's radius, in the widget's units, from its line's animals
#'
#' @param animals integer vector of animal counts.
#' @return A numeric vector of radii, growing with \code{animals}.
#' @noRd
.overviewCircleSize <- function(animals) {
  4.0 + 1.2 * sqrt(animals)
}

#' The colony overview's label size, in the widget's units
#'
#' Set from pictures of both shipped colonies (S1153): at the default 14 the
#' fitted labels showed about 8 pixels tall.
#' @noRd
.overviewFontSize <- 18.0

#' Where the circles go: on a ring, the first at the top, then clockwise
#'
#' Neighbors sit apart by the larger of two room needs, plus a margin: one
#' above the other (at the ring's sides), two of the largest circles with a
#' three-line label between them; side by side (at its top and bottom), the
#' widest label line. A label character is taken as 0.6 of the font size
#' wide and a label line as 1.25 tall.
#'
#' @param size numeric vector of circle radii, in ring order.
#' @param labelChars the number of characters in the longest label line.
#' @return A list of \code{x} and \code{y}, on a screen whose \code{y} grows
#'   downward.
#' @noRd
.overviewPositions <- function(size, labelChars) {
  n <- length(size)
  font <- .overviewFontSize
  spacing <- max(2.0 * max(size) + 3.75 * font, 0.6 * font * labelChars) +
    0.6 * font
  radius <- if (n < 2L) 100.0 else max(100.0, spacing / (2.0 * sin(pi / n)))
  angle <- 2.0 * pi * (seq_len(n) - 1L) / n
  list(x = radius * sin(angle), y = -radius * cos(angle))
}

#' "1 animal", "5 animals": a count with its word, singular for one
#'
#' @param n integer vector of counts.
#' @param word the singular word.
#' @return A character vector.
#' @noRd
.countOf <- function(n, word) {
  paste(n, ifelse(n == 1L, word, paste0(word, "s")))
}
