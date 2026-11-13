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
##
## S1164 (BACKLOG item "Demonstrate in the scripting tutorial the 3.0.0 script
## features no vignette shows", from S1162's check of the CRAN vignettes,
## finding A12; Mark picked it at the Phase 0 picker and chose the order at
## the scope question: the four Genetic Value features first, then the
## breeding-group features and getPotentialParents(), then Genomic ROH). Three
## places, the last parts of the Genetic Value Analysis section before
## X-Chromosome Kinship, and a pointer in the section's argument list:
##   ### Ranking Scheme
##     ranking-scheme-colony    rankPed, rankGV   (the default tiers, their
##                                                three arguments spelled out)
##     ranking-scheme-mk-first  rankGVMkFirst     (axisPriority = "mk")
##     ranking-scheme-cutoffs   rankGVStrict      (higher guCutoff, lower
##                                                zScoreCutoff)
##   ### Kinship Overrides
##     kinship-overrides        overridePair, overrideFile, overrides,
##                              overriddenGV   (needs ranking-scheme-colony)
##   ### Skewness and Kurtosis
##     skewness-kurtosis        distributionShape (needs ranking-scheme-colony)
##   guIter's entry in the argument list names gvaConvergence() and the title
##   of the vignette about it.
## They run on examplePedigree with the tutorial's own focal-animal rule
## (living animals with at least one recorded parent: 327 analyzed animals of
## a 704-row trimmed pedigree, measured S1164). Each reportGV() call sets the
## same seed, so the runs share one gene drop and differ only in the argument
## shown; at 200 iterations no seed of 30 gave the "Founder genome
## equivalents undefined" warning that 6 of 30 gave at 50 (measured S1164).
## Mark's ruling at the scope question: reportGV() gives the app's
## "Categorical (priority order)" scheme, and the app's default "Combined
## (kinship - uniqueness)" order has no script function
## (R/modGeneticValue.R:386), so the Ranking Scheme place names both schemes
## and shows no copy of the app's code; a function both can call is a
## BACKLOG item.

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
  rankingScheme = list(
    title = "### Ranking Scheme",
    before = "### Detailed look at the Genetic Value Report object",
    after = "### Kinship Overrides",
    names = c("reportGV", "guCutoff", "zScoreCutoff", "axisPriority",
              "Categorical (priority order)",
              "Combined (kinship - uniqueness)", "examplePedigree",
              "set.seed"),
    prereq = character(0L),
    chunks = c("ranking-scheme-colony", "ranking-scheme-mk-first",
               "ranking-scheme-cutoffs")
  ),
  kinshipOverrides = list(
    title = "### Kinship Overrides",
    before = "### Ranking Scheme",
    after = "### Skewness and Kurtosis",
    names = c("readKinshipOverrides", "kinshipOverrides", "id1", "id2",
              "kinship"),
    prereq = "ranking-scheme-colony",
    chunks = "kinship-overrides"
  ),
  skewKurt = list(
    title = "### Skewness and Kurtosis",
    before = "### Kinship Overrides",
    after = "### X-Chromosome Kinship",
    names = c("calcSkewness", "calcKurtosis", "Summary Statistics"),
    prereq = "ranking-scheme-colony",
    chunks = "skewness-kurtosis"
  ),
  xKinship = list(
    title = "### X-Chromosome Kinship",
    before = "### Skewness and Kurtosis",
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

test_that("the places stand where the inventory put them, ahead of the closing chunks", {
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

## A name made of letters and then digits (a column such as id1 or allele_1)
## is not a number; S1164, Mark's pick when the Kinship Overrides place had to
## name its file's id1 and id2 columns.
withoutNames <- function(prose) {
  gsub("[A-Za-z][A-Za-z_]*[0-9][A-Za-z0-9_]*", "", prose)
}

test_that("the prose of the places gives no number as a literal", {
  for (key in names(places)) {
    section <- placeLines(places[[key]]$title, tutorialLines())
    expect_gt(length(section), 0L)
    prose <- withoutNames(sectionProse(section))
    withDigits <- prose[grepl("[0-9]", prose)]
    expect_identical(withDigits, character(0L), info = key)
  }
})

test_that("a name such as id1 is not taken for a number, and a bare number still is", {
  expect_false(grepl("[0-9]", withoutNames("the columns _id1_, _id2_ and allele_1")))
  for (number in c("of 327 animals", "a cutoff of 0.25", "about 10", "x 2.5e3")) {
    expect_true(grepl("[0-9]", withoutNames(number)), info = number)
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
  ## The same parents too: an empty parent in the file is NA in the data set
  ## (the package's internal blankToNa(), R/readOneFileGenotypes.R).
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

## The arguments of the `target <- reportGV(...)` call in a chunk's code,
## evaluated, by name; NULL when the chunk has no such call.
reportGVArguments <- function(code, target) {
  for (expr in as.list(parse(text = code))) {
    if (is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
          identical(expr[[2L]], as.name(target)) && is.call(expr[[3L]]) &&
          identical(expr[[3L]][[1L]], as.name("reportGV"))) {
      args <- as.list(expr[[3L]])[-1L]
      return(lapply(args[nzchar(names(args))], eval, envir = baseenv()))
    }
  }
  NULL
}

rankingChunk <- function(label) {
  chunkCode(placeLines(places$rankingScheme$title, tutorialLines()), label)
}

test_that("every new chunk that runs reportGV() sets the seed first, so the runs share one gene drop", {
  chunks <- list(
    rankingScheme = places$rankingScheme$chunks,
    kinshipOverrides = places$kinshipOverrides$chunks
  )
  for (key in names(chunks)) {
    section <- placeLines(places[[key]]$title, tutorialLines())
    expect_gt(length(section), 0L)
    for (label in chunks[[key]]) {
      code <- chunkCode(section, label)
      expect_false(is.null(code), info = paste("no chunk labelled", label))
      gvAt <- grep("reportGV(", code, fixed = TRUE)
      seedAt <- grep("set.seed(", code, fixed = TRUE)
      expect_gt(length(gvAt), 0L)
      expect_true(length(seedAt) > 0L && length(gvAt) > 0L &&
                    min(seedAt) < min(gvAt), info = label)
    }
  }
})

test_that("the Ranking Scheme runs the tutorial's focal animals, spells out the default tiers and then changes one argument at a time", {
  colony <- rankingChunk("ranking-scheme-colony")
  mkFirst <- rankingChunk("ranking-scheme-mk-first")
  strict <- rankingChunk("ranking-scheme-cutoffs")
  expect_false(is.null(colony), info = "no chunk ranking-scheme-colony")
  expect_false(is.null(mkFirst), info = "no chunk ranking-scheme-mk-first")
  expect_false(is.null(strict), info = "no chunk ranking-scheme-cutoffs")
  if (!is.null(colony) && !is.null(mkFirst) && !is.null(strict)) {
    tiers <- c("guCutoff", "zScoreCutoff", "axisPriority")
    defaults <- reportGVArguments(colony, "rankGV")
    expect_true(all(tiers %in% names(defaults)))
    ## The values spelled out are the ones reportGV() takes when given none.
    rpt <- nprcgenekeepr::qcPedGvReport$report
    ped <- nprcgenekeepr::qcPed
    expect_identical(
      orderReport(rpt, ped, guCutoff = defaults$guCutoff,
                  zScoreCutoff = defaults$zScoreCutoff,
                  axisPriority = defaults$axisPriority),
      orderReport(rpt, ped)
    )
    ## The other two runs differ from it in the arguments the prose names.
    shared <- setdiff(names(defaults), tiers)
    mk <- reportGVArguments(mkFirst, "rankGVMkFirst")
    expect_identical(mk[shared], defaults[shared])
    expect_identical(mk$axisPriority, "mk")
    cut <- reportGVArguments(strict, "rankGVStrict")
    expect_identical(cut[shared], defaults[shared])
    expect_gt(cut$guCutoff, defaults$guCutoff)
    expect_lt(cut$zScoreCutoff, defaults$zScoreCutoff)
  }
})

test_that("the Ranking Scheme's three runs share one gene drop, and each order follows the tiers its arguments set", {
  skip_on_cran()
  run <- runPlace("rankingScheme")
  expect_false(is.null(run), info = "no 'Ranking Scheme' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("rankPed", "rankGV", "rankGVMkFirst", "rankGVStrict") %in%
                      ls(env)))
    ped <- nprcgenekeepr::examplePedigree
    focal <- ped$id[!(is.na(ped$sire) & is.na(ped$dam)) & is.na(ped$exit)]
    expect_equal(env$rankPed, trimPedigree(focal, setPopulation(ped, focal)))
    runs <- list(rankGV = env$rankGV, rankGVMkFirst = env$rankGVMkFirst,
                 rankGVStrict = env$rankGVStrict)
    if (all(vapply(runs, inherits, logical(1L), "nprcgenekeeprGV"))) {
      reports <- lapply(runs, `[[`, "report")
      base <- reports$rankGV
      expect_setequal(base$id, focal)
      ## Every analyzed animal has a recorded parent: no imports and no
      ## Undetermined founders, so every animal is ranked.
      expect_false(any(is.na(base$rank)))
      ## One gene drop: each animal has the same genome uniqueness in all three.
      for (other in reports[-1L]) {
        expect_identical(other$gu[match(base$id, other$id)], base$gu)
      }
      args <- reportGVArguments(rankingChunk("ranking-scheme-colony"), "rankGV")
      highGu <- base$gu > args$guCutoff
      lowMk <- base$zScores <= args$zScoreCutoff
      ## Genome uniqueness first: the high-uniqueness tier, then the
      ## low-kinship tier of those left, then the rest (Low Value).
      expect_lt(max(base$rank[highGu]), min(base$rank[!highGu]))
      expect_lt(max(base$rank[!highGu & lowMk]),
                min(base$rank[!highGu & !lowMk]))
      expect_identical(base$value == "High Value", highGu | lowMk)
      ## Mean kinship first: the low-kinship tier claims its animals first.
      mk <- reports$rankGVMkFirst
      mkLow <- mk$zScores <= args$zScoreCutoff
      expect_lt(max(mk$rank[mkLow]), min(mk$rank[!mkLow]))
      expect_false(identical(mk$id, base$id))
      ## Stricter cutoffs leave fewer High Value animals.
      expect_lt(sum(reports$rankGVStrict$value == "High Value"),
                sum(base$value == "High Value"))
    }
  }
})

test_that("a kinship override sets the pair's kinship, changes no other cell and raises the pair's mean kinship", {
  skip_on_cran()
  run <- runPlace("kinshipOverrides")
  expect_false(is.null(run), info = "no 'Kinship Overrides' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("overridePair", "overrideFile", "overrides",
                      "overriddenGV", "rankGV") %in% ls(env)))
    if (is.character(env$overridePair) && is.data.frame(env$overrides) &&
          inherits(env$overriddenGV, "nprcgenekeeprGV") &&
          inherits(env$rankGV, "nprcgenekeeprGV")) {
      pair <- env$overridePair
      ## The two top-ranked animals of the default run.
      expect_identical(pair, env$rankGV$report$id[1:2])
      expect_identical(names(env$overrides), c("id1", "id2", "kinship"))
      expect_identical(nrow(env$overrides), 1L)
      expect_identical(c(env$overrides$id1, env$overrides$id2), pair)
      ## The pedigree gives the pair no common ancestor.
      before <- env$rankGV$kinship
      after <- env$overriddenGV$kinship
      expect_equal(before[pair[1L], pair[2L]], 0)
      expect_equal(after[pair[1L], pair[2L]], env$overrides$kinship)
      expect_equal(after[pair[2L], pair[1L]], env$overrides$kinship)
      changed <- which(as.matrix(before) != as.matrix(after), arr.ind = TRUE)
      expect_setequal(rownames(before)[changed[, 1L]], pair)
      expect_setequal(colnames(before)[changed[, 2L]], pair)
      mkBefore <- env$rankGV$report$indivMeanKin[
        match(pair, env$rankGV$report$id)]
      mkAfter <- env$overriddenGV$report$indivMeanKin[
        match(pair, env$overriddenGV$report$id)]
      expect_true(all(mkAfter > mkBefore))
      ## The example leaves no file behind.
      expect_false(file.exists(env$overrideFile))
    }
  }
})

test_that("the distribution shape is calcSkewness() and calcKurtosis() of mean kinship and genome uniqueness", {
  skip_on_cran()
  run <- runPlace("skewKurt")
  expect_false(is.null(run), info = "no 'Skewness and Kurtosis' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("distributionShape", "rankGV") %in% ls(env)))
    if (is.data.frame(env$distributionShape) &&
          inherits(env$rankGV, "nprcgenekeeprGV")) {
      rpt <- env$rankGV$report
      shape <- env$distributionShape
      expect_identical(nrow(shape), 2L)
      expect_identical(shape$skewness, c(calcSkewness(rpt$indivMeanKin),
                                         calcSkewness(rpt$gu)))
      expect_identical(shape$kurtosis, c(calcKurtosis(rpt$indivMeanKin),
                                         calcKurtosis(rpt$gu)))
      ## What the prose says of the two: genome uniqueness has the longer
      ## upper tail.
      expect_gt(shape$skewness[2L], 0)
      expect_gt(shape$skewness[2L], shape$skewness[1L])
    }
  }
})

test_that("guIter's entry points to the convergence vignette, and the argument list points to the new places", {
  section <- placeLines("## Genetic Value Analysis", tutorialLines())
  expect_gt(length(section), 0L)
  firstPart <- grep("^### ", section)
  intro <- if (length(firstPart) > 0L) section[seq_len(firstPart[1L] - 1L)] else section
  prose <- sectionProse(intro)
  entryAt <- grep("^- __guIter__", prose)
  expect_length(entryAt, 1L)
  if (length(entryAt) == 1L) {
    nextEntry <- grep("^- __", prose)
    nextEntry <- nextEntry[nextEntry > entryAt]
    end <- if (length(nextEntry) > 0L) nextEntry[1L] - 1L else length(prose)
    entry <- plainText(prose[entryAt:end])
    vignette <- sourceLines("vignettes", "gvaConvergence.Rmd")
    title <- sub("^.*\\\\VignetteIndexEntry\\{(.*)\\}.*$", "\\1",
                 grep("VignetteIndexEntry", vignette, value = TRUE))
    expect_length(title, 1L)
    expectNames(entry, c("gvaConvergence", title), where = "guIter entry")
  }
  ## The paragraph that lists the further arguments says where the tutorial
  ## shows them.
  expectNames(plainText(prose), c(
    sub("^### ", "", places$rankingScheme$title),
    sub("^### ", "", places$kinshipOverrides$title)
  ), where = "Genetic Value introduction")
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
