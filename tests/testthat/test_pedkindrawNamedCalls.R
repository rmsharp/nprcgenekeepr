## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

## N2 of pedkindraw's gaps-and-shared-code plan (its
## docs/planning/gaps-and-shared-code-plan.md section 5.2; rulings R98, R101).
## pedkindraw takes the pedigree first in four functions that nprcgenekeepr
## has with the ids first: getProbandPedigree(), getDescendantPedigree(),
## trimPedigree() and hasBothParents() (its ruling R89). Both packages use the
## same argument names, so a call that names its arguments runs with either.
## Until nprcgenekeepr takes these functions from pedkindraw (N3, after CRAN
## accepts pedkindraw), every call outside the files pedkindraw copied names
## them: package code, help examples, the tutorial and articles, tests, tools/
## and data-raw/ (S1190, Mark's picks "Name them too" and "Reading check + run
## tests"). pedkindraw also renamed arguments of five functions (R87, R88); a
## call naming an old name would stop there. None does today, and the second
## test keeps it so. Retire this file at the switch (N3), when the copied files
## go.
##
## RED phase (S1190): the first test fails on the 34 calls that pass an
## argument by position, and the three run tests stop at the first such call.
## The second and third tests pass today on purpose (locks). A second RED step
## takes helper-perfCampaign.R off the skip list: it fails on that file's own
## call at line 107, the 35th.

pedigreeFirstFunctions <- c(
  "getProbandPedigree", "getDescendantPedigree", "trimPedigree",
  "hasBothParents"
)

## The argument names pedkindraw renamed, by function (R87, R88).
renamedArguments <- list(
  getParents = "pedSourceDf", getOffspring = "pedSourceDf",
  getIdsWithOneParent = "uPed", addBackSecondParents = "uPed",
  kinship = c("fatherId", "motherId")
)

## The files pedkindraw copied that call the four (its R/ and tests/testthat/
## headers say "Copied from nprcgenekeepr <file>"). Ruling R101 keeps every
## copied file unchanged until the switch deletes it, so these calls stay in
## nprcgenekeepr's own order. A help page counts as the R file it is made from.
## A file copied only in part is not skipped: pedkindraw copied lines 132-150
## and 189-231 of helper-perfCampaign.R, so its other calls are this package's
## own (S1190, found by the run with pedkindraw's functions swapped in).
copiedFilesWithCalls <- c(
  "R/addBackSecondParents.R", "R/getIdsWithOneParent.R",
  "R/hasBothParents.R", "R/removeUninformativeFounders.R",
  "R/trimPedigree.R",
  "tests/testthat/test_getDescendantPedigree.R",
  "tests/testthat/test_getProbandPedigree.R",
  "tests/testthat/test_kinshipHasBothParentsHelp.R",
  "tests/testthat/test_trimPedigree.R"
)

## The copied file that names kinship()'s old argument names: it checks that
## nprcgenekeepr's own kinship() takes fatherId and motherId.
copiedFilesNamingOldArguments <- "tests/testthat/test_kinship.R"

readFolders <- c("R", "man", "vignettes", "tests/testthat", "tools", "data-raw")

## The package root, or a skip where the source checkout is absent (R CMD
## check, covr and CRAN run the tests from a copy without these folders).
sourceCheckout <- function() {
  root <- normalizePath(testthat::test_path("..", ".."))
  skip_if_not(isGitTopLevel(root), "not run from the source checkout")
  root
}

## The tracked R, R Markdown, Quarto and help files under readFolders, as paths
## from the package root. Tracked only: the ignored build leftovers (such as
## vignettes/a2interactive.R) are not what ships.
trackedSourceFiles <- function(root) {
  files <- system2("git", c("-C", shQuote(root), "ls-files", "--",
                            readFolders), stdout = TRUE)
  files[grepl("\\.(R|Rmd|qmd|Rd)$", files, ignore.case = TRUE)]
}

## The R code of one file, each line in its own place (other lines blank), so
## a parse reports the file's own line numbers. Help pages give their examples,
## \dontrun{} and \donttest{} code included (a reader copies those too).
codeLinesOf <- function(root, file) {
  path <- file.path(root, file)
  ext <- tolower(tools::file_ext(file))
  if (ext == "rd") {
    out <- tempfile(fileext = ".R")
    on.exit(unlink(out))
    tools::Rd2ex(tools::parse_Rd(path), out = out, commentDontrun = FALSE,
                 commentDonttest = FALSE)
    if (!file.exists(out)) return(character(0L))
    return(readLines(out, warn = FALSE))
  }
  lines <- readLines(path, warn = FALSE)
  if (ext == "r") return(lines)
  inChunk <- FALSE
  keep <- logical(length(lines))
  for (i in seq_along(lines)) {
    if (!inChunk && grepl("^\\s*```+\\s*\\{r", lines[[i]])) {
      inChunk <- TRUE
    } else if (inChunk && grepl("^\\s*```+\\s*$", lines[[i]])) {
      inChunk <- FALSE
    } else {
      keep[[i]] <- inChunk
    }
  }
  lines[!keep] <- ""
  sub("^\\s*#\\|.*$", "", lines)
}

## The R file a help page is made from, or the file itself for any other file.
fileOfRecord <- function(root, file) {
  if (!grepl("\\.Rd$", file)) return(file)
  head <- paste(readLines(file.path(root, file), n = 3L, warn = FALSE),
                collapse = " ")
  made <- regmatches(head, gregexpr("R/[^ ,]+\\.R", head))[[1L]]
  if (length(made) == 1L) made else file
}

## Every call to the functions named in `fns`, one row per call: the file, its
## file of record, the line, the function, and the call's argument names ("" for
## an argument passed by position). A file that does not parse gives one row
## with fn NA.
findCalls <- function(root, files, fns) {
  pattern <- paste(fns, collapse = "|")
  rows <- list()
  for (file in files) {
    lines <- codeLinesOf(root, file)
    if (!any(grepl(pattern, lines))) next
    record <- fileOfRecord(root, file)
    parsed <- tryCatch(parse(text = lines, keep.source = TRUE),
                       error = function(e) NULL)
    if (is.null(parsed)) {
      rows[[length(rows) + 1L]] <- list(file = file, record = record,
        line = NA_integer_, fn = NA_character_, argNames = list(NULL))
      next
    }
    pd <- utils::getParseData(parsed, includeText = TRUE)
    hits <- pd[pd$token == "SYMBOL_FUNCTION_CALL" & pd$text %in% fns, ]
    for (k in seq_len(nrow(hits))) {
      callId <- pd$parent[pd$id == hits$parent[[k]]]
      call <- str2lang(utils::getParseText(pd, callId))
      argNames <- names(as.list(call)[-1L])
      if (is.null(argNames)) argNames <- rep("", length(call) - 1L)
      rows[[length(rows) + 1L]] <- list(file = file, record = record,
        line = hits$line1[[k]], fn = hits$text[[k]],
        argNames = list(argNames))
    }
  }
  if (length(rows) == 0L) {
    return(data.frame(file = character(0L), record = character(0L),
                      line = integer(0L), fn = character(0L)))
  }
  out <- data.frame(
    file = vapply(rows, `[[`, "", "file"),
    record = vapply(rows, `[[`, "", "record"),
    line = vapply(rows, `[[`, 0L, "line"),
    fn = vapply(rows, `[[`, "", "fn")
  )
  out$argNames <- lapply(rows, function(r) r$argNames[[1L]])
  out
}

describeCall <- function(calls, i) {
  sprintf("%s:%s %s()", calls$file[[i]], calls$line[[i]], calls$fn[[i]])
}

## For each call, TRUE when it names an argument pedkindraw renamed.
namesOldArgument <- function(calls) {
  vapply(seq_len(nrow(calls)), function(i) {
    any(calls$argNames[[i]] %in% renamedArguments[[calls$fn[[i]]]])
  }, logical(1L))
}

test_that(paste("every call to the four pedigree-first functions names its",
                "arguments, outside the files pedkindraw copied"), {
  root <- sourceCheckout()
  calls <- findCalls(root, trackedSourceFiles(root), pedigreeFirstFunctions)
  calls <- calls[!calls$record %in% copiedFilesWithCalls, ]
  positional <- vapply(calls$argNames, function(a) any(a == ""), logical(1L))
  offenders <- vapply(which(positional | is.na(calls$fn)), describeCall,
                      character(1L), calls = calls)
  expect_identical(offenders, character(0L))
})

## Lock (passes at RED): no call names an argument pedkindraw renamed.
test_that("no call names an argument that pedkindraw renamed", {
  root <- sourceCheckout()
  calls <- findCalls(root, trackedSourceFiles(root), names(renamedArguments))
  calls <- calls[!calls$record %in% c(copiedFilesWithCalls,
                                      copiedFilesNamingOldArguments), ]
  offenders <- vapply(which(namesOldArgument(calls)), describeCall,
                      character(1L), calls = calls)
  expect_identical(offenders, character(0L))
})

## Lock (passes at RED): the skip lists are not stale. Each copied file is
## still tracked and still makes the call it is skipped for; when the switch
## deletes them, this test fails and says this file is due for retirement.
test_that("each skipped copied file is tracked and makes its skipped call", {
  root <- sourceCheckout()
  files <- trackedSourceFiles(root)
  expect_true(all(c(copiedFilesWithCalls, copiedFilesNamingOldArguments) %in%
                    files))
  calls <- findCalls(root, files, pedigreeFirstFunctions)
  expect_identical(setdiff(copiedFilesWithCalls, calls$record), character(0L))
  calls <- findCalls(root, files, names(renamedArguments))
  oldNames <- calls$record[namesOldArgument(calls)]
  expect_identical(setdiff(copiedFilesNamingOldArguments, oldNames),
                   character(0L))
})

## The run tests: the package code that calls the four, with each of them
## replaced by one that takes the pedigree first, as pedkindraw's does. A call
## by position hands it the ids where the pedigree belongs, and it stops as
## pedkindraw's would ("$ operator is invalid for atomic vectors").
pedigreeFirst <- function(original) {
  force(original)
  function(ped, probands, ...) {
    if (!is.data.frame(ped)) {
      stop("pedigree-first order: `ped` is not a data frame", call. = FALSE)
    }
    original(probands = probands, ped = ped, ...)
  }
}

## A to F: C is the daughter of A and B; F is the son of A and C; D and E are
## neither ancestors nor descendants of C.
pedigreeFirstStudbook <- function() {
  data.frame(
    id = c("A", "B", "C", "D", "E", "F"),
    sire = c(NA, NA, "A", "A", NA, "A"),
    dam = c(NA, NA, "B", NA, "B", "C"),
    sex = c("M", "F", "F", "M", "F", "M"),
    gen = c(0L, 0L, 1L, 1L, 1L, 2L),
    stringsAsFactors = FALSE
  )
}

test_that(paste("kinshipForAnimals() gives the same matrix when",
                "getProbandPedigree() takes the pedigree first"), {
  ped <- pedigreeFirstStudbook()
  expected <- kinshipForAnimals(ped, ids = c("C", "F"))
  original <- getProbandPedigree
  local_mocked_bindings(getProbandPedigree = pedigreeFirst(original))
  expect_identical(kinshipForAnimals(ped, ids = c("C", "F")), expected)
})

test_that(paste("trimToAnalysisPopulation() gives the same pedigree when",
                "trimPedigree() takes the pedigree first"), {
  ped <- pedigreeFirstStudbook()
  ped$population <- ped$id %in% c("C", "F")
  expected <- trimToAnalysisPopulation(ped)
  original <- trimPedigree
  local_mocked_bindings(trimPedigree = pedigreeFirst(original))
  expect_identical(trimToAnalysisPopulation(ped), expected)
})

test_that(paste("the Pedigree tab's focal trim keeps the same animals when",
                "trimPedigree() and getDescendantPedigree() take the",
                "pedigree first"), {
  skip_if_not_installed("shiny")
  studbook <- pedigreeFirstStudbook()
  originalTrim <- trimPedigree
  originalDescendants <- getDescendantPedigree
  local_mocked_bindings(
    trimPedigree = pedigreeFirst(originalTrim),
    getDescendantPedigree = pedigreeFirst(originalDescendants)
  )
  shiny::testServer(
    modPedigreeServer,
    args = list(studbook = shiny::reactive(studbook)),
    {
      session$setInputs(displayUnknownIds = TRUE, trimPedigree = FALSE,
                        clearFocalAnimals = FALSE, focalAnimalIds = "C")
      session$setInputs(updateFocalAnimals = 1L)
      session$setInputs(trimPedigree = TRUE)
      ped <- session$getReturned()$pedigree()
      ## C's ancestors A and B, and its son F; not D or E.
      expect_setequal(ped$id, c("A", "B", "C", "F"))
    }
  )
})
