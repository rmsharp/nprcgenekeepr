## Loaded by testthat before each test file in this folder: the checks
## several test files share.

## Both scratch libraries: CMP_LIB (the comparators, installComparators.R)
## and NPG_LIB (nprcgenekeepr installed from HEAD).
libsReady <- function() {
  libs <- Sys.getenv(c("CMP_LIB", "NPG_LIB"))
  all(nzchar(libs)) && all(dir.exists(libs))
}

chromeReady <- function() {
  !is.null(tryCatch(chromote::find_chrome(), error = function(e) NULL))
}

## A file that starts with the PNG signature.
isPng <- function(file) {
  signature <- as.raw(c(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a))
  file.exists(file) && identical(readBin(file, "raw", 8L), signature)
}
