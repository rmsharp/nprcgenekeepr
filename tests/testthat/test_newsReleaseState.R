## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Release-note wording guard (S788; Learning 785, owner ruling S774).
##
## NEWS.Rmd states the package's finished state at release, relative to the
## PRIOR release -- never an in-progress milestone ("first step", "continued",
## "final step", "groundwork", "arrives in a later step"). These tests scan the
## newest version block of NEWS.Rmd with an entry for those markers, and check
## the detector itself on synthetic text so a guard that scans nothing, or
## misses a phrase, cannot pass silently.
##
## S1115 retired the other tests of the notes' wording. The rules they held are
## in the NEWS.Rmd entry checklist, docs/conventions/CLOSEOUT_CHECKLISTS.md.
##
## NEWS.Rmd is build-ignored, so the real-file test skips inside an R CMD check
## tarball.

library(testthat)

## newsTopBlock() and newsEntries() are in helper-newsBlocks.R.

## Markers of an in-progress milestone; matched case-insensitively.
milestonePhrases <- c(
  "continued)" = "continued\\)",
  "first/final/next step" = "\\b(first|final|next) step\\b",
  "later step(s)" = "\\blater steps?\\b",
  "groundwork" = "\\bgroundwork\\b",
  "arrive(s) in" = "\\barrives? in\\b",
  "follows below" = "\\bfollows below\\b",
  "future pass" = "\\bfuture pass\\b",
  "Development continues" = "Development continues",
  "yet" = "\\byet\\b"
)

## One row per (entry line, phrase) match.
findMilestones <- function(entries, phrases = milestonePhrases) {
  hits <- lapply(seq_len(nrow(entries)), function(i) {
    matched <- names(phrases)[vapply(phrases, grepl, logical(1L),
                                     x = entries$text[i], ignore.case = TRUE)]
    if (length(matched) == 0L) return(NULL)
    data.frame(line = entries$line[i], phrase = matched,
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, hits)
  if (is.null(out)) {
    return(data.frame(line = integer(0L), phrase = character(0L),
                      stringsAsFactors = FALSE))
  }
  out
}

asEntry <- function(text, line = 1L) {
  data.frame(line = line, text = text, stringsAsFactors = FALSE)
}

test_that("newsTopBlock() returns only the newest version block", {
  lines <- c("---", "title: NEWS", "---",
             "# nprcgenekeepr 3.0.0.9000 (development version)", "",
             "## Section", "- A new thing.",
             "# nprcgenekeepr 3.0.0 (20260101)", "- The first step older.",
             "# nprcgenekeepr 2.0.0 (20250101)", "- Oldest.")
  block <- newsTopBlock(lines)
  expect_identical(block$start, 4L)
  expect_identical(block$lines, lines[4:7])
})

test_that("newsTopBlock() copes with one heading and with none", {
  one <- c("intro", "# nprcgenekeepr 1.0 (20200101)", "- Only block.")
  expect_identical(newsTopBlock(one)$start, 2L)
  expect_identical(newsTopBlock(one)$lines, one[2:3])
  none <- newsTopBlock(c("no", "headings"))
  expect_identical(none$start, 0L)
  expect_length(none$lines, 0L)
  expect_identical(nrow(newsEntries(none)), 0L)
})

## S1114: after a release NEWS opens with a development block that has only its
## heading until its first entry is written.
test_that("newsTopBlock() passes over a block that has only its heading", {
  lines <- c("# nprcgenekeepr 3.0.0.9000 (development version)", "",
             "# nprcgenekeepr 3.0.0 (20260101)", "- Released.",
             "# nprcgenekeepr 2.0.0 (20250101)", "- Oldest.")
  block <- newsTopBlock(lines)
  expect_identical(block$start, 3L)
  expect_identical(block$lines, lines[3:4])
  expect_identical(nrow(newsEntries(block)), 1L)
})

test_that("newsTopBlock() returns the first block when none has a body", {
  lines <- c("# nprcgenekeepr 9.9 (development version)", "",
             "# nprcgenekeepr 9.8", "")
  block <- newsTopBlock(lines)
  expect_identical(block$start, 1L)
  expect_identical(block$lines, lines[1:2])
})

test_that("newsEntries() joins wrapped lines and reports the start line", {
  block <- list(start = 10L,
                lines = c("## Section", "- One entry that wraps",
                          "  onto a second line.", "- Second entry.", "",
                          "Prose that is not a bullet.", "- Third."))
  entries <- newsEntries(block)
  expect_identical(entries$line, c(11L, 13L, 16L))
  expect_identical(entries$text,
                   c("One entry that wraps onto a second line.",
                     "Second entry.", "Third."))
})

## A nested bullet's wrapped line is indented four spaces. Stopping at it would
## hide the rest of that bullet from every check that reads entries (S1099).
test_that("newsEntries() keeps a nested bullet's wrapped lines in its entry", {
  block <- list(start = 1L,
                lines = c("- Parent", "  - Child that wraps",
                          "    onto a second line.", "  - Another child.",
                          "- Next."))
  entries <- newsEntries(block)
  expect_identical(entries$line, c(1L, 5L))
  expect_identical(entries$text,
                   c(paste("Parent - Child that wraps onto a second line.",
                           "- Another child."),
                     "Next."))
})

test_that("the detector fires on every in-progress milestone phrase", {
  positives <- c(
    "continued)" = paste("Ancestry rules are now enforced (issue #168,",
                         "continued): hand a rules file to group formation."),
    "first/final/next step" =
      "This is the first step toward MHC haplotype frequency reporting.",
    "first/final/next step" =
      "The guardrails are now complete (issue #168, final step): a new tab.",
    "first/final/next step" =
      "Viewing trends in the app arrives in the next step of this work.",
    "later step(s)" =
      "Enforcement during group formation arrives in later steps of this work.",
    "later step(s)" = "It will use the rules in a later step of this work.",
    "groundwork" =
      "A running history file: the groundwork for seeing trends over time.",
    "arrive(s) in" = "The in-app violations view arrive in a later release.",
    "follows below" = "\"Rectilinear\" support follows below.",
    "future pass" =
      "Two rarer cases remain open, disclosed follow-ups for a future pass.",
    "Development continues" = "Development continues here on top of it.",
    "yet" = "Script-callable only; no Shiny screen yet."
  )
  for (i in seq_along(positives)) {
    hits <- findMilestones(asEntry(positives[[i]]))
    expect_true(names(positives)[i] %in% hits$phrase,
                info = paste0("'", names(positives)[i], "' missed in: ",
                              positives[[i]]))
  }
})

test_that("the detector ignores letter case", {
  hits <- findMilestones(asEntry("Groundwork for ancestry guardrails."))
  expect_identical(hits$phrase, "groundwork")
})

test_that("the detector stays silent on release-state wording", {
  controls <- c(
    "Colony managers can now see genetic-health trends directly in the app.",
    "A step-by-step guide walks through each pedigree.",
    "Continued fractions are not used.",
    "The yeti dataset is unrelated.",
    "Ancestry rules are enforced during group formation, in every mode."
  )
  for (txt in controls) {
    expect_identical(nrow(findMilestones(asEntry(txt))), 0L, info = txt)
  }
})

test_that("findMilestones() reports each entry's line and every phrase", {
  entries <- rbind(asEntry("Clean release-state wording.", 20L),
                   asEntry("Groundwork now; arrives in a later step.", 30L))
  hits <- findMilestones(entries)
  expect_identical(hits$line, c(30L, 30L, 30L))
  expect_setequal(hits$phrase,
                  c("groundwork", "arrive(s) in", "later step(s)"))
})

test_that("the newest NEWS.Rmd block has no in-progress milestone phrases", {
  block <- newsTopBlock(sourceLines("NEWS.Rmd"))
  entries <- newsEntries(block)
  ## A guard that scanned nothing would pass for the wrong reason.
  expect_gt(nrow(entries), 0L)
  hits <- findMilestones(entries)
  found <- sprintf(":%d %s", hits$line, hits$phrase)
  expect_identical(found, character(0L),
                   info = paste("NEWS.Rmd line and phrase:",
                                paste(found, collapse = "; ")))
})

## Published notes cannot change, so a test of their wording can only get in the
## way (owner rulings, S1115). The rule above is the one test that reads them.

## The test and helper files in `dir` whose code names NEWS.Rmd or NEWS.md in a
## string. A comment does not count.
filesNamingNews <- function(dir) {
  files <- list.files(dir, pattern = "^(test|helper).*[.][Rr]$")
  named <- vapply(files, function(file) {
    code <- utils::getParseData(parse(file.path(dir, file), keep.source = TRUE))
    any(code$token == "STR_CONST" & grepl("NEWS[.](Rmd|md)", code$text))
  }, logical(1L))
  files[named]
}

## The files that may name them. test_newsReleaseState.R holds the rule above;
## test_contributingGuide.R reads the guide, which tells contributors to edit
## NEWS.Rmd; test_workflowPathsIgnore.R lists the paths CI ignores.
notesFilesAllowed <- c("test_newsReleaseState.R", "test_contributingGuide.R",
                       "test_workflowPathsIgnore.R")

test_that("filesNamingNews() finds a test or helper file that names the notes", {
  dir <- tempfile("newsNames")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE))
  writeLines('text <- pageText("NEWS.Rmd")', file.path(dir, "test_a.R"))
  writeLines('text <- readLines("NEWS.md")', file.path(dir, "helper-b.R"))
  expect_setequal(filesNamingNews(dir), c("test_a.R", "helper-b.R"))
})

test_that("filesNamingNews() ignores comments, other words and other files", {
  dir <- tempfile("newsNames")
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE))
  writeLines(c("## see NEWS.Rmd", "x <- 1"), file.path(dir, "test_comment.R"))
  writeLines('x <- "NEWSLETTER.md"', file.path(dir, "test_word.R"))
  writeLines('x <- "NEWS.Rmd"', file.path(dir, "other.R"))
  writeLines(character(0L), file.path(dir, "test_empty.R"))
  expect_identical(filesNamingNews(dir), character(0L))
})

test_that("only the allowed test files name the release notes", {
  found <- filesNamingNews(testthat::test_path())
  extra <- setdiff(found, notesFilesAllowed)
  expect_identical(extra, character(0L),
                   info = paste("these name the notes:",
                                paste(extra, collapse = ", ")))
  ## A reader that found nothing would pass for the wrong reason.
  expect_identical(setdiff(notesFilesAllowed, found), character(0L))
})
