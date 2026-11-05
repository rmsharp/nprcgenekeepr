# Returns a single string showing the data frame `object` as a table: a line
# of headers, then one line per row, each column centred to a common width.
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
