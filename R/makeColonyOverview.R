## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

# Issue #138, slice 1: the colony overview's maternal lines and the links
# between them (docs/planning/colony-overview-design.md section 5.2)

#' Group a colony into maternal lines and the links between them
#'
#' Puts each animal of a pedigree in its maternal line and counts, for the
#' lines large enough to draw, their animals, their living animals and the
#' links between lines. \code{\link{drawColonyOverview}} draws the result:
#' a view of a whole colony, for one too large for the Pedigree Browser's
#' Diagram.
#'
#' An animal's maternal line is found by following its dams back to the
#' earliest one in the pedigree, the \emph{founding dam}, whose id names the
#' line. An animal whose dam is missing, is not in the pedigree, or is a
#' generated unknown-parent id (see \code{\link{addUIds}}) founds its own line.
#' The generated ids belong to no line and are counted nowhere.
#'
#' A line of \code{minLineSize} or more animals is drawn; the others are
#' counted together as the smaller lines. Two drawn lines are linked when a
#' sire in one fathered young in the other, and the link counts those young
#' in each direction.
#'
#' The living animals are those whose \code{status} is \code{ALIVE}. A
#' pedigree with no \code{status} column counts those with no \code{exit}
#' date, and one with neither column counts every animal.
#'
#' @param ped a pedigree data frame with \code{id}, \code{sire} and
#'   \code{dam} columns, and optionally a \code{status} or \code{exit}
#'   column, such as \code{\link{qcStudbook}} returns.
#' @param minLineSize the fewest animals a line needs to be drawn: one whole
#'   number, 1 or more. The default is 10.
#' @return A list of five:
#'   \describe{
#'     \item{\code{lines}}{a data frame with one row per drawn line, sorted
#'       by founding dam id (the same order in every locale): \code{line}
#'       (the founding dam's id), \code{animals}, \code{living} and
#'       \code{linkedLines} (how many other drawn lines it is linked to).}
#'     \item{\code{links}}{a data frame with one row per pair of linked
#'       lines: \code{line1} and \code{line2} (\code{line1} sorts first),
#'       \code{young} (the young sired across the pair, both ways),
#'       \code{young1in2} (young in \code{line2} whose sires are in
#'       \code{line1}) and \code{young2in1}.}
#'     \item{\code{animals}}{a data frame with one row per pedigree row, in
#'       the pedigree's order: \code{id} and \code{line} (\code{NA} for a
#'       generated unknown-parent id).}
#'     \item{\code{smallerLines}}{a data frame with one row: the number of
#'       smaller lines (\code{lines}), their \code{animals}, how many of
#'       those have no recorded parent and no offspring (\code{noRelatives}),
#'       and how many are \code{living}.}
#'     \item{\code{minLineSize}}{the \code{minLineSize} used, as an
#'       integer.}
#'   }
#' @seealso \code{\link{drawColonyOverview}}
#' @examples
#' library(nprcgenekeepr)
#' overview <- makeColonyOverview(nprcgenekeepr::examplePedigree)
#' head(overview$lines)
#' head(overview$links)
#' overview$smallerLines
#' @export
makeColonyOverview <- function(ped, minLineSize = 10L) {
  .checkPedColumns(ped, "makeColonyOverview")
  if (!is.numeric(minLineSize) || length(minLineSize) != 1L ||
        !is.finite(minLineSize) || minLineSize < 1.0 ||
        minLineSize != round(minLineSize)) {
    stop("makeColonyOverview() requires 'minLineSize' to be one whole ",
         "number of at least 1.")
  }
  minLineSize <- as.integer(minLineSize)
  maternal <- .maternalLines(ped, "makeColonyOverview")
  id <- maternal$id
  sire <- maternal$sire
  dam <- maternal$dam
  real <- maternal$real
  line <- maternal$line
  ## Each row's sire row, kept only when the sire is a real animal of the
  ## pedigree.
  sireRow <- .realParentRow(sire, id, real)

  lineIds <- sort(unique(line[real]), method = "radix")
  lineIndex <- match(line, lineIds)
  nLines <- length(lineIds)
  living <- real & isLivingAnimal(ped)
  animalsPer <- tabulate(lineIndex, nbins = nLines)
  livingPer <- tabulate(lineIndex[living], nbins = nLines)
  drawn <- animalsPer >= minLineSize

  links <- .lineLinks(lineIndex, lineIndex[sireRow], drawn, lineIds)
  linkedPer <- tabulate(c(match(links$line1, lineIds),
                          match(links$line2, lineIds)), nbins = nLines)

  small <- real & !drawn[lineIndex]
  hasParent <- .isRecordedParent(sire, ped) | .isRecordedParent(dam, ped)
  hasOffspring <- id %in% c(sire[!is.na(sire)], dam[!is.na(dam)])
  list(
    lines = data.frame(line = lineIds[drawn], animals = animalsPer[drawn],
                       living = livingPer[drawn],
                       linkedLines = linkedPer[drawn],
                       stringsAsFactors = FALSE),
    links = links,
    animals = data.frame(id = id, line = line, stringsAsFactors = FALSE),
    smallerLines = data.frame(
      lines = length(unique(line[small])),
      animals = sum(small),
      noRelatives = sum(small & !hasParent & !hasOffspring),
      living = sum(small & living)
    ),
    minLineSize = minLineSize
  )
}

#' Stop unless ped is a data frame with id, sire and dam columns
#'
#' The check \code{makeColonyOverview()} and
#' \code{getMaternalLinePedigree()} share (S1154). The error names the
#' function the user called and carries that call, as when each function made
#' the check itself.
#'
#' @param ped the caller's \code{ped} argument.
#' @param caller the caller's name, without parentheses, for the message.
#' @return \code{NULL}, invisibly, when \code{ped} is acceptable.
#' @noRd
.checkPedColumns <- function(ped, caller) {
  if (!is.data.frame(ped)) {
    stop(simpleError(
      paste0(caller, "() requires 'ped' to be a data frame with id, sire ",
             "and dam columns."),
      call = sys.call(-1L)
    ))
  }
  missingCols <- setdiff(c("id", "sire", "dam"), names(ped))
  if (length(missingCols) > 0L) {
    stop(simpleError(
      paste0(caller, "() requires 'ped' to have the columns id, sire and ",
             "dam; missing: ", toString(missingCols), "."),
      call = sys.call(-1L)
    ))
  }
  invisible(NULL)
}

#' Each pedigree row's maternal line
#'
#' The line \code{makeColonyOverview()} and \code{getMaternalLinePedigree()}
#' share (S1154): each real animal's dams are followed back to the founding
#' dam, whose id names the line; a generated unknown-parent id is in no line.
#'
#' @param ped a pedigree data frame with \code{id}, \code{sire} and
#'   \code{dam} columns.
#' @param caller the caller's name, without parentheses, for the message on
#'   a loop in the dams.
#' @return A list of five vectors, one element per row: \code{id},
#'   \code{sire} and \code{dam} as text, \code{real} (\code{TRUE} for a
#'   real animal, not a generated unknown-parent id) and \code{line} (the
#'   founding dam's id, \code{NA} for a generated unknown-parent id).
#' @noRd
.maternalLines <- function(ped, caller) {
  id <- as.character(ped[["id"]])
  dam <- as.character(ped[["dam"]])
  standIn <- isGeneratedUnknownId(id, ped = ped)
  real <- !is.na(standIn) & !standIn
  ## Each row's dam row, kept only when the dam is a real animal of the
  ## pedigree.
  damRow <- .realParentRow(dam, id, real)
  line <- id[.foundingDamRow(damRow, id, caller)]
  line[!real] <- NA_character_
  list(id = id, sire = as.character(ped[["sire"]]), dam = dam, real = real,
       line = line)
}

#' The row of each animal's parent, when the parent is a real animal
#'
#' @param parent character vector of parent ids, one per row.
#' @param id character vector of the pedigree's ids.
#' @param real logical vector, \code{TRUE} for a row that is a real animal
#'   (not a generated unknown-parent id).
#' @return An integer vector of rows, \code{NA} where the parent is missing,
#'   not in the pedigree, or not a real animal.
#' @noRd
.realParentRow <- function(parent, id, real) {
  row <- match(parent, id)
  row[!is.na(row) & !real[row]] <- NA_integer_
  row
}

#' The row of each animal's founding dam
#'
#' Follows each row's dam back until a row with no dam. Stops when that
#' takes more steps than the pedigree has rows: some animal is then its own
#' maternal ancestor, and the message names one in the loop.
#'
#' @param damRow integer vector: each row's dam row, \code{NA} for none.
#' @param id character vector of the pedigree's ids.
#' @param caller the calling function's name, without parentheses, for the
#'   message.
#' @return An integer vector of rows, one per row.
#' @noRd
.foundingDamRow <- function(damRow, id, caller) {
  founder <- seq_along(damRow)
  for (step in seq_along(damRow)) {
    upward <- damRow[founder]
    moving <- !is.na(upward)
    if (!any(moving)) {
      return(founder)
    }
    founder[moving] <- upward[moving]
  }
  stuck <- founder[!is.na(damRow[founder])]
  if (length(stuck) > 0L) {
    stop(caller, "() found a loop in the dams: animal ",
         id[[stuck[[1L]]]], " is its own maternal ancestor.")
  }
  founder
}

#' The links between drawn lines
#'
#' @param youngLine integer vector: each row's line, as an index into
#'   \code{lineIds}, \code{NA} for a generated unknown-parent id.
#' @param sireLine integer vector: the line of each row's sire, \code{NA}
#'   when the sire is not a real animal of the pedigree.
#' @param drawn logical vector, one per line: is the line drawn?
#' @param lineIds character vector of line ids in radix order.
#' @return The \code{links} data frame of \code{\link{makeColonyOverview}}.
#' @noRd
.lineLinks <- function(youngLine, sireLine, drawn, lineIds) {
  cross <- !is.na(youngLine) & !is.na(sireLine)
  cross[cross] <- drawn[youngLine[cross]] & drawn[sireLine[cross]] &
    youngLine[cross] != sireLine[cross]
  young <- youngLine[cross]
  sires <- sireLine[cross]
  first <- pmin(young, sires)
  second <- pmax(young, sires)
  ## lineIds is in radix order, so the lower index is the line that sorts
  ## first. Pairs are keyed as numbers, ordered by line1 and then line2.
  nLines <- length(lineIds)
  key <- (as.numeric(first) - 1.0) * nLines + second
  pairKeys <- sort(unique(key))
  pair <- match(key, pairKeys)
  inSecond <- young == second
  young1in2 <- tabulate(pair[inSecond], nbins = length(pairKeys))
  young2in1 <- tabulate(pair[!inSecond], nbins = length(pairKeys))
  data.frame(
    line1 = lineIds[(pairKeys - 1.0) %/% nLines + 1.0],
    line2 = lineIds[(pairKeys - 1.0) %% nLines + 1.0],
    young = young1in2 + young2in1,
    young1in2 = young1in2,
    young2in1 = young2in1,
    stringsAsFactors = FALSE
  )
}

#' Is each parent a recorded one?
#'
#' A parent is recorded when it is named and is not a generated
#' unknown-parent id, whether or not it has a row in the pedigree.
#'
#' @param parent character vector of parent ids.
#' @param ped the pedigree, for its \code{placeholder} column.
#' @return A logical vector, never \code{NA}.
#' @noRd
.isRecordedParent <- function(parent, ped) {
  standIn <- isGeneratedUnknownId(parent, ped = ped)
  !is.na(parent) & !is.na(standIn) & !standIn
}
