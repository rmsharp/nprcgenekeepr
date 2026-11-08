## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## The provenance of the clean-room rewrite's code
## (docs/planning/cleanroom-rewrite-plan.md sections 4.6 and 5, the
## integration phases). For each batch swapped into R/:
##   - every delivered file is as imported: its SHA-256 is the one in
##     cleanroom/ledger/<batch>-import.sha256;
##   - every function a delivered R file defines is defined exactly once in
##     R/, in the package file named in `swaps` below, with exactly the
##     delivered text, so the swap is what came through the wall;
##   - the shipped functions of each delivered file meet Mark's ruling C4
##     against every file of the originals cache: no raw 15-token match and
##     no normalized run over 40 tokens, apart from the stretches Mark
##     cleared, which cleanroom/ledger/<batch>-cleared.tsv lists token for
##     token (a run is measured with the cleared stretches masked out).
## cleanroom/ and tools/ are not in the built package and the originals
## cache is git-ignored, so these tests skip without them.

pkgRoot <- normalizePath(testthat::test_path("..", ".."), mustWork = FALSE)
cleanroomDir <- file.path(pkgRoot, "cleanroom")
rDir <- file.path(pkgRoot, "R")

## The delivered R files swapped into the package: the batch, the file under
## cleanroom/delivered/<batch>/, and the package file holding its functions.
swaps <- data.frame(
  batch = c("A", "A", "B", "B", "C", "C"),
  delivered = c("R/dataframe2string.R", "R/extractKinship2Structure.R",
                "R/kinship.R", "R/mzTwinGroups.R",
                "R/shrinkPedigree.R", "R/solveJointQP.R"),
  shipped = c("R/dataframe2string.R", "R/comparePedigreeStructure.R",
              "R/kinship.R", "R/mzTwinGroups.R",
              "R/shrinkPedigree.R", "R/makePedigreeDiagramData.R")
)

skipUnlessSourceTree <- function() {
  skip_on_cran()
  skip_if_not(dir.exists(cleanroomDir), "no cleanroom/: not the source tree")
  skip_if_not(rSourceAvailable(rDir), "no R sources: an installed copy")
}

## tools/cleanroom/similarity.R, loaded into its own environment.
similarityTools <- function() {
  sim <- new.env()
  sys.source(
    file.path(pkgRoot, "tools", "cleanroom", "similarity.R"),
    envir = sim
  )
  sim
}

readCode <- function(path) readLines(path, warn = FALSE)

deliveredPath <- function(batch, file) {
  file.path(cleanroomDir, "delivered", batch, file)
}

## The names of the functions code defines at the top level, in the order
## it defines them, repeats kept.
functionsInOrder <- function(sim, code) {
  exprs <- parse(text = code, keep.source = FALSE)
  found <- vapply(as.list(exprs), sim$assignedFunctionName, "")
  found[!is.na(found)]
}

## The raw k-token sequences new code shares with original code that lie
## inside none of the cleared stretches (each a string of tokens joined by
## single spaces).
unclearedMatches <- function(sim, newCode, originalCode, stretches,
                             k = 15L) {
  grams <- function(code) {
    tokens <- sim$tokenizeCode(code)$raw
    if (length(tokens) < k) {
      return(character(0L))
    }
    vapply(seq_len(length(tokens) - k + 1L), function(i) {
      paste(tokens[i:(i + k - 1L)], collapse = " ")
    }, "")
  }
  shared <- unique(intersect(grams(newCode), grams(originalCode)))
  inStretch <- vapply(shared, function(gram) {
    any(grepl(paste0(" ", gram, " "), paste0(" ", stretches, " "),
              fixed = TRUE))
  }, NA)
  shared[!inStretch]
}

## The positions of every run of raw tokens that, joined by single spaces,
## is exactly stretch.
stretchSpans <- function(tokens, stretch) {
  spans <- list()
  for (i in seq_along(tokens)) {
    text <- tokens[[i]]
    j <- i
    while (nchar(text) < nchar(stretch) && j < length(tokens) &&
             startsWith(stretch, text)) {
      j <- j + 1L
      text <- paste(text, tokens[[j]])
    }
    if (identical(text, stretch)) {
      spans[[length(spans) + 1L]] <- i:j
    }
  }
  spans
}

## The longest run of normalized tokens new code shares with original code
## once every token inside a cleared stretch is replaced by a marker no
## original holds, so that only a run outside the cleared stretches counts.
unclearedRun <- function(sim, newCode, originalCode, stretches) {
  new <- sim$tokenizeCode(newCode)
  masked <- new$normalized
  for (stretch in stretches) {
    for (span in stretchSpans(new$raw, stretch)) {
      masked[span] <- "<cleared>"
    }
  }
  sim$longestCommonRun(masked, sim$tokenizeCode(originalCode)$normalized)
}

test_that("every delivered file of a swapped batch is as imported", {
  skipUnlessSourceTree()
  for (batch in unique(swaps$batch)) {
    record <- readCode(file.path(
      cleanroomDir, "ledger", sprintf("%s-import.sha256", batch)
    ))
    sums <- substr(record, 1L, 64L)
    paths <- substring(record, 67L)
    expect_true(
      all(swaps$delivered[swaps$batch == batch] %in% paths),
      info = batch
    )
    ## The original transcript stays on Mark's Mac (ruling C8).
    kept <- !startsWith(paths, "evidence/transcripts/")
    expect_identical(
      unname(tools::sha256sum(deliveredPath(batch, paths[kept]))),
      sums[kept],
      info = batch
    )
  }
})

test_that("every delivered function is defined once in R/, as delivered", {
  skipUnlessSourceTree()
  sim <- similarityTools()
  rFiles <- list.files(rDir, pattern = "[.][Rr]$", full.names = TRUE)
  definitions <- lapply(rFiles, function(file) {
    functionsInOrder(sim, readCode(file))
  })
  for (i in seq_len(nrow(swaps))) {
    delivered <- readCode(deliveredPath(swaps$batch[[i]],
                                        swaps$delivered[[i]]))
    shipped <- readCode(file.path(pkgRoot, swaps$shipped[[i]]))
    for (name in functionsInOrder(sim, delivered)) {
      counts <- vapply(definitions, function(found) sum(found == name), 0L)
      where <- rep(basename(rFiles), counts)
      expect_identical(where, basename(swaps$shipped[[i]]), info = name)
      if (identical(where, basename(swaps$shipped[[i]]))) {
        expect_identical(
          sim$extractFunctionCode(shipped, name),
          sim$extractFunctionCode(delivered, name),
          info = name
        )
      }
    }
  }
})

test_that("the shipped functions meet C4, apart from cleared stretches", {
  skipUnlessSourceTree()
  originalsDir <- file.path(cleanroomDir, "originals")
  skip_if_not(dir.exists(originalsDir),
              "no originals cache: run tools/cleanroom/fetchOriginals.R")
  sim <- similarityTools()
  originals <- sort(list.files(
    originalsDir,
    pattern = "[.][RrSsq]$", recursive = TRUE
  ), method = "radix")
  expect_gt(length(originals), 0L)
  originalCode <- lapply(file.path(originalsDir, originals), readCode)
  for (i in seq_len(nrow(swaps))) {
    batch <- swaps$batch[[i]]
    cleared <- utils::read.delim(
      file.path(cleanroomDir, "ledger", sprintf("%s-cleared.tsv", batch)),
      colClasses = "character", quote = ""
    )
    cleared <- cleared[cleared$file == swaps$delivered[[i]], ]
    delivered <- readCode(deliveredPath(batch, swaps$delivered[[i]]))
    shipped <- readCode(file.path(pkgRoot, swaps$shipped[[i]]))
    fnNames <- functionsInOrder(sim, delivered)
    isShipped <- fnNames %in% functionsInOrder(sim, shipped)
    problems <- sprintf("%s is not in %s", fnNames[!isShipped],
                        swaps$shipped[[i]])
    code <- unlist(lapply(fnNames[isShipped], function(name) {
      sim$extractFunctionCode(shipped, name)
    }))
    for (j in seq_along(originals)) {
      result <- sim$compareCode(code, originalCode[[j]])
      stretches <- cleared$tokens[cleared$original == originals[[j]]]
      if (result$longestRun > 40L) {
        run <- unclearedRun(sim, code, originalCode[[j]], stretches)
        if (run > 40L) {
          problems <- c(problems, sprintf(
            "run of %d tokens against %s", run, originals[[j]]
          ))
        }
      }
      if (result$containmentRaw > 0.0) {
        uncleared <- unclearedMatches(
          sim, code, originalCode[[j]], stretches
        )
        if (length(uncleared)) {
          problems <- c(problems, sprintf(
            "raw %.3f against %s, %d uncleared 15-token matches",
            result$containmentRaw, originals[[j]], length(uncleared)
          ))
        }
      }
    }
    expect_identical(
      problems, character(0L),
      info = paste(c(swaps$delivered[[i]], problems), collapse = "\n")
    )
  }
})
