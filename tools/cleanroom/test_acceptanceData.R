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
## The digest helper the bundle supplies (plan section 4.2): a result too
## large to store is stored as its digest.
sourceRepoScript("cleanroom", "spec", "common", "helpers", "valuesDigest.R")

## A made-up function and its cases.
scaleBy <- function(x, by = 2.0) x * by
scaleCases <- list(
  one = list(1.0),
  named = list(x = 3.0, by = 10.0),
  vector = list(1L:3L)
)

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
  expect_identical(allFiles(specDir),
                   c("cases/scale.rds", "expected/scale.rds"))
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
  expect_identical(allFiles(specDir), character(0L))
})

## ---- makeAcceptanceData() ----

test_that("makeAcceptanceData() writes every function's cases and results", {
  specDir <- tempfile("spec")
  negate <- function(x) -x
  written <- makeAcceptanceData(
    specDir,
    functions = list(scale = scaleBy, negate = negate),
    cases = list(scale = scaleCases, negate = list(a = list(4L)))
  )
  expect_identical(allFiles(specDir), c(
    "cases/negate.rds", "cases/scale.rds",
    "expected/negate.rds", "expected/scale.rds"
  ))
  expect_setequal(written, file.path(specDir, allFiles(specDir)))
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

## ---- valuesDigest(), errorOf() and digestOf() (batch B, plan Phase 6) ----

## The MD5 values below were computed outside R, in Python, from the values
## packed little-endian: struct.pack("<4d", 0.5, 0, 0, 0.5) and
## struct.pack("<3i", 1, 2, 3), and from no bytes at all.
halfIdentity <- matrix(c(0.5, 0.0, 0.0, 0.5), 2L,
                       dimnames = list(c("a", "b"), c("a", "b")))

test_that("valuesDigest() gives the type, the attributes and an MD5", {
  digest <- valuesDigest(halfIdentity)
  expect_named(digest, c("type", "attributes", "md5"))
  expect_identical(digest$type, "double")
  expect_identical(digest$attributes, attributes(halfIdentity))
  expect_identical(digest$md5, "b64ab5ae647882332ddaebfb1095b4e0")
  expect_identical(valuesDigest(1L:3L)$md5, "2a1dd1e1e59d0a384c26951e316cd7e6")
  expect_null(valuesDigest(1L:3L)$attributes)
  expect_identical(valuesDigest(numeric(0L))$md5,
                   "d41d8cd98f00b204e9800998ecf8427e")
})

test_that("valuesDigest() lists the attributes by name, in any order", {
  x <- 1L:4L
  attr(x, "zeta") <- "z"
  dim(x) <- c(2L, 2L)
  digest <- valuesDigest(x)
  expect_named(digest$attributes, c("dim", "zeta"))
  y <- matrix(1L:4L, 2L)
  attr(y, "zeta") <- "z"
  expect_identical(valuesDigest(y), digest)
})

test_that("equal values give equal digests and any change shows", {
  same <- diag(2L) / 2L
  dimnames(same) <- dimnames(halfIdentity)
  expect_identical(valuesDigest(same), valuesDigest(halfIdentity))
  changed <- halfIdentity
  changed[2L, 1L] <- 0.25
  expect_false(identical(valuesDigest(changed)$md5,
                         valuesDigest(halfIdentity)$md5))
  expect_false(identical(valuesDigest(c(1.0, NA))$md5,
                         valuesDigest(c(1.0, NaN))$md5))
  expect_false(identical(valuesDigest(1L:2L)$type,
                         valuesDigest(c(1.0, 2.0))$type))
  renamed <- halfIdentity
  dimnames(renamed) <- list(c("x", "y"), c("x", "y"))
  expect_identical(valuesDigest(renamed)$md5, valuesDigest(halfIdentity)$md5)
  expect_false(identical(valuesDigest(renamed), valuesDigest(halfIdentity)))
})

test_that("valuesDigest() gives the same MD5 whatever its chunk length", {
  x <- matrix(seq(0.0, 1.0, length.out = 35L), 5L)
  expect_identical(valuesDigest(x, chunkLength = 3L), valuesDigest(x))
  expect_identical(valuesDigest(x, chunkLength = 35L), valuesDigest(x))
  expect_identical(valuesDigest(c(TRUE, NA, FALSE), chunkLength = 1L),
                   valuesDigest(c(TRUE, NA, FALSE)))
})

test_that("valuesDigest() refuses text, lists, factors and sparse matrices", {
  for (x in list(c("a", "b"), list(1.0), factor("a"),
                 Matrix::Diagonal(2L))) {
    expect_error(valuesDigest(x),
                 "valuesDigest() takes numbers or logical values", fixed = TRUE)
  }
})

test_that("errorOf() gives the message of the error a call stops with", {
  stops <- function(x) stop(sprintf("bad %s", x), call. = FALSE)
  expect_identical(errorOf(stops)("input"), "bad input")
  results <- acceptanceResults(errorOf(stops), list(one = list("x")))
  expect_identical(results, list(one = "bad x"))
})

test_that("a case of errorOf() whose call does not stop is refused", {
  expect_error(
    acceptanceResults(errorOf(scaleBy), list(quiet = list(1.0))),
    "case quiet failed: the call gave no error", fixed = TRUE
  )
})

test_that("a case of errorOf() whose call warns before it stops is refused", {
  warnsThenStops <- function() {
    warning("first", call. = FALSE)
    stop("then", call. = FALSE)
  }
  expect_error(
    acceptanceResults(errorOf(warnsThenStops), list(noisy = list())),
    "case noisy gave a warning: first", fixed = TRUE
  )
})

test_that("digestOf() gives the digest of the call's result", {
  digest <- digestOf(scaleBy)(halfIdentity, by = 1.0)
  expect_identical(digest, valuesDigest(halfIdentity))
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

## ---- the command line (runScript() is in helper-cleanroom.R) ----

test_that("the script exits 2 without a batch", {
  result <- runScript("makeAcceptanceData.R")
  expect_identical(result$status, 2L)
  expect_true(any(grepl("usage: makeAcceptanceData.R", result$output,
                        fixed = TRUE)))
})

test_that("the script exits 1 for a batch with no cases", {
  result <- runScript("makeAcceptanceData.R", "Q")
  expect_identical(result$status, 1L)
  expect_true(any(grepl("no acceptance cases for batch Q", result$output,
                        fixed = TRUE)))
})

# nolint end
