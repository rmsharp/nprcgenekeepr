## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Get the age distribution for the pedigree
#'
#' Returns the pedigree with all animals, adding a \code{status} column
#' describing each animal as \code{ALIVE} or \code{DECEASED} and a
#' computed \code{age} column (age at exit for deceased animals). All
#' animals are returned, not only living ones. An animal is \code{DECEASED}
#' when it has an exit date or when its birth date is \code{NA}; otherwise it
#' is \code{ALIVE}. When \code{ped} is \code{NULL} (the default), the
#' packaged \code{qcPed} example data are used.
#'
#' The columns of \code{ped} are read by position, not by name: the first six
#' columns must be the id, sire, dam, sex, birth and exit values in that order,
#' and are renamed accordingly. Any further columns are dropped. If birth is
#' not in the fifth column and of class \code{Date}, \code{POSIXct} or
#' \code{character}, the error message reports that the birth column is of
#' the wrong class.
#'
#' Birth and exit dates held as text are read as \code{\link{qcStudbook}}
#' reads them, in the form \code{YYYY-MM-DD} (or \code{YYYYMMDD}); a date
#' that cannot be read stops with an error naming its rows. A blank exit means
#' the animal has not left; an exit of \code{"9999999999"} marks it
#' \code{DECEASED} with an unknown exit date.
#'
#' The lubridate package is used here because of the way the modern Gregorian
#' calendar is constructed, there is no straightforward arithmetic method
#' that produces a person’s age, stated according to common usage — common
#' usage meaning that a person’s age should always be an integer that
#' increases exactly on a birthday.
#'
#' @param ped data.frame whose first six columns are id, sire, dam, sex,
#' birth and exit, in that order (see Details above). Defaults to
#' \code{NULL}, which uses the packaged \code{qcPed} example data.
#' @return A pedigree with the six columns of \code{ped} (\code{id},
#' \code{sire}, \code{dam}, \code{sex}, \code{birth}, \code{exit}) and a
#' \code{status} column added, which describes the
#' animal as \code{ALIVE} or \code{DECEASED} and a \code{age} column added,
#' which has the animal's age in years or \code{NA} if it cannot be calculated.
#' The \code{exit} column values have been remapped to valid dates or \code{NA}.
#'
#' @importFrom lubridate interval duration
#' @importFrom utils read.csv
#' @export
#' @examples
#' library(nprcgenekeepr)
#' ped <- getPyramidAgeDist()
getPyramidAgeDist <- function(ped = NULL) {
  if (is.null(ped)) {
    ped <- nprcgenekeepr::qcPed
    ped$age <- NULL
    ped$gen <- NULL
  }
  colNames <- c("id", "sire", "dam", "sex", "birth", "exit_date")
  names(ped) <- colNames
  ped <- ped[, colNames]
  if (!any(inherits(ped$birth, c("Date", "POSIXct", "character")))) {
    stop("birth column must be of class 'Date', 'POSIXct', or 'character'")
  } else if (class(ped$birth)[[1L]] == "character") {
    ## Text dates are read as qcStudbook() reads them (S1186); one that
    ## cannot be read stops naming its row.
    ped$birth <- convertDate(data.frame(birth = ped$birth))$birth
  } else {
    ped$birth <- suppressWarnings(as.Date(ped$birth))
  }
  ## The status is set after the exit dates are read, so a blank exit cell
  ## means the animal has not left (S1186); "9999999999" is an unknown exit.
  unknownExit <- rep(FALSE, nrow(ped))
  if (!any(inherits(ped$exit_date, c("Date", "POSIXct", "character")))) {
    stop("exit_date column must be of class 'Date', 'POSIXct', or 'character'")
  } else if (class(ped$exit_date)[[1L]] == "character") {
    unknownExit <- !is.na(ped$exit_date) & ped$exit_date == "9999999999"
    ped$exit_date[unknownExit] <- NA
    ped$exit_date <- convertDate(data.frame(exit = ped$exit_date))$exit
  } else {
    ped$exit_date <- suppressWarnings(as.Date(ped$exit_date))
  }
  ped$status[is.na(ped$exit_date)] <- "ALIVE"
  ped$status[!is.na(ped$exit_date) | is.na(ped$birth) | unknownExit] <-
    "DECEASED"
  ped$age[is.na(ped$exit_date) & !is.na(ped$birth)] <-
    interval(
      start = ped$birth[is.na(ped$exit_date) &
        !is.na(ped$birth)],
      end = now()
    ) / duration(num = 1L, units = "years")
  ped$age[!is.na(ped$exit_date) & !is.na(ped$birth)] <-
    interval(
      start = ped$birth[!is.na(ped$exit_date) &
        !is.na(ped$birth)],
      end = ped$exit_date[!is.na(ped$exit_date) &
        !is.na(ped$birth)]
    ) /
      duration(num = 1L, units = "years")
  names(ped)[names(ped) == "exit_date"] <- "exit"
  ped
}
