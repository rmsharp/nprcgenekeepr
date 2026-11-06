## Saves today's results as data before a batch's old code is rewritten
## (Mark's ruling C3; docs/planning/cleanroom-rewrite-plan.md sections 4.2
## and 5). For each function of a batch it runs the function on every case
## (a named list of argument lists) and writes
## cleanroom/spec/<batch>/cases/<name>.rds and expected/<name>.rds, both
## .rds version 3. A case may not warn, give a message, print or fail: this
## tool saves values only. Neither file may hold code, and a file over
## 1,000,000 bytes is refused (the plan stores such a result as a digest).
## Run from the project root, with R/ committed:
##   Rscript tools/cleanroom/makeAcceptanceData.R <batch> [--spec-dir <dir>]
## It loads today's code with pkgload::load_all() and writes to
## cleanroom/spec/<batch>/ unless --spec-dir names another folder.
## Exit status: 0 written, 1 refused, 2 usage. It uses exportBatch.R's
## containsCode(), parseScriptArgs() and runOrExit(); its tests are in
## test_acceptanceData.R, beside it.

## Data paths use "/" on every system.
# nolint start: nonportable_path_linter.

## Refuses an empty case list and names that are missing or repeated.
requireCaseNames <- function(cases) {
  if (!length(cases)) {
    stop("no cases", call. = FALSE)
  }
  caseNames <- names(cases)
  if (is.null(caseNames) || anyNA(caseNames) || !all(nzchar(caseNames)) ||
        anyDuplicated(caseNames)) {
    stop("cases need unique, non-empty names", call. = FALSE)
  }
  invisible(caseNames)
}

## fn's result on one case; an error for a case that warns, gives a
## message, prints or fails.
caseResult <- function(fn, case, name) {
  if (!is.list(case)) {
    stop(sprintf("case %s is not a list of arguments", name), call. = FALSE)
  }
  refuse <- function(what, condition) {
    stop(sprintf(
      "case %s %s: %s", name, what, sub("\n$", "", conditionMessage(condition))
    ), call. = FALSE)
  }
  holder <- new.env()
  run <- function() assign("value", do.call(fn, case), envir = holder)
  output <- withCallingHandlers(
    tryCatch(
      utils::capture.output(run()),
      error = function(e) refuse("failed", e)
    ),
    warning = function(w) refuse("gave a warning", w),
    message = function(m) refuse("gave a message", m)
  )
  if (length(output)) {
    stop(sprintf("case %s printed output", name), call. = FALSE)
  }
  holder$value
}

## fn's result on every case, named as the cases are.
acceptanceResults <- function(fn, cases) {
  caseNames <- requireCaseNames(cases)
  results <- lapply(caseNames, function(name) {
    caseResult(fn, cases[[name]], name)
  })
  names(results) <- caseNames
  results
}

## A function that runs fn and gives the message of the error it stops with,
## so that a case set can hold today's errors as data; a call that does not
## stop is refused.
errorOf <- function(fn) {
  function(...) {
    message <- tryCatch({
      fn(...)
      NULL
    }, error = conditionMessage)
    if (is.null(message)) {
      stop("the call gave no error", call. = FALSE)
    }
    message
  }
}

## A function that runs fn and gives the digest of its result, for a result
## too large to store (valuesDigest(), supplied in spec/common/helpers/).
digestOf <- function(fn) {
  # nolint next: object_usage_linter. valuesDigest.R is sourced first.
  function(...) valuesDigest(fn(...))
}

## Refuses a case-set name that is not safe as a file name.
validCaseSetName <- function(name) {
  if (!is.character(name) || length(name) != 1L || is.na(name) ||
        !grepl("^[A-Za-z][A-Za-z0-9]*$", name)) {
    stop("case-set names are letters and digits, starting with a letter",
         call. = FALSE)
  }
  name
}

## Writes value to a temporary .rds (version 3) and returns its path, or
## refuses when it holds code or is over maxBytes.
stagedRds <- function(value, target, maxBytes) {
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  if (containsCode(value)) {
    stop(sprintf("%s would hold code", target), call. = FALSE)
  }
  staged <- tempfile(fileext = ".rds")
  saveRDS(value, staged, version = 3L)
  size <- file.size(staged)
  if (size > maxBytes) {
    unlink(staged)
    stop(sprintf(
      "%s would be %d bytes, over the limit of %d; %s", target, size,
      maxBytes, "store a digest (plan section 4.2)"
    ), call. = FALSE)
  }
  staged
}

## Writes cases/<name>.rds and expected/<name>.rds under specDir, after
## checking both; returns their paths.
writeAcceptanceData <- function(specDir, name, cases, results,
                                maxBytes = 1000000L) {
  validCaseSetName(name)
  requireCaseNames(cases)
  if (!identical(names(results), names(cases))) {
    stop("results are named differently from the cases", call. = FALSE)
  }
  targets <- file.path(c("cases", "expected"), paste0(name, ".rds"))
  staged <- c(
    stagedRds(cases, targets[[1L]], maxBytes),
    stagedRds(results, targets[[2L]], maxBytes)
  )
  paths <- file.path(specDir, targets)
  for (i in seq_along(paths)) {
    dir.create(dirname(paths[[i]]), recursive = TRUE, showWarnings = FALSE)
    file.copy(staged[[i]], paths[[i]], overwrite = TRUE)
  }
  unlink(staged)
  invisible(paths)
}

## Runs every function on its cases, then writes all of them; returns the
## paths written.
makeAcceptanceData <- function(specDir, functions, cases,
                               maxBytes = 1000000L) {
  if (!identical(sort(names(functions)), sort(names(cases)))) {
    stop("functions and cases are named differently", call. = FALSE)
  }
  setNames <- names(functions)
  results <- lapply(setNames, function(name) {
    acceptanceResults(functions[[name]], cases[[name]])
  })
  names(results) <- setNames
  written <- lapply(setNames, function(name) {
    writeAcceptanceData(specDir, name, cases[[name]], results[[name]],
                        maxBytes)
  })
  invisible(unlist(written, use.names = FALSE))
}

## The files under paths in the git repository at repoRoot that differ from
## the last commit, new files included.
uncommittedCode <- function(repoRoot, paths = "R") {
  out <- suppressWarnings(system2("git", c(
    "-C", shQuote(repoRoot), "status", "--porcelain",
    "--untracked-files=all", "--", paths
  ), stdout = TRUE, stderr = TRUE))
  status <- attr(out, "status")
  if (!is.null(status) && status != 0L) {
    stop(sprintf("git status failed in %s", repoRoot), call. = FALSE)
  }
  sort(substring(out, 4L), method = "radix")
}

## ---- batch A: dataframe2string() and .extractKinship2Structure() ----
## The inputs: those today's tests and the help page's example use, the
## package's small pedigrees, and the edge cases measured in S1133
## (docs/planning/cleanroom-rewrite-plan.md Phase 3). Each case is a list of
## arguments.

## dataframe2string()'s cases.
frameCasesA <- function() {
  sireAges <- summary(nprcgenekeepr::qcStudbook(
    nprcgenekeepr::pedOne,
    reportErrors = TRUE
  ))$sp
  twoRows <- data.frame(a = 1L:2L, b = c("x", "y"))
  numbers <- data.frame(p = c(pi, exp(1.0)), q = 1L:2L)
  mixed <- data.frame(
    n = c(1.5, NA), s = c(NA, "q"), f = factor(c("u", NA)), l = c(TRUE, NA)
  )
  withMatrix <- data.frame(id = 1L:2L)
  withMatrix$mat <- matrix(1L:4L, 2L)
  otherClass <- data.frame(a = 1L:2L, b = 3L:4L)
  class(otherClass) <- c("otherFrame", "data.frame")
  plain <- function(object, ...) list(object = object, ...)
  list(
    sireAgesNoRowNames = plain(sireAges, addRowNames = FALSE, digits = 2L),
    sireAgesRowNames = plain(sireAges, addRowNames = TRUE, digits = 2L),
    sireAgesExtraArgument = plain(sireAges, rowNames = FALSE, digits = 2L),
    sireAgesNoRows = plain(sireAges[0L, ], addRowNames = FALSE, digits = 2L),
    sireAgesNoColumns = plain(sireAges[, 0L], addRowNames = FALSE,
                              digits = 2L),
    sireAgesPlainRowNames = plain(data.frame(sireAges, row.names = NULL),
                                  addRowNames = FALSE, digits = 2L),
    noRows = plain(data.frame(a = 1L)[0L, , drop = FALSE]),
    noColumnsOneRow = plain(data.frame(a = 1L)[, 0L, drop = FALSE]),
    noColumnsThreeRows = plain(data.frame(a = 1L:3L)[, 0L, drop = FALSE]),
    noColumnsNoRows = plain(data.frame()),
    twoRows = plain(twoRows),
    pedOne = plain(nprcgenekeepr::pedOne),
    pedSix = plain(nprcgenekeepr::pedSix),
    lacy1989Ped = plain(nprcgenekeepr::lacy1989Ped),
    smallPed = plain(nprcgenekeepr::smallPed, addRowNames = FALSE),
    qcPedHead = plain(utils::head(nprcgenekeepr::qcPed, 12L)),
    oneColumnNoRowNames = plain(data.frame(a = 1L:3L), addRowNames = FALSE),
    oneColumnRowNames = plain(data.frame(a = 1L:3L)),
    oneColumnPadding = plain(data.frame(abcd = c("a", "ab", "abc")),
                             addRowNames = FALSE),
    unevenPadding = plain(data.frame(abcd = c("a", "ab", "abc"), z = 1L:3L),
                          addRowNames = FALSE),
    missingValues = plain(mixed),
    missingDate = plain(data.frame(d = as.Date(c("2020-01-02", NA)),
                                   z = 1L:2L)),
    wideCharacters = plain(data.frame(
      w = c("été", "日本", "a"), z = 1L:3L
    )),
    textRowNames = plain(data.frame(a = 1L:2L, row.names = c("r1", "second"))),
    rowNamesText = plain(twoRows, addRowNames = "yes"),
    rowNamesMissing = plain(twoRows, addRowNames = NA),
    rowNamesTwice = plain(twoRows, addRowNames = c(TRUE, TRUE)),
    rowNamesFalse = plain(twoRows, addRowNames = FALSE),
    defaultDigits = plain(numbers),
    twoDigits = plain(numbers, digits = 2L),
    matrixColumn = plain(withMatrix),
    emptyColumnName = plain(stats::setNames(data.frame(1L:2L, 3L:4L),
                                            c("", "b"))),
    missingColumnName = plain(stats::setNames(data.frame(1L:2L, 3L:4L),
                                              c(NA, "b"))),
    listColumn = plain(data.frame(id = 1L:2L, l = I(list(1L:2L, "a")))),
    scientific = plain(data.frame(x = c(1e-10, 123456789.0), y = 1L:2L)),
    negativeNumbers = plain(data.frame(x = c(-1.25, 10.0, -300.0),
                                       y = c("a", "bb", "ccc"))),
    otherClass = plain(otherClass)
  )
}

## Parent positions as a pedigree object holds them: each animal's father
## and mother as positions in id, 0 when unknown or not in the pedigree.
parentPositions <- function(ped) {
  position <- function(parent) {
    at <- match(parent, ped$id)
    at[is.na(at)] <- 0L
    at
  }
  list(id = ped$id, findex = position(ped$sire), mindex = position(ped$dam))
}

## .extractKinship2Structure()'s cases.
pedigreeCasesA <- function() {
  ped <- function(id, findex, mindex) {
    list(id = id, findex = findex, mindex = mindex)
  }
  trio <- ped(c("F1", "M1", "C1"), c(0L, 0L, 1L), c(0L, 0L, 2L))
  multiMate <- ped(
    c("P1", "P2", "P3", "C1", "C2", "C3", "C4"),
    c(0L, 0L, 0L, 1L, 1L, 1L, 1L), c(0L, 0L, 0L, 2L, 2L, 3L, 2L)
  )
  numberIds <- multiMate
  numberIds$id <- c(101.0, 102.0, 103.0, 1.0, 2.0, 3.0, 100000.0)
  factorIds <- multiMate
  factorIds$id <- factor(multiMate$id)
  doubles <- multiMate
  doubles$findex <- as.double(multiMate$findex)
  doubles$mindex <- as.double(multiMate$mindex)
  extra <- c(multiMate, list(sex = c(1L, 2L, 2L, 1L, 2L, 1L, 2L)))
  shown <- function(pedLike, displayedIds) {
    list(pedLike = pedLike, displayedIds = displayedIds)
  }
  list(
    trio = list(pedLike = trio),
    trioShown = shown(trio, c("M1", "C1")),
    trioShownNone = shown(trio, NULL),
    trioShownFactor = shown(trio, factor(c("C1", "F1"))),
    trioShownNumbers = shown(trio, c(2.0, 10.0)),
    loneFounder = list(pedLike = ped("F1", 0L, 0L)),
    oneKnownParent = list(pedLike = ped(
      c("F1", "M1", "C1", "C2"), c(0L, 0L, 1L, 0L), c(0L, 0L, 0L, 2L)
    )),
    multiMate = list(pedLike = multiMate),
    sevenSubjects = list(pedLike = ped(
      c("A", "B", "C", "D", "X", "Y", "Z"),
      c(0L, 0L, 0L, 0L, 1L, 3L, 3L), c(0L, 0L, 0L, 0L, 2L, 4L, 4L)
    )),
    twoFathers = list(pedLike = ped(
      c("M", "F1", "F2", "C1", "C2", "C3"),
      c(0L, 0L, 0L, 2L, 3L, 2L), c(0L, 0L, 0L, 1L, 1L, 1L)
    )),
    swappedRoles = list(pedLike = ped(
      c("A", "B", "C1", "C2"), c(0L, 0L, 1L, 2L), c(0L, 0L, 2L, 1L)
    )),
    childFirst = list(pedLike = ped(
      c("C", "F", "M"), c(2L, 0L, 0L), c(3L, 0L, 0L)
    )),
    noParents = list(pedLike = ped(c("a", "b"), c(0L, 0L), c(0L, 0L))),
    empty = list(pedLike = ped(character(0L), integer(0L), integer(0L))),
    factorIds = list(pedLike = factorIds),
    factorIdsNoParents = list(pedLike = ped(
      factor(c("a", "b")), c(0L, 0L), c(0L, 0L)
    )),
    numberIds = list(pedLike = numberIds),
    doublePositions = list(pedLike = doubles),
    extraFields = list(pedLike = extra),
    dataFrameInput = list(pedLike = as.data.frame(multiMate)),
    lacy1989Ped = list(pedLike = parentPositions(nprcgenekeepr::lacy1989Ped)),
    smallPed = list(pedLike = parentPositions(nprcgenekeepr::smallPed)),
    qcPed = list(pedLike = parentPositions(nprcgenekeepr::qcPed)),
    examplePedigree = list(
      pedLike = parentPositions(nprcgenekeepr::examplePedigree)
    )
  )
}

## Batch A: today's two functions and their cases, named by the case set
## (the delivered file's name, without the leading dot).
batchA <- function() {
  ns <- asNamespace("nprcgenekeepr")
  list(
    functions = list(
      dataframe2string = ns$dataframe2string,
      extractKinship2Structure = ns$.extractKinship2Structure
    ),
    cases = list(
      dataframe2string = frameCasesA(),
      extractKinship2Structure = pedigreeCasesA()
    )
  )
}

## Each batch's cases: a function returning list(functions, cases), both
## named by the case-set name.
acceptanceCases <- list(A = batchA)

if (sys.nframe() == 0L) {
  # nolint next: undesirable_function_linter.
  source(file.path("tools", "cleanroom", "exportBatch.R"))
  # nolint next: undesirable_function_linter.
  source(file.path("cleanroom", "spec", "common", "helpers", "valuesDigest.R"))
  # nolint next: object_usage_linter. exportBatch.R is sourced above.
  parsed <- parseScriptArgs(
    commandArgs(trailingOnly = TRUE),
    valued = "--spec-dir"
  )
  if (is.null(parsed)) {
    message("usage: makeAcceptanceData.R <batch> [--spec-dir <dir>]")
    quit(status = 2L)
  }
  batch <- parsed$positional
  # nolint next: object_usage_linter. exportBatch.R is sourced above.
  runOrExit(function() {
    makeSet <- acceptanceCases[[batch]]
    if (is.null(makeSet)) {
      stop(sprintf("no acceptance cases for batch %s", batch), call. = FALSE)
    }
    changed <- uncommittedCode(".")
    if (length(changed)) {
      stop(sprintf(
        "R/ has uncommitted changes (%s): commit them first",
        toString(changed)
      ), call. = FALSE)
    }
    pkgload::load_all(".", quiet = TRUE)
    set <- makeSet()
    specDir <- parsed[["spec-dir"]] %||% file.path("cleanroom", "spec", batch)
    written <- makeAcceptanceData(specDir, set$functions, set$cases)
    commit <- system2("git", c("rev-parse", "HEAD"), stdout = TRUE)
    cat(sprintf("today's code: commit %s\n", commit))
    writeLines(written)
  })
}

# nolint end
