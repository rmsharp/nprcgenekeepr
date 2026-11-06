## The digest of a result too large to store whole (plan section 4.2): its
## type, its attributes listed by name, and the MD5 of its values written as
## little-endian bytes, 8 per number and 4 per whole number or logical value.
## Two results with the same digest hold the same values bit for bit, so this
## is as strict as identical() and stricter on one point: 0 and -0 differ.
## The values are written in chunks of chunkLength to a temporary file, so
## the digest of a large matrix needs no second copy of it in memory.
valuesDigest <- function(x, chunkLength = 1000000L) {
  if (is.object(x) || !typeof(x) %in% c("double", "integer", "logical")) {
    stop("valuesDigest() takes numbers or logical values", call. = FALSE)
  }
  file <- tempfile(fileext = ".bin")
  on.exit(unlink(file))
  con <- file(file, "wb")
  starts <- if (length(x)) seq(1L, length(x), by = chunkLength) else integer()
  for (start in starts) {
    end <- min(start + chunkLength - 1L, length(x))
    writeBin(x[start:end], con, endian = "little")
  }
  close(con)
  attributes <- attributes(x)
  if (!is.null(attributes)) {
    attributes <- attributes[order(names(attributes))]
  }
  list(
    type = typeof(x),
    attributes = attributes,
    md5 = unname(tools::md5sum(file))
  )
}
