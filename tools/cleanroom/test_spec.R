## Tests for the clean-room specification folders
## (docs/planning/cleanroom-rewrite-plan.md section 4.2 and Phase 2):
## cleanroom/spec/common/, shared by every batch (the implementer brief
## CLAUDE.md, TDD.md, STYLE.md, .lintr, ALLOWED.md), and the toy batch Z,
## clampValues(), a small function unrelated to pedigrees that the Phase 2
## dry run sends through the wall. The reference clampValues() below lives
## only here, on this side of the wall: it shows that Z's acceptance tests
## can pass and that its saved results are right.
## The Docker block needs NPRC_RUN_DOCKER=true and Docker running.
## Run from the project root:
##   Rscript -e 'testthat::test_file("tools/cleanroom/test_spec.R")'

library(testthat) # nolint: undesirable_function_linter.

## Paths below are bundle, container and git paths, which use "/" on every
## system; the container paths are absolute by design.
# nolint start: nonportable_path_linter, absolute_path_linter.

sourceCleanroomScript("similarity.R")
sourceRepoScript("cleanroom", "container", "nameScan.R")
sourceCleanroomScript("exportBatch.R")

repoRoot <- findRepoRoot()
cleanroomDir <- file.path(repoRoot, "cleanroom")
commonDir <- file.path(cleanroomDir, "spec", "common")
batchDir <- file.path(cleanroomDir, "spec", "Z")

readSpec <- function(...) {
  path <- file.path(cleanroomDir, "spec", ...)
  if (file.exists(path)) readLines(path, warn = FALSE) else character(0L)
}

listed <- function(dir) {
  sort(list.files(dir, recursive = TRUE, all.files = TRUE), method = "radix")
}

allowlist <- c("Matrix", "quadprog", "stringi", "testthat", "withr", "lintr")

referenceClamp <- c(
  "clampValues <- function(x, lower = -Inf, upper = Inf) {",
  "  if (!is.numeric(x)) stop(\"x must be numeric\", call. = FALSE)",
  "  single <- function(v) is.numeric(v) && length(v) == 1L && !is.na(v)",
  "  if (!single(lower) || !single(upper)) {",
  "    stop(\"lower and upper must each be one number\", call. = FALSE)",
  "  }",
  "  if (lower > upper) stop(\"lower must not exceed upper\", call. = FALSE)",
  "  out <- as.double(x)",
  "  out[!is.na(out) & out < lower] <- lower",
  "  out[!is.na(out) & out > upper] <- upper",
  "  names(out) <- names(x)",
  "  out",
  "}"
)

referenceFunction <- function() {
  env <- new.env()
  eval(parse(text = referenceClamp), env)
  env$clampValues
}

## ---- spec/common ----

test_that("spec/common holds the brief and its four companions only", {
  expect_identical(
    listed(commonDir),
    c(".lintr", "ALLOWED.md", "CLAUDE.md", "STYLE.md", "TDD.md")
  )
})

test_that("TDD.md holds CLAUDE.md's TDD contract word for word", {
  claude <- readLines(file.path(repoRoot, "CLAUDE.md"), warn = FALSE)
  start <- which(claude == "## Development Process Contract")
  expect_length(start, 1L)
  end <- start + which(claude[-seq_len(start)] == "---")[[1L]] - 1L
  contract <- claude[start:end]
  contract <- contract[seq_len(max(which(nzchar(contract))))]
  tdd <- readSpec("common", "TDD.md")
  at <- which(tdd == contract[[1L]])
  expect_length(at, 1L)
  expect_identical(tdd[at + seq_along(contract) - 1L], contract)
})

test_that(".lintr is this repository's .lintr", {
  expect_identical(
    unname(tools::md5sum(file.path(commonDir, ".lintr"))),
    unname(tools::md5sum(file.path(repoRoot, ".lintr")))
  )
})

test_that("ALLOWED.md names the image's allowlist and the helper files", {
  allowed <- paste(readSpec("common", "ALLOWED.md"), collapse = "\n")
  for (package in allowlist) {
    expect_match(allowed, sprintf("`%s`", package), fixed = TRUE,
                 info = package)
  }
  dockerfile <- readLines(file.path(cleanroomDir, "container", "Dockerfile"))
  install <- grep("install.packages(", dockerfile, fixed = TRUE, value = TRUE)
  expect_true(all(vapply(allowlist, function(package) {
    grepl(sprintf("\"%s\"", package), install, fixed = TRUE)
  }, NA)))
  helpers <- file.path(commonDir, "helpers")
  if (dir.exists(helpers)) {
    for (file in listed(helpers)) {
      sum <- unname(tools::sha256sum(file.path(helpers, file)))
      expect_match(allowed, sum, fixed = TRUE, info = file)
    }
  } else {
    expect_match(allowed, "No helper files are supplied", fixed = TRUE)
  }
})

test_that("the brief states every rule of the wall", {
  brief <- paste(readSpec("common", "CLAUDE.md"), collapse = "\n")
  for (rule in c(
    "/opt/cleanroom/selfcheck.sh", "/work/questions.md", "/work/out/R/",
    "/work/out/tests/", "MANIFEST.sha256", "TDD.md", "AskUserQuestion",
    "the source of base R", "/opt/cleanroom/collect-evidence.sh",
    "lintr::lint_dir(\"out/R\")"
  )) {
    expect_match(brief, rule, fixed = TRUE, info = rule)
  }
})

## ---- the toy batch Z ----

test_that("spec/Z holds the toy batch's files", {
  expect_identical(
    listed(batchDir),
    c("SPEC.md", "budget.md", "cases/clampValues.rds",
      "expected/clampValues.rds", "tests/testthat/helper-delivered.R",
      "tests/testthat/test-clampValues.R")
  )
})

## A work folder as export makes it (the bundle at its top), with out/R/
## empty or holding the reference clampValues().
workCopy <- function(withCode, root = tempfile("work")) {
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  files <- bundleFiles("Z", cleanroomDir)
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  copyFiles(
    file.path(cleanroomDir, files$source), file.path(root, files$target)
  )
  dir.create(file.path(root, "out", "R"), recursive = TRUE)
  if (withCode) {
    writeLines(referenceClamp, file.path(root, "out", "R", "clampValues.R"))
  }
  root
}

## Runs Z's acceptance tests in a fresh R process: c(blocks, failing).
acceptance <- function(work) {
  # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
  result <- withr::with_dir(work, runCommand(
    "Rscript",
    c("--vanilla", "-e", shQuote(paste(
      "r <- as.data.frame(testthat::test_dir('tests/testthat',",
      "reporter = 'silent', stop_on_failure = FALSE));",
      "cat('RESULT', nrow(r), sum(r$failed > 0 | r$error), '\\n')"
    ))),
    # Reads the library paths; it does not set them.
    # nolint next: undesirable_function_linter.
    env = c(R_LIBS = paste(.libPaths(), collapse = ":"))
  ))
  line <- grep("^RESULT ", result$output, value = TRUE)
  if (length(line) != 1L) {
    return(c(blocks = NA_integer_, failing = NA_integer_))
  }
  counts <- as.integer(strsplit(line, " ", fixed = TRUE)[[1L]][2L:3L])
  c(blocks = counts[[1L]], failing = counts[[2L]])
}

test_that("Z's acceptance tests all fail when no code is delivered", {
  counts <- acceptance(workCopy(withCode = FALSE))
  expect_gt(counts[["blocks"]], 4L)
  expect_identical(counts[["failing"]], counts[["blocks"]])
})

test_that("Z's acceptance tests pass with the reference clampValues()", {
  counts <- acceptance(workCopy(withCode = TRUE))
  expect_gt(counts[["blocks"]], 4L)
  expect_identical(counts[["failing"]], 0L)
})

test_that("Z's saved results are the reference's results on its cases", {
  cases <- readRDS(file.path(batchDir, "cases", "clampValues.rds"))
  expected <- readRDS(file.path(batchDir, "expected", "clampValues.rds"))
  expect_gte(length(cases), 8L)
  expect_named(expected, names(cases))
  clamp <- referenceFunction()
  for (name in names(cases)) {
    expect_identical(do.call(clamp, cases[[name]]), expected[[name]],
                     info = name)
  }
})

test_that("batch Z passes the export check against the originals cache", {
  originals <- file.path(cleanroomDir, "originals")
  skip_if_not(dir.exists(originals),
              "no originals cache: run tools/cleanroom/fetchOriginals.R")
  result <- checkBundle(
    "Z", cleanroomDir,
    file.path(repoRoot, "tools", "cleanroom", "results", "fingerprints.txt")
  )
  expect_identical(nrow(result$problems), 0L,
                   info = paste(result$problems$detail, collapse = "\n"))
  expect_true(result$ok)
})

## ---- the Docker block ----

dockerReady <- function() {
  identical(Sys.getenv("NPRC_RUN_DOCKER"), "true") &&
    nzchar(Sys.which("docker")) &&
    identical(suppressWarnings(system2(
      "docker", "info",
      stdout = FALSE, stderr = FALSE
    )), 0L)
}

imageTag <- "nprc-cleanroom:test"

## Runs a command in a run.sh container holding a work copy of Z.
inContainer <- function(withCode, command) {
  workRoot <- tempfile("work")
  workCopy(withCode, file.path(workRoot, "Z"))
  if (!identical(suppressWarnings(system2(
    "docker", c("image", "inspect", imageTag),
    stdout = FALSE, stderr = FALSE
  )), 0L)) {
    system2("docker", c("build", "-t", imageTag,
                        file.path(cleanroomDir, "container")),
            stdout = FALSE, stderr = FALSE)
  }
  # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
  result <- runCommand(
    "/bin/bash",
    c(file.path(cleanroomDir, "container", "run.sh"), "Z", command),
    env = c(CLEANROOM_WORK_ROOT = workRoot, CLEANROOM_IMAGE = imageTag)
  )
  result$work <- file.path(workRoot, "Z")
  result
}

test_that("Z's bundle passes all five self-check lines in the container", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  result <- inContainer(FALSE, "/opt/cleanroom/selfcheck.sh")
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  expect_identical(sum(grepl("^[1-5] PASS ", result$output)), 5L)
})

test_that("in the container Z's tests fail with no code, pass with it", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  run <- c("Rscript", "-e", shQuote(paste(
    "r <- as.data.frame(testthat::test_dir('tests/testthat',",
    "reporter = 'silent', stop_on_failure = FALSE));",
    "cat('RESULT', nrow(r), sum(r$failed > 0 | r$error), '\\n')"
  )))
  counts <- function(output) {
    line <- grep("^RESULT ", output, value = TRUE)
    as.integer(strsplit(line, " ", fixed = TRUE)[[1L]][2L:3L])
  }
  without <- counts(inContainer(FALSE, run)$output)
  expect_gt(without[[1L]], 4L)
  expect_identical(without[[2L]], without[[1L]])
  with <- counts(inContainer(TRUE, run)$output)
  expect_identical(with[[2L]], 0L)
})

# nolint end
