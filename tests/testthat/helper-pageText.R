## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Shared by the tests that pin a page's wording (test_originFundingWording.R,
## test_defaultPopulationWording.R, test_oneFileGenotypesWording.R,
## test_genotypeTutorialsWording.R, test_markerBlankAlleleHelp.R,
## test_genomicRohLocusDocs.R): read a page of the source tree as lines or
## as one line of text, count a phrase in it, say which phrases a page now holds
## and which it no longer holds, pull a code chunk out of a .qmd or .Rmd, and
## read a function's help in the two places it lives (manText(), roxygenText(),
## helpPlaces(), skipUnlessHelpInSourceTree()), and read the example of a man
## page (exampleLinesOf(), and exampleLines() by topic;
## test_examples_invoke_documented_fn.R, test_docsAuditLeftoverWording.R and
## test_getGeneticDiversityStatsExample.R), and tell a section of a tutorial's code
## chunks from its prose and read a chunk's option lines (insideChunk(),
## sectionProse(), chunkOptionText(); test_snapshotTutorialSection.R and
## test_inventoryTutorialSections.R), split a page into its prose lines, code
## lines and prose paragraphs (proseLinesOf(), codeLinesOf(), proseParagraphs();
## test_drawPedigreeDiagramDocs.R and test_cranVignettesChecked.R), and read a
## page's R chunk code line for line (chunkCodeLines();
## test_pedkindrawNamedCalls.R and the minParentAge scan), and find a tutorial's headings and the
## lines of one of its sections (headingLines(), placeLines(); the same two
## files), and read the column headings of a DT table the app shows (dtHeadings();
## test_modGeneticValue.R and test_modMarkerGenetics.R), and read a vignette's
## index entry (indexEntry(); test_vignetteLightTemplate.R and
## test_inventoryTutorialSections.R).

## The lines of one tracked file of the source tree. The file sits outside a
## built package (.Rbuildignore'd or not installed), so the block skips where
## the file is absent and runs from the source tree.
sourceLines <- function(...) {
  path <- file.path(testthat::test_path("..", ".."), ...)
  skip_if_not(file.exists(path), paste(basename(path), "not present"))
  readLines(path, warn = FALSE)
}

## The title R and CRAN list for a vignette, given its lines: its
## \VignetteIndexEntry, read by R's own reader, the one rmarkdown's title check
## uses (S1180). "" when the page has none.
indexEntry <- function(lines) {
  page <- tempfile(fileext = ".Rmd")
  on.exit(unlink(page))
  writeLines(lines, page)
  tools::vignetteInfo(page)[["title"]]
}

## Lines as one line of text: backticks and asterisks dropped, underscores kept
## (first_name and allele_1 need their own), line breaks collapsed. `html` drops
## the tags too.
plainText <- function(lines, html = FALSE) {
  text <- paste(lines, collapse = " ")
  if (html) text <- gsub("<[^>]+>", "", text)
  text <- gsub("[`*]", "", text)
  gsub("\\s+", " ", text)
}

## One tracked page as plain text, underscores kept (see plainText()).
plainSource <- function(..., html = FALSE) {
  plainText(sourceLines(...), html = html)
}

## One tracked page as plain text. Emphasis marks (`, *, _) and line breaks do
## not count as a difference. `unquote` drops a leading ">" (a block quote);
## `roxygen` drops a leading "#'" (roxygen comments).
pageText <- function(..., unquote = FALSE, roxygen = FALSE) {
  lines <- sourceLines(...)
  if (unquote) lines <- sub("^\\s*>\\s?", "", lines)
  if (roxygen) lines <- sub("^#'\\s?", "", lines)
  text <- paste(lines, collapse = " ")
  text <- gsub("[`*_]", "", text)
  gsub("\\s+", " ", text)
}

## The R code of the chunk labelled `label` in a .qmd or .Rmd, without its `#|`
## option lines: the label is either the chunk's own ("```{r label, ...}") or a
## "#| label: label" line inside it. NULL when no chunk carries the label (an
## unclosed chunk is skipped); character(0) for a chunk with no code.
chunkCode <- function(lines, label) {
  fence <- "```"
  for (start in grep(paste0("^", fence, "\\{r"), lines)) {
    closing <- which(lines == fence & seq_along(lines) > start)
    if (length(closing) == 0L) next
    body <- lines[seq_len(closing[1L] - start - 1L) + start]
    headerLabel <- sub("[,}].*$", "",
                       sub("^```\\{r\\s*", "", lines[start]))
    if (identical(headerLabel, label) ||
          any(body == paste0("#| label: ", label))) {
      return(body[!startsWith(body, "#|")])
    }
  }
  NULL
}

## The chunk labelled `label` in `section` sets a random seed with set.seed();
## when `before` names a function, the chunk calls it and the seed comes first,
## so the chunk's random draws are the same at every run (S1164: one check for
## the three that test_inventoryTutorialSections.R and
## test_snapshotTutorialSection.R each wrote).
expectChunkSeeded <- function(section, label, before = NULL) {
  code <- chunkCode(section, label)
  expect_false(is.null(code), info = paste("no chunk labelled", label))
  seedAt <- grep("set.seed(", code, fixed = TRUE)
  expect_true(length(seedAt) > 0L, info = paste(label, "sets no seed"))
  if (!is.null(before)) {
    callAt <- grep(paste0(before, "("), code, fixed = TRUE)
    expect_true(length(callAt) > 0L, info = paste(label, "calls no", before))
    expect_true(length(seedAt) > 0L && length(callAt) > 0L &&
                  min(seedAt) < min(callAt),
                info = paste(label, "sets no seed before", before))
  }
}

## Each phrase stands in `text` (`where` names the page in a failure).
expectNames <- function(text, phrases, where = "") {
  for (phrase in phrases) {
    expect_true(grepl(phrase, text, fixed = TRUE),
                info = trimws(paste(where, phrase)))
  }
}

occurrences <- function(text, phrase) {
  hits <- gregexpr(phrase, text, fixed = TRUE)[[1L]]
  sum(hits > 0L)
}

## Each phrase in `now` stands exactly once in `text`; each in `gone` nowhere.
expectWording <- function(text, now, gone) {
  for (phrase in now) expect_equal(occurrences(text, phrase), 1L, info = phrase)
  for (phrase in gone) expect_equal(occurrences(text, phrase), 0L, info = phrase)
}

## A function's help, in the two places it lives: the generated man page
## and the roxygen block in R/. Both read the source tree (man/ and R/ do not
## exist under an installed package) and give NA there, so the caller skips.

manText <- function(topic) {
  path <- testthat::test_path("..", "..", "man", paste0(topic, ".Rd"))
  if (!file.exists(path)) {
    return(NA_character_)
  }
  collapseSpace(paste(unlist(tools::parse_Rd(path)), collapse = ""))
}

## The example code of one man page (the file `rd`), one string per line, as
## tools::Rd2ex() writes it: a \dontrun part stays in as "## Not run:" and
## "##D" comment lines, or, with `keepDontrun = TRUE`, as code a parse reads
## (test_pedkindrawNamedCalls.R: a reader copies that code too). A page with no
## example gives character(0).
exampleLinesOf <- function(rd, keepDontrun = FALSE) {
  out <- tempfile(fileext = ".R")
  on.exit(unlink(out), add = TRUE)
  suppressMessages(tools::Rd2ex(rd, out, commentDontrun = !keepDontrun))
  if (file.exists(out)) readLines(out, warn = FALSE) else character(0L)
}

## The example code of the man page of `topic`, as exampleLinesOf() gives it;
## skips where man/ is absent (an installed package).
exampleLines <- function(topic) {
  rd <- testthat::test_path("..", "..", "man", paste0(topic, ".Rd"))
  skip_if_not(file.exists(rd), "man/*.Rd not available (installed package)")
  exampleLinesOf(rd)
}

## Runs example code (lines such as exampleLines() gives) in `envir`, a fresh
## child of the global environment unless one is given, and gives the value of
## the last line. The random seed is put back afterwards, so an example's
## set.seed() does not reach the tests that run after it.
runExampleCode <- function(code, envir = new.env(parent = globalenv())) {
  withr::with_preserve_seed(eval(parse(text = code), envir = envir))
}

## Every roxygen line of R/<file>.R with the `#'` prefix and the \code{}
## markup removed, white space collapsed.
roxygenText <- function(file) {
  path <- testthat::test_path("..", "..", "R", file)
  if (!file.exists(path)) {
    return(NA_character_)
  }
  lines <- readLines(path, warn = FALSE)
  text <- sub("^#' ?", "", lines[startsWith(lines, "#'")])
  collapseSpace(gsub("\\\\code\\{([^}]*)\\}", "\\1", paste(text, collapse = " ")))
}

## The two readers of one function's help, as the help tests name them: the
## generated man page (man/<topic>.Rd) and the roxygen block in R/<file>.
helpPlaces <- function(topic, file) {
  force(topic)
  force(file)
  list(
    "man page" = function() manText(topic),
    "roxygen block" = function() roxygenText(file)
  )
}

## Skip unless every reader in `places` (see helpPlaces()) finds its source.
skipUnlessHelpInSourceTree <- function(places) {
  testthat::skip_if(
    any(vapply(places, function(read) is.na(read()), logical(1L))),
    "man/*.Rd or R/*.R not available (installed package)"
  )
}

collapseSpace <- function(x) trimws(gsub("\\s+", " ", x))

## Which lines of a .qmd or .Rmd sit inside a code chunk, its opening fence
## included (test_snapshotTutorialSection.R, test_inventoryTutorialSections.R).
insideChunk <- function(lines) {
  cumsum(grepl("^```", lines)) %% 2L == 1L
}

## The lines of a .qmd or .Rmd with its code chunks blanked, fences included,
## line for line.
chunksBlanked <- function(lines) {
  lines[insideChunk(lines) | grepl("^```", lines)] <- ""
  lines
}

## The lines of a .qmd or .Rmd outside its code chunks, line for line, inline R
## code removed (test_cranVignettesChecked.R).
proseLinesOf <- function(lines) {
  gsub("`r [^`]*`", "", chunksBlanked(lines))
}

## The lines inside the code chunks of a .qmd or .Rmd, without the fences and
## the "#|" option lines (test_cranVignettesChecked.R).
codeLinesOf <- function(lines) {
  code <- lines[insideChunk(lines) & !grepl("^```", lines)]
  code[!startsWith(trimws(code), "#|")]
}

## The R code of a .qmd or .Rmd, line for line: the lines inside its ```{r}
## and ```{R} chunks, with every other line, the fences and the "#|" option
## lines blank, so a parse or a scan reports the page's own line numbers. Other
## fenced blocks (```text, ```bash) are not R code and come out blank
## (test_pedkindrawNamedCalls.R, helper-vignette-minParentAge-scan.R).
chunkCodeLines <- function(lines) {
  inChunk <- FALSE
  keep <- logical(length(lines))
  for (i in seq_along(lines)) {
    if (!inChunk && grepl("^\\s*```+\\s*\\{[rR][ ,}]", lines[[i]])) {
      inChunk <- TRUE
    } else if (inChunk && grepl("^\\s*```+\\s*$", lines[[i]])) {
      inChunk <- FALSE
    } else {
      keep[[i]] <- inChunk && !startsWith(trimws(lines[[i]]), "#|")
    }
  }
  lines[!keep] <- ""
  lines
}

## The prose paragraphs of a .qmd or .Rmd as plain text (see plainText()), one
## string each: a code chunk is never a paragraph. Inline R code stays, as its
## value stays in the rendered paragraph; removing it could blank a line and
## split a paragraph in two. A function is named bare: the vignettes write
## __name__, the articles `name()`
## (test_drawPedigreeDiagramDocs.R, test_cranVignettesChecked.R).
proseParagraphs <- function(lines) {
  prose <- chunksBlanked(lines)
  blank <- !nzchar(trimws(prose))
  pieces <- split(prose[!blank], cumsum(blank)[!blank])
  unname(vapply(pieces, plainText, character(1L)))
}

## A section's text outside its code chunks and without its inline R code.
sectionProse <- function(section) {
  prose <- section[!insideChunk(section) & !grepl("^```", section)]
  gsub("`r [^`]*`", "", prose)
}

## A chunk's header line and its "#|" option lines.
chunkOptionText <- function(section, label) {
  start <- grep(paste0("^```\\{r ", label, "[,}]"), section)
  if (length(start) != 1L) return(character(0L))
  body <- section[-seq_len(start)]
  options <- body[cumsum(!startsWith(body, "#|")) == 0L]
  c(section[start], options)
}

## The line numbers of the headings, from "## " down to `deepest` "#"s, that
## are headings: a line inside a code chunk that starts with "## " is an R
## comment.
headingLines <- function(lines, deepest = 3L) {
  which(grepl(paste0("^#{2,", deepest, "} "), lines) & !insideChunk(lines))
}

## The lines of the section whose heading is `title`: from the heading to the
## line before the next heading of the same or a higher level, and for the last
## section to the line before the closing 'elapsed-time' chunk. character(0)
## when the heading is absent or stands more than once.
placeLines <- function(title, lines) {
  headings <- headingLines(lines)
  start <- headings[trimws(lines[headings]) == title]
  if (length(start) != 1L) return(character(0L))
  level <- nchar(sub(" .*$", "", title))
  levels <- nchar(sub(" .*$", "", lines[headings]))
  after <- headings[headings > start & levels <= level]
  end <- if (length(after) > 0L) after[1L] - 1L else length(lines)
  closing <- grep("^```\\{r elapsed-time[,}]", lines)
  if (length(closing) == 1L && closing > start) end <- min(end, closing - 1L)
  lines[start:end]
}

## The heading text of every <th> in a DT table's widget container, in order.
## Under testServer() a DT output comes back as serialized widget JSON whose
## container holds the column headings (the rows themselves stay on the
## server); DT shows a data frame's row names as an unlabeled first column, an
## empty heading, unless told not to.
dtHeadings <- function(widgetJson) {
  json <- as.character(widgetJson)
  cells <- regmatches(json, gregexpr("<th>[^<]*<\\\\/th>", json))[[1L]]
  trimws(sub("<\\\\/th>$", "", sub("^<th>", "", cells)))
}
