## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

## Test-harness support (S1194): mockeryTests(), which test_mockerySkips.R
## uses to find tests that call mockery before skipping where it is not
## installed. It reads the code, not the text, so mockery named in a comment
## or a string does not count.

## Is `x` the call skip_if_not_installed("mockery"), the package given first
## or as pkg = ?
isMockerySkip <- function(x) {
  if (!is.call(x) || !identical(x[[1L]], as.name("skip_if_not_installed"))) {
    return(FALSE)
  }
  args <- as.list(x)[-1L]
  argNames <- names(args)
  if (is.null(argNames)) {
    argNames <- rep("", length(args))
  }
  if ("pkg" %in% argNames) {
    return(identical(args[["pkg"]], "mockery"))
  }
  unnamed <- args[argNames == ""]
  length(unnamed) > 0L && identical(unnamed[[1L]], "mockery")
}

## Is `x` a top-level test_that() call?
isTestThatCall <- function(x) {
  is.call(x) && identical(x[[1L]], as.name("test_that"))
}

## The mockery events in `x`, in source order: "use" for mockery::,
## mockery::: or a call to a function named in `users`, and "skip" for
## skip_if_not_installed("mockery").
mockeryEvents <- function(x, users) {
  if (!is.call(x)) {
    return(character(0L))
  }
  fn <- x[[1L]]
  if (is.name(fn) && as.character(fn) %in% c("::", ":::") &&
        identical(x[[2L]], as.name("mockery"))) {
    return("use")
  }
  if (isMockerySkip(x)) {
    return("skip")
  }
  here <- if (is.name(fn) && as.character(fn) %in% users) "use" else
    character(0L)
  parts <- lapply(seq_along(x), function(i) {
    ## An empty argument, as in x[, 1], is the empty symbol: not code.
    if (is.symbol(x[[i]]) && !nzchar(as.character(x[[i]]))) {
      return(character(0L))
    }
    mockeryEvents(x[[i]], users)
  })
  c(here, unlist(parts, use.names = FALSE))
}

## The names of the functions defined at the top level of `exprs` (name <-
## function or name = function) whose code uses mockery, directly or through
## a function named in `users`.
mockeryFunctionNames <- function(exprs, users = character(0L)) {
  found <- character(0L)
  for (e in exprs) {
    if (is.call(e) && is.name(e[[1L]]) &&
          as.character(e[[1L]]) %in% c("<-", "=") &&
          is.name(e[[2L]]) && is.call(e[[3L]]) &&
          identical(e[[3L]][[1L]], as.name("function")) &&
          "use" %in% mockeryEvents(e[[3L]], users)) {
      found <- c(found, as.character(e[[2L]]))
    }
  }
  found
}

## The tests of one file that use mockery, as mockeryTests() returns them.
mockeryTestsInFile <- function(file, sharedFunctions) {
  exprs <- parse(file, keep.source = TRUE)
  users <- c(sharedFunctions, mockeryFunctionNames(exprs, sharedFunctions))
  firstLines <- vapply(attr(exprs, "srcref"), function(s) s[[1L]], integer(1L))
  fileSkipped <- FALSE
  rows <- list()
  for (i in seq_along(exprs)) {
    e <- exprs[[i]]
    if (isMockerySkip(e)) {
      fileSkipped <- TRUE
    }
    if (!isTestThatCall(e)) {
      next
    }
    events <- mockeryEvents(e, users)
    if (!"use" %in% events) {
      next
    }
    rows[[length(rows) + 1L]] <- data.frame(
      file = basename(file), line = firstLines[[i]],
      guarded = fileSkipped || events[[1L]] == "skip"
    )
  }
  do.call(rbind, rows)
}

## One row per top-level test_that() in `files` that uses mockery: the file's
## name, the line the test starts on, and whether skip_if_not_installed(
## "mockery") comes before its first use (in the test, or at the top of the
## file above it). A use is mockery::, or a call to a function that uses it,
## defined at the top of one of `helperFiles` or of the test's own file.
mockeryTests <- function(files, helperFiles = character(0L)) {
  sharedFunctions <- unlist(lapply(helperFiles, function(file) {
    mockeryFunctionNames(parse(file, keep.source = TRUE))
  }), use.names = FALSE)
  rows <- lapply(files, mockeryTestsInFile, sharedFunctions = sharedFunctions)
  found <- do.call(rbind, rows)
  if (is.null(found)) {
    found <- data.frame(file = character(0L), line = integer(0L),
                        guarded = logical(0L))
  }
  found
}
