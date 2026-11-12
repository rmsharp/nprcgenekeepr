## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## BACKLOG.md:49 (S1043; the owner picked it at the Phase 0 picker and chose the
## scope at the PRE-RED question: all eight). The inventory, re-run S1043 (the
## exports at the S541 pass, 217, against today's NAMESPACE, 236, each name
## searched in the script): six script-callable functions the script never
## names, checkMhcHaplotypeFile(), mhcHaplotypeFrequency(),
## mhcHaplotypeCarriers(), obfuscateMhcHaplotypes(), reportAncestryViolations()
## and shrinkPedigree(), and two parameters, kinship(chrtype) (which needs the
## also-new sex) and makePedigreeMatingLayout(kinshipMatrix). A parameter found
## loosely is not a parameter shown: twinRelations is a real argument in the
## script only on makePedigreeMatingLayout(); kinship(twinRelations) and the GV
## functions are not shown (left to the BACKLOG item).
##
## The five places, in file order, each a labelled set of chunks that runs on
## data shipped with the package. The objects a chunk defines are the contract
## the result tests below read:
##   ### Passing a Kinship Matrix You Already Have   (after Twin/Zygosity)
##     layout-kinship-matrix   demoKmat, layoutFromPed, layoutFromMatrix,
##                             unnamedMatrixMessage     (needs demoPed, from the
##                             pedigree-diagram-demo-data chunk)
##   ### X-Chromosome Kinship                (last part of Genetic Value Analysis)
##     kinship-x-chromosome    xPed, autosomeKmat, xKmat   (smallPed)
##   ### Ancestry Rules for Formed Groups    (after Ancestry Rules for Mate Pairs)
##     ancestry-violations             formedGroups, ancViolations
##     ancestry-violations-overridden  ancViolationsOverridden
##                             (need ancPed and ancestryRules, from the
##                             mate-pairs-ancestry-setup chunk)
##   ## Shrinking a Pedigree to a Genotyping Budget  (before Marker Genetics)
##     shrink-pedigree         genotyped, shrinkResult
##     shrink-pedigree-budget  shrinkResultSmall
##                             (qcPed, the living animals genotyped; measured
##                             S1043: 280 rows to 258 after the first two trims,
##                             to 44 at the default budget, 19 / 3 / 214
##                             removed by the three trims, no draw at random)
##   ## MHC Haplotype Reporting              (after Marker Genetics)
##     mhc-check      mhcChecked
##     mhc-frequency  mhcFrequency
##     mhc-carriers   rareCarriers, allCarriers
##     mhc-obfuscate  obfuscated, hiddenCarriers   (sets a seed: the aliases
##                                                 are drawn at random)
##                             (rhesusGenotypes, 31 animals, all in
##                             rhesusPedigree)
##
## S1040's lesson, a drafted "2 dates" was false because "2 in all" counted
## notes: the prose of the five places states no number as a literal. Any count
## in it is inline R, computed from the objects above, so the text cannot drift
## from the output.
##
## BACKLOG.md:43 thread 1 (S1087; the owner picked it at the Phase 0 picker and
## chose the scope at the PRE-RED question: the twin example and ncol, no guard
## for omitted exports). A sixth place, between Twin/Zygosity Connectors and
## Passing a Kinship Matrix You Already Have, which tells the reader to build
## the matrix with kinship()'s own twinRelations:
##   ### Kinship of Identical Twins
##     twin-kinship   mzPed, mzTwins, plainKmat, twinKmat
## Measured S1087: the guide's twin pair is a female and a male, so it cannot
## be an MZ twin pair ("must have matching sex"), and its UZ twin call changes
## no kinship value. On six animals with two full sisters declared MZ twins
## and a daughter of the first, kinship(twinRelations) changes four cells: the
## twins from 0.25 to 0.5 and the daughter with her aunt from 0.125 to 0.25.
## The ids carry digits, so the prose calls the animals the twins and the
## daughter and gives each value as inline R.
##
## S1158 (the a2interactive.Rmd checklist pass named by S1157's handoff; Mark
## picked it at the Phase 0 picker and chose the scope at the PRE-RED
## question: all three functions, two pictures). The three exports added since
## the S1087 pass (0e65b544e; NAMESPACE measured S1158), makeColonyOverview(),
## drawColonyOverview() and getMaternalLinePedigree(), get a seventh place, the
## last part of the Pedigree Diagram section:
##   ### Colonies Too Large to Draw
##     colony-overview        colonyOverview
##     colony-overview-draw   (draws colonyOverview)
##     colony-overview-line   smallestLine, lineRows, lineLayout (then draws it)
## It runs on examplePedigree, the same 3,694 animals, sires and dams as the
## file the tutorial reads at its start (breederPed; the two give the same
## overview, measured S1158), so it needs no earlier chunk. Measured S1158: 28
## drawn lines; the smallest, one line of 11 animals, has 21 rows with its
## sires; the three chunks take 0.28 s with no warning and no message. No
## function the script already calls gained a parameter since S1087
## (kinship()'s fatherId/motherId is a rename the script passes by position).

## sourceLines(), plainText(), chunkCode(), expectNames(), insideChunk(),
## sectionProse(), chunkOptionText(), headingLines() and placeLines() are in
## helper-pageText.R.
scriptPath <- file.path("vignettes", "a2interactive.Rmd")

places <- list(
  twinKinship = list(
    title = "### Kinship of Identical Twins",
    before = "### Twin/Zygosity Connectors",
    after = "### Passing a Kinship Matrix You Already Have",
    names = c("kinship", "twinRelations", "MZ twin", "DZ twin", "UZ twin"),
    prereq = character(0L),
    chunks = "twin-kinship"
  ),
  kinshipMatrix = list(
    title = "### Passing a Kinship Matrix You Already Have",
    before = "### Kinship of Identical Twins",
    after = "### Colonies Too Large to Draw",
    names = c("makePedigreeMatingLayout", "kinshipMatrix", "twinRelations"),
    prereq = "pedigree-diagram-demo-data",
    chunks = "layout-kinship-matrix"
  ),
  colonyOverview = list(
    title = "### Colonies Too Large to Draw",
    before = "### Passing a Kinship Matrix You Already Have",
    after = "## Genetic Value Analysis",
    names = c("makeColonyOverview", "drawColonyOverview",
              "getMaternalLinePedigree", "makePedigreeMatingLayout",
              "drawPedigreeDiagram", "examplePedigree", "minLineSize"),
    prereq = character(0L),
    chunks = c("colony-overview", "colony-overview-draw",
               "colony-overview-line")
  ),
  xKinship = list(
    title = "### X-Chromosome Kinship",
    before = "### Detailed look at the Genetic Value Report object",
    after = "## Colony Snapshots Over Time",
    names = c("kinship", "chrtype = \"x\"", "sex", "mother"),
    prereq = character(0L),
    chunks = "kinship-x-chromosome"
  ),
  formedGroups = list(
    title = "### Ancestry Rules for Formed Groups",
    before = "### Ancestry Rules for Mate Pairs",
    after = "## Pedigree Errors",
    names = c("reportAncestryViolations", "overriddenRules", "coverage"),
    prereq = "mate-pairs-ancestry-setup",
    chunks = c("ancestry-violations", "ancestry-violations-overridden")
  ),
  shrink = list(
    title = "## Shrinking a Pedigree to a Genotyping Budget",
    before = "## Genetic Loops",
    after = "## Marker Genetics",
    names = c("shrinkPedigree", "genotyped", "maxBits", "bit size"),
    prereq = character(0L),
    chunks = c("shrink-pedigree", "shrink-pedigree-budget")
  ),
  mhc = list(
    title = "## MHC Haplotype Reporting",
    before = "### Aliasing Ids with a Known Placeholder Status",
    after = NA_character_,
    names = c("checkMhcHaplotypeFile", "mhcHaplotypeFrequency",
              "mhcHaplotypeCarriers", "obfuscateMhcHaplotypes",
              "obfuscatePed", "uncertain", "rare"),
    prereq = character(0L),
    chunks = c("mhc-check", "mhc-frequency", "mhc-carriers", "mhc-obfuscate")
  )
)

tutorialLines <- function() sourceLines(scriptPath)

## One place's chunks run once, in order, in a fresh environment, after the
## earlier chunks of the script that it needs, with every warning and error
## kept. NULL when the place is absent.
runPlace <- local({
  cache <- list()
  function(key) {
    if (is.null(cache[[key]])) {
      place <- places[[key]]
      lines <- tutorialLines()
      section <- placeLines(place$title, lines)
      if (length(section) == 0L) return(NULL)
      env <- new.env(parent = globalenv())
      warned <- character(0L)
      failed <- character(0L)
      keep <- function(code) {
        withCallingHandlers(
          tryCatch(
            suppressMessages(eval(parse(text = code), envir = env)),
            error = function(e) failed <<- c(failed, conditionMessage(e))
          ),
          warning = function(w) {
            warned <<- c(warned, conditionMessage(w))
            invokeRestart("muffleWarning")
          }
        )
      }
      for (label in place$prereq) {
        code <- chunkCode(lines, label)
        if (!is.null(code)) keep(code)
      }
      for (label in place$chunks) {
        code <- chunkCode(section, label)
        if (!is.null(code)) keep(code)
      }
      cache[[key]] <<- list(env = env, warnings = warned, errors = failed)
    }
    cache[[key]]
  }
})

test_that("the seven places stand where the inventory put them, ahead of the closing chunks", {
  lines <- tutorialLines()
  titles <- trimws(lines[headingLines(lines)])
  for (key in names(places)) {
    place <- places[[key]]
    at <- which(titles == place$title)
    expect_true(length(at) == 1L, info = paste("not one heading:", key))
    if (length(at) == 1L) {
      if (at > 1L) expect_identical(titles[at - 1L], place$before, info = key)
      if (is.na(place$after)) {
        expect_identical(at, length(titles), info = key)
      } else {
        expect_identical(titles[at + 1L], place$after, info = key)
      }
    }
  }
  ## The timing and session-information chunks stay the last two chunks.
  mhcAt <- grep(paste0("^", places$mhc$title, "$"), trimws(lines))
  elapsedAt <- grep("^```\\{r elapsed-time[,}]", lines)
  sessionAt <- grep("^```\\{r session-info[,}]", lines)
  expect_length(elapsedAt, 1L)
  expect_length(sessionAt, 1L)
  expect_true(length(mhcAt) == 1L && length(elapsedAt) == 1L &&
                mhcAt < elapsedAt && elapsedAt < sessionAt)
})

test_that("each place names the functions and arguments it is about, in prose", {
  for (key in names(places)) {
    section <- placeLines(places[[key]]$title, tutorialLines())
    expect_gt(length(section), 0L)
    ## The prose only: a name in a chunk's code does not count.
    text <- plainText(sectionProse(section))
    expectNames(text, places[[key]]$names, where = key)
  }
})

test_that("each place holds its labelled chunks, in order, and the earlier chunks it needs exist", {
  lines <- tutorialLines()
  for (key in names(places)) {
    place <- places[[key]]
    for (label in place$prereq) {
      expect_false(is.null(chunkCode(lines, label)),
                   info = paste(key, "needs the chunk", label))
    }
    section <- placeLines(place$title, lines)
    expect_gt(length(section), 0L)
    positions <- vapply(place$chunks, function(label) {
      hit <- grep(paste0("^```\\{r ", label, "[,}]"), section)
      if (length(hit) == 1L) hit else NA_integer_
    }, integer(1L))
    expect_false(anyNA(positions), info = paste(
      key, "missing:", paste(place$chunks[is.na(positions)], collapse = ", ")))
    expect_false(is.unsorted(positions), info = key)
  }
})

test_that("the chunks hide no warning, read no clock and fix the seed where aliases are drawn", {
  for (key in names(places)) {
    place <- places[[key]]
    section <- placeLines(place$title, tutorialLines())
    expect_gt(length(section), 0L)
    for (label in place$chunks) {
      expect_false(any(grepl("warning = FALSE", chunkOptionText(section, label),
                             fixed = TRUE)), info = label)
      code <- chunkCode(section, label)
      expect_false(is.null(code), info = paste("no chunk labelled", label))
      expect_false(any(grepl("suppressWarnings|Sys\\.Date|Sys\\.time", code)),
                   info = label)
    }
  }
  code <- chunkCode(placeLines(places$mhc$title, tutorialLines()),
                    "mhc-obfuscate")
  expect_true(any(grepl("set\\.seed\\(", code)),
              info = "mhc-obfuscate sets no seed")
})

test_that("the prose of the seven places gives no number as a literal", {
  for (key in names(places)) {
    section <- placeLines(places[[key]]$title, tutorialLines())
    expect_gt(length(section), 0L)
    prose <- sectionProse(section)
    withDigits <- prose[grepl("[0-9]", prose)]
    expect_length(withDigits, 0L)
  }
})

test_that("every place's chunks run in order on their own and give no warning and no error", {
  skip_on_cran()
  for (key in names(places)) {
    run <- runPlace(key)
    expect_false(is.null(run), info = paste("no place for", key))
    if (!is.null(run)) {
      expect_length(run$warnings, 0L)
      expect_length(run$errors, 0L)
    }
  }
})

test_that("an MZ twin declaration gives the twins their self-kinship and the daughter her mother's kinship with the aunt, and changes nothing else", {
  skip_on_cran()
  run <- runPlace("twinKinship")
  expect_false(is.null(run), info = "no 'Kinship of Identical Twins' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("mzPed", "mzTwins", "plainKmat", "twinKmat") %in%
                      ls(env)))
    if (is.data.frame(env$mzPed) && is.data.frame(env$mzTwins) &&
          is.matrix(env$plainKmat) && is.matrix(env$twinKmat)) {
      ped <- env$mzPed
      expect_identical(env$mzTwins$code, "MZ twin")
      twins <- c(env$mzTwins$id1, env$mzTwins$id2)
      ## Two full sisters: an MZ twin pair shares both parents and its sex.
      expect_identical(ped$sex[match(twins, ped$id)], c("F", "F"))
      expect_length(unique(ped$sire[match(twins, ped$id)]), 1L)
      expect_length(unique(ped$dam[match(twins, ped$id)]), 1L)
      daughter <- ped$id[ped$dam %in% twins[1L]]
      expect_length(daughter, 1L)
      plain <- env$plainKmat
      twin <- env$twinKmat
      expect_identical(rownames(twin), ped$id)
      expect_identical(colnames(twin), ped$id)
      expect_equal(plain, kinship(ped$id, ped$sire, ped$dam, ped$gen))
      expect_equal(twin, kinship(ped$id, ped$sire, ped$dam, ped$gen,
                                 twinRelations = env$mzTwins))
      expect_equal(twin[twins[1L], twins[2L]], twin[twins[1L], twins[1L]])
      expect_lt(plain[twins[1L], twins[2L]], twin[twins[1L], twins[2L]])
      if (length(daughter) == 1L) {
        expect_lt(plain[daughter, twins[2L]], plain[daughter, twins[1L]])
        expect_equal(twin[daughter, twins[2L]], twin[daughter, twins[1L]])
        ## Only the twins' pair and the daughter with her aunt change.
        changed <- which(plain != twin, arr.ind = TRUE)
        pairs <- unique(apply(changed, 1L, function(cell) {
          paste(sort(rownames(plain)[cell]), collapse = "-")
        }))
        expect_setequal(pairs, c(paste(sort(twins), collapse = "-"),
                                 paste(sort(c(daughter, twins[2L])),
                                       collapse = "-")))
      }
    }
  }
})

test_that("a kinship matrix you already have gives the same diagram, and one without ids is refused", {
  skip_on_cran()
  run <- runPlace("kinshipMatrix")
  expect_false(is.null(run), info = "no 'Passing a Kinship Matrix' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("demoKmat", "layoutFromPed", "layoutFromMatrix",
                      "unnamedMatrixMessage") %in% ls(env)))
    if (is.matrix(env$demoKmat) || inherits(env$demoKmat, "Matrix")) {
      expect_identical(rownames(env$demoKmat), env$demoPed$id)
      expect_identical(colnames(env$demoKmat), env$demoPed$id)
    }
    if (is.list(env$layoutFromPed) && is.list(env$layoutFromMatrix)) {
      expect_identical(env$layoutFromMatrix$nodes, env$layoutFromPed$nodes)
      expect_identical(env$layoutFromMatrix$edges, env$layoutFromPed$edges)
    }
    if (is.character(env$unnamedMatrixMessage)) {
      expect_length(env$unnamedMatrixMessage, 1L)
      expect_match(env$unnamedMatrixMessage, "kinshipMatrix", fixed = TRUE)
    }
  }
})

test_that("examplePedigree is the colony the tutorial reads at its start, too large for the Diagram tab", {
  file <- system.file("extdata", "examples", "ExamplePedigree.csv",
                      package = "nprcgenekeepr")
  expect_true(nzchar(file))
  csv <- read.table(file, sep = ",", header = TRUE, stringsAsFactors = FALSE)
  ped <- nprcgenekeepr::examplePedigree
  expect_identical(nrow(ped), nrow(csv))
  expect_setequal(ped$id, csv$id)
  ## The same parents too: an empty parent in the file is NA in the data set.
  blankToNa <- function(x) ifelse(is.na(x) | x == "", NA_character_, x)
  at <- match(ped$id, csv$id)
  expect_identical(ped$sire, blankToNa(csv$sire[at]))
  expect_identical(ped$dam, blankToNa(csv$dam[at]))
  ## More animals than the Diagram tab draws in either edge style
  ## (pedigreeDiagramMaxNodes, 750, in R/modPedigree.R), which is what the
  ## section's title says.
  expect_gt(nrow(ped), 750L)
})

test_that("the colony overview is makeColonyOverview()'s, and the line drawn is the smallest drawn line with its sires", {
  skip_on_cran()
  run <- runPlace("colonyOverview")
  expect_false(is.null(run), info = "no 'Colonies Too Large to Draw' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("colonyOverview", "smallestLine", "lineRows",
                      "lineLayout") %in% ls(env)))
    ped <- nprcgenekeepr::examplePedigree
    overview <- makeColonyOverview(ped)
    expect_equal(env$colonyOverview, overview)
    ## One of the overview's circles: the drawn line with the fewest animals.
    smallest <- overview$lines$line[which.min(overview$lines$animals)]
    expect_identical(env$smallestLine, smallest)
    rows <- getMaternalLinePedigree(ped, smallest)
    expect_equal(env$lineRows, rows)
    expect_equal(env$lineLayout, makePedigreeMatingLayout(rows))
    ## The line's animals and their sires: more rows than the line has
    ## animals.
    if (is.data.frame(env$lineRows)) {
      expect_gt(nrow(env$lineRows),
                overview$lines$animals[overview$lines$line == smallest])
    }
  }
})

test_that("the colony overview's chunks draw the overview and the line with the package's own functions", {
  section <- placeLines(places$colonyOverview$title, tutorialLines())
  draw <- chunkCode(section, "colony-overview-draw")
  expect_false(is.null(draw), info = "no chunk labelled colony-overview-draw")
  expect_true(any(grepl("drawColonyOverview(colonyOverview)", draw,
                        fixed = TRUE)))
  line <- chunkCode(section, "colony-overview-line")
  expect_false(is.null(line), info = "no chunk labelled colony-overview-line")
  expect_true(any(grepl("drawPedigreeDiagram(lineLayout)", line,
                        fixed = TRUE)))
})

test_that("X-chromosome kinship gives males 1 and females one half on the diagonal, unlike the autosomal matrix", {
  skip_on_cran()
  run <- runPlace("xKinship")
  expect_false(is.null(run), info = "no 'X-Chromosome Kinship' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("xPed", "autosomeKmat", "xKmat") %in% ls(env)))
    if (is.data.frame(env$xPed) && !is.null(env$xKmat) &&
          !is.null(env$autosomeKmat)) {
      xDiagonal <- diag(as.matrix(env$xKmat))
      autosomeDiagonal <- diag(as.matrix(env$autosomeKmat))
      expect_true(all(xDiagonal[env$xPed$sex == "M"] == 1))
      expect_true(all(xDiagonal[env$xPed$sex == "F"] == 0.5))
      expect_true(all(autosomeDiagonal == 0.5))
      expect_gt(sum(env$xPed$sex == "M"), 0L)
      expect_gt(sum(env$xPed$sex == "F"), 0L)
      expect_false(isTRUE(all.equal(as.matrix(env$xKmat),
                                    as.matrix(env$autosomeKmat))))
    }
  }
})

test_that("the formed-group report lists each violating pair, and an overridden rule is still listed", {
  skip_on_cran()
  run <- runPlace("formedGroups")
  expect_false(is.null(run), info = "no 'Ancestry Rules for Formed Groups' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("formedGroups", "ancViolations",
                      "ancViolationsOverridden") %in% ls(env)))
    if (is.list(env$formedGroups)) {
      expect_true(all(unlist(env$formedGroups) %in% env$ancPed$id))
    }
    if (is.list(env$ancViolations)) {
      expect_identical(names(env$ancViolations), c("violations", "coverage"))
      violations <- env$ancViolations$violations
      expect_gt(nrow(violations), 0L)
      expect_true(all(violations$status == "violation"))
      expect_setequal(env$ancViolations$coverage$ancestry,
                      c("CHINESE", "INDIAN", "HYBRID", "JAPANESE", "OTHER",
                        "UNKNOWN"))
    }
    if (is.list(env$ancViolations) && is.list(env$ancViolationsOverridden)) {
      overridden <- env$ancViolationsOverridden$violations
      ## An overridden rule is marked, never dropped.
      expect_identical(nrow(overridden), nrow(env$ancViolations$violations))
      expect_true("overridden" %in% overridden$status)
    }
  }
})

test_that("shrinking qcPed to its living animals removes animals in all three trims, and a smaller budget leaves fewer", {
  skip_on_cran()
  run <- runPlace("shrink")
  expect_false(is.null(run), info = "no 'Shrinking a Pedigree' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("genotyped", "shrinkResult", "shrinkResultSmall") %in%
                      ls(env)))
    qcPed <- nprcgenekeepr::qcPed
    expect_identical(env$genotyped, is.na(qcPed$exit))
    result <- env$shrinkResult
    if (is.list(result)) {
      expect_identical(result$pedSizeOriginal, nrow(qcPed))
      ## The three trims each take animals out.
      expect_true(all(lengths(result$idList) > 0L))
      expect_identical(result$pedSizeOriginal - result$pedSizeFinal,
                       length(result$idTrimmed))
      expect_identical(nrow(result$ped), result$pedSizeFinal)
      expect_gt(result$pedSizeFinal, 0L)
    }
    if (is.list(result) && is.list(env$shrinkResultSmall)) {
      expect_lt(env$shrinkResultSmall$pedSizeFinal, result$pedSizeFinal)
    }
  }
})

test_that("the MHC place checks, summarizes and lists carriers as the functions do, and hides the real ids", {
  skip_on_cran()
  run <- runPlace("mhc")
  expect_false(is.null(run), info = "no 'MHC Haplotype Reporting' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("mhcChecked", "mhcFrequency", "rareCarriers",
                      "allCarriers", "obfuscated", "hiddenCarriers") %in%
                      ls(env)))
    if (is.data.frame(env$mhcChecked)) {
      expect_identical(names(env$mhcChecked),
                       c("id", "haplotype1", "haplotype2"))
      expect_identical(nrow(env$mhcChecked), nrow(rhesusGenotypes))
    }
    expect_equal(env$mhcFrequency, mhcHaplotypeFrequency(rhesusGenotypes))
    expect_equal(env$rareCarriers, mhcHaplotypeCarriers(rhesusGenotypes))
    expect_equal(env$allCarriers,
                 mhcHaplotypeCarriers(rhesusGenotypes, rareOnly = FALSE))
    if (is.data.frame(env$rareCarriers) && is.data.frame(env$allCarriers)) {
      expect_lt(nrow(env$rareCarriers), nrow(env$allCarriers))
    }
    if (is.data.frame(env$hiddenCarriers) && is.data.frame(env$rareCarriers) &&
          is.list(env$obfuscated)) {
      expect_identical(env$hiddenCarriers$id,
                       unname(env$obfuscated$map[env$rareCarriers$id]))
      expect_identical(env$hiddenCarriers$haplotype, env$rareCarriers$haplotype)
      expect_identical(env$hiddenCarriers$uncertain, env$rareCarriers$uncertain)
    }
  }
})
