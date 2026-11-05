## Tests for tools/cleanroom/makeAcceptanceData.R, which saves today's
## results as data before a batch's old code is rewritten (Mark's ruling C3;
## docs/planning/cleanroom-rewrite-plan.md sections 4.2 and 5, Phase 3).
## For each function of a batch it runs the function on every case (a named
## list of argument lists) and writes cleanroom/spec/<batch>/cases/<name>.rds
## and expected/<name>.rds, both version 3. It refuses a case that warns,
## gives a message, prints or fails; inputs or results holding code; a file
## over the size limit (the plan stores those as digests); and a name that is
## not letters and digits. The command line refuses to run while R/ has
## uncommitted changes, so the results come from committed code.
## The functions and folders here are made up and temporary.
## Run from the project root:
##   Rscript -e 'testthat::test_file("tools/cleanroom/test_acceptanceData.R")'

library(testthat) # nolint: undesirable_function_linter.

## Paths below are bundle and git paths, which use "/" on every system.
# nolint start: nonportable_path_linter.

sourceCleanroomScript("similarity.R")
sourceRepoScript("cleanroom", "container", "nameScan.R")
sourceCleanroomScript("exportBatch.R")
sourceCleanroomScript("makeAcceptanceData.R")

repoRoot <- findRepoRoot()

## A made-up function and its cases.
scaleBy <- function(x, by = 2.0) x * by
scaleCases <- list(
  one = list(1.0),
  named = list(x = 3.0, by = 10.0),
  vector = list(1L:3L)
)

## The files under dir, sorted.
listed <- function(dir) {
  sort(list.files(dir, recursive = TRUE, all.files = TRUE), method = "radix")
}

## The serialization version an .rds file was written with.
rdsVersion <- function(path) {
  con <- gzfile(path, "rb")
  on.exit(close(con))
  readBin(con, "raw", 2L) # the format, "X\n"
  readBin(con, "integer", 1L, endian = "big")
}

## ---- acceptanceResults() ----

test_that("acceptanceResults() runs the function on every case, by name", {
  results <- acceptanceResults(scaleBy, scaleCases)
  expect_named(results, names(scaleCases))
  expect_identical(results$one, 2.0)
  expect_identical(results$named, 30.0)
  expect_identical(results$vector, c(2.0, 4.0, 6.0))
})

test_that("acceptanceResults() refuses a case that warns", {
  warns <- function(x) {
    warning("careful", call. = FALSE)
    x
  }
  expect_error(acceptanceResults(warns, list(a = list(1.0), b = list(2.0))),
               "case a gave a warning: careful", fixed = TRUE)
})

test_that("acceptanceResults() refuses a case that gives a message", {
  talks <- function(x) {
    message("hello")
    x
  }
  expect_error(acceptanceResults(talks, list(m = list(1.0))),
               "case m gave a message: hello", fixed = TRUE)
})

test_that("acceptanceResults() refuses a case that prints", {
  prints <- function(x) {
    cat("output\n")
    x
  }
  expect_error(acceptanceResults(prints, list(p = list(1.0))),
               "case p printed output", fixed = TRUE)
})

test_that("acceptanceResults() refuses a case that fails, naming it", {
  cases <- list(ok = list(1.0), bad = list("a"))
  expect_error(acceptanceResults(scaleBy, cases), "case bad failed: ",
               fixed = TRUE)
})

test_that("acceptanceResults() refuses a case that is not a list", {
  expect_error(acceptanceResults(scaleBy, list(v = 1.0)),
               "case v is not a list of arguments", fixed = TRUE)
})

test_that("acceptanceResults() needs unique, non-empty case names", {
  message <- "cases need unique, non-empty names"
  expect_error(acceptanceResults(scaleBy, list(list(1.0))), message,
               fixed = TRUE)
  expect_error(acceptanceResults(scaleBy, list(a = list(1.0), list(2.0))),
               message, fixed = TRUE)
  twice <- list(a = list(1.0), a = list(2.0))
  expect_error(acceptanceResults(scaleBy, twice), message, fixed = TRUE)
  expect_error(acceptanceResults(scaleBy, list()), "no cases", fixed = TRUE)
})

## ---- writeAcceptanceData() ----

test_that("writeAcceptanceData() writes cases/ and expected/ only", {
  specDir <- tempfile("spec")
  results <- acceptanceResults(scaleBy, scaleCases)
  writeAcceptanceData(specDir, "scale", scaleCases, results)
  expect_identical(listed(specDir), c("cases/scale.rds", "expected/scale.rds"))
  expect_identical(readRDS(file.path(specDir, "cases", "scale.rds")),
                   scaleCases)
  expect_identical(readRDS(file.path(specDir, "expected", "scale.rds")),
                   results)
})

test_that("writeAcceptanceData() writes .rds version 3", {
  specDir <- tempfile("spec")
  writeAcceptanceData(specDir, "scale", scaleCases,
                      acceptanceResults(scaleBy, scaleCases))
  expect_identical(rdsVersion(file.path(specDir, "cases", "scale.rds")), 3L)
  expect_identical(rdsVersion(file.path(specDir, "expected", "scale.rds")),
                   3L)
})

test_that("writing the same data twice gives the same bytes", {
  specDir <- tempfile("spec")
  results <- acceptanceResults(scaleBy, scaleCases)
  files <- file.path(specDir, c("cases/scale.rds", "expected/scale.rds"))
  writeAcceptanceData(specDir, "scale", scaleCases, results)
  first <- unname(tools::md5sum(files))
  writeAcceptanceData(specDir, "scale", scaleCases, results)
  expect_identical(unname(tools::md5sum(files)), first)
})

test_that("writeAcceptanceData() refuses a name that is not plain", {
  message <- "case-set names are letters and digits, starting with a letter"
  results <- acceptanceResults(scaleBy, scaleCases)
  for (name in c(".scale", "sc ale", "../scale", "1scale", "", NA)) {
    expect_error(
      writeAcceptanceData(tempfile("spec"), name, scaleCases, results),
      message, fixed = TRUE, info = name
    )
  }
})

test_that("writeAcceptanceData() refuses results named unlike the cases", {
  results <- acceptanceResults(scaleBy, scaleCases)
  expect_error(
    writeAcceptanceData(tempfile("spec"), "scale", scaleCases, rev(results)),
    "results are named differently from the cases", fixed = TRUE
  )
})

test_that("writeAcceptanceData() refuses code in the cases or results", {
  specDir <- tempfile("spec")
  inCases <- list(f = list(sum))
  expect_error(
    writeAcceptanceData(specDir, "fn", inCases, list(f = 1.0)),
    "cases/fn.rds would hold code", fixed = TRUE
  )
  expect_error(
    writeAcceptanceData(specDir, "fn", list(f = list(1.0)), list(f = quote(x))),
    "expected/fn.rds would hold code", fixed = TRUE
  )
  expect_false(dir.exists(specDir))
})

test_that("writeAcceptanceData() refuses a file over the size limit", {
  specDir <- tempfile("spec")
  cases <- list(big = list(1.0))
  big <- list(big = seq_len(5000L) / 7.0)
  expect_error(
    writeAcceptanceData(specDir, "big", cases, big, maxBytes = 2000L),
    "expected/big.rds would be", fixed = TRUE
  )
  expect_error(
    writeAcceptanceData(specDir, "big", cases, big, maxBytes = 2000L),
    "store a digest (plan section 4.2)", fixed = TRUE
  )
  expect_identical(listed(specDir), character(0L))
})

## ---- makeAcceptanceData() ----

test_that("makeAcceptanceData() writes every function's cases and results", {
  specDir <- tempfile("spec")
  negate <- function(x) -x
  written <- makeAcceptanceData(
    specDir,
    functions = list(scale = scaleBy, negate = negate),
    cases = list(scaleBy = scaleCases, negate = list(a = list(4L)))
  )
  expect_identical(listed(specDir), c(
    "cases/negate.rds", "cases/scale.rds",
    "expected/negate.rds", "expected/scale.rds"
  ))
  expect_setequal(written, file.path(specDir, listed(specDir)))
  expect_identical(readRDS(file.path(specDir, "expected", "negate.rds")),
                   list(a = -4L))
})

test_that("makeAcceptanceData() refuses functions and cases named apart", {
  expect_error(
    makeAcceptanceData(tempfile("spec"),
                       functions = list(scale = scaleBy),
                       cases = list(other = scaleCases)),
    "functions and cases are named differently", fixed = TRUE
  )
})

## ---- uncommittedCode() ----

## A temporary git repository holding R/a.R and tools/t.R, committed.
gitFixture <- function() {
  root <- tempfile("repo")
  dir.create(file.path(root, "R"), recursive = TRUE)
  dir.create(file.path(root, "tools"))
  writeLines("a <- 1", file.path(root, "R", "a.R"))
  writeLines("t <- 1", file.path(root, "tools", "t.R"))
  git <- function(...) {
    # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
    runCommand("git", c("-C", shQuote(root), ...))
  }
  git("init", "-q")
  git("add", ".")
  git("-c", "user.name=test", "-c", "user.email=test@example.org",
      "commit", "-q", "-m", "fixture")
  root
}

test_that("uncommittedCode() is empty when R/ is committed", {
  expect_identical(uncommittedCode(gitFixture()), character(0L))
})

test_that("uncommittedCode() lists changed and new files under R/ only", {
  root <- gitFixture()
  writeLines("a <- 2", file.path(root, "R", "a.R"))
  writeLines("b <- 1", file.path(root, "R", "b.R"))
  writeLines("t <- 2", file.path(root, "tools", "t.R"))
  expect_identical(uncommittedCode(root), c("R/a.R", "R/b.R"))
})

test_that("uncommittedCode() refuses a folder that is not a repository", {
  expect_error(uncommittedCode(tempdir()), "git status failed", fixed = TRUE)
})

## ---- the command line ----

runScript <- function(args) {
  # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
  withr::with_dir(repoRoot, runCommand(
    "Rscript",
    c(file.path("tools", "cleanroom", "makeAcceptanceData.R"), args)
  ))
}

test_that("the script exits 2 without a batch", {
  result <- runScript(character(0L))
  expect_identical(result$status, 2L)
  expect_true(any(grepl("usage: makeAcceptanceData.R", result$output,
                        fixed = TRUE)))
})

test_that("the script exits 1 for a batch with no cases", {
  result <- runScript("Q")
  expect_identical(result$status, 1L)
  expect_true(any(grepl("no acceptance cases for batch Q", result$output,
                        fixed = TRUE)))
})

# nolint end
