## The whole-package sweep of the clean-room rewrite
## (docs/planning/cleanroom-rewrite-plan.md Phase 15, Mark's ruling C25). Run
## from the project root after tools/cleanroom/fetchOriginals.R:
##   Rscript tools/cleanroom/runSweep.R
## It checks every tracked .R file but Posit's renv/activate.R, the R code of
## every tracked R Markdown or Quarto file and the examples of every help page
## against the originals cache by Mark's ruling C4. The third-party originals
## count whole. This package's old derived parts (the cache's
## nprcgenekeepr-<commit>/ copies) count only as the functions that were
## derived, since the rest of those files is this package's own code. It
## writes tools/cleanroom/results/sweep.tsv (one row per file) and
## tools/cleanroom/results/sweep-stretches.tsv (each stretch a file shares with
## an original; for R Markdown and help pages the lines are those of the
## extracted code). The logic is in similarity.R, whose tests are in
## tools/cleanroom/test_similarity.R; this file only wires it up.

# nolint next: undesirable_function_linter.
source(file.path("tools", "cleanroom", "similarity.R"))

originalsDir <- file.path("cleanroom", "originals")
resultsDir <- file.path("tools", "cleanroom", "results")
dir.create(resultsDir, showWarnings = FALSE)

readCode <- function(path) readLines(path, warn = FALSE)

## This package's old derived parts: a whole file (character(0L)) or the named
## functions of a file whose other functions are this package's own
## (docs/planning/cleanroom-rewrite-plan.md section 3.1).
ownDir <- list.files(originalsDir, pattern = "^nprcgenekeepr-")
ownParts <- stats::setNames(
  list(
    ".extractKinship2Structure", character(0L),
    c("kinshipReference", "solveJointQPReference"), character(0L),
    ".solveJointQP", character(0L), character(0L)
  ),
  c(
    "comparePedigreeStructure.R", "dataframe2string.R",
    "helper-perfReference.R", "kinship.R",
    "makePedigreeDiagramData.R", "mzTwinGroups.R", "shrinkPedigree.R"
  )
)
if (length(ownDir) != 1L ||
      !setequal(list.files(file.path(originalsDir, ownDir)), names(ownParts))) {
  stop("the cache's nprcgenekeepr copies are not the seven files expected",
       call. = FALSE)
}

thirdParty <- sort(list.files(
  originalsDir,
  pattern = "[.][RrSsq]$", recursive = TRUE
), method = "radix")
thirdParty <- thirdParty[!startsWith(thirdParty, ownDir)]
originals <- lapply(file.path(originalsDir, thirdParty), readCode)
names(originals) <- thirdParty
for (file in names(ownParts)) {
  code <- readCode(file.path(originalsDir, ownDir, file))
  if (length(ownParts[[file]]) == 0L) {
    originals[[file.path(ownDir, file)]] <- code
  }
  for (name in ownParts[[file]]) {
    originals[[paste0(file.path(ownDir, file), "::", name)]] <-
      extractFunctionCode(code, name)
  }
}

tracked <- system2(
  "git", c("-c", "core.quotePath=false", "ls-files"),
  stdout = TRUE
)
rFiles <- setdiff(
  grep("[.][Rr]$", tracked, value = TRUE),
  file.path("renv", "activate.R")
)
rmdFiles <- grep("[.](Rmd|qmd)$", tracked, value = TRUE)
rdFiles <- grep("^man/.*[.]Rd$", tracked, value = TRUE)
codes <- c(
  lapply(stats::setNames(nm = rFiles), readCode),
  lapply(stats::setNames(nm = rmdFiles), function(path) {
    rmdCode(readCode(path)) # nolint: object_usage_linter.
  }),
  lapply(stats::setNames(nm = rdFiles), rdExampleCode)
)
kind <- rep(
  c("R", "R Markdown code", "help-page examples"),
  c(length(rFiles), length(rmdFiles), length(rdFiles))
)
hasCode <- lengths(codes) > 0L | kind == "R"
codes <- codes[hasCode]
kind <- kind[hasCode]

sweep <- sweepCode(codes, originals)
sweep <- data.frame(sweep["file"], kind = kind, sweep[-1L])
utils::write.table(
  sweep, file.path(resultsDir, "sweep.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

hits <- function(row) {
  found <- unlist(strsplit(
    c(sweep$rawHits[[row]], sweep$runHits[[row]]), ";",
    fixed = TRUE
  ))
  sort(unique(found), method = "radix")
}
stretches <- list()
for (row in which(nzchar(sweep$rawHits) | nzchar(sweep$runHits))) {
  code <- codes[[sweep$file[[row]]]]
  for (original in hits(row)) {
    found <- sharedStretches(code, originals[[original]])
    if (nrow(found) == 0L) next
    holder <- vapply(found$firstLine, function(line) {
      if (is.na(line)) NA_character_ else enclosingDefinition(code, line)
    }, "")
    stretches[[length(stretches) + 1L]] <- data.frame(
      file = sweep$file[[row]], original = original, found[1L:4L],
      enclosing = gsub("[\t\r\n]+", " ", holder),
      text = substr(gsub("[\t\r\n]+", " ", found$text), 1L, 200L)
    )
  }
}
stretches <- do.call(rbind, stretches)
utils::write.table(
  stretches, file.path(resultsDir, "sweep-stretches.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

isThirdParty <- function(names) !all(startsWith(names, ownDir))
thirdPartyHits <- vapply(seq_len(nrow(sweep)), function(row) {
  isThirdParty(hits(row))
}, NA)
cat(sprintf(
  paste(
    "%d swept (%d .R files, %d R Markdown files with R code, %d help pages",
    "with examples), %d tokens, %d unparsed; %d originals (%d third-party);",
    "%d files hit a third-party original; %d hit only this package's old",
    "derived parts, in %d stretches\n"
  ),
  nrow(sweep), sum(kind == "R"), sum(kind == "R Markdown code"),
  sum(kind == "help-page examples"), sum(sweep$tokens), sum(!sweep$parsed),
  length(originals), length(thirdParty), sum(thirdPartyHits),
  sum((nzchar(sweep$rawHits) | nzchar(sweep$runHits)) & !thirdPartyHits),
  if (is.null(stretches)) 0L else nrow(stretches)
))
