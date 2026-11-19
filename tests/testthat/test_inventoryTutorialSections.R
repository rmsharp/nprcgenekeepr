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
## (kinship - uniqueness)" order then had no script function
## (R/modGeneticValue.R:386), so the Ranking Scheme place names both schemes
## and shows no copy of the app's code; a function both can call was filed as
## a BACKLOG item. S1167 built it, rankCombined() (Mark's pick of form and
## name), which the tab also calls, so the place now names it too.
##
## S1165 (the same BACKLOG item, the next part in Mark's order: the
## breeding-group features and getPotentialParents(); Mark picked it at the
## Phase 0 picker, and at the scope question gave getPotentialParents() its own
## section). Four places:
##   ### Comparing the Groupings Kept   (after Controlling Sex Ratios)
##     groupings-kept         keptGrp   (sets a seed; maxCandidates above the
##                                      default five)
##     groupings-kept-sizes   (the group sizes of the two best groupings)
##   ### Exhaustive Enumeration         (last part of Breeding Group Formation)
##     exhaustive-groups      fewCandidates, exhaustiveGrp   (no random draw)
##   ### Ancestry Rules While Forming Groups  (after Ancestry Rules for Formed
##                                            Groups)
##     ancestry-group-formation        ancGroupsNoRules, ancGroups (each run
##                                     from the same seed; only ancestryRules
##                                     differs)
##     ancestry-group-formation-check  ancGroupCheckNoRules, ancGroupCheck
##                             (need ancPed, ancKmat and ancestryRules, from
##                             the mate-pairs-ancestry-setup chunk)
##   ## Potential Parents               (before Pedigree Errors)
##     potential-parents-read  fcPed   (the shipped
##                                     rhesusPedigree_fromCenter.csv through
##                                     qcStudbook(); since S1181
##                                     getPotentialParents() also converts the
##                                     text dates read.csv() leaves)
##     potential-parents       potentialParents
## The first two places use the tutorial's own trimmedPed, the kinship matrix
## of trimmedGeneticValue and candidates, so their earlier chunks
## (breedingGroupPrereq) run first, from the tutorial's folder as knitr runs
## them (get-file-name reads a path relative to it). Measured S1165: those
## chunks take 0.1 to 0.4 s and give 280 candidates. Every place runs from one
## pinned seed, as the render does from its setup chunk's set_seed(1L), so its
## draws are the same at every run. At S1165 trimmed-genetic-value-analysis
## ran 50 iterations with no seed of its own, and a seed of 2 gave it "Founder
## genome equivalents undefined"; since S1183 it sets its own seed and runs
## 200 (the blocks at the end of this file). Measured S1165: 10 groupings kept
## in 0.16 s; the first 12
## candidates give 3 groupings exhaustively in 0.28 s (18 took 6.5 s, and 20
## reached the 10 s exhaustiveTimeLimit unfinished); with seed 1, two groups
## of the ancestry pedigree hold 4 blocked pairs without the rules and none
## with them; 50 of the file's 375 animals get candidate parents in 0.2 s.
##
## S1166 (the same BACKLOG item, its last part in Mark's order: Genomic ROH
## and the two de-identification functions for sequence data; Mark picked it
## at the Phase 0 picker, and at the scope question put it at the end of
## Marker Genetics, the app's tab order: Genomic ROH is the seventh Marker
## Genetics tab, MHC the eighth). Two places, after Aliasing Ids with a Known
## Placeholder Status and before MHC Haplotype Reporting:
##   ### Genomic Runs of Homozygosity
##     genomic-roh-read      seqLocusMetadata, seqGenotype, seqMatrix  (the
##                           shipped example_sequence_genotypes.csv, checked
##                           with its locus file)
##     genomic-roh-defaults  rohDefault   (computeGenomicROH() at its defaults)
##     genomic-roh           rohTable     (minSnp lowered, as the guide's
##                                        picture lowers it)
##   ### De-identifying Sequence Genotypes and ROH Results
##     sequence-deidentify-setup  seqPed, seqObfuscated   (a made-up pedigree
##                                listing the genotyped animals as founders;
##                                sets a seed, the aliases are drawn at random)
##     sequence-deidentify        hiddenMatrix, hiddenRoh
##                             (need seqMatrix and rohTable, from the
##                             genomic-roh-read and genomic-roh chunks)
## Measured S1166: the shipped file holds 50 made-up animals (S001-S050, in no
## shipped pedigree) at 1,000 SNPs on 20 chromosomes, its genotypes drawn at
## random locus by locus, so any run is chance; it reads, checks and pivots in
## 0.2 s with no warning. At the defaults (minSnp 50, minBp 1e6) no animal has
## a run; at minSnp 3, the guide's picture's setting, every animal has one (503
## segments in all, fRoh 0.033 to 0.083; S001 has 9 segments, as in the
## picture), in 0.13 s.

## sourceLines(), plainText(), chunkCode(), expectNames(), insideChunk(),
## sectionProse(), chunkOptionText(), headingLines() and placeLines() are in
## helper-pageText.R.
scriptPath <- file.path("vignettes", "a2interactive.Rmd")

## The tutorial's chunks that make trimmedPed, trimmedGeneticValue and
## candidates, in the order the tutorial runs them.
breedingGroupPrereq <- c(
  "get-file-name", "read-in-example-pedigree", "form-pedigree-object",
  "select-focal-animals-from-pedigree", "set-population-flag",
  "trim-pedigree", "trimmed-genetic-value-analysis", "get-candidates"
)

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
              "Combined (kinship - uniqueness)", "rankCombined",
              "examplePedigree", "set.seed"),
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
  groupingsKept = list(
    title = "### Comparing the Groupings Kept",
    before = "### Controlling Sex Ratios",
    after = "### Exhaustive Enumeration",
    names = c("groupAddAssign", "candidates", "maxCandidates", "score",
              "Candidates to retain"),
    prereq = breedingGroupPrereq,
    chunks = c("groupings-kept", "groupings-kept-sizes")
  ),
  exhaustive = list(
    title = "### Exhaustive Enumeration",
    before = "### Comparing the Groupings Kept",
    after = "## Individual Mate-Pair Analysis",
    names = c("exhaustive", "numGp", "harem", "sexRatio",
              "maxExhaustiveCandidates", "exhaustiveTimeLimit", "examined",
              "retentionRule", "Exhaustive enumeration mode"),
    prereq = breedingGroupPrereq,
    chunks = "exhaustive-groups"
  ),
  formedGroups = list(
    title = "### Ancestry Rules for Formed Groups",
    before = "### Ancestry Rules for Mate Pairs",
    after = "### Ancestry Rules While Forming Groups",
    names = c("reportAncestryViolations", "overriddenRules", "coverage"),
    prereq = "mate-pairs-ancestry-setup",
    chunks = c("ancestry-violations", "ancestry-violations-overridden")
  ),
  ancestryFormation = list(
    title = "### Ancestry Rules While Forming Groups",
    before = "### Ancestry Rules for Formed Groups",
    after = "## Potential Parents",
    names = c("groupAddAssign", "ancestryRules", "reportAncestryViolations",
              "block", "flag"),
    prereq = "mate-pairs-ancestry-setup",
    chunks = c("ancestry-group-formation", "ancestry-group-formation-check")
  ),
  potentialParents = list(
    title = "## Potential Parents",
    before = "### Ancestry Rules While Forming Groups",
    after = "## Pedigree Errors",
    names = c("getPotentialParents", "fromCenter", "qcStudbook", "sires",
              "dams", "damBasis", "createSimKinships", "Potential Parents"),
    prereq = character(0L),
    chunks = c("potential-parents-read", "potential-parents")
  ),
  shrink = list(
    title = "## Shrinking a Pedigree to a Genotyping Budget",
    before = "## Genetic Loops",
    after = "## Marker Genetics",
    names = c("shrinkPedigree", "genotyped", "maxBits", "bit size"),
    prereq = character(0L),
    chunks = c("shrink-pedigree", "shrink-pedigree-budget")
  ),
  genomicRoh = list(
    title = "### Genomic Runs of Homozygosity",
    before = "### Aliasing Ids with a Known Placeholder Status",
    after = "### De-identifying Sequence Genotypes and ROH Results",
    names = c("checkSequenceGenotypeFile", "buildMarkerGenotypeMatrix",
              "computeGenomicROH", "minSnp", "minBp", "fRoh",
              "example_sequence_genotypes.csv",
              "example_sequence_locus_metadata.csv", "Genomic ROH (F_ROH)",
              "chance"),
    prereq = character(0L),
    chunks = c("genomic-roh-read", "genomic-roh-defaults", "genomic-roh")
  ),
  sequenceDeid = list(
    title = "### De-identifying Sequence Genotypes and ROH Results",
    before = "### Genomic Runs of Homozygosity",
    after = "## MHC Haplotype Reporting",
    names = c("obfuscateGenotypeMatrix", "obfuscateGenomicROH",
              "obfuscatePed", "map", "founders"),
    prereq = c("genomic-roh-read", "genomic-roh"),
    chunks = c("sequence-deidentify-setup", "sequence-deidentify")
  ),
  mhc = list(
    title = "## MHC Haplotype Reporting",
    before = "### De-identifying Sequence Genotypes and ROH Results",
    after = NA_character_,
    names = c("checkMhcHaplotypeFile", "mhcHaplotypeFrequency",
              "mhcHaplotypeCarriers", "obfuscateMhcHaplotypes",
              "obfuscatePed", "uncertain", "rare"),
    prereq = character(0L),
    chunks = c("mhc-check", "mhc-frequency", "mhc-carriers", "mhc-obfuscate")
  )
)

tutorialLines <- function() sourceLines(scriptPath)

## The code of the chunk labelled `label` in the place `key`; NULL when either
## is absent.
placeChunk <- function(key, label) {
  chunkCode(placeLines(places[[key]]$title, tutorialLines()), label)
}

## `code` run from a seed of 1, with the random-number kinds pinned, so the
## draws do not depend on the kinds the session happens to use.
withTutorialSeed <- function(code) {
  withr::with_seed(1L, code, .rng_kind = "Mersenne-Twister",
                   .rng_normal_kind = "Inversion",
                   .rng_sample_kind = "Rejection")
}

## The chunks of `lines` labelled `labels`, each run in order by `run(code)`
## from the tutorial's folder, as knitr runs them (get-file-name reads a path
## relative to it). A label with no chunk is passed over. `lines` is read
## before the folder changes, since tutorialLines() finds the file from here.
runEarlierChunks <- function(lines, labels, run) {
  force(lines)
  tutorialDir <- file.path(testthat::test_path("..", ".."),
                           dirname(scriptPath))
  withr::with_dir(tutorialDir, {
    for (label in labels) {
      code <- chunkCode(lines, label)
      if (!is.null(code)) run(code)
    }
  })
}

## One place's chunks run once, in order, in a fresh environment, after the
## earlier chunks of the script that it needs, with every warning and error
## kept. NULL when the place is absent. The earlier chunks run from the
## tutorial's folder, as knitr runs them, and the whole place from one pinned
## seed, as the render runs from its setup chunk's set_seed().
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
            ## Output a chunk prints (an earlier chunk prints a count) stays
            ## out of the test report.
            utils::capture.output(
              suppressMessages(eval(parse(text = code), envir = env))
            ),
            error = function(e) failed <<- c(failed, conditionMessage(e))
          ),
          warning = function(w) {
            warned <<- c(warned, conditionMessage(w))
            invokeRestart("muffleWarning")
          }
        )
      }
      withTutorialSeed({
        runEarlierChunks(lines, place$prereq, keep)
        for (label in place$chunks) {
          code <- chunkCode(section, label)
          if (!is.null(code)) keep(code)
        }
      })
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
  expectChunkSeeded(placeLines(places$mhc$title, tutorialLines()),
                    "mhc-obfuscate")
  expectChunkSeeded(placeLines(places$sequenceDeid$title, tutorialLines()),
                    "sequence-deidentify-setup", before = "obfuscatePed")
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
  draw <- placeChunk("colonyOverview", "colony-overview-draw")
  expect_false(is.null(draw), info = "no chunk labelled colony-overview-draw")
  expect_true(any(grepl("drawColonyOverview(colonyOverview)", draw,
                        fixed = TRUE)))
  line <- placeChunk("colonyOverview", "colony-overview-line")
  expect_false(is.null(line), info = "no chunk labelled colony-overview-line")
  expect_true(any(grepl("drawPedigreeDiagram(lineLayout)", line,
                        fixed = TRUE)))
})

## The named arguments of the `target <- fun(...)` call in a chunk's code, as
## written: a constant (10L, 9.0, TRUE) is its value, anything else its
## expression. NULL when the chunk has no such call.
callArguments <- function(code, target, fun) {
  for (expr in as.list(parse(text = code))) {
    if (is.call(expr) && identical(expr[[1L]], as.name("<-")) &&
          identical(expr[[2L]], as.name(target)) && is.call(expr[[3L]]) &&
          identical(expr[[3L]][[1L]], as.name(fun))) {
      args <- as.list(expr[[3L]])[-1L]
      return(args[nzchar(names(args))])
    }
  }
  NULL
}

## The named arguments of the `target <- fun(...)` call in a chunk's code,
## evaluated, by name; NULL when the chunk has no such call.
evaluatedArguments <- function(code, target, fun) {
  args <- callArguments(code, target, fun)
  if (is.null(args)) NULL else lapply(args, eval, envir = baseenv())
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
      expectChunkSeeded(section, label, before = "reportGV")
    }
  }
})

test_that("the Ranking Scheme runs the tutorial's focal animals, spells out the default tiers and then changes one argument at a time", {
  colony <- placeChunk("rankingScheme", "ranking-scheme-colony")
  mkFirst <- placeChunk("rankingScheme", "ranking-scheme-mk-first")
  strict <- placeChunk("rankingScheme", "ranking-scheme-cutoffs")
  expect_false(is.null(colony), info = "no chunk ranking-scheme-colony")
  expect_false(is.null(mkFirst), info = "no chunk ranking-scheme-mk-first")
  expect_false(is.null(strict), info = "no chunk ranking-scheme-cutoffs")
  if (!is.null(colony) && !is.null(mkFirst) && !is.null(strict)) {
    tiers <- c("guCutoff", "zScoreCutoff", "axisPriority")
    defaults <- evaluatedArguments(colony, "rankGV", "reportGV")
    expect_true(all(tiers %in% names(defaults)))
    ## The values spelled out are the ones reportGV() takes when given none,
    ## on the report the tutorial's own run makes.
    run <- runPlace("rankingScheme")
    expect_s3_class(run$env$rankGV, "nprcgenekeeprGV")
    rpt <- run$env$rankGV$report
    ped <- run$env$rankPed
    byDefault <- orderReport(rpt, ped)
    expect_identical(
      do.call(orderReport, c(list(rpt, ped), defaults[tiers])),
      byDefault
    )
    ## A nearby value of each orders that report differently, so the
    ## comparison above sees a changed value.
    nearby <- list(
      guCutoff = defaults$guCutoff + c(-2, 2),
      zScoreCutoff = defaults$zScoreCutoff + c(-0.25, 0.25),
      axisPriority = setdiff(c("gu", "mk"), defaults$axisPriority)
    )
    for (arg in tiers) {
      for (value in nearby[[arg]]) {
        changed <- defaults[tiers]
        changed[[arg]] <- value
        expect_false(
          identical(do.call(orderReport, c(list(rpt, ped), changed)),
                    byDefault),
          info = paste(arg, "=", value)
        )
      }
    }
    ## The other two runs differ from it in the arguments the prose names.
    shared <- setdiff(names(defaults), tiers)
    mk <- evaluatedArguments(mkFirst, "rankGVMkFirst", "reportGV")
    expect_identical(mk[shared], defaults[shared])
    expect_identical(mk$axisPriority, "mk")
    cut <- evaluatedArguments(strict, "rankGVStrict", "reportGV")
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
    expect_equal(env$rankPed,
                 trimPedigree(probands = focal,
                              ped = setPopulation(ped, focal)))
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
      colony <- placeChunk("rankingScheme", "ranking-scheme-colony")
      args <- evaluatedArguments(colony, "rankGV", "reportGV")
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
    title <- indexEntry(sourceLines("vignettes", "gvaConvergence.Rmd"))
    expect_true(nzchar(title))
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

test_that("the paragraph that lists groupAddAssign()'s further parameters says where the tutorial shows them", {
  section <- placeLines("## Breeding Group Formation", tutorialLines())
  expect_gt(length(section), 0L)
  firstPart <- grep("^### ", section)
  intro <- if (length(firstPart) > 0L) section[seq_len(firstPart[1L] - 1L)] else section
  expectNames(plainText(sectionProse(intro)), sub("^### ", "", c(
    places$groupingsKept$title, places$exhaustive$title,
    places$ancestryFormation$title
  )), where = "Breeding Group Formation introduction")
})

test_that("each chunk that forms groups by random search sets the seed first", {
  checks <- c(groupingsKept = "groupings-kept",
              ancestryFormation = "ancestry-group-formation")
  for (key in names(checks)) {
    section <- placeLines(places[[key]]$title, tutorialLines())
    expect_gt(length(section), 0L)
    expectChunkSeeded(section, checks[[key]], before = "groupAddAssign")
  }
})

test_that("the groupings kept are maxCandidates different groupings, best first, and group and score are the first one's", {
  skip_on_cran()
  code <- placeChunk("groupingsKept", "groupings-kept")
  expect_false(is.null(code), info = "no chunk groupings-kept")
  args <- if (is.null(code)) NULL else
    callArguments(code, "keptGrp", "groupAddAssign")
  expect_false(is.null(args), info = "no keptGrp <- groupAddAssign(...) call")
  run <- runPlace("groupingsKept")
  expect_false(is.null(run), info = "no 'Comparing the Groupings Kept' place")
  if (!is.null(run) && !is.null(args)) {
    kept <- run$env$keptGrp
    expect_true(is.list(kept))
    ## More than the default, so the argument the place is about shows.
    expect_gt(args$maxCandidates, formals(groupAddAssign)$maxCandidates)
    if (is.list(kept)) {
      expect_length(kept$candidates, args$maxCandidates)
      scores <- vapply(kept$candidates, function(k) k$score, numeric(1L))
      ## Best first: no grouping scores above the one before it.
      expect_false(is.unsorted(rev(scores)))
      for (k in kept$candidates) {
        ## The groups asked for, then the animals left unused.
        expect_length(k$group, args$numGp + 1L)
        ## A score is the size of the smallest group asked for.
        expect_identical(as.numeric(k$score),
                         as.numeric(min(lengths(k$group[seq_len(args$numGp)]))))
      }
      expect_identical(kept$group, kept$candidates[[1L]]$group)
      expect_identical(kept$score, kept$candidates[[1L]]$score)
      ## The package's own test of two groupings being the same, however
      ## their groups and ids are ordered.
      signatures <- vapply(kept$candidates, function(k) {
        canonicalizePartition(k$group[seq_len(args$numGp)])
      }, character(1L))
      expect_false(anyDuplicated(signatures) > 0L)
    }
  }
})

test_that("exhaustive enumeration lists the maximal groups of a few candidates, and a sampled search finds none larger", {
  skip_on_cran()
  run <- runPlace("exhaustive")
  expect_false(is.null(run), info = "no 'Exhaustive Enumeration' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("fewCandidates", "exhaustiveGrp", "candidates",
                      "trimmedPed", "trimmedGeneticValue") %in% ls(env)))
    if (is.character(env$fewCandidates) && is.list(env$exhaustiveGrp)) {
      few <- env$fewCandidates
      found <- env$exhaustiveGrp
      expect_true(all(few %in% env$candidates))
      expect_lte(length(few), formals(groupAddAssign)$maxExhaustiveCandidates)
      ## The search finished inside its time limit.
      expect_true(isTRUE(found$exhaustive))
      expect_length(found$candidates,
                    min(found$examined, formals(groupAddAssign)$maxCandidates))
      expect_type(found$retentionRule, "character")
      for (k in found$candidates) {
        ## One group, then the animals left out of it; each animal once.
        expect_length(k$group, 2L)
        placed <- unlist(k$group)
        placed <- placed[!is.na(placed)]
        expect_setequal(placed, few)
        expect_false(anyDuplicated(placed) > 0L)
      }
      sampled <- withTutorialSeed(
        groupAddAssign(few, env$trimmedGeneticValue[["kinship"]],
                       env$trimmedPed, iter = 100L)
      )
      expect_lte(sampled$score, found$score)
    }
  }
})

test_that("groups formed under the ancestry rules hold no blocked pair, and the same search without the rules does", {
  skip_on_cran()
  code <- placeChunk("ancestryFormation", "ancestry-group-formation")
  expect_false(is.null(code), info = "no chunk ancestry-group-formation")
  if (!is.null(code)) {
    ## The two runs differ only in ancestryRules, and each starts from the
    ## same seed.
    withRules <- callArguments(code, "ancGroups", "groupAddAssign")
    withoutRules <- callArguments(code, "ancGroupsNoRules", "groupAddAssign")
    expect_false(is.null(withRules), info = "no ancGroups <- groupAddAssign(...)")
    expect_false(is.null(withoutRules),
                 info = "no ancGroupsNoRules <- groupAddAssign(...)")
    expect_identical(setdiff(names(withRules), names(withoutRules)),
                     "ancestryRules")
    expect_identical(withRules[names(withoutRules)], withoutRules)
    seeds <- grep("set.seed(", code, fixed = TRUE)
    calls <- grep("groupAddAssign(", code, fixed = TRUE)
    expect_length(seeds, 2L)
    expect_length(unique(trimws(code[seeds])), 1L)
    expect_true(length(seeds) == 2L && length(calls) == 2L &&
                  seeds[1L] < calls[1L] && calls[1L] < seeds[2L] &&
                  seeds[2L] < calls[2L])
  }
  run <- runPlace("ancestryFormation")
  expect_false(is.null(run), info = "no 'Ancestry Rules While Forming Groups' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("ancGroupsNoRules", "ancGroups", "ancGroupCheckNoRules",
                      "ancGroupCheck") %in% ls(env)))
    if (is.list(env$ancGroups) && is.list(env$ancGroupsNoRules)) {
      ruled <- reportAncestryViolations(utils::head(env$ancGroups$group, -1L),
                                        env$ancPed, env$ancestryRules)
      unruled <- reportAncestryViolations(
        utils::head(env$ancGroupsNoRules$group, -1L), env$ancPed,
        env$ancestryRules
      )
      expect_equal(env$ancGroupCheck, ruled)
      expect_equal(env$ancGroupCheckNoRules, unruled)
      expect_false(any(ruled$violations$severity == "block"))
      expect_true(any(unruled$violations$severity == "block"))
      ## Every animal is placed once, in a group or among those left unused.
      placed <- unlist(env$ancGroups$group)
      placed <- placed[!is.na(placed)]
      expect_setequal(placed, env$ancPed$id)
      expect_false(anyDuplicated(placed) > 0L)
    }
  }
})

test_that("getPotentialParents() on the shipped file lists sires only for a missing sire and dams only for a missing dam, each of the right sex", {
  skip_on_cran()
  run <- runPlace("potentialParents")
  expect_false(is.null(run), info = "no 'Potential Parents' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("fcPed", "potentialParents") %in% ls(env)))
    file <- system.file("extdata", "examples", "rhesusPedigree_fromCenter.csv",
                        package = "nprcgenekeepr")
    expect_true(nzchar(file))
    if (is.data.frame(env$fcPed) && is.list(env$potentialParents)) {
      ped <- env$fcPed
      expect_setequal(ped$id, utils::read.csv(file)$id)
      found <- env$potentialParents
      expect_equal(found, getPotentialParents(ped))
      expect_gt(length(found), 0L)
      expect_true(all(vapply(found, function(p) {
        identical(names(p), c("id", "sires", "dams", "damBasis"))
      }, logical(1L))))
      at <- match(vapply(found, function(p) p$id, character(1L)), ped$id)
      hasSires <- lengths(lapply(found, function(p) p$sires)) > 0L
      hasDams <- lengths(lapply(found, function(p) p$dams)) > 0L
      ## A parent is missing when none is recorded or when the one recorded
      ## is a stand-in for an unknown animal, a row qcStudbook() marks in its
      ## placeholder column (S1165: 11 animals of the shipped file).
      standIns <- ped$id[ped$placeholder]
      sireMissing <- is.na(ped$sire) | ped$sire %in% standIns
      damMissing <- is.na(ped$dam) | ped$dam %in% standIns
      expect_true(all(sireMissing[at[hasSires]]))
      expect_true(all(damMissing[at[hasDams]]))
      ## The stand-in case, which the section names, is in the example.
      expect_true(any((ped$sire %in% standIns | ped$dam %in% standIns)[at]))
      sires <- unlist(lapply(found, function(p) p$sires))
      dams <- unlist(lapply(found, function(p) p$dams))
      expect_true(all(ped$sex[match(sires, ped$id)] == "M"))
      expect_true(all(ped$sex[match(dams, ped$id)] == "F"))
      noBasis <- vapply(found, function(p) is.na(p$damBasis), logical(1L))
      expect_identical(noBasis, !hasDams)
    }
  }
})

test_that("the Potential Parents section points to the Simulated Kinships vignette, whose createSimKinships() takes the list", {
  section <- placeLines(places$potentialParents$title, tutorialLines())
  expect_gt(length(section), 0L)
  title <- indexEntry(sourceLines("vignettes", "simulatedKValues.Rmd"))
  expect_true(nzchar(title))
  expectNames(plainText(sectionProse(section)), c("createSimKinships", title),
              where = "Potential Parents")
})

## The value a chunk's `target <- fun(...)` call gives the argument `arg`, or
## NA when the call or the argument is absent.
callArgumentValue <- function(code, target, fun, arg) {
  value <- if (is.null(code)) NULL else
    evaluatedArguments(code, target, fun)[[arg]]
  if (is.null(value)) NA else value
}

test_that("the Genomic ROH place reads the shipped files, finds no run at the defaults and a run for every animal at a lower minSnp", {
  skip_on_cran()
  read <- placeChunk("genomicRoh", "genomic-roh-read")
  defaults <- placeChunk("genomicRoh", "genomic-roh-defaults")
  lowered <- placeChunk("genomicRoh", "genomic-roh")
  expect_false(is.null(read), info = "no chunk genomic-roh-read")
  expect_false(is.null(defaults), info = "no chunk genomic-roh-defaults")
  expect_false(is.null(lowered), info = "no chunk genomic-roh")
  lowSnp <- NA
  if (!is.null(read) && !is.null(defaults) && !is.null(lowered)) {
    ## The genotype file is checked together with its locus file.
    checkArgs <- callArguments(read, "seqGenotype", "checkSequenceGenotypeFile")
    expect_false(is.null(checkArgs),
                 info = "no seqGenotype <- checkSequenceGenotypeFile(...)")
    expect_true("locusMetadata" %in% names(checkArgs))
    ## The first run passes no setting; the second changes minSnp alone, to
    ## a value below the default.
    defaultArgs <- callArguments(defaults, "rohDefault", "computeGenomicROH")
    loweredArgs <- callArguments(lowered, "rohTable", "computeGenomicROH")
    expect_false(is.null(defaultArgs),
                 info = "no rohDefault <- computeGenomicROH(...)")
    expect_false(is.null(loweredArgs),
                 info = "no rohTable <- computeGenomicROH(...)")
    expect_length(defaultArgs, 0L)
    expect_identical(names(loweredArgs), "minSnp")
    lowSnp <- callArgumentValue(lowered, "rohTable", "computeGenomicROH",
                                "minSnp")
    expect_true(isTRUE(lowSnp < formals(computeGenomicROH)$minSnp))
  }
  run <- runPlace("genomicRoh")
  expect_false(is.null(run), info = "no 'Genomic Runs of Homozygosity' place")
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("seqLocusMetadata", "seqGenotype", "seqMatrix",
                      "rohDefault", "rohTable") %in% ls(env)))
    genoFile <- system.file("extdata", "examples",
                            "example_sequence_genotypes.csv",
                            package = "nprcgenekeepr")
    metaFile <- system.file("extdata", "examples",
                            "example_sequence_locus_metadata.csv",
                            package = "nprcgenekeepr")
    expect_true(nzchar(genoFile) && nzchar(metaFile))
    meta <- utils::read.csv(metaFile, stringsAsFactors = FALSE)
    shipped <- buildMarkerGenotypeMatrix(checkSequenceGenotypeFile(
      utils::read.csv(genoFile, stringsAsFactors = FALSE),
      locusMetadata = meta
    ))
    expect_identical(env$seqMatrix, shipped)
    if (is.data.frame(env$rohDefault)) {
      expect_equal(env$rohDefault, computeGenomicROH(shipped, meta))
      expect_true(all(env$rohDefault$nSegments == 0L))
    }
    if (is.data.frame(env$rohTable) && !is.na(lowSnp)) {
      expect_equal(env$rohTable,
                   computeGenomicROH(shipped, meta, minSnp = lowSnp))
      expect_identical(env$rohTable$id, rownames(shipped))
      expect_true(all(env$rohTable$nSegments > 0L))
    }
  }
})

test_that("the lowered minSnp is the one the guide's Genomic ROH picture uses, and the picture's default is computeGenomicROH()'s", {
  guide <- plainText(sourceLines("vignettes", "articles",
                                 "colony-manager-guide.qmd"))
  caption <- regmatches(guide, regexec(
    "minimum-SNP threshold lowered from its default of ([0-9]+) to ([0-9]+)",
    guide
  ))[[1L]]
  expect_length(caption, 3L)
  lowSnp <- callArgumentValue(placeChunk("genomicRoh", "genomic-roh"),
                              "rohTable", "computeGenomicROH", "minSnp")
  expect_false(is.na(lowSnp), info = "no minSnp in rohTable's call")
  if (length(caption) == 3L) {
    expect_identical(as.integer(caption[[2L]]),
                     as.integer(formals(computeGenomicROH)$minSnp))
    expect_identical(as.integer(caption[[3L]]), as.integer(lowSnp))
  }
})

test_that("the de-identified matrix and ROH table carry obfuscatePed()'s aliases for the made-up founders, and every other value is unchanged", {
  skip_on_cran()
  setup <- placeChunk("sequenceDeid", "sequence-deidentify-setup")
  hide <- placeChunk("sequenceDeid", "sequence-deidentify")
  expect_false(is.null(setup), info = "no chunk sequence-deidentify-setup")
  expect_false(is.null(hide), info = "no chunk sequence-deidentify")
  if (!is.null(setup) && !is.null(hide)) {
    expect_true(isTRUE(callArgumentValue(setup, "seqObfuscated",
                                         "obfuscatePed", "map")))
    expect_false(is.null(callArguments(hide, "hiddenMatrix",
                                       "obfuscateGenotypeMatrix")),
                 info = "no hiddenMatrix <- obfuscateGenotypeMatrix(...)")
    expect_false(is.null(callArguments(hide, "hiddenRoh",
                                       "obfuscateGenomicROH")),
                 info = "no hiddenRoh <- obfuscateGenomicROH(...)")
  }
  run <- runPlace("sequenceDeid")
  expect_false(is.null(run), info = paste(
    "no 'De-identifying Sequence Genotypes and ROH Results' place"))
  if (!is.null(run)) {
    env <- run$env
    expect_true(all(c("seqMatrix", "rohTable", "seqPed", "seqObfuscated",
                      "hiddenMatrix", "hiddenRoh") %in% ls(env)))
    if (is.data.frame(env$seqPed) && is.matrix(env$seqMatrix) &&
          is.data.frame(env$rohTable) && is.list(env$seqObfuscated) &&
          is.matrix(env$hiddenMatrix) && is.data.frame(env$hiddenRoh)) {
      ped <- env$seqPed
      ## The made-up pedigree lists the genotyped animals, each a founder.
      expect_setequal(ped$id, rownames(env$seqMatrix))
      expect_false(anyDuplicated(ped$id) > 0L)
      expect_true(all(is.na(ped$sire) & is.na(ped$dam)))
      map <- env$seqObfuscated$map
      expect_identical(rownames(env$hiddenMatrix),
                       unname(map[rownames(env$seqMatrix)]))
      expect_identical(colnames(env$hiddenMatrix), colnames(env$seqMatrix))
      expect_identical(unname(env$hiddenMatrix), unname(env$seqMatrix))
      expect_identical(env$hiddenRoh$id, unname(map[env$rohTable$id]))
      others <- setdiff(names(env$rohTable), "id")
      expect_identical(env$hiddenRoh[others], env$rohTable[others])
      ## No real id is left in either table.
      expect_false(any(rownames(env$hiddenMatrix) %in% ped$id))
      expect_false(any(env$hiddenRoh$id %in% ped$id))
    }
  }
})

## S1183 (BACKLOG.md "The tutorial's 50-iteration trimmed analysis can warn
## under another seed"; Mark's ruling, first try: 200 runs and a seed). The
## trimmed-genetic-value-analysis chunk ran reportGV() at 50 iterations with no
## seed of its own, so whether it warned "Founder genome equivalents undefined"
## depended on the draws the chunks before it left. Measured S1183 on the
## tutorial's 704-row trimmedPed, the seed set just before the call: 31 of 100
## seeds warn at 50 iterations under the render's "Rounding" sample kind (its
## setup chunk's set_seed()) and 18 of 100 under the tests' "Rejection" kind
## (withTutorialSeed()); 2 of 1,000 at 200 under either (Rounding 162 and 549,
## Rejection 237 and 810). Seed 4 warns at 50 under both kinds, and seed 1
## warns at 50 under Rejection and is clean at 200 under both, so only a chunk
## that both seeds itself and runs 200 iterations is clean from every state
## below.
trimmedChunk <- "trimmed-genetic-value-analysis"

## The tutorial's chunks before the trimmed analysis that make trimmedPed, run
## once in order (runEarlierChunks()); the environment they leave.
trimmedPrereqEnv <- local({
  cache <- NULL
  function() {
    if (is.null(cache)) {
      env <- new.env(parent = globalenv())
      before <- breedingGroupPrereq[
        seq_len(match(trimmedChunk, breedingGroupPrereq) - 1L)]
      withTutorialSeed(runEarlierChunks(tutorialLines(), before, function(code) {
        utils::capture.output(suppressMessages(
          eval(parse(text = code), envir = env)
        ))
      }))
      cache <<- env
    }
    cache
  }
})

## The warnings the trimmed analysis chunk gives when the draws before it stand
## where `seed` of sample kind `kind` leaves them.
trimmedChunkWarnings <- function(seed, kind) {
  code <- chunkCode(tutorialLines(), trimmedChunk)
  env <- new.env(parent = trimmedPrereqEnv())
  warned <- character(0L)
  ## Setting or restoring the "Rounding" kind warns on its own; the chunk's
  ## warnings are kept before that.
  suppressWarnings(withr::with_seed(seed,
    withCallingHandlers(
      utils::capture.output(suppressMessages(
        eval(parse(text = code), envir = env)
      )),
      warning = function(w) {
        warned <<- c(warned, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    .rng_kind = "Mersenne-Twister", .rng_normal_kind = "Inversion",
    .rng_sample_kind = kind
  ))
  warned
}

test_that("the trimmed analysis chunk sets the seed with set.seed(1L) before reportGV() and runs 200 iterations", {
  lines <- tutorialLines()
  code <- chunkCode(lines, trimmedChunk)
  expect_false(is.null(code), info = paste("no chunk labelled", trimmedChunk))
  expectChunkSeeded(lines, trimmedChunk, before = "reportGV")
  expect_true(any(grepl("set.seed(1L)", code, fixed = TRUE)),
              info = "the seed the tutorial's other seeded chunks use")
  args <- evaluatedArguments(code, "trimmedGeneticValue", "reportGV")
  expect_identical(args$guIter, 200L)
})

test_that("the trimmed analysis chunk gives no warning whatever draws the chunks before it leave, under both sample kinds", {
  skip_on_cran()
  states <- list(Rounding = c(4L, 162L), Rejection = c(4L, 237L))
  for (kind in names(states)) {
    for (seed in states[[kind]]) {
      expect_identical(trimmedChunkWarnings(seed, kind), character(0L),
                       info = paste(kind, "seed", seed))
    }
  }
})
