## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## TRUE when `dir` is the top folder of a git checkout and git is installed. A
## test that reads the source repository through git skips unless this is TRUE:
## under R CMD check and covr the tests run from a copy that is no checkout.
## Moved here from test_examplePedigreeTxt.R (S1163) so that
## test_cranTarball.R asks the same question the same way.
isGitTopLevel <- function(dir) {
  if (!nzchar(Sys.which("git"))) return(FALSE)
  top <- suppressWarnings(system2("git", c("-C", shQuote(dir), "rev-parse",
                                           "--show-toplevel"),
                                  stdout = TRUE, stderr = FALSE))
  is.null(attr(top, "status")) && length(top) == 1L &&
    normalizePath(top) == normalizePath(dir)
}
