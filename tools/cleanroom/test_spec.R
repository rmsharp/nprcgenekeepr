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
## Batch B, kinship() and mzTwinGroups() (plan Phase 6), takes today's code
## plus Mark's ruling C11's input checks, which today's code lacks.
## Batch C, shrinkPedigree() (plan Phase 9), takes today's code plus Mark's
## rulings C15 (input checks) and C16 (ties in byte order). Spec D,
## .solveJointQP() (plan Phase 12), joins batch C under Mark's ruling C14 and
## takes today's code as it is: C18 to C20 change no result inside spec D.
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
sourceCleanroomScript("makeAcceptanceData.R")
sourceRepoScript("cleanroom", "spec", "common", "helpers", "valuesDigest.R")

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

## Z's delivered code, as batchWorkCopy() takes it.
referenceCodeZ <- list(clampValues.R = referenceClamp)

referenceFunction <- function() {
  env <- new.env()
  eval(parse(text = referenceClamp), env)
  env$clampValues
}

## ---- spec/common ----

test_that("spec/common holds the brief, its companions, loader and helper", {
  expect_identical(
    allFiles(commonDir),
    c(".lintr", "ALLOWED.md", "CLAUDE.md", "STYLE.md", "TDD.md",
      "helpers/penaltyCrossprod.R", "helpers/sexCodes.R",
      "helpers/valuesDigest.R", "tests/testthat/helper-delivered.R")
  )
})

## Mark's ruling C19: the one helper spec D supplies is the package's own
## R/penaltyCrossprod.R, unchanged.
test_that("helpers/penaltyCrossprod.R is the package's own, byte for byte", {
  supplied <- file.path(commonDir, "helpers", "penaltyCrossprod.R")
  expect_identical(
    unname(tools::md5sum(supplied)),
    unname(tools::md5sum(file.path(repoRoot, "R", "penaltyCrossprod.R")))
  )
})


test_that("helpers/sexCodes.R defines the package's own sexCodes", {
  supplied <- new.env()
  sys.source(file.path(commonDir, "helpers", "sexCodes.R"), supplied)
  package <- new.env()
  sys.source(file.path(repoRoot, "R", "sexCodes.R"), package)
  expect_identical(ls(supplied), "sexCodes")
  expect_identical(supplied$sexCodes, package$sexCodes)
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
      "expected/clampValues.rds", "tests/testthat/test-clampValues.R")
  )
})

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

## Runs a work folder's acceptance tests in a fresh R process:
## c(blocks, failing).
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

## Expects a batch's bundle to pass the export check (the similarity check
## and the fingerprint scan) against the originals cache; skips without it.
expectExportClean <- function(batch) {
  skip_if_not(dir.exists(file.path(cleanroomDir, "originals")),
              "no originals cache: run tools/cleanroom/fetchOriginals.R")
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  result <- checkBundle(
    batch, cleanroomDir,
    file.path(repoRoot, "tools", "cleanroom", "results", "fingerprints.txt")
  )
  expect_identical(nrow(result$problems), 0L,
                   info = paste(result$problems$detail, collapse = "\n"))
  expect_true(result$ok)
}

## Expects makeAcceptanceData.R to make a batch's data files again, into a
## temporary folder, equal by value to those in its spec folder.
expectMadeAgain <- function(batch, dataFiles, specFolder) {
  specDir <- tempfile(paste0("spec", batch))
  # nolint next: object_usage_linter. runScript() is in helper-cleanroom.R.
  result <- runScript("makeAcceptanceData.R", c(batch, "--spec-dir", specDir))
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  expect_identical(allFiles(specDir), sort(dataFiles, method = "radix"))
  for (file in dataFiles) {
    expect_identical(readRDS(file.path(specDir, file)),
                     readRDS(file.path(specFolder, file)), info = file)
  }
}

## The .rds files of a batch's case sets (a data frame with a set column),
## under cases/ and expected/.
dataFilesOf <- function(sets) {
  c(
    file.path("cases", paste0(sets$set, ".rds")),
    file.path("expected", paste0(sets$set, ".rds"))
  )
}

## Expects a batch's acceptance tests, more than minBlocks blocks, all to fail
## when no code is delivered.
expectAllFail <- function(batch, minBlocks) {
  counts <- acceptance(batchWorkCopy(batch))
  expect_gt(counts[["blocks"]], minBlocks)
  expect_identical(counts[["failing"]], counts[["blocks"]])
}

## Expects a batch's acceptance tests, more than minBlocks blocks, all to pass
## with code (a named list of file lines) delivered.
expectAllPass <- function(batch, code, minBlocks) {
  counts <- acceptance(batchWorkCopy(batch, code))
  expect_gt(counts[["blocks"]], minBlocks)
  expect_identical(counts[["failing"]], 0L)
}

## Expects a batch's acceptance tests to catch code that lacks a ruling's
## changes: some blocks fail, fewer than maxFailing.
expectCaught <- function(batch, code, maxFailing = 20L) {
  counts <- acceptance(batchWorkCopy(batch, code))
  expect_gt(counts[["failing"]], 0L)
  expect_lt(counts[["failing"]], maxFailing)
}

## Expects each case set's saved results to be code's results on its cases,
## code (a named list of file lines) evaluated after the supplied helpers.
## sets is a data frame of each set, the function it tests and how its
## results were made: plain, digest or error, as makeAcceptanceData.R's
## digestOf() and errorOf() make them.
expectSavedResults <- function(specFolder, sets, code, minCases) {
  today <- new.env()
  helpers <- file.path(commonDir, "helpers")
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  for (file in allFiles(helpers)) sys.source(file.path(helpers, file), today)
  for (lines in code) eval(parse(text = lines), today)
  # nolint next: object_usage_linter. makeAcceptanceData.R is sourced first.
  wrap <- list(plain = identity, digest = digestOf, error = errorOf)
  for (i in seq_len(nrow(sets))) {
    set <- sets$set[[i]]
    cases <- readRDS(file.path(specFolder, "cases", paste0(set, ".rds")))
    expected <- readRDS(file.path(specFolder, "expected", paste0(set, ".rds")))
    expect_gte(length(cases), minCases)
    expect_named(expected, names(cases))
    fn <- wrap[[sets$made[[i]]]](get(sets$fn[[i]], envir = today))
    for (name in names(cases)) {
      expect_identical(do.call(fn, cases[[name]]), expected[[name]],
                       info = paste(set, name))
    }
  }
}

test_that("the tests' loader sources helpers/, then the delivered code", {
  work <- tempfile("work")
  dir.create(file.path(work, "helpers"), recursive = TRUE)
  dir.create(file.path(work, "out", "R"), recursive = TRUE)
  dir.create(file.path(work, "tests", "testthat"), recursive = TRUE)
  writeLines("helperValue <- 41L", file.path(work, "helpers", "supplied.R"))
  writeLines("addOne <- function() helperValue + 1L",
             file.path(work, "out", "R", "addOne.R"))
  file.copy(file.path(commonDir, "tests", "testthat", "helper-delivered.R"),
            file.path(work, "tests", "testthat"))
  writeLines(
    "test_that('the helper reaches the code', expect_identical(addOne(), 42L))",
    file.path(work, "tests", "testthat", "test-addOne.R")
  )
  counts <- acceptance(work)
  expect_identical(counts[["blocks"]], 1L)
  expect_identical(counts[["failing"]], 0L)
})

test_that("Z's acceptance tests all fail when no code is delivered", {
  expectAllFail("Z", 4L)
})

test_that("Z's acceptance tests pass with the reference clampValues()", {
  expectAllPass("Z", referenceCodeZ, 4L)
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
  expectExportClean("Z")
})

## ---- batch A: dataframe2string() and .extractKinship2Structure() ----

batchDirA <- file.path(cleanroomDir, "spec", "A")

## Batch A's case sets, each named for its delivered file, with the function
## it tests; their results were made plainly.
setsA <- data.frame(
  set = c("dataframe2string", "extractKinship2Structure"),
  fn = c("dataframe2string", ".extractKinship2Structure"),
  made = "plain"
)

## Today's code for batch A, read from R/ in this working tree: the lines of
## each delivered file, named as the brief names them. It is the reference
## that shows A's acceptance tests can pass; it never crosses the wall.
## R/dataframe2string.R is read whole, every function it defines, so that a
## helper beside dataframe2string() (the delivered .padCells(), swapped in at
## plan Phase 5) is part of it.
todaysCodeA <- function() {
  lines <- function(file) {
    readLines(file.path(repoRoot, "R", file), warn = FALSE)
  }
  frameCode <- lines("dataframe2string.R")
  # nolint next: object_usage_linter. similarity.R is sourced first.
  frameNames <- definedFunctionNames(frameCode)
  list(
    dataframe2string.R = unlist(lapply(frameNames, function(name) {
      # nolint next: object_usage_linter. similarity.R is sourced first.
      extractFunctionCode(frameCode, name)
    })),
    # nolint next: object_usage_linter. similarity.R is sourced first.
    extractKinship2Structure.R = extractFunctionCode(
      lines("comparePedigreeStructure.R"), ".extractKinship2Structure"
    )
  )
}

dataFilesA <- dataFilesOf(setsA)

test_that("spec/A holds batch A's files", {
  expect_identical(
    allFiles(batchDirA),
    sort(c(
      "SPEC.md", "budget.md", dataFilesA,
      "tests/testthat/test-dataframe2string.R",
      "tests/testthat/test-extractKinship2Structure.R"
    ), method = "radix")
  )
})

test_that("A's acceptance tests all fail when no code is delivered", {
  expectAllFail("A", 20L)
})

test_that("A's acceptance tests pass with today's code", {
  expectAllPass("A", todaysCodeA(), 20L)
})

test_that("A's saved results are today's results on its cases", {
  expectSavedResults(batchDirA, setsA, todaysCodeA(), 10L)
})

test_that("makeAcceptanceData.R A makes the same data again", {
  expectMadeAgain("A", dataFilesA, batchDirA)
})

test_that("batch A passes the export check against the originals cache", {
  expectExportClean("A")
})

## ---- batch B: kinship() and mzTwinGroups() ----

batchDirB <- file.path(cleanroomDir, "spec", "B")

## Batch B's case sets, each with the function it tests and how its saved
## results were made from today's code: plainly, as an error message
## (errorOf()) or as a digest (digestOf()), both in makeAcceptanceData.R.
setsB <- data.frame(
  set = c("kinship", "kinshipDigest", "kinshipError", "mzTwinGroups"),
  fn = c("kinship", "kinship", "kinship", "mzTwinGroups"),
  made = c("plain", "digest", "error", "plain")
)

## Mark's ruling C11 (plan section 2), checked before today's kinship() runs:
## the reference that shows B's tests can pass, kept on this side of the wall.
referenceChecksB <- c(
  "kinshipToday <- kinship",
  "kinship <- function(id, fatherId, motherId, pdepth, sparse = FALSE,",
  "                    twinRelations = NULL, chrtype = \"autosome\",",
  "                    sex = NULL) {",
  "  if (!isTRUE(sparse) && !isFALSE(sparse)) {",
  "    stop(\"sparse must be TRUE or FALSE\")",
  "  }",
  "  if (!length(id)) stop(\"id must hold at least one animal\")",
  "  if (!is.atomic(pdepth)) {",
  "    stop(\"pdepth must be a vector of generation numbers\")",
  "  }",
  "  n <- length(id)",
  "  if (length(fatherId) != n || length(motherId) != n ||",
  "        length(pdepth) != n) {",
  "    stop(\"fatherId, motherId and pdepth must each be as long as id\")",
  "  }",
  "  if (anyNA(pdepth)) stop(\"pdepth must not be missing for any animal\")",
  "  kinshipToday(id, fatherId, motherId, pdepth, sparse = sparse,",
  "               twinRelations = twinRelations, chrtype = chrtype,",
  "               sex = sex)",
  "}"
)

## Today's code for batch B: R/kinship.R and R/mzTwinGroups.R whole, as they
## were at the commit B's saved results were made from (B-approval.md), read
## from git so that they stay the old code after plan Phase 8 swaps the
## clean-room code into R/; named as the brief names the delivered files.
## With checks = TRUE, the C11 reference is added after kinship(). It never
## crosses the wall.
batchBDataCommit <- "22b1967d2"
todaysCodeB <- function(checks = TRUE) {
  lines <- function(file) {
    # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
    shown <- runCommand("git", c(
      "-C", repoRoot, "show", sprintf("%s:R/%s", batchBDataCommit, file)
    ))
    stopifnot(shown$status == 0L)
    shown$output
  }
  list(
    kinship.R = c(lines("kinship.R"), if (checks) referenceChecksB),
    mzTwinGroups.R = lines("mzTwinGroups.R")
  )
}

dataFilesB <- dataFilesOf(setsB)

test_that("spec/B holds batch B's files", {
  expect_identical(
    allFiles(batchDirB),
    sort(c(
      "SPEC.md", "budget.md", dataFilesB,
      "tests/testthat/test-kinship.R", "tests/testthat/test-mzTwinGroups.R"
    ), method = "radix")
  )
})

test_that("B's acceptance tests all fail when no code is delivered", {
  expectAllFail("B", 100L)
})

test_that("B's acceptance tests pass with today's code and C11's checks", {
  expectAllPass("B", todaysCodeB(), 100L)
})

test_that("B's acceptance tests catch today's code without C11's checks", {
  expectCaught("B", todaysCodeB(checks = FALSE))
})

test_that("B's saved results are today's results on its cases", {
  expectSavedResults(batchDirB, setsB, todaysCodeB(checks = FALSE), 4L)
})

test_that("makeAcceptanceData.R B makes the same data again", {
  expectMadeAgain("B", dataFilesB, batchDirB)
})

test_that("batch B passes the export check against the originals cache", {
  expectExportClean("B")
})

## ---- batch C: shrinkPedigree() ----

batchDirC <- file.path(cleanroomDir, "spec", "C")

## Batch C's case sets, each with the function it tests and how its saved
## results were made from today's code (as for batch B); solveJointQP is
## spec D's.
setsC <- data.frame(
  set = c("shrinkPedigree", "shrinkPedigreeError", "solveJointQP"),
  fn = c("shrinkPedigree", "shrinkPedigree", ".solveJointQP"),
  made = c("plain", "error", "plain")
)

## Mark's ruling C16 (plan section 2): a tie goes to the first id in byte
## order. Today's line, and the line that replaces it in the reference.
c16Today <- "chosen <- sort(candidates[best])[1L]"
c16Rule <- "chosen <- sort(candidates[best], method = \"radix\")[1L]"

## Mark's ruling C15: the input checks, in SPEC.md's order, before today's
## shrinkPedigree() runs; today's own four checks are repeated in their
## places. With the C16 line, the reference that shows C's tests can pass,
## kept on this side of the wall.
referenceChecksC <- c(
  "shrinkPedigreeToday <- shrinkPedigree",
  "shrinkPedigree <- function(ped, genotyped, affected = NULL,",
  "                           maxBits = 16L) {",
  "  absent <- setdiff(c(\"id\", \"sire\", \"dam\"), names(ped))",
  "  if (length(absent)) stop(\"Pedigree is missing \", toString(absent))",
  "  if (!is.data.frame(ped)) stop(\"ped must be a data frame\")",
  "  n <- nrow(ped)",
  "  if (length(genotyped) != n) {",
  "    stop(\"genotyped must be the same length as nrow(ped) (\", n, \")\")",
  "  }",
  "  if (anyNA(as.logical(genotyped))) {",
  "    stop(\"NA values not allowed in genotyped vector.\")",
  "  }",
  "  status <- affected",
  "  if (is.null(status)) {",
  "    status <- if (\"affected\" %in% names(ped)) ped$affected else",
  "      rep(FALSE, n)",
  "  }",
  "  if (length(as.logical(status)) != n) {",
  "    stop(\"affected must be the same length as nrow(ped) (\", n, \")\")",
  "  }",
  "  if (!is.numeric(maxBits) || length(maxBits) != 1L || is.na(maxBits)) {",
  "    stop(\"maxBits must be one number\")",
  "  }",
  "  id <- as.character(ped$id)",
  "  if (anyNA(id) || !all(nzchar(id))) {",
  "    stop(\"No id may be missing or empty\")",
  "  }",
  "  if (anyDuplicated(id)) stop(\"No id may appear twice\")",
  "  sires <- as.character(ped$sire)",
  "  dams <- as.character(ped$dam)",
  "  if (!all(c(sires, dams) %in% c(id, NA))) {",
  "    stop(\"Every sire and dam must be NA or an id in ped\")",
  "  }",
  "  if (length(intersect(sires[!is.na(sires)], dams[!is.na(dams)]))) {",
  "    stop(\"An animal cannot be both a sire and a dam\")",
  "  }",
  "  shrinkPedigreeToday(ped, genotyped, affected, maxBits)",
  "}"
)

## Today's code for batch C: R/shrinkPedigree.R whole and R/isFounder.R's
## isFounder(), which it calls, read from git at the last commit that changed
## R/shrinkPedigree.R (R/isFounder.R last changed before it), and for spec D
## .solveJointQP() with the two functions of R/makePedigreeDiagramData.R it
## calls (C19: SPEC.md states their rules), read at the last commit that
## changed that file, so that they stay the old code after the integration
## swaps the clean-room code into R/; named as the brief names the delivered
## files. With changes = TRUE, the C16 line replaces today's and the C15
## reference follows. It never crosses the wall.
batchCCodeCommit <- "ff8f3c941"
batchDCodeCommit <- "499280c15"
todaysCodeC <- function(changes = TRUE) {
  lines <- function(file, commit = batchCCodeCommit) {
    # nolint next: object_usage_linter. runCommand() is in helper-cleanroom.R.
    shown <- runCommand("git", c(
      "-C", repoRoot, "show", sprintf("%s:R/%s", commit, file)
    ))
    stopifnot(shown$status == 0L)
    shown$output
  }
  code <- c(
    lines("shrinkPedigree.R"),
    # nolint next: object_usage_linter. similarity.R is sourced first.
    extractFunctionCode(lines("isFounder.R"), "isFounder")
  )
  if (changes) {
    at <- which(trimws(code) == c16Today)
    stopifnot(length(at) == 1L)
    code[[at]] <- sub(c16Today, c16Rule, code[[at]], fixed = TRUE)
    code <- c(code, referenceChecksC)
  }
  diagram <- lines("makePedigreeDiagramData.R", batchDCodeCommit)
  solver <- unlist(lapply(
    c(".solveJointQP", ".solveSeparationQP", ".nonAnchorNodeResolver"),
    # nolint next: object_usage_linter. similarity.R is sourced first.
    function(name) extractFunctionCode(diagram, name)
  ))
  list(shrinkPedigree.R = code, solveJointQP.R = solver)
}

## Mark's ruling C18: spec D's positions within 1e-4 raw units of the saved
## ones. These lines move every x today's solver gives by the same amount,
## which keeps every floor and the order, so that only the tolerance decides;
## the moved solver keeps today's arguments and defaults.
movedPositions <- function(by) {
  c(
    "solveJointQPToday <- .solveJointQP",
    ".solveJointQP <- function() {",
    "  result <- do.call(solveJointQPToday, as.list(environment()))",
    sprintf("  result$x <- result$x + %s", format(by)),
    "  result",
    "}",
    "formals(.solveJointQP) <- formals(solveJointQPToday)"
  )
}

dataFilesC <- dataFilesOf(setsC)

test_that("spec/C holds batch C's files", {
  expect_identical(
    allFiles(batchDirC),
    sort(c(
      "SPEC.md", "budget.md", dataFilesC,
      "tests/testthat/test-shrinkPedigree.R",
      "tests/testthat/test-solveJointQP.R"
    ), method = "radix")
  )
})

## Spec C alone has 67 acceptance blocks; spec D adds its own.
test_that("C's acceptance tests all fail when no code is delivered", {
  expectAllFail("C", 67L)
})

test_that("C's acceptance tests pass with today's code plus C15 and C16", {
  expectAllPass("C", todaysCodeC(), 67L)
})

test_that("C's acceptance tests catch today's code without C15 and C16", {
  expectCaught("C", todaysCodeC(changes = FALSE))
})

test_that("C's acceptance tests hold D's positions to within 1e-4 (C18)", {
  code <- todaysCodeC()
  near <- code
  near$solveJointQP.R <- c(near$solveJointQP.R, movedPositions(5e-5))
  expectAllPass("C", near, 67L)
  far <- code
  far$solveJointQP.R <- c(far$solveJointQP.R, movedPositions(2e-4))
  expect_gt(acceptance(batchWorkCopy("C", far))[["failing"]], 0L)
})

test_that("C's saved results are today's results on its cases", {
  expectSavedResults(batchDirC, setsC, todaysCodeC(changes = FALSE), 4L)
})

test_that("makeAcceptanceData.R C makes the same data again", {
  expectMadeAgain("C", dataFilesC, batchDirC)
})

test_that("batch C passes the export check against the originals cache", {
  expectExportClean("C")
})

## ---- the Docker block ----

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

## Expects all five self-check lines to read PASS in a container holding a
## batch's bundle; skips unless the Docker tests are asked for.
expectSelfCheck <- function(batch) {
  # nolint next: object_usage_linter. dockerReady() is in helper-cleanroom.R.
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  result <- inContainerFor(batch, list(), "/opt/cleanroom/selfcheck.sh")
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  expect_identical(sum(grepl("^[1-5] PASS ", result$output)), 5L)
}

## Expects a batch's acceptance tests, in the container, to number more than
## minBlocks blocks and all fail with no code, and none to fail with code (a
## named list of file lines); skips unless the Docker tests are asked for.
expectInContainer <- function(batch, code, minBlocks) {
  # nolint next: object_usage_linter. dockerReady() is in helper-cleanroom.R.
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  run <- c("Rscript", "-e", acceptanceRun)
  without <- acceptanceCounts(inContainerFor(batch, list(), run)$output)
  expect_gt(without[["blocks"]], minBlocks)
  expect_identical(without[["failing"]], without[["blocks"]])
  with <- acceptanceCounts(inContainerFor(batch, code, run)$output)
  expect_identical(with[["failing"]], 0L)
}

test_that("Z's bundle passes all five self-check lines in the container", {
  expectSelfCheck("Z")
})

test_that("in the container Z's tests fail with no code, pass with it", {
  expectInContainer("Z", referenceCodeZ, 4L)
})

test_that("A's bundle passes all five self-check lines in the container", {
  expectSelfCheck("A")
})

test_that("in the container A's tests fail with no code, pass with today's", {
  expectInContainer("A", todaysCodeA(), 20L)
})

test_that("B's bundle passes all five self-check lines in the container", {
  expectSelfCheck("B")
})

test_that("in the container B's tests fail with no code, pass with today's", {
  expectInContainer("B", todaysCodeB(), 100L)
})

test_that("C's bundle passes all five self-check lines in the container", {
  expectSelfCheck("C")
})

test_that("in the container C's tests fail with no code, pass with today's", {
  expectInContainer("C", todaysCodeC(), 67L)
})

# nolint end
