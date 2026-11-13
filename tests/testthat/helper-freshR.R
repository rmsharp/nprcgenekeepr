## freshInstalledR() runs `lines` as a script in a fresh R (Rscript --vanilla)
## that sees this R's libraries, and returns the script's standard output.
## The fresh R loads the installed nprcgenekeepr, so the helper skips under
## covr and under pkgload::load_all(), where it would load some other installed
## copy: R CMD check and CI's R-CMD-check run the blocks that call it.
freshInstalledR <- function(lines) {
  skip_on_covr()
  skip_if(exists(".__DEVTOOLS__", envir = asNamespace("nprcgenekeepr"),
                 inherits = FALSE),
          "loaded by pkgload::load_all(); a fresh R would load another copy")
  script <- withr::local_tempfile(fileext = ".R")
  writeLines(lines, script)
  localChildLibraries()
  system2(file.path(R.home("bin"), "Rscript"),
          c("--vanilla", shQuote(script)), stdout = TRUE, stderr = FALSE)
}

## Sets R_LIBS to this R's libraries until the calling function returns, so an
## R it starts finds the same packages (renv's, in this repository). Used by
## freshInstalledR() and test_cranTarball.R's R CMD build (S1163).
localChildLibraries <- function(env = parent.frame()) {
  withr::local_envvar(R_LIBS = paste(.libPaths(),
                                     collapse = .Platform$path.sep),
                      .local_envir = env)
}
