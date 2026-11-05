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

## Each batch's cases: a function returning list(functions, cases), both
## named by the case-set name. None yet.
acceptanceCases <- list()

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

if (sys.nframe() == 0L) {
  # nolint next: undesirable_function_linter.
  source(file.path("tools", "cleanroom", "exportBatch.R"))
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
