## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

# Issue #138, slice 2: the rows a click on a maternal line of the colony
# overview draws (docs/planning/colony-overview-design.md section 5.4)

#' The pedigree of one maternal line and the sires of its young
#'
#' Returns the rows of a pedigree that draw one maternal line of
#' \code{\link{makeColonyOverview}}: every animal of the line plus the sires
#' of those animals. Pass the rows to \code{\link{makePedigreeMatingLayout}}
#' and \code{\link{drawPedigreeDiagram}} to draw the line, as the Pedigree
#' Browser's colony overview does when a line is clicked.
#'
#' An animal's maternal line is found as \code{\link{makeColonyOverview}}
#' finds it: its dams are followed back to the earliest one in the pedigree,
#' the \emph{founding dam}, whose id names the line. A sire is added when he
#' has a row in the pedigree, generated unknown-parent ids (see
#' \code{\link{addUIds}}) included; dams outside the line are not added.
#'
#' The rows are kept in the pedigree's order and numbered afresh. A
#' \code{sire} or \code{dam} that is not among them is set to \code{NA}, so
#' the rows stand alone as a pedigree. Every other column, \code{gen}
#' included, is kept as it is.
#'
#' @param ped a pedigree data frame with \code{id}, \code{sire} and
#'   \code{dam} columns, such as \code{\link{qcStudbook}} returns. To draw
#'   the rows, it also needs the \code{sex} and \code{gen} columns
#'   \code{\link{makePedigreeMatingLayout}} reads.
#' @param line the id of the line's founding dam: one of the \code{line}
#'   values of \code{\link{makeColonyOverview}}. A line of any size may be
#'   given, not only a drawn one.
#' @return A data frame: the rows of \code{ped} for the line's animals and
#'   their sires, with the same columns.
#' @seealso \code{\link{makeColonyOverview}}, \code{\link{drawColonyOverview}}
#' @examples
#' library(nprcgenekeepr)
#' ped <- nprcgenekeepr::examplePedigree
#' overview <- makeColonyOverview(ped)
#' rows <- getMaternalLinePedigree(ped, overview$lines$line[[1L]])
#' nrow(rows)
#' layout <- makePedigreeMatingLayout(rows)
#' drawPedigreeDiagram(layout)
#' @export
getMaternalLinePedigree <- function(ped, line) {
  .checkPedColumns(ped, "getMaternalLinePedigree")
  if ((!is.character(line) && !is.factor(line)) || length(line) != 1L ||
        is.na(line)) {
    stop("getMaternalLinePedigree() requires 'line' to be one id.")
  }
  line <- as.character(line)
  maternal <- .maternalLines(ped, "getMaternalLinePedigree")
  id <- maternal$id
  real <- maternal$real
  lineOf <- maternal$line

  notFounder <- paste0("getMaternalLinePedigree() requires 'line' to be the ",
                       "id of a founding dam in 'ped': '", line, "'")
  row <- match(line, id)
  if (is.na(row)) {
    stop(notFounder, " is not in 'ped'.")
  }
  if (!real[[row]]) {
    stop(notFounder, " is a generated unknown-parent id.")
  }
  if (lineOf[[row]] != line) {
    stop(notFounder, " is in the maternal line of '", lineOf[[row]], "'.")
  }

  inLine <- which(lineOf == line)
  sireRow <- match(maternal$sire[inLine], id)
  keep <- sort(unique(c(inLine, sireRow[!is.na(sireRow)])))
  rows <- ped[keep, , drop = FALSE]
  keptIds <- id[keep]
  rows$sire[!(maternal$sire[keep] %in% keptIds)] <- NA
  rows$dam[!(maternal$dam[keep] %in% keptIds)] <- NA
  rownames(rows) <- NULL
  rows
}
