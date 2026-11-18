## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Convert character date columns to Date type
#'
#' Part of Pedigree Curation
#'
## ##  rmsutilityr get_and_or_list
## ##  rmsutilityr is_valid_date_str
#'
#' @param ped a dataframe of pedigree information that may contain birth,
#' death, departure, or exit dates. The fields are optional, but will be used
#' if present.(optional fields: birth, death, departure, and exit). If it has a
#' \code{recordStatus} column, only the records marked \code{"added"} (animals
#' added as stand-ins for unknown parents) are left unconverted. Every other
#' record, including one whose \code{recordStatus} is \code{NA} or not
#' recognized, is a real animal and has its dates converted and checked.
#' @param timeOrigin date object used by \code{as.Date} to set \code{origin}.
#' @param reportErrors logical value. If \code{FALSE} (default), an invalid
#' date stops with an error naming the column and the rows. If \code{TRUE},
#' every date column is scanned and the converted pedigree is not returned;
#' instead the result is a sorted character vector of the row numbers with an
#' invalid date (a row is repeated once for each column in which it has one),
#' or \code{NULL} when there are none. Row numbers, here and in the error
#' message, are positions in \code{ped} as passed in, so records marked
#' \code{"added"} count toward the numbering wherever they sit.
#' @return A dataframe with an updated table with date columns converted from
#' \code{character} data type to \code{Date} data type. A date must be in the
#' form \code{YYYY-MM-DD} (month and day may have one digit), or
#' \code{YYYYMMDD} when no date in the column has a separator. A year before
#' 1000 is invalid. A value that does not conform is an error (see
#' \code{reportErrors}), not set to NA. NA values and blank strings are left
#' as NA. A date column must be \code{character}, \code{factor},
#' \code{logical}, \code{integer} or \code{Date}; any other class stops with
#' an error. Records marked \code{"added"} are not checked and are returned
#' after the other records. With \code{reportErrors = TRUE} see that
#' argument instead.
#'
#' @importFrom stringi stri_trim_both stri_c
#' @export
#' @examples
#' library(lubridate)
#' set_seed(10)
#' someBirthDates <- paste0(
#'   sample(seq(0, 15, by = 3), 10,
#'     replace = TRUE
#'   ) + 2000, "-",
#'   sample(1:12, 10, replace = TRUE), "-",
#'   sample(1:28, 10, replace = TRUE)
#' )
#' someBadBirthDates <- paste0(
#'   sample(1:12, 10, replace = TRUE), "-",
#'   sample(1:28, 10, replace = TRUE), "-",
#'   sample(seq(0, 15, by = 3), 10,
#'     replace = TRUE
#'   ) + 2000
#' )
#' someDeathDates <- sample(someBirthDates, length(someBirthDates),
#'   replace = FALSE
#' )
#' someDepartureDates <- sample(someBirthDates, length(someBirthDates),
#'   replace = FALSE
#' )
#' ped1 <- data.frame(
#'   birth = someBadBirthDates, death = someDeathDates,
#'   departure = someDepartureDates
#' )
#' someDates <- ymd(someBirthDates)
#' ped2 <- data.frame(
#'   birth = someDates, death = someDeathDates,
#'   departure = someDepartureDates
#' )
#' ped3 <- data.frame(
#'   birth = someBirthDates, death = someDeathDates,
#'   departure = someDepartureDates
#' )
#' someNADeathDates <- someDeathDates
#' someNADeathDates[c(1, 3, 5)] <- ""
#' someNABirthDates <- someDates
#' someNABirthDates[c(2, 4, 6)] <- NA
#' ped4 <- data.frame(
#'   birth = someNABirthDates, death = someNADeathDates,
#'   departure = someDepartureDates
#' )
#'
#' ## convertDate identifies bad dates
#' result <- tryCatch(
#'   {
#'     convertDate(ped1)
#'   },
#'   warning = function(w) {
#'     print("Warning in date")
#'   },
#'   error = function(e) {
#'     print("Error in date")
#'   }
#' )
#'
#' ## convertDate with error flag returns error list and not an error
#' convertDate(ped1, reportErrors = TRUE)
#'
#' ## convertDate recognizes good dates
#' all(is.Date(convertDate(ped2)$birth))
#' all(is.Date(convertDate(ped3)$birth))
#'
#' ## convertDate handles NA and empty character string values correctly
#' convertDate(ped4)
convertDate <- function(ped, timeOrigin = as.Date("1970-01-01"),
                        reportErrors = FALSE) {
  ## Ignore records added because of unknown parents (isAddedRecord() says
  ## which); its mask has no NA, so the row subscripts below cannot return an
  ## all-NA phantom row.
  pedRows <- seq_len(nrow(ped))
  if (any("recordStatus" %in% names(ped))) {
    isAdded <- isAddedRecord(ped$recordStatus)
    addedPed <- ped[isAdded, ]
    ped <- ped[!isAdded, ]
    pedRows <- pedRows[!isAdded]
    if (nrow(ped) == 0L) {
      return(rbind(ped, addedPed))
    }
  }

  headers <- tolower(names(ped))
  headers <- headers[headers %in% getDateColNames()]
  format <- "%Y-%m-%d"
  invalid_date_rows <- NULL
  for (header in headers) {
    dates <- ped[[header]]
    if (any(inherits(dates, c("factor", "logical", "integer")))) {
      dates <- as.character(dates)
    }
    if (inherits(dates, "Date")) {
      dates <- removeEarlyDates(dates, 1000L)
      originalNAs <- is.na(dates)
      dates <- dates[!originalNAs]
    } else if (inherits(dates, "character")) {
      dates[!nzchar(stri_trim_both(dates))] <- NA
      ped[[header]] <- dates
      originalNAs <- is.na(dates)
      dates <- dates[!originalNAs]
      if (length(dates) > 0L) {
        dates <- insertSeparators(dates)
        dates <- as.Date(dates,
          format = format, origin = timeOrigin,
          optional = TRUE
        )
        dates <- removeEarlyDates(dates, 1000L)
      }
    } else {
      stop(stri_c(
        "class(dates) is not 'character', 'factor', 'integer', or ",
        "'Date' it is == ", class(dates)
      ))
    }

    if (anyNA(dates)) {
      goodAndBadDates <- ifelse(is.na(dates), "bad", "good")
      originalDates <- as.character(ped[[header]])
      originalDates[originalNAs] <- "good"
      originalDates[!originalNAs] <- goodAndBadDates
      if (reportErrors) {
        invalid_date_rows <- c(
          invalid_date_rows,
          pedRows[originalDates == "bad"]
        )
        next
      }
      rowNums <- get_and_or_list(pedRows[originalDates == "bad"], "and")
      stop(
        "Column '", header, "' has invalid dates on row(s) ",
        rowNums, "."
      )
    }
    ped[!originalNAs, header] <- dates
    ped[originalNAs, header] <- NA # For those NAs from dates <= 1000 CE
    ped[[header]] <- as.Date(as.integer(ped[[header]]), origin = timeOrigin)
  }
  if (reportErrors) {
    if (!is.null(invalid_date_rows)) {
      invalid_date_rows <- as.character(sort(invalid_date_rows))
    }
    invalid_date_rows
  } else {
    ## Add back records of unknown parents
    if (any("recordStatus" %in% names(ped))) {
      ped <- rbind(ped, addedPed)
    }
    ped
  }
}

#' Convert one date column held as text to Dates
#'
#' Reads \code{dates} as \code{\link{convertDate}} reads the date column
#' named \code{column} (S1186), so a date that cannot be read stops with that
#' column's name and its rows, the positions in \code{dates}.
#'
#' @param dates character vector of dates.
#' @param column the column's name, one of \code{getDateColNames()}; it names
#' the column in the error message.
#' @param reportErrors passed to \code{convertDate()}: \code{TRUE} returns the
#' rows with a date that cannot be read (\code{NULL} when there are none)
#' instead of the dates.
#' @return a Date vector, or with \code{reportErrors = TRUE} the rows as
#' \code{convertDate()} reports them.
#' @noRd
convertDateColumn <- function(dates, column, reportErrors = FALSE) {
  datesOnly <- data.frame(dates, stringsAsFactors = FALSE)
  names(datesOnly) <- column
  converted <- convertDate(datesOnly, reportErrors = reportErrors)
  if (reportErrors) converted else converted[[column]]
}
