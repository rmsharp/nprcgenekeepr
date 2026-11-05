## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Convert a data frame to a character vector
#'
#' Each column is formatted with \code{format.data.frame()} and every
#' cell is centered in its column.
#'
#' @param object dataframe
#' Rows are joined with newline characters, so the result is one string.
#'
#' @param ... currently unused; accepted for compatibility with print methods.
#' @param digits the minimum number of significant digits to be used:
#' see print.default.
#' @param addRowNames single logical value. If \code{TRUE} (the default), the
#'  row names of the data frame are printed. Any other value, including a
#'  character vector, is treated as \code{FALSE}.
#' @return A character vector of length one holding the text representation of
#' the data.frame provided to the function, with rows separated by newline
#' characters.
#'
#' @export
#' @examples
#' library(nprcgenekeepr)
#' dataframe2string(nprcgenekeepr::pedOne)
dataframe2string <- function(object, ..., digits = NULL, addRowNames = TRUE) {
  nRow <- nrow(object)
  if (ncol(object) == 0L) {
    unit <- if (nRow == 1L) "row" else "rows"
    return(sprintf("data frame with 0 columns and %d %s", nRow, unit))
  }
  if (nRow == 0L) {
    return("<0 rows> (or 0-length row names)")
  }
  cells <- as.matrix(
    format.data.frame(object, digits = digits, na.encode = TRUE)
  )
  grid <- rbind(colnames(cells), unname(cells))
  if (isTRUE(addRowNames)) {
    grid <- cbind(c("", row.names(object)), grid)
  }
  grid <- unname(grid)
  for (j in seq_len(ncol(grid))) {
    column <- grid[, j]
    width <- max(0L, stringi::stri_length(column[!is.na(column)]))
    grid[, j] <- .padCells(column, width)
  }
  if (ncol(grid) == 1L) {
    return(paste(grid[, 1L], collapse = ""))
  }
  lines <- apply(grid, 1L, paste, collapse = "")
  paste(lines, collapse = "\n")
}

# Returns `cells` centred in `width` display columns (an odd extra space
# goes on the right); cells already that wide are unchanged and missing
# cells become the text "NA".
.padCells <- function(cells, width) {
  shortfall <- pmax(width - stringi::stri_width(cells), 0L)
  left <- shortfall %/% 2L
  padded <- paste0(strrep(" ", left), cells, strrep(" ", shortfall - left))
  padded[is.na(cells)] <- "NA"
  padded
}
