## Loaded by testthat before each test file in this folder. test_file() runs
## a test with tools/cleanroom/ as its working directory and loads only this
## folder's helpers, so the shared findRepoRoot() is sourced from tools/.
# nolint next: undesirable_function_linter.
source(file.path("..", "helper-repoRoot.R"))

## Sources a clean-room script from this folder when it exists, so that before
## the script is written (RED) each test fails on its own rather than the whole
## file failing to load.
sourceCleanroomScript <- function(name) {
  if (file.exists(name)) source(name) # nolint: undesirable_function_linter.
}

## The same for a script elsewhere in the repository, given as path pieces
## from its top folder (for example the container's cleanroom/container/).
sourceRepoScript <- function(...) {
  path <- file.path(findRepoRoot(), ...) # nolint: object_usage_linter.
  if (file.exists(path)) source(path) # nolint: undesirable_function_linter.
}
