## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Rank animals by the app's Combined (kinship - uniqueness) score
#'
#' Part of Genetic Value Analysis
#'
#' Puts a genetic value report in the order the Genetic Value Analysis tab
#' shows by default, its \emph{Combined (kinship - uniqueness)} ranking
#' scheme. \code{\link{reportGV}} itself orders its report in tiers, the
#' tab's \emph{Categorical (priority order)} scheme; the tab calls this
#' function for its default, so a script and the app rank animals the same
#' way.
#'
#' Each animal's score is its mean kinship (\code{indivMeanKin}) minus its
#' genome uniqueness (\code{gu}), each measured in standard deviations from
#' the average of all the animals in \code{report}, the
#' \code{"Undetermined"} ones too, as \code{\link{reportGV}}'s
#' \code{zScores} column is for mean kinship. Animals are ranked from the
#' smallest score up. Measured this way both values count: genome
#' uniqueness is a percentage and mean kinship a much smaller coefficient,
#' so their plain difference would rank animals by genome uniqueness alone.
#' When every animal has the same value of one of the two, the other alone
#' decides the order. Animals that \code{\link{reportGV}} rates
#' \code{"Undetermined"} in its \code{value} column (founders with no
#' recorded origin) come last, in score order among themselves. Animals with
#' equal scores keep the order they had in \code{report}, and an animal
#' missing either value comes after every scored animal but before the
#' \code{"Undetermined"} ones.
#'
#' @param report a data.frame of genetic value results with numeric columns
#' \code{indivMeanKin} and \code{gu}, such as the \code{report} element of
#' the list \code{\link{reportGV}} returns. A \code{value} column is optional;
#' when present, its \code{"Undetermined"} animals are ranked last. Every
#' other column is returned unchanged.
#' @return \code{report} in the Combined order, with its \code{rank} column
#' (added last when absent) set to the integers 1 to the number of rows.
#'
#' @seealso \code{\link{reportGV}}, \code{\link{rankSubjects}}
#' @export
#' @examples
#' library(nprcgenekeepr)
#' focal <- as.character(nprcgenekeepr::focalAnimals$id)
#' ped <- setPopulation(nprcgenekeepr::examplePedigree, focal)
#' ped <- trimPedigree(probands = focal, ped = ped)
#' set.seed(1L)
#' rpt <- reportGV(ped, guIter = 200L)$report
#' combined <- rankCombined(rpt)
#' head(combined[, c("id", "indivMeanKin", "gu", "value", "rank")])
rankCombined <- function(report) {
  if (!is.data.frame(report)) {
    stop(
      "report must be a data frame, such as the $report element of ",
      "reportGV()'s result",
      call. = FALSE
    )
  }
  needed <- c("indivMeanKin", "gu")
  missingCols <- needed[!needed %in% names(report)]
  if (length(missingCols) > 0L) {
    stop(
      "report is missing the column(s) ",
      toString(missingCols),
      call. = FALSE
    )
  }
  notNumeric <- needed[!vapply(report[needed], is.numeric, logical(1L))]
  if (length(notNumeric) > 0L) {
    stop(
      "report's column(s) ", toString(notNumeric),
      " must be numeric",
      call. = FALSE
    )
  }

  report$rank <- rank(standardScore(report$indivMeanKin) -
                        standardScore(report$gu))
  demote <- if ("value" %in% names(report)) {
    !is.na(report$value) & report$value == valueLabels[["undetermined"]]
  } else {
    rep(FALSE, nrow(report))
  }
  report <- report[order(demote, report$rank), ]
  report$rank <- seq_len(nrow(report))
  report
}

#' Each value's distance from the average in standard deviations
#'
#' Measures over the values that are present; a missing value stays missing.
#' When the values have no spread (all equal, or only one), every present
#' value scores 0, so the column drops out of a difference of scores.
#'
#' @param x numeric vector.
#' @return numeric vector the length of \code{x}.
#' @noRd
standardScore <- function(x) {
  spread <- stats::sd(x, na.rm = TRUE)
  if (is.na(spread) || spread == 0.0) {
    return(ifelse(is.na(x), NA_real_, 0.0))
  }
  (x - mean(x, na.rm = TRUE)) / spread
}
