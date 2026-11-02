## Loaded by testthat before each test file in this folder. Sources a
## comparison script from the folder above when it exists, so that before
## the script is written (RED) each test fails on its own rather than the
## whole file failing to load.
sourceComparisonScript <- function(name) {
  script <- file.path("..", name)
  if (file.exists(script)) source(script) # nolint: undesirable_function_linter.
}
