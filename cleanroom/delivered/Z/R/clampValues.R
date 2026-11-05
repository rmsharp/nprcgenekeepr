# Returns x as a double vector, keeping only its names, with each value
# below lower set to lower and each value above upper set to upper.
clampValues <- function(x, lower = -Inf, upper = Inf) {
  if (!is.numeric(x)) {
    stop("x must be numeric", call. = FALSE)
  }
  isOneNumber <- function(value) {
    is.numeric(value) && length(value) == 1L && !is.na(value)
  }
  if (!isOneNumber(lower) || !isOneNumber(upper)) {
    stop("lower and upper must each be one number", call. = FALSE)
  }
  if (lower > upper) {
    stop("lower must not exceed upper", call. = FALSE)
  }
  result <- as.double(x)
  result[which(result < lower)] <- as.double(lower)
  result[which(result > upper)] <- as.double(upper)
  names(result) <- names(x)
  result
}
