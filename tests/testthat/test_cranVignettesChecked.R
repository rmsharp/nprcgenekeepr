## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## S1162: the three vignettes CRAN lists (cranVignettes, helper-rbuildignore.R)
## checked against 3.0.0. The findings, with the evidence for each, are in
## docs/audits/CRAN_VIGNETTES_3.0.0_CHECK_2026-11-12.md; Mark chose to fix 26
## of the 27 (all but new sections for the 3.0.0 features no vignette shows).
## Each block below names the finding it checks. Findings that are wording only
## (G2, G3, G4, A10, A11, A14, S7, S8 and the typos of S9) have no block here:
## they were checked by reading the rebuilt pages (Mark's pick at the RED gate).
##
## The vignettes sit outside an installed package, so each block skips there
## and runs from the source tree (sourceLines(), helper-pageText.R).

vignetteLines <- function(name) {
  sourceLines("vignettes", paste0(name, ".Rmd"))
}

## The lines of a page outside its code chunks, inline R code removed.
proseLinesOf <- function(lines) {
  prose <- lines
  prose[insideChunk(lines) | grepl("^```", lines)] <- ""
  gsub("`r [^`]*`", "", prose)
}

## The lines of a page inside its code chunks, fences and "#|" lines removed.
codeLinesOf <- function(lines) {
  code <- lines[insideChunk(lines) & !grepl("^```", lines)]
  code[!startsWith(trimws(code), "#|")]
}

## The prose paragraphs of a page as plain text, one string each (a code chunk
## is never a paragraph).
paragraphsOf <- function(lines) {
  prose <- proseLinesOf(lines)
  blank <- !nzchar(trimws(prose))
  pieces <- split(prose[!blank], cumsum(blank)[!blank])
  unname(vapply(pieces, plainText, character(1L)))
}

## A small run of simulated kinships on smallPed, as simulatedKValues makes.
smallKValues <- function() {
  ped <- nprcgenekeepr::smallPed
  simParents <- list(list(id = "A", sires = "Q", dams = c("d1_1", "d1_2")))
  set.seed(1L)
  kinshipMatricesToKValues(
    createSimKinships(ped, simParents, pop = ped$id, n = 2L)
  )
}

guideUrl <- "https://rmsharp.github.io/nprcgenekeepr/articles/"

test_that("S3, A1: the CRAN vignettes write no R-help markup in their prose
           (pandoc drops it from the web page, words and all)", {
  for (name in cranVignettes) {
    prose <- proseLinesOf(vignetteLines(name))
    hits <- grep("\\\\(code|emph|link|strong|bold|eqn|pkg|sQuote|dQuote|textit)\\{",
                 prose)
    expect_identical(hits, integer(0L),
                     info = paste0(name, ".Rmd lines ",
                                   paste(hits, collapse = ", ")))
  }
})

test_that("S2: simulatedKValues reads countKinshipValues()'s result by the
           names the function returns", {
  code <- codeLinesOf(vignetteLines("simulatedKValues"))
  used <- unique(unlist(regmatches(
    code, gregexpr("(?<=counts\\$)[A-Za-z_]+", code, perl = TRUE)
  )))
  expect_gt(length(used), 0L)
  returned <- names(countKinshipValues(smallKValues()))
  expect_identical(setdiff(used, returned), character(0L))
})

test_that("S1: simulatedKValues's extractKValue() gives the kinship values,
           not the column names", {
  setup <- chunkCode(vignetteLines("simulatedKValues"), "setup")
  expect_false(is.null(setup))
  definitions <- Filter(function(e) {
    is.call(e) && identical(e[[1L]], as.name("<-")) &&
      identical(e[[2L]], as.name("extractKValue"))
  }, as.list(parse(text = setup)))
  expect_length(definitions, 1L)
  ## The vignette runs in the global environment, where data.table's `[`
  ## applies; a package namespace that does not import data.table would get
  ## data.frame indexing and hide the fault.
  env <- new.env(parent = globalenv())
  eval(definitions[[1L]], env)
  kValues <- smallKValues()
  values <- env$extractKValue(kValues, id1 = "A", id2 = "C", simulation = 1L:2L)
  expect_type(unlist(values), "double")
  expect_length(unlist(values), 2L)
})

test_that("S6: each function a CRAN vignette defines is used", {
  for (name in cranVignettes) {
    code <- codeLinesOf(vignetteLines(name))
    defined <- sub("^\\s*([A-Za-z][A-Za-z0-9_]*)\\s*<-\\s*function.*$", "\\1",
                   grep("^\\s*[A-Za-z][A-Za-z0-9_]*\\s*<-\\s*function", code,
                        value = TRUE))
    for (fn in defined) {
      calls <- sum(lengths(regmatches(
        code, gregexpr(paste0("(?<![A-Za-z0-9_.$])", fn, "\\("), code,
                       perl = TRUE)
      )))
      expect_gt(calls, 0L, label = paste0(name, ".Rmd calls to ", fn, "()"))
    }
  }
})

test_that("S6: every help request (?topic) in a CRAN vignette names a help
           page the package has", {
  manDir <- testthat::test_path("..", "..", "man")
  skip_if_not(dir.exists(manDir), "man/ not available (installed package)")
  aliases <- unlist(lapply(
    list.files(manDir, pattern = "\\.Rd$", full.names = TRUE),
    function(rd) {
      lines <- readLines(rd, warn = FALSE)
      sub("^\\\\alias\\{(.*)\\}\\s*$", "\\1", grep("^\\\\alias\\{", lines,
                                                    value = TRUE))
    }
  ))
  for (name in cranVignettes) {
    code <- codeLinesOf(vignetteLines(name))
    topics <- sub("^\\s*\\?", "", grep("^\\s*\\?[A-Za-z.]", code,
                                       value = TRUE))
    topics <- trimws(sub("#.*$", "", topics))
    expect_identical(setdiff(topics, aliases), character(0L),
                     info = paste0(name, ".Rmd"))
  }
})

test_that("S6: no TODO note is left in a CRAN vignette", {
  for (name in cranVignettes) {
    hits <- grep("\\bTODO\\b", vignetteLines(name))
    expect_identical(hits, integer(0L),
                     info = paste0(name, ".Rmd lines ",
                                   paste(hits, collapse = ", ")))
  }
})

test_that("S6: simulatedKValues shows the example pedigree it describes", {
  code <- codeLinesOf(vignetteLines("simulatedKValues"))
  shows <- grepl(
    "^\\s*((knitr::)?kable\\(|print\\()?(nprcgenekeepr::)?(ped|smallPed)\\b",
    code, perl = TRUE
  ) & !grepl("<-", code, fixed = TRUE)
  expect_true(any(shows))
})

test_that("S4: simulatedKValues's introduction names each simulation size the
           page runs", {
  lines <- vignetteLines("simulatedKValues")
  sizes <- as.integer(sub("^\\s*n <- ([0-9]+)L.*$", "\\1",
                          grep("^\\s*n <- [0-9]+L", codeLinesOf(lines),
                               value = TRUE)))
  expect_gte(length(sizes), 2L)
  headings <- headingLines(lines, deepest = 4L)
  start <- headings[trimws(lines[headings]) == "## Introduction"]
  expect_length(start, 1L)
  end <- min(headings[headings > start]) - 1L
  intro <- paste(proseLinesOf(lines[start:end]), collapse = " ")
  named <- as.integer(unlist(regmatches(intro, gregexpr("\\b[0-9]+\\b", intro))))
  expect_identical(setdiff(sizes, named), integer(0L))
})

test_that("S5: simulatedKValues names getPotentialParents(), whose result
           createSimKinships() takes as it is", {
  prose <- paste(proseLinesOf(vignetteLines("simulatedKValues")),
                 collapse = " ")
  expect_true(grepl("getPotentialParents", prose, fixed = TRUE))
  ped <- nprcgenekeepr::rhesusPedigree
  ped$fromCenter <- TRUE
  potentialParents <- getPotentialParents(ped = ped, minSireAge = 2,
                                          minDamAge = 2,
                                          maxGestationalPeriod = 210L)
  expect_true(all(vapply(potentialParents, function(p) {
    all(c("id", "sires", "dams") %in% names(p))
  }, logical(1L))))
  set.seed(1L)
  simKinships <- createSimKinships(ped, potentialParents, pop = ped$id,
                                   n = 2L)
  expect_length(simKinships, 2L)
})

test_that("G1: gvaConvergence sends the reader to the guide by its address,
           not to the retired Colony Manager Tutorial", {
  text <- plainText(vignetteLines("gvaConvergence"))
  expect_false(grepl("Colony Manager Tutorial", text, fixed = TRUE))
  expect_true(grepl(paste0(guideUrl, "colony-manager-guide.html"), text,
                    fixed = TRUE))
})

test_that("A6: each paragraph that sends the reader to a website article gives
           its address", {
  for (name in cranVignettes) {
    paragraphs <- paragraphsOf(vignetteLines(name))
    for (paragraph in paragraphs[grepl("\\barticles?\\b", paragraphs)]) {
      expect_true(grepl(guideUrl, paragraph, fixed = TRUE),
                  info = paste0(name, ".Rmd: ", substr(paragraph, 1L, 120L)))
    }
  }
})

test_that("A5: the CRAN vignettes name no file the package leaves out and no
           internal plan label", {
  for (name in cranVignettes) {
    lines <- vignetteLines(name)
    hits <- grep("(\\bdocs/[A-Za-z])|(\\bTrack [0-9])", lines, perl = TRUE)
    expect_identical(hits, integer(0L),
                     info = paste0(name, ".Rmd lines ",
                                   paste(hits, collapse = ", ")))
  }
})

test_that("A2: the paragraph that lists qcStudbook()'s arguments names every
           one", {
  paragraphs <- paragraphsOf(vignetteLines("a2interactive"))
  listing <- paragraphs[grepl("qcStudbook", paragraphs, fixed = TRUE) &
                          grepl("\\barguments\\b", paragraphs)]
  expect_length(listing, 1L)
  for (arg in names(formals(qcStudbook))) {
    expect_true(grepl(arg, listing[1L], fixed = TRUE), info = arg)
  }
})

test_that("A3: the paragraph that describes makePedigreeMatingLayout()'s
           result names every element it returns", {
  paragraphs <- paragraphsOf(vignetteLines("a2interactive"))
  describing <- paragraphs[grepl("makePedigreeMatingLayout", paragraphs,
                                 fixed = TRUE) &
                             grepl("returns a list", paragraphs, fixed = TRUE)]
  expect_length(describing, 1L)
  ped <- data.frame(id = c("F1", "F2", "S1"), sire = c(NA, NA, "F1"),
                    dam = c(NA, NA, "F2"), sex = c("M", "F", "F"),
                    stringsAsFactors = FALSE)
  ped$gen <- findGeneration(ped$id, ped$sire, ped$dam)
  layout <- suppressMessages(makePedigreeMatingLayout(ped))
  for (element in names(layout)) {
    expect_true(grepl(element, describing[1L], fixed = TRUE), info = element)
  }
})

test_that("A4: a2interactive does not say it leaves out the twin connectors it
           demonstrates", {
  lines <- vignetteLines("a2interactive")
  expect_true(any(trimws(lines) == "### Twin/Zygosity Connectors"))
  paragraphs <- paragraphsOf(lines)
  disclaimers <- paragraphs[grepl("none of which|not demonstrate", paragraphs)]
  for (paragraph in disclaimers) {
    expect_false(grepl("twin", paragraph, ignore.case = TRUE),
                 info = substr(paragraph, 1L, 160L))
  }
})

test_that("A9: a2interactive points to an ancestryRules demonstration of
           groupAddAssign() only if it has one", {
  lines <- vignetteLines("a2interactive")
  claims <- grepl("ancestryRules.{0,80}used in", paragraphsOf(lines))
  code <- paste(codeLinesOf(lines), collapse = "\n")
  calls <- regmatches(code, gregexpr("groupAddAssign\\([^)]*\\)", code))[[1L]]
  demonstrated <- any(grepl("ancestryRules", calls, fixed = TRUE))
  expect_false(any(claims) && !demonstrated)
})

test_that("A7: the Breeding Group Formation section names the tab's Source and
           Include-animals-by choices as the tab shows them", {
  section <- placeLines("## Breeding Group Formation",
                        vignetteLines("a2interactive"))
  expect_gt(length(section), 0L)
  prose <- plainText(sectionProse(section))
  html <- as.character(modBreedingGroupsUI("x"))
  choiceLabels <- function(inputId) {
    from <- regexpr(paste0("id=\"x-", inputId, "\""), html, fixed = TRUE)
    rest <- substring(html, from + 1L)
    ## The group's own label carries id "x-<inputId>-label"; stop at the
    ## next input's id instead.
    upto <- regexpr(paste0("id=\"x-(?!", inputId, ")"), rest, perl = TRUE)
    block <- substring(rest, 1L, upto)
    sub("^<span>(.*)</span>$", "\\1",
        regmatches(block, gregexpr("<span>[^<]+</span>", block))[[1L]])
  }
  labels <- c(choiceLabels("animalSource"), choiceLabels("inclusionCriterion"))
  expect_gte(length(labels), 5L)
  for (label in labels) {
    expect_true(grepl(label, prose, fixed = TRUE), info = label)
  }
})

test_that("A8: the groupAddAssign() parameter list says what its help says of
           minAge (an animal exactly minAge old is not ignored)", {
  help <- roxygenText("groupAddAssign.R")
  skip_if(is.na(help), "R/ not available (installed package)")
  expect_true(grepl("younger than this age", help, fixed = TRUE))
  lines <- vignetteLines("a2interactive")
  start <- grep("^- __minAge__", lines)
  expect_length(start, 1L)
  blank <- which(!nzchar(trimws(lines)) & seq_along(lines) > start)
  bullet <- plainText(lines[start:(blank[1L] - 1L)])
  expect_false(grepl("or younger", bullet, fixed = TRUE), info = bullet)
})

test_that("A13: the age-sex pyramid chunk prints no stray text beside the plot", {
  options <- chunkOptionText(vignetteLines("a2interactive"),
                             "plot-focal-age-sex-pyramid")
  expect_gt(length(options), 0L)
  expect_true(any(grepl("results\\s*[:=]\\s*[\"']?hide", options)))
})
