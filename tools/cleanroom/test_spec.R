## Tests for the clean-room specification folders
## (docs/planning/cleanroom-rewrite-plan.md section 4.2 and Phase 2):
## cleanroom/spec/common/, shared by every batch (the implementer brief
## CLAUDE.md, TDD.md, STYLE.md, .lintr, ALLOWED.md), and the toy batch Z,
## clampValues(), a small function unrelated to pedigrees that the Phase 2
## dry run sends through the wall. The reference clampValues() below lives
## only here, on this side of the wall: it shows that Z's acceptance tests
## can pass and that its saved results are right. Batch A,
## dataframe2string() and .extractKinship2Structure() (plan Phase 3), takes
## today's code from R/ as its reference the same way.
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
    allFiles(commonDir),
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
    for (file in allFiles(helpers)) {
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
    allFiles(batchDir),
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

## The R expression that runs the acceptance tests in tests/testthat and
## prints "RESULT <blocks> <failing>", quoted for the shell.
acceptanceRun <- shQuote(paste(
  "r <- as.data.frame(testthat::test_dir('tests/testthat',",
  "reporter = 'silent', stop_on_failure = FALSE));",
  "cat('RESULT', nrow(r), sum(r$failed > 0 | r$error), '\\n')"
))

## The counts a RESULT line reports, c(blocks, failing); NA without one.
acceptanceCounts <- function(output) {
  line <- grep("^RESULT ", output, value = TRUE)
  if (length(line) != 1L) {
    return(c(blocks = NA_integer_, failing = NA_integer_))
  }
  counts <- as.integer(strsplit(line, " ", fixed = TRUE)[[1L]][2L:3L])
  c(blocks = counts[[1L]], failing = counts[[2L]])
}

## Runs Z's acceptance tests in a fresh R process: c(blocks, failing).
acceptance <- function(work) {
  # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
  result <- withr::with_dir(work, runCommand(
    "Rscript", c("--vanilla", "-e", acceptanceRun),
    # Reads the library paths; it does not set them.
    # nolint next: undesirable_function_linter.
    env = c(R_LIBS = paste(.libPaths(), collapse = ":"))
  ))
  acceptanceCounts(result$output)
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

## ---- batch A: dataframe2string() and .extractKinship2Structure() ----

batchDirA <- file.path(cleanroomDir, "spec", "A")

## Batch A's case sets, each named for its delivered file, with the function
## it tests.
setsA <- c(
  dataframe2string = "dataframe2string",
  extractKinship2Structure = ".extractKinship2Structure"
)

## Today's code for batch A, read from R/ in this working tree: the lines of
## each delivered file, named as the brief names them. It is the reference
## that shows A's acceptance tests can pass; it never crosses the wall.
todaysCodeA <- function() {
  lines <- function(file) {
    readLines(file.path(repoRoot, "R", file), warn = FALSE)
  }
  list(
    dataframe2string.R = c(
      "stri_length <- stringi::stri_length",
      "stri_pad_both <- stringi::stri_pad_both",
      # nolint next: object_usage_linter. similarity.R is sourced first.
      extractFunctionCode(lines("dataframe2string.R"), "dataframe2string")
    ),
    # nolint next: object_usage_linter. similarity.R is sourced first.
    extractKinship2Structure.R = extractFunctionCode(
      lines("comparePedigreeStructure.R"), ".extractKinship2Structure"
    )
  )
}

## A work folder for a batch as export makes it, with out/R/ holding code: a
## named list of file lines (none by default).
batchWorkCopy <- function(batch, code = list(), root = tempfile("work")) {
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  files <- bundleFiles(batch, cleanroomDir)
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  copyFiles(
    file.path(cleanroomDir, files$source), file.path(root, files$target)
  )
  dir.create(file.path(root, "out", "R"), recursive = TRUE)
  for (file in names(code)) {
    writeLines(code[[file]], file.path(root, "out", "R", file))
  }
  root
}

## The .rds files of batch A's case sets, under cases/ and expected/.
dataFilesA <- c(
  file.path("cases", paste0(names(setsA), ".rds")),
  file.path("expected", paste0(names(setsA), ".rds"))
)

test_that("spec/A holds batch A's files", {
  expect_identical(
    allFiles(batchDirA),
    sort(c(
      "SPEC.md", "budget.md", dataFilesA,
      "tests/testthat/helper-delivered.R",
      "tests/testthat/test-dataframe2string.R",
      "tests/testthat/test-extractKinship2Structure.R"
    ), method = "radix")
  )
})

test_that("A's acceptance tests all fail when no code is delivered", {
  counts <- acceptance(batchWorkCopy("A"))
  expect_gt(counts[["blocks"]], 20L)
  expect_identical(counts[["failing"]], counts[["blocks"]])
})

test_that("A's acceptance tests pass with today's code", {
  counts <- acceptance(batchWorkCopy("A", todaysCodeA()))
  expect_gt(counts[["blocks"]], 20L)
  expect_identical(counts[["failing"]], 0L)
})

test_that("A's saved results are today's results on its cases", {
  today <- new.env()
  for (code in todaysCodeA()) eval(parse(text = code), today)
  for (set in names(setsA)) {
    cases <- readRDS(file.path(batchDirA, "cases", paste0(set, ".rds")))
    expected <- readRDS(file.path(batchDirA, "expected", paste0(set, ".rds")))
    expect_gte(length(cases), 10L)
    expect_named(expected, names(cases))
    fn <- get(setsA[[set]], envir = today)
    for (name in names(cases)) {
      expect_identical(do.call(fn, cases[[name]]), expected[[name]],
                       info = paste(set, name))
    }
  }
})

test_that("makeAcceptanceData.R A makes the same data again", {
  specDir <- tempfile("specA")
  # nolint next: object_usage_linter. runScript() is in helper-cleanroom.R.
  result <- runScript("makeAcceptanceData.R", c("A", "--spec-dir", specDir))
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  expect_identical(allFiles(specDir), sort(dataFilesA, method = "radix"))
  for (file in dataFilesA) {
    expect_identical(readRDS(file.path(specDir, file)),
                     readRDS(file.path(batchDirA, file)), info = file)
  }
})

test_that("batch A passes the export check against the originals cache", {
  originals <- file.path(cleanroomDir, "originals")
  skip_if_not(dir.exists(originals),
              "no originals cache: run tools/cleanroom/fetchOriginals.R")
  result <- checkBundle(
    "A", cleanroomDir,
    file.path(repoRoot, "tools", "cleanroom", "results", "fingerprints.txt")
  )
  expect_identical(nrow(result$problems), 0L,
                   info = paste(result$problems$detail, collapse = "\n"))
  expect_true(result$ok)
})

## ---- the Docker block ----


## Runs a command in a run.sh container holding a work copy of Z.
inContainer <- function(withCode, command) {
  tag <- imageTag # nolint: object_usage_linter. In helper-cleanroom.R.
  workRoot <- tempfile("work")
  workCopy(withCode, file.path(workRoot, "Z"))
  if (!identical(suppressWarnings(system2(
    "docker", c("image", "inspect", tag),
    stdout = FALSE, stderr = FALSE
  )), 0L)) {
    system2("docker", c("build", "-t", tag,
                        file.path(cleanroomDir, "container")),
            stdout = FALSE, stderr = FALSE)
  }
  # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
  result <- runCommand(
    "/bin/bash",
    c(file.path(cleanroomDir, "container", "run.sh"), "Z", command),
    env = c(CLEANROOM_WORK_ROOT = workRoot, CLEANROOM_IMAGE = tag)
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
  run <- c("Rscript", "-e", acceptanceRun)
  without <- acceptanceCounts(inContainer(FALSE, run)$output)
  expect_gt(without[["blocks"]], 4L)
  expect_identical(without[["failing"]], without[["blocks"]])
  with <- acceptanceCounts(inContainer(TRUE, run)$output)
  expect_identical(with[["failing"]], 0L)
})

## Runs a command in a run.sh container holding a work copy of a batch, with
## out/R/ holding code (a named list of file lines).
inContainerFor <- function(batch, code, command) {
  tag <- imageTag # nolint: object_usage_linter. In helper-cleanroom.R.
  workRoot <- tempfile("work")
  batchWorkCopy(batch, code, file.path(workRoot, batch))
  if (!identical(suppressWarnings(system2(
    "docker", c("image", "inspect", tag),
    stdout = FALSE, stderr = FALSE
  )), 0L)) {
    system2("docker", c("build", "-t", tag,
                        file.path(cleanroomDir, "container")),
            stdout = FALSE, stderr = FALSE)
  }
  # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
  runCommand(
    "/bin/bash",
    c(file.path(cleanroomDir, "container", "run.sh"), batch, command),
    env = c(CLEANROOM_WORK_ROOT = workRoot, CLEANROOM_IMAGE = tag)
  )
}

test_that("A's bundle passes all five self-check lines in the container", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  result <- inContainerFor("A", list(), "/opt/cleanroom/selfcheck.sh")
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  expect_identical(sum(grepl("^[1-5] PASS ", result$output)), 5L)
})

test_that("in the container A's tests fail with no code, pass with today's", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  run <- c("Rscript", "-e", acceptanceRun)
  without <- acceptanceCounts(inContainerFor("A", list(), run)$output)
  expect_gt(without[["blocks"]], 20L)
  expect_identical(without[["failing"]], without[["blocks"]])
  with <- acceptanceCounts(inContainerFor("A", todaysCodeA(), run)$output)
  expect_identical(with[["failing"]], 0L)
})

# nolint end
