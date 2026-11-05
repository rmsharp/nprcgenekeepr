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

## Runs a command with environment variables set (a named vector) and
## returns its exit status and its output, standard error included.
runCommand <- function(command, args = character(0L), env = character(0L)) {
  out <- withr::with_envvar(env, suppressWarnings(system2(
    command, args,
    stdout = TRUE, stderr = TRUE
  )))
  status <- attr(out, "status")
  list(status = if (is.null(status)) 0L else status, output = out)
}

## Runs one of this folder's scripts with Rscript from the project root:
## its exit status and output, as runCommand() gives them.
runScript <- function(script, args = character(0L)) {
  # nolint next: object_usage_linter. findRepoRoot() is sourced above.
  withr::with_dir(findRepoRoot(), runCommand(
    "Rscript", c(file.path("tools", "cleanroom", script), args)
  ))
}

## TRUE when the Docker tests are asked for (NPRC_RUN_DOCKER=true) and
## Docker is running; they build and use the image tagged imageTag.
dockerReady <- function() {
  identical(Sys.getenv("NPRC_RUN_DOCKER"), "true") &&
    nzchar(Sys.which("docker")) &&
    identical(suppressWarnings(system2(
      "docker", "info",
      stdout = FALSE, stderr = FALSE
    )), 0L)
}

imageTag <- "nprc-cleanroom:test"
