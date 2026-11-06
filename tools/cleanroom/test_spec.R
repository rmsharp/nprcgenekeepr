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
      "helpers/sexCodes.R", "helpers/valuesDigest.R",
      "tests/testthat/helper-delivered.R")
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
  counts <- acceptance(batchWorkCopy("Z"))
  expect_gt(counts[["blocks"]], 4L)
  expect_identical(counts[["failing"]], counts[["blocks"]])
})

test_that("Z's acceptance tests pass with the reference clampValues()", {
  counts <- acceptance(batchWorkCopy("Z", referenceCodeZ))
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
  "kinship <- function(id, father.id, mother.id, pdepth, sparse = FALSE,",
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
  "  if (length(father.id) != n || length(mother.id) != n ||",
  "        length(pdepth) != n) {",
  "    stop(\"father.id, mother.id and pdepth must each be as long as id\")",
  "  }",
  "  if (anyNA(pdepth)) stop(\"pdepth must not be missing for any animal\")",
  "  kinshipToday(id, father.id, mother.id, pdepth, sparse = sparse,",
  "               twinRelations = twinRelations, chrtype = chrtype,",
  "               sex = sex)",
  "}"
)

## Today's code for batch B, read from R/ in this working tree: R/kinship.R
## and R/mzTwinGroups.R whole, named as the brief names the delivered files.
## With checks = TRUE, the C11 reference is added after kinship(). It never
## crosses the wall.
todaysCodeB <- function(checks = TRUE) {
  lines <- function(file) {
    readLines(file.path(repoRoot, "R", file), warn = FALSE)
  }
  list(
    kinship.R = c(lines("kinship.R"), if (checks) referenceChecksB),
    mzTwinGroups.R = lines("mzTwinGroups.R")
  )
}

## The .rds files of batch B's case sets, under cases/ and expected/.
dataFilesB <- c(
  file.path("cases", paste0(setsB$set, ".rds")),
  file.path("expected", paste0(setsB$set, ".rds"))
)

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
  counts <- acceptance(batchWorkCopy("B"))
  expect_gt(counts[["blocks"]], 100L)
  expect_identical(counts[["failing"]], counts[["blocks"]])
})

test_that("B's acceptance tests pass with today's code and C11's checks", {
  counts <- acceptance(batchWorkCopy("B", todaysCodeB()))
  expect_gt(counts[["blocks"]], 100L)
  expect_identical(counts[["failing"]], 0L)
})

test_that("B's acceptance tests catch today's code without C11's checks", {
  counts <- acceptance(batchWorkCopy("B", todaysCodeB(checks = FALSE)))
  expect_gt(counts[["failing"]], 0L)
  expect_lt(counts[["failing"]], 20L)
})

test_that("B's saved results are today's results on its cases", {
  today <- new.env()
  helpers <- file.path(commonDir, "helpers")
  for (file in allFiles(helpers)) sys.source(file.path(helpers, file), today)
  for (code in todaysCodeB(checks = FALSE)) eval(parse(text = code), today)
  # nolint next: object_usage_linter. makeAcceptanceData.R is sourced first.
  wrap <- list(plain = identity, digest = digestOf, error = errorOf)
  for (i in seq_len(nrow(setsB))) {
    set <- setsB$set[[i]]
    cases <- readRDS(file.path(batchDirB, "cases", paste0(set, ".rds")))
    expected <- readRDS(file.path(batchDirB, "expected", paste0(set, ".rds")))
    expect_gte(length(cases), 4L)
    expect_named(expected, names(cases))
    fn <- wrap[[setsB$made[[i]]]](get(setsB$fn[[i]], envir = today))
    for (name in names(cases)) {
      expect_identical(do.call(fn, cases[[name]]), expected[[name]],
                       info = paste(set, name))
    }
  }
})

test_that("makeAcceptanceData.R B makes the same data again", {
  specDir <- tempfile("specB")
  # nolint next: object_usage_linter. runScript() is in helper-cleanroom.R.
  result <- runScript("makeAcceptanceData.R", c("B", "--spec-dir", specDir))
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  expect_identical(allFiles(specDir), sort(dataFilesB, method = "radix"))
  for (file in dataFilesB) {
    expect_identical(readRDS(file.path(specDir, file)),
                     readRDS(file.path(batchDirB, file)), info = file)
  }
})

test_that("batch B passes the export check against the originals cache", {
  originals <- file.path(cleanroomDir, "originals")
  skip_if_not(dir.exists(originals),
              "no originals cache: run tools/cleanroom/fetchOriginals.R")
  result <- checkBundle(
    "B", cleanroomDir,
    file.path(repoRoot, "tools", "cleanroom", "results", "fingerprints.txt")
  )
  expect_identical(nrow(result$problems), 0L,
                   info = paste(result$problems$detail, collapse = "\n"))
  expect_true(result$ok)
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

test_that("Z's bundle passes all five self-check lines in the container", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  result <- inContainerFor("Z", list(), "/opt/cleanroom/selfcheck.sh")
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  expect_identical(sum(grepl("^[1-5] PASS ", result$output)), 5L)
})

test_that("in the container Z's tests fail with no code, pass with it", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  run <- c("Rscript", "-e", acceptanceRun)
  without <- acceptanceCounts(inContainerFor("Z", list(), run)$output)
  expect_gt(without[["blocks"]], 4L)
  expect_identical(without[["failing"]], without[["blocks"]])
  with <- acceptanceCounts(inContainerFor("Z", referenceCodeZ, run)$output)
  expect_identical(with[["failing"]], 0L)
})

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

test_that("B's bundle passes all five self-check lines in the container", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  result <- inContainerFor("B", list(), "/opt/cleanroom/selfcheck.sh")
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  expect_identical(sum(grepl("^[1-5] PASS ", result$output)), 5L)
})

test_that("in the container B's tests fail with no code, pass with today's", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  run <- c("Rscript", "-e", acceptanceRun)
  without <- acceptanceCounts(inContainerFor("B", list(), run)$output)
  expect_gt(without[["blocks"]], 100L)
  expect_identical(without[["failing"]], without[["blocks"]])
  with <- acceptanceCounts(inContainerFor("B", todaysCodeB(), run)$output)
  expect_identical(with[["failing"]], 0L)
})

# nolint end
