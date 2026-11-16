## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## RED (issue #130 Slice 1): modMarkerGenetics is a new, dedicated Shiny
## module (D6) surfacing a per-animal comparison of pedigree-based mean
## kinship (already in the GVA report, canonical column `indivMeanKin`) and
## the new marker-based mean kinship (`markerMeanKin`) computed from an
## uploaded D1 long-format genotype file via checkMarkerGenotypeFile() ->
## buildMarkerGenotypeMatrix() -> markerKinship(). This file spot-checks
## behavior; the exhaustive named-list-of-reactives shape check lives in
## test_moduleContract.R (module-contract.md rule 2), not duplicated here.
##
## RED (issue #130 Slice 2): the module gains a "Heterozygosity" tab
## (mirroring modPedigree's tabsetPanel(tabPanel("Table", ...),
## tabPanel("Diagram", ...)) pattern -- here tabPanel("Kinship Comparison",
## ...) alongside a new tabPanel("Heterozygosity", ...)) and a new
## `heterozygosityTable` reactive: a per-animal id/ho/he data.frame, where
## `ho` is markerObservedHeterozygosity() (per-animal) and `he` is
## markerExpectedHeterozygosity()'s population-wide meanHe repeated on
## every row -- a direct observed-vs-expected diagnostic comparison, same
## shape convention as the existing indivMeanKin/markerMeanKin table.
##
## RED (issue #130 Slice 3): the module gains a new `pedigree` reactive
## server parameter (matching modGeneticDiversity/modPotentialParents'
## precedent) and a "Parentage Exclusion" tab backed by a new
## `exclusionTable` reactive -- markerParentageExclusion() cross-referenced
## against the pedigree's recorded dam/sire, surfaced as a flagged-pairs
## table (module-contract canonical `flagged` vocabulary).
##
## RED (issue #130 Slice 5): the module gains a SECOND file input
## (`genotypeFileB`, Center B's marker genotype file -- the existing
## `genotypeFile` input stays Center A's, unrenamed, so Slices 1-3's
## existing reactives/tests are untouched) and a "Cross-Center" tab backed
## by a new `crossCenterTable` reactive -- markerFst() computing the
## between-population differentiation statistic from both centers' pivoted
## genotype matrices, surfaced as a locus/fst data frame with a trailing
## "Pooled" summary row.
##
## RED (issue #147 Slice 2): the module gains a 5th, read-only "Candidate
## Parent Assignment" tab backed by a new `candidateAssignmentTable`
## reactive -- markerParentageLikelihood() (Slice 1) called against the
## module's already-wired `genotypeMatrixR()`/`pedigree` reactives (no new
## file input needed, matching D10), auto-detecting every Mendelian
## -flagged (offspring, role) pair and ranking candidate replacement
## parents by LOD. Report-only, matching the Parentage Exclusion tab's own
## precedent -- the returned table never mutates `pedigree`.

library(testthat)

## Same hand-verified fixture as test_markerKinship.R: parent P / offspring C
## / unrelated founder U across 10 biallelic loci.
markerGenotype <- data.frame(
  id = c(rep("P", 10L), rep("C", 10L), rep("U", 10L)),
  locus = rep(paste0("L", 1L:10L), 3L),
  allele1 = c(
    "A", "A", "A", "B", "A", "A", "B", "A", "A", "A",
    "A", "A", "B", "A", "A", "A", "B", "A", "A", "A",
    "A", "B", "A", "A", "A", "A", "A", "B", "A", "B"
  ),
  allele2 = c(
    "A", "B", "B", "B", "A", "B", "B", "B", "A", "B",
    "B", "A", "B", "B", "A", "B", "B", "B", "B", "A",
    "B", "B", "A", "B", "B", "A", "B", "B", "B", "B"
  ),
  stringsAsFactors = FALSE
)
genotypeFilePath <- tempfile(fileext = ".csv")
write.csv(markerGenotype, genotypeFilePath, row.names = FALSE)

## A hand-chosen, externally-supplied pedigree-based kinship matrix (this
## module never calls kinship() itself -- kinshipMatrix is an upstream
## reactive argument, matching modGeneticDiversity's precedent).
pedKinshipMatrix <- matrix(
  c(0.50, 0.25, 0.00,
    0.25, 0.50, 0.00,
    0.00, 0.00, 0.50),
  nrow = 3L,
  dimnames = list(c("P", "C", "U"), c("P", "C", "U"))
)

test_that("modMarkerGenetics is not ready before a genotype file is uploaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    expect_false(result$isReady())
    expect_null(result$markerKinshipMatrix())
    expect_null(result$comparisonTable())
  })
})

test_that("modMarkerGenetics computes the pedigree-vs-marker comparison table", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "markerGenotype.csv", datapath = genotypeFilePath
    ))

    expect_true(result$isReady())

    kmat <- result$markerKinshipMatrix()
    expect_identical(dimnames(kmat), list(c("P", "C", "U"), c("P", "C", "U")))
    expect_equal(kmat["P", "C"], 0.2)

    tbl <- result$comparisonTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(sort(names(tbl)), sort(c("id", "indivMeanKin", "markerMeanKin")))
    expect_identical(sort(tbl$id), c("C", "P", "U"))

    tbl <- tbl[order(tbl$id), ]
    ## Pedigree-based mean kinship: colMeans() of pedKinshipMatrix.
    expect_equal(tbl$indivMeanKin[tbl$id == "P"], 0.25)
    expect_equal(tbl$indivMeanKin[tbl$id == "C"], 0.25)
    expect_equal(tbl$indivMeanKin[tbl$id == "U"], 1 / 6)

    ## Marker-based mean kinship: colMeans() of the KING-robust matrix
    ## hand-verified in test_markerKinship.R.
    expect_equal(tbl$markerMeanKin[tbl$id == "P"], 0.7 / 3)
    expect_equal(tbl$markerMeanKin[tbl$id == "C"], 0.4 / 3)
    expect_equal(tbl$markerMeanKin[tbl$id == "U"], 0.2 / 3)
  })
})

## ---- Server: the "data ready" signal (S1176) ----------------------------
## These blocks run on a test session that keeps custom messages; the driver,
## dataReadyOnInput(), is in helper-dataReady.R.

## Starts the tab with no genotype file; when upload is TRUE the file then
## arrives. Returns the "data ready" messages sent and the one message the tab
## should send, to its own container.
markerGeneticsDataReady <- function(upload) {
  dataReadyOnInput(
    modMarkerGeneticsServer,
    list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
         pedigree = shiny::reactive(NULL)),
    inputs = if (upload) {
      list(genotypeFile = list(name = "markerGenotype.csv",
                               datapath = genotypeFilePath))
    }
  )
}

test_that("modMarkerGeneticsServer sends the data-ready signal once a genotype file arrives (S1176)", {
  skip_if_not_installed("shiny")

  seen <- markerGeneticsDataReady(upload = TRUE)
  expect_identical(seen$signals, list(seen$expected))
})

test_that("modMarkerGeneticsServer sends no data-ready signal before a genotype file arrives (S1176)", {
  skip_if_not_installed("shiny")

  seen <- markerGeneticsDataReady(upload = FALSE)
  expect_length(seen$signals, 0L)
})

test_that("modMarkerGeneticsUI has a Kinship Comparison / Heterozygosity / Parentage Exclusion tabsetPanel", {
  ui <- modMarkerGeneticsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("Kinship Comparison", ui_html))
  expect_true(grepl("Heterozygosity", ui_html))
  expect_true(grepl("Parentage Exclusion", ui_html))
})

test_that("modMarkerGenetics computes the per-animal Ho vs. population He heterozygosity table", {
  skip_if_not_installed("shiny")
  ## Same hand-verified fixture as test_markerHeterozygosity.R: X/Y/Z across
  ## 4 biallelic loci, Y missing L4. Ho: X=0.75, Y=1/3, Z=0.25. Mean He
  ## (population, across all 4 loci): 115/288.
  hetGenotype <- data.frame(
    id = c(rep("X", 4L), rep("Y", 3L), rep("Z", 4L)),
    locus = c(paste0("L", 1L:4L), paste0("L", c(1L, 2L, 3L)), paste0("L", 1L:4L)),
    allele1 = c("A", "A", "A", "A", "A", "A", "B", "B", "A", "A", "A"),
    allele2 = c("A", "B", "B", "B", "B", "A", "B", "B", "A", "B", "A"),
    stringsAsFactors = FALSE
  )
  hetGenotypeFilePath <- tempfile(fileext = ".csv")
  write.csv(hetGenotype, hetGenotypeFilePath, row.names = FALSE)

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "hetGenotype.csv", datapath = hetGenotypeFilePath
    ))

    tbl <- result$heterozygosityTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(sort(names(tbl)), sort(c("id", "ho", "he")))

    tbl <- tbl[order(tbl$id), ]
    expect_equal(tbl$ho[tbl$id == "X"], 0.75)
    expect_equal(tbl$ho[tbl$id == "Y"], 1 / 3)
    expect_equal(tbl$ho[tbl$id == "Z"], 0.25)

    ## Population-wide meanHe is repeated on every row for direct
    ## per-animal observed-vs-expected comparison.
    expect_equal(tbl$he[tbl$id == "X"], 115 / 288)
    expect_equal(tbl$he[tbl$id == "Y"], 115 / 288)
    expect_equal(tbl$he[tbl$id == "Z"], 115 / 288)
  })
})

## RED (S977; BACKLOG.md:139, S976 audit findings 1 and 7): a blank allele in
## an uploaded file is a genotype that was not read. Before, the builder made
## it the text "NA/NA", so a blank Y,L4 record moved Y's Ho from 1/3 to 0.25
## and the mean He from 115/288 (0.3993) to 0.4583, and shifted the marker
## kinship, with no warning. The files below hold the cells blank
## (write.csv(na = "")), as a colony manager's file does; the data are
## xyzGenotype() and xyzGenotypeWithoutY4() of
## helper-markerBlankAlleleFixtures.R.

test_that("modMarkerGenetics reads a blank allele as missing: a blank Y,L4 record gives the same Ho, He and kinship as a file without it", {
  skip_if_not_installed("shiny")
  blankPath <- tempfile(fileext = ".csv")
  write.csv(xyzGenotype(), blankPath, row.names = FALSE, na = "")
  absentPath <- tempfile(fileext = ".csv")
  write.csv(xyzGenotypeWithoutY4(), absentPath, row.names = FALSE, na = "")
  ## Guard: the first file really holds a blank cell, the second does not.
  expect_true(any(grepl(",,", readLines(blankPath), fixed = TRUE)))
  expect_false(any(grepl(",,", readLines(absentPath), fixed = TRUE)))

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "blank.csv", datapath = blankPath
    ))
    blankTbl <- result$heterozygosityTable()
    blankKin <- suppressWarnings(result$markerKinshipMatrix())

    session$setInputs(genotypeFile = list(
      name = "absent.csv", datapath = absentPath
    ))
    absentTbl <- result$heterozygosityTable()
    absentKin <- suppressWarnings(result$markerKinshipMatrix())

    blankTbl <- blankTbl[order(blankTbl$id), ]
    expect_equal(blankTbl$ho[blankTbl$id == "X"], 0.75)
    expect_equal(blankTbl$ho[blankTbl$id == "Y"], 1 / 3)
    expect_equal(blankTbl$ho[blankTbl$id == "Z"], 0.25)
    expect_equal(blankTbl$he, rep(115 / 288, 3L))
    expect_equal(blankTbl, absentTbl[order(absentTbl$id), ])
    expect_equal(blankKin, absentKin)
  })
})

test_that("modMarkerGenetics: a locus where every record is blank does not move the mean He", {
  skip_if_not_installed("shiny")
  ## Y keeps no L4 record, as in the test above.
  withBlankLocus <- rbind(xyzGenotypeWithoutY4(),
                          blankRecords(c("X", "Y", "Z"), "L5"))
  blankLocusPath <- tempfile(fileext = ".csv")
  write.csv(withBlankLocus, blankLocusPath, row.names = FALSE, na = "")

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "blankLocus.csv", datapath = blankLocusPath
    ))
    tbl <- result$heterozygosityTable()
    tbl <- tbl[order(tbl$id), ]
    expect_equal(tbl$ho[tbl$id == "X"], 0.75)
    expect_equal(tbl$ho[tbl$id == "Y"], 1 / 3)
    expect_equal(tbl$ho[tbl$id == "Z"], 0.25)
    ## L5 is untyped for everyone: the mean covers L1 to L4 only (a fix of
    ## the builder alone would give 0.5194, the old reading 0.3194).
    expect_equal(tbl$he, rep(115 / 288, 3L))
  })
})

test_that("modMarkerGenetics computes a Mendelian-exclusion parentage table against the recorded pedigree", {
  skip_if_not_installed("shiny")
  ## Same P/C/U fixture as above. C's recorded dam is P (the true
  ## parent/offspring pair per test_markerKinship.R) -- 0 exclusions,
  ## verified by this slice's Pre-RED standalone reference script. C's
  ## recorded sire is falsely set to U (the unrelated founder) -- 3
  ## exclusions (L2, L3, L10), exceeding the default maxExclusions = 2, so
  ## it must be flagged.
  pedigree <- data.frame(id = c("P", "C", "U"), sire = c(NA, "U", NA),
                          dam = c(NA, "P", NA), stringsAsFactors = FALSE)

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(pedigree)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "markerGenotype.csv", datapath = genotypeFilePath
    ))

    tbl <- result$exclusionTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(sort(names(tbl)),
                      sort(c("id", "parentId", "role", "exclusionCount",
                              "nLoci", "flagged")))
    expect_identical(nrow(tbl), 2L)

    cDam <- tbl[tbl$id == "C" & tbl$role == "dam", ]
    expect_identical(cDam$parentId, "P")
    expect_identical(cDam$exclusionCount, 0L)
    expect_false(cDam$flagged)

    cSire <- tbl[tbl$id == "C" & tbl$role == "sire", ]
    expect_identical(cSire$parentId, "U")
    expect_identical(cSire$exclusionCount, 3L)
    expect_true(cSire$flagged)
  })
})

test_that("modMarkerGenetics's exclusion table is not ready before a pedigree is supplied", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "markerGenotype.csv", datapath = genotypeFilePath
    ))
    expect_null(result$exclusionTable())
  })
})

test_that("modMarkerGeneticsUI has a Cross-Center tab", {
  ui <- modMarkerGeneticsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("Cross-Center", ui_html))
})

## Two centers' long-format genotype files -- the same 2-locus, 4-vs-6
## individual fixture hand-verified in test_markerFst.R (perLocus L1 =
## 58/1001, L2 = 139/308, pooledFst = 614/2233).
centerAGenotype <- data.frame(
  id = c(rep("CA1", 2L), rep("CA2", 2L), rep("CA3", 2L), rep("CA4", 2L)),
  locus = rep(c("L1", "L2"), 4L),
  allele1 = c("A", "A", "A", "A", "A", "A", "B", "A"),
  allele2 = c("A", "A", "A", "B", "B", "B", "B", "A"),
  stringsAsFactors = FALSE
)
centerAGenotypeFilePath <- tempfile(fileext = ".csv")
write.csv(centerAGenotype, centerAGenotypeFilePath, row.names = FALSE)

centerBGenotype <- data.frame(
  id = c(rep("CB1", 2L), rep("CB2", 2L), rep("CB3", 2L),
         rep("CB4", 2L), rep("CB5", 2L), rep("CB6", 2L)),
  locus = rep(c("L1", "L2"), 6L),
  allele1 = c("A", "B", "B", "A", "A", "B", "B", "B", "A", "B", "B", "A"),
  allele2 = c("B", "B", "B", "B", "B", "B", "B", "B", "A", "B", "B", "B"),
  stringsAsFactors = FALSE
)
centerBGenotypeFilePath <- tempfile(fileext = ".csv")
write.csv(centerBGenotype, centerBGenotypeFilePath, row.names = FALSE)

test_that("modMarkerGenetics's cross-center table is not ready before both center files are uploaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "centerA.csv", datapath = centerAGenotypeFilePath
    )))
    expect_null(result$crossCenterTable())
  })
})

test_that("modMarkerGenetics computes the cross-center Fst table from two uploaded center files", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "centerA.csv", datapath = centerAGenotypeFilePath
    )))
    session$setInputs(genotypeFileB = list(
      name = "centerB.csv", datapath = centerBGenotypeFilePath
    ))

    tbl <- result$crossCenterTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(sort(names(tbl)), sort(c("locus", "fst")))
    expect_identical(sort(tbl$locus), c("L1", "L2", "Pooled"))

    expect_equal(tbl$fst[tbl$locus == "L1"], 58 / 1001, tolerance = 1e-6)
    expect_equal(tbl$fst[tbl$locus == "L2"], 139 / 308, tolerance = 1e-6)
    expect_equal(tbl$fst[tbl$locus == "Pooled"], 614 / 2233, tolerance = 1e-6)
  })
})

test_that("modMarkerGeneticsUI has a Candidate Parent Assignment tab", {
  ui <- modMarkerGeneticsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("Candidate Parent Assignment", ui_html))
})

test_that("modMarkerGenetics's candidate-parent-assignment table is not ready before a pedigree is supplied", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "markerGenotype.csv", datapath = genotypeFilePath
    ))
    expect_null(result$candidateAssignmentTable())
  })
})

test_that("modMarkerGenetics computes a candidate-parent-assignment table for a flagged pair", {
  skip_if_not_installed("shiny")
  ## Same P/C/U fixture as the Parentage Exclusion tests above: C's recorded
  ## sire is falsely set to the unrelated founder U (3 exclusion loci vs C,
  ## exceeding the default maxExclusions = 2 -> flagged); C's recorded dam P
  ## is the true parent (0 exclusions -> not flagged, so trio conditioning
  ## applies). Only (C, "sire") is auto-detected. getPotentialParents() is
  ## mocked (matching test_markerParentageLikelihood.R's own established
  ## convention) to supply a single fixed sire candidate ("U") for C, since
  ## this minimal fixture's pedigree has none of getPotentialParents()'s own
  ## required demographic columns (birth/fromCenter/sex) -- this reactive
  ## test verifies WIRING (the tab calls markerParentageLikelihood() against
  ## the module's real genotypeMatrix/pedigree reactives and renders its
  ## real output), not a re-derivation of the LOD formula itself (already
  ## exhaustively hand-verified in test_markerParentageLikelihood.R). U's
  ## LOD == -Inf here is empirically confirmed (this session's Pre-RED, a
  ## standalone script calling the real, current markerParentageLikelihood()
  ## against this exact fixture) rather than assumed: ANY Mendelian
  ## -incompatible (opposite-homozygote) locus forces LOD to exactly -Inf
  ## under the no-error-model formula regardless of trio conditioning
  ## (test_markerParentageLikelihood.R's own finding (a), confirmed to
  ## generalize to the trio case there too), and the Parentage Exclusion tab
  ## test above already confirms U has 3 such loci against C.
  pedigree <- data.frame(id = c("P", "C", "U"), sire = c(NA, "U", NA),
                          dam = c(NA, "P", NA), stringsAsFactors = FALSE)
  testthat::local_mocked_bindings(
    getPotentialParents = function(ped, ...) {
      list(list(id = "C", sires = "U", dams = character(0L)))
    },
    .package = "nprcgenekeepr"
  )

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(pedigree)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "markerGenotype.csv", datapath = genotypeFilePath
    ))

    tbl <- result$candidateAssignmentTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(sort(names(tbl)),
                      sort(c("id", "role", "candidateId", "LOD", "delta",
                              "nLociUsed", "excluded", "lowPower")))
    expect_identical(nrow(tbl), 1L)
    expect_identical(tbl$id, "C")
    expect_identical(tbl$role, "sire")
    expect_identical(tbl$candidateId, "U")
    expect_identical(tbl$LOD, -Inf)
    expect_identical(tbl$nLociUsed, 10L)
    expect_true(tbl$excluded)
    expect_false(tbl$lowPower)
    expect_true(is.na(tbl$delta)) # sole candidate: no next-ranked row below it
  })
})

## RED (issue #155): the Candidate Parent Assignment tab must surface a
## NON-empty table when a flagged animal's recorded parent is present but
## wrong -- found live (S498's own Phase 3E smoke test) rendering an empty
## table against exactly this scenario. Unlike the "flagged pair" test above,
## getPotentialParents() is NOT mocked here -- this is the live-wiring
## regression the bug escaped every existing (mocked) test to reach.
## Individuals are deliberately NOT named "U" (the P/C/U fixture's founder id
## elsewhere in this file) -- an id starting with "U" is the package's
## default auto-generated-unknown-id prefix (getAutoIdFormat() -> "U%04d")
## and is silently stripped/nulled by getPotentialParents()'s own internal
## removeAutoGenIds() call, found at this session's Pre-RED. Same
## SireTrue/SireWrong/Dam/C fixture as test_markerParentageLikelihood.R's own
## issue #155 tests -- same hand-verified LOD values apply.
markerGenotypeFlaggedSlot <- data.frame(
  id = c(rep("C", 4L), rep("SireTrue", 4L), rep("Dam", 4L), rep("SireWrong", 4L)),
  locus = rep(paste0("L", 1L:4L), 4L),
  allele1 = c("A", "B", "A", "A", "A", "B", "A", "A",
              "A", "B", "A", "A", "B", "A", "B", "B"),
  allele2 = c("A", "B", "A", "B", "A", "B", "A", "A",
              "A", "B", "A", "B", "B", "A", "B", "B"),
  stringsAsFactors = FALSE
)
genotypeFilePathFlaggedSlot <- tempfile(fileext = ".csv")
write.csv(markerGenotypeFlaggedSlot, genotypeFilePathFlaggedSlot, row.names = FALSE)

pedigreeFlaggedSlot <- data.frame(
  id    = c("SireTrue", "SireWrong", "Dam", "C"),
  sire  = c(NA, NA, NA, "SireWrong"),
  dam   = c(NA, NA, NA, "Dam"),
  sex   = c("M", "M", "F", "M"),
  birth = as.Date(c("1990-01-01", "1990-01-01", "1990-01-01", "2005-01-01")),
  exit  = as.Date(rep(NA, 4L)),
  fromCenter = rep(TRUE, 4L),
  stringsAsFactors = FALSE
)

test_that("modMarkerGenetics's candidate-parent-assignment table is non-empty for a real (non-mocked) recorded-but-wrong-parent fixture (issue #155)", {
  skip_if_not_installed("shiny")

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(pedigreeFlaggedSlot)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "markerGenotypeFlaggedSlot.csv", datapath = genotypeFilePathFlaggedSlot
    )))

    tbl <- result$candidateAssignmentTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(nrow(tbl), 2L) # previously 0 rows -- the bug being fixed
    expect_identical(sort(tbl$candidateId), c("SireTrue", "SireWrong"))

    strue <- tbl[tbl$candidateId == "SireTrue", ]
    expect_equal(strue$LOD, 0.8630462173553427, tolerance = 1e-6)
    expect_false(strue$excluded)

    ## D3(a): the flagged/wrong recorded parent (SireWrong) stays visible.
    swrong <- tbl[tbl$candidateId == "SireWrong", ]
    expect_identical(swrong$LOD, -Inf)
    expect_true(swrong$excluded)
  })
})

test_that("modMarkerGenetics's candidate-parent-assignment table is an empty-but-valid data frame when nothing is flagged", {
  skip_if_not_installed("shiny")
  ## Both recorded parents Mendelian-consistent (C has no recorded sire at
  ## all; its recorded dam P has 0 exclusions) -- no pair is flagged, so
  ## markerParentageLikelihood() returns its zero-row emptyResult() WITHOUT
  ## calling getPotentialParents() (confirmed by reading
  ## markerParentageLikelihood()'s own auto-detect branch: the
  ## nrow(flags) == 0L guard returns before that call, and empirically
  ## confirmed this session's Pre-RED against this exact fixture) -- unlike
  ## the flagged-pair test above, no mock is needed here.
  pedigree <- data.frame(id = c("P", "C", "U"), sire = c(NA, NA, NA),
                          dam = c(NA, "P", NA), stringsAsFactors = FALSE)

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(pedigree)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "markerGenotype.csv", datapath = genotypeFilePath
    ))

    tbl <- result$candidateAssignmentTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(nrow(tbl), 0L)
    expect_identical(sort(names(tbl)),
                      sort(c("id", "role", "candidateId", "LOD", "delta",
                              "nLociUsed", "excluded", "lowPower")))
  })
})

## RED (issue #153 Slice 5): the module gains a sixth tab, "Linkage and LD
## Block Metrics" (D5, D6 -- opt-in, zero change to the 5 existing tabs),
## wiring markerRealizedRelatednessVariance() (D3a, Slice 3) and
## markerLdBlock()/obfuscateLdBlocks() (D3b/D9, Slice 4) into the module,
## alongside a locus-metadata coverage-report panel (checkLocusMetadata(),
## Slice 1, D2/sec 2.14's three-tier PLINK-style model) and a
## curator-controlled export gate for the LD-block table reusing issue
## #150's confirm-gate pattern (modDeidentifiedExportServer's tested
## Generate-Preview -> Confirm -> Confirm-OK sequence). The multiallelic
## -tolerant genotype path (checkLinkageMarkerGenotypeFile(), Slice 2)
## reuses the SAME uploaded genotypeFile as the other 5 tabs, validated by
## a new, parallel reactive -- no new genotype file input; only a new
## locusMetadataFile input is added (owner-ratified, this session's
## PRE-RED).

i153GenotypeFilePath <- system.file(
  "extdata", "examples", "example_str_marker_genotypes.csv",
  package = "nprcgenekeepr"
)
i153LocusMetadataFilePath <- system.file(
  "extdata", "examples", "example_locus_metadata.csv",
  package = "nprcgenekeepr"
)

## Ad hoc pedigree over the STR fixture's own A01-A10 ids (no pedigree
## ships with that fixture). A01-A05 are founders (sire/dam both NA);
## A06-A10 are not. Built solely to exercise the founder-restriction
## checkbox -- not meant to be biologically realistic.
i153FoundersPed <- data.frame(
  id = sprintf("A%02d", 1L:10L),
  sire = c(rep(NA_character_, 5L), rep("A01", 5L)),
  dam = c(rep(NA_character_, 5L), rep("A02", 5L)),
  stringsAsFactors = FALSE
)

test_that("modMarkerGeneticsUI has a Linkage and LD Block Metrics tab with its controls", {
  ui <- modMarkerGeneticsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("Linkage and LD Block Metrics", ui_html, fixed = TRUE))
  expect_true(grepl("linkageGenotypeFile", ui_html, fixed = TRUE))
  expect_true(grepl("locusMetadataFile", ui_html, fixed = TRUE))
  expect_true(grepl("nChr", ui_html, fixed = TRUE))
  expect_true(grepl("mapLength", ui_html, fixed = TRUE))
  expect_true(grepl("ldBlockFoundersOnly", ui_html, fixed = TRUE))
  expect_true(grepl("ldBlockExportPreview", ui_html, fixed = TRUE))
  expect_true(grepl("ldBlockConfirmExport", ui_html, fixed = TRUE))
  expect_true(grepl("downloadLdBlockExport", ui_html, fixed = TRUE))
})

test_that("modMarkerGeneticsUI has a persistent, non-dismissable D3(b) caveat banner", {
  ui <- modMarkerGeneticsUI("test")
  ui_html <- as.character(ui)

  ## Static markup (not a renderUI toggle) -- always present, no close/
  ## dismiss control, matching the "persistent, non-dismissable" design
  ## requirement literally rather than as a togglable notification.
  expect_true(grepl("not a rigorous, pedigree-aware", ui_html, fixed = TRUE))
  expect_false(grepl("dismiss", ui_html, ignore.case = TRUE))
})

test_that("modMarkerGenetics's locusMetadataTable is not ready before a locus-metadata file is uploaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    expect_null(result$locusMetadataTable())
  })
})

test_that("modMarkerGenetics's locusMetadataTable classifies the STR fixture into 8 full/2 partial/2 none", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))

    tbl <- result$locusMetadataTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(sort(names(tbl)),
                      sort(c("locus", "chrom", "pos", "cM", "coverage")))
    expect_identical(nrow(tbl), 12L)
    expect_identical(sum(tbl$coverage == "full"), 8L)
    expect_identical(sum(tbl$coverage == "partial"), 2L)
    expect_identical(sum(tbl$coverage == "none"), 2L)
  })
})

test_that("modMarkerGenetics's realizedRelatednessTable is not ready before a pedigree is supplied", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    expect_null(result$realizedRelatednessTable())
  })
})

test_that("modMarkerGenetics's realizedRelatednessTable is not ready before kinshipMatrix is available", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(nprcgenekeepr::smallPed)), {
    result <- session$getReturned()
    expect_null(result$realizedRelatednessTable())
  })
})

test_that("modMarkerGenetics's realizedRelatednessTable uses the nChr=20/mapLength=28 default when inputs are unset", {
  skip_if_not_installed("shiny")
  ped <- nprcgenekeepr::smallPed
  kmat <- kinship(ped$id, ped$sire, ped$dam, ped$gen, sparse = FALSE)

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(kmat),
                pedigree = shiny::reactive(ped)), {
    result <- session$getReturned()

    tbl <- result$realizedRelatednessTable()
    expect_s3_class(tbl, "data.frame")
    expect_identical(sort(names(tbl)),
                      sort(c("id1", "id2", "kinship", "relation", "R", "varR", "sdR")))

    ## Parent-Offspring varR is exactly 0 regardless of nChr/mapLength
    ## (test_markerRealizedRelatednessVariance.R's own finding) -- a
    ## robust wiring check independent of which default values are
    ## actually used.
    dg <- tbl[tbl$id1 == "D" & tbl$id2 == "G", ]
    expect_identical(nrow(dg), 1L)
    expect_identical(dg$relation, "Parent-Offspring")
    expect_equal(dg$varR, 0)
  })
})

test_that("modMarkerGenetics's realizedRelatednessTable respects explicit nChr/mapLength inputs", {
  skip_if_not_installed("shiny")
  ped <- nprcgenekeepr::smallPed
  kmat <- kinship(ped$id, ped$sire, ped$dam, ped$gen, sparse = FALSE)

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(kmat),
                pedigree = shiny::reactive(ped)), {
    result <- session$getReturned()
    session$setInputs(nChr = 1L, mapLength = 1)
    tblSmall <- result$realizedRelatednessTable()

    session$setInputs(nChr = 20L, mapLength = 28)
    tblDefault <- result$realizedRelatednessTable()

    fsSmall <- tblSmall[tblSmall$id1 == "F" & tblSmall$id2 == "G", ]
    fsDefault <- tblDefault[tblDefault$id1 == "F" & tblDefault$id2 == "G", ]
    expect_false(isTRUE(all.equal(fsSmall$varR, fsDefault$varR)))
  })
})

## S1082 (owner ruling "Only the 3 kinds"): the tab's table holds only the
## pairs that get a variance, 30 of smallPed's 153 pairs.
test_that("modMarkerGenetics's realizedRelatednessTable lists only parent-offspring, full-sibling and half-sibling pairs", {
  skip_if_not_installed("shiny")
  ped <- nprcgenekeepr::smallPed
  kmat <- kinship(ped$id, ped$sire, ped$dam, ped$gen, sparse = FALSE)

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(kmat),
                pedigree = shiny::reactive(ped)), {
    tbl <- session$getReturned()$realizedRelatednessTable()
    expect_identical(nrow(tbl), 30L)
    expect_setequal(unique(tbl$relation),
                    c("Parent-Offspring", "Full-Siblings", "Half-Siblings"))
    expect_false(anyNA(tbl$varR))
  })
})

## S1082 (owner ruling "Hide it"): the table's rows keep the kinship matrix's
## cell numbers as row names (9063, 9158, ... on the example), which DT shows
## as an unlabeled first column unless told not to (dtHeadings(),
## helper-pageText.R, reads the headings).
test_that("modMarkerGenetics's realizedRelatednessTable is shown without a row-number column", {
  skip_if_not_installed("shiny")
  ped <- nprcgenekeepr::smallPed
  kmat <- kinship(ped$id, ped$sire, ped$dam, ped$gen, sparse = FALSE)

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(kmat),
                pedigree = shiny::reactive(ped)), {
    expect_identical(dtHeadings(output$realizedRelatednessTable),
                     c("id1", "id2", "kinship", "relation", "R", "varR",
                       "sdR"))
  })
})

test_that("modMarkerGenetics's ldBlockTable is not ready before a genotype file is uploaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))
    expect_null(result$ldBlockTable())
  })
})

test_that("modMarkerGenetics's ldBlockTable is not ready before a locus-metadata file is uploaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "example_str_marker_genotypes.csv", datapath = i153GenotypeFilePath
    ))
    expect_null(result$ldBlockTable())
  })
})

test_that("modMarkerGenetics computes the LD-block table matching Slice 4's hand-verified STR values", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "example_str_marker_genotypes.csv", datapath = i153GenotypeFilePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))

    tbl <- result$ldBlockTable()
    expect_s3_class(tbl, "data.frame")

    row12 <- tbl[tbl$locus1 == "STR01" & tbl$locus2 == "STR02", ]
    expect_equal(row12$Dprime, 0.606061, tolerance = 1e-5)
    expect_equal(row12$r2, 0.288889, tolerance = 1e-5)
    expect_equal(row12$nUsed, 10L)
    expect_true(is.na(row12$idsUsed))

    row34 <- tbl[tbl$locus1 == "STR03" & tbl$locus2 == "STR04", ]
    expect_equal(row34$Dprime, 0.662317, tolerance = 1e-5)
    expect_equal(row34$r2, 0.498590, tolerance = 1e-5)
  })
})

test_that("modMarkerGenetics's ldBlockTable restricts to founders when the checkbox is set", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i153FoundersPed)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "example_str_marker_genotypes.csv", datapath = i153GenotypeFilePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))
    session$setInputs(ldBlockFoundersOnly = TRUE)

    tbl <- result$ldBlockTable()
    row12 <- tbl[tbl$locus1 == "STR01" & tbl$locus2 == "STR02", ]
    expect_identical(row12$idsUsed, "A01,A02,A03,A04,A05")
    expect_identical(row12$nUsed, 5L)
  })
})

test_that("modMarkerGenetics's ldBlockTable is not ready when founder-restricted with no pedigree loaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "example_str_marker_genotypes.csv", datapath = i153GenotypeFilePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))
    session$setInputs(ldBlockFoundersOnly = TRUE)

    expect_null(result$ldBlockTable())
  })
})

test_that("modMarkerGenetics's ldBlockExportConfirmed starts FALSE", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    expect_false(result$ldBlockExportConfirmed())
  })
})

test_that("modMarkerGenetics's ldBlockExportTable is NULL before Generate Export Preview is clicked", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i153FoundersPed)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "example_str_marker_genotypes.csv", datapath = i153GenotypeFilePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))
    expect_null(result$ldBlockExportTable())
  })
})

test_that("modMarkerGenetics's ldBlockExportTable de-identifies idsUsed via obfuscateLdBlocks after Generate Export Preview", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i153FoundersPed)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "example_str_marker_genotypes.csv", datapath = i153GenotypeFilePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))
    session$setInputs(ldBlockFoundersOnly = TRUE)
    session$setInputs(ldBlockExportPreview = 1)

    raw <- result$ldBlockTable()
    exported <- result$ldBlockExportTable()
    expect_s3_class(exported, "data.frame")

    rawRow <- raw[raw$locus1 == "STR01" & raw$locus2 == "STR02", ]
    exportedRow <- exported[exported$locus1 == "STR01" & exported$locus2 == "STR02", ]

    expect_false(identical(exportedRow$idsUsed, rawRow$idsUsed))
    expect_false(grepl("A01", exportedRow$idsUsed, fixed = TRUE))
    expect_equal(exportedRow$Dprime, rawRow$Dprime)
    expect_equal(exportedRow$nUsed, rawRow$nUsed)
  })
})

test_that("modMarkerGenetics's ldBlockExportConfirmed becomes TRUE after the full confirm sequence", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i153FoundersPed)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "example_str_marker_genotypes.csv", datapath = i153GenotypeFilePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))
    session$setInputs(ldBlockExportPreview = 1)
    session$setInputs(ldBlockConfirmExport = 1)
    session$setInputs(ldBlockConfirmExportOk = 1)

    expect_true(result$ldBlockExportConfirmed())
  })
})

test_that("modMarkerGenetics's ldBlockExportTable stays NULL after Generate Export Preview with no pedigree loaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "example_str_marker_genotypes.csv", datapath = i153GenotypeFilePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))
    session$setInputs(ldBlockExportPreview = 1)

    expect_null(result$ldBlockExportTable())
  })
})

## ---------------------------------------------------------------------
## RED (issue #152 Slice 5): a new "Genomic ROH (F_ROH)" tab. Per this
## slice's own Pre-RED AskUserQuestion ratification: (Q1) genome-scale
## kinship/heterozygosity/Fst reruns are NOT a new dedicated tab/inputs --
## they come for free once genotypeMatrixR()/genotypeMatrixBR() validate
## via checkSequenceGenotypeFile() (a confirmed strict superset of
## checkMarkerGenotypeFile()) instead, so the EXISTING genotypeFile/
## genotypeFileB inputs and the Kinship Comparison/Heterozygosity/Cross-
## Center tabs are reused unchanged, not duplicated. (Q2) F_ROH's
## locusMetadata sidecar reuses the EXISTING locusMetadataFile input
## (already wired to issue #153's own Linkage and LD Block Metrics tab,
## same checkLocusMetadata() schema, D3's own shared-vocabulary intent) --
## no second locus-metadata upload. (Q3) the curator-gated de-identified
## export covers exactly 3 artifacts: the de-identified sequence genotype
## matrix (obfuscateGenotypeMatrix(), Slice 4), the de-identified F_ROH
## table (obfuscateGenomicROH(), new this slice), and a transformation
## manifest -- mirroring modDeidentifiedExport.R's 3-artifact shape.
##
## Fixture: reuses test_computeGenomicROH.R's own hand-verified
## coreGenotypeMatrix/coreLocusMetadata VALUES (3 individuals x 2
## chromosomes, 9 loci), converted from that file's wide matrix into the
## long-format id/locus/allele1/allele2 CSV modMarkerGeneticsServer's
## genotypeFile input expects (a missing genotype is row-ABSENCE, per
## buildMarkerGenotypeMatrix()'s own documented NA convention -- I2's L3 is
## simply omitted below). Uploaded through the SAME shared `genotypeFile`
## input the other 5 tabs already use (Q1), matching the ratified wiring
## decision -- NOT a new dedicated upload.
##
## Expected, harmless side effect of that Q1 reuse: I3 is homozygous at
## every locus (by design, for a clean F_ROH pattern), so the module's own
## already-eager comparison()/markerKmat() reactive (unrelated to any test
## below -- it just also reads genotypeFile) computes markerKinship() and
## emits its documented "share no heterozygous locus... returning NA"
## warning for the I1-I3/I2-I3 pairs. Correct, pre-existing markerKinship()
## behavior, not a defect introduced by this fixture or this slice.

i152RohGenotype <- data.frame(
  id = c(
    rep("I1", 9L),
    rep("I2", 8L), # L3 omitted -- missing genotype (NA in the wide matrix)
    rep("I3", 9L)
  ),
  locus = c(
    paste0("L", 1L:9L),
    paste0("L", c(1L, 2L, 4L:9L)),
    paste0("L", 1L:9L)
  ),
  allele1 = c(
    "A", "A", "A", "A", "A", "B", "A", "A", "A", # I1
    "A", "A", "A", "A", "B", "A", "A", "A", # I2 (L3 omitted)
    "A", "A", "A", "A", "A", "A", "A", "A", "A" # I3
  ),
  allele2 = c(
    "A", "A", "A", "A", "B", "B", "A", "A", "A", # I1
    "A", "A", "A", "B", "B", "B", "A", "A", # I2 (L3 omitted)
    "A", "A", "A", "A", "A", "A", "A", "A", "A" # I3
  ),
  stringsAsFactors = FALSE
)
i152RohGenotypeFilePath <- tempfile(fileext = ".csv")
write.csv(i152RohGenotype, i152RohGenotypeFilePath, row.names = FALSE)

i152RohLocusMetadata <- data.frame(
  locus = paste0("L", 1L:9L),
  chrom = c(rep("1", 6L), rep("2", 3L)),
  pos = c(0, 300000, 700000, 1100000, 1500000, 2000000, 0, 400000, 900000),
  stringsAsFactors = FALSE
)
i152RohLocusMetadataFilePath <- tempfile(fileext = ".csv")
write.csv(i152RohLocusMetadata, i152RohLocusMetadataFilePath,
          row.names = FALSE)

## All founders -- built solely so obfuscatePed(map = TRUE) has a real
## alias map to de-identify against, not meant to be biologically
## realistic (mirrors i153FoundersPed's own convention above).
i152RohPed <- data.frame(
  id = c("I1", "I2", "I3"),
  sire = rep(NA_character_, 3L),
  dam = rep(NA_character_, 3L),
  stringsAsFactors = FALSE
)

test_that("modMarkerGeneticsUI has a Genomic ROH (F_ROH) tab with its controls", {
  ui <- modMarkerGeneticsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("Genomic ROH", ui_html, fixed = TRUE))
  expect_true(grepl("rohMinSnp", ui_html, fixed = TRUE))
  expect_true(grepl("rohMinBp", ui_html, fixed = TRUE))
  expect_true(grepl("sequenceExportPreview", ui_html, fixed = TRUE))
  expect_true(grepl("sequenceConfirmExport", ui_html, fixed = TRUE))
  expect_true(grepl("downloadSequenceGenotype", ui_html, fixed = TRUE))
  expect_true(grepl("downloadSequenceRoh", ui_html, fixed = TRUE))
  expect_true(grepl("downloadSequenceManifest", ui_html, fixed = TRUE))
})

test_that("modMarkerGenetics's sequenceRohTable is not ready before a genotype file is uploaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    expect_null(result$sequenceRohTable())
  })
})

test_that("modMarkerGenetics's sequenceRohTable is not ready before a locus-metadata file is uploaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    expect_null(result$sequenceRohTable())
  })
})

test_that("modMarkerGenetics computes sequenceRohTable matching test_computeGenomicROH.R's own hand-verified fixture values", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)

    tbl <- result$sequenceRohTable()
    expect_s3_class(tbl, "data.frame")

    byId <- function(col) stats::setNames(tbl[[col]], tbl$id)
    expect_equal(byId("nSegments")[["I1"]], 1L)
    expect_equal(byId("totalRohLength")[["I1"]], 1100000)
    expect_equal(byId("fRoh")[["I1"]], 11 / 29, tolerance = 1e-6)
    expect_equal(byId("nSegments")[["I2"]], 0L)
    expect_equal(byId("fRoh")[["I2"]], 0, tolerance = 1e-6)
    expect_equal(byId("nSegments")[["I3"]], 1L)
    expect_equal(byId("totalRohLength")[["I3"]], 2000000)
    expect_equal(byId("fRoh")[["I3"]], 20 / 29, tolerance = 1e-6)
  })
})

## RED (bug found via Phase 3E live verification, this same session):
## locusMetadata() (the shared #153 reactive) always returns
## checkLocusMetadata()'s OWN output -- which appends a `coverage` column,
## making its column count 4 (no cM) or 5 (with cM). computeGenomicROH()
## internally re-runs checkLocusMetadata() on whatever it is given,
## expecting the RAW 3/4-column shape. A 3-column raw fixture (no cM, like
## the test above) silently passes the re-check by mistake -- "coverage"
## gets relabeled "cM", wrong but not an error, since computeGenomicROH()
## never reads cM for run detection. A 4-column raw fixture WITH a real cM
## column (matching the actual committed Slice 1 fixture's own shape) makes
## the re-check see 5 columns and throw loudly -- reproduced live in the
## running app against inst/extdata/examples/example_sequence_locus_
## metadata.csv (4 raw columns: locus, chrom, pos, cM).
i152RohLocusMetadataWithCm <- i152RohLocusMetadata
i152RohLocusMetadataWithCm$cM <- NA_real_
i152RohLocusMetadataWithCmFilePath <- tempfile(fileext = ".csv")
write.csv(i152RohLocusMetadataWithCm, i152RohLocusMetadataWithCmFilePath,
          row.names = FALSE)

test_that("modMarkerGenetics's sequenceRohTable does not error on a 4-column (with cM) locus-metadata file", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata_with_cm.csv",
      datapath = i152RohLocusMetadataWithCmFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)

    tbl <- result$sequenceRohTable()
    expect_s3_class(tbl, "data.frame")

    byId <- function(col) stats::setNames(tbl[[col]], tbl$id)
    expect_equal(byId("nSegments")[["I1"]], 1L)
    expect_equal(byId("totalRohLength")[["I1"]], 1100000)
    expect_equal(byId("nSegments")[["I3"]], 1L)
    expect_equal(byId("totalRohLength")[["I3"]], 2000000)
  })
})

test_that("modMarkerGenetics's sequenceRohTable uses minSnp=50L/minBp=1e6 defaults when inputs are unset", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    ## Defaults (minSnp=50L, minBp=1e6) exceed this small fixture's own
    ## scale -- no individual can qualify, but the call must not error.
    tbl <- result$sequenceRohTable()
    expect_s3_class(tbl, "data.frame")
    expect_true(all(tbl$nSegments == 0L))
  })
})

test_that("modMarkerGenetics's sequenceExportConfirmed starts FALSE", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    expect_false(result$sequenceExportConfirmed())
  })
})

test_that("modMarkerGenetics's sequence export reactives are NULL before Generate Export Preview is clicked", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)

    expect_null(result$sequenceExportGenotypeMatrix())
    expect_null(result$sequenceExportRohTable())
    expect_null(result$sequenceExportManifest())
  })
})

test_that("modMarkerGenetics's sequence export de-identifies the genotype matrix and F_ROH table after Generate Export Preview", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    session$setInputs(sequenceExportPreview = 1)

    exportedMatrix <- result$sequenceExportGenotypeMatrix()
    expect_false(any(grepl("^I[1-3]$", rownames(exportedMatrix))))

    exportedRoh <- result$sequenceExportRohTable()
    expect_s3_class(exportedRoh, "data.frame")
    expect_false(any(grepl("^I[1-3]$", exportedRoh$id)))
    ## De-identification aliases id only -- the statistics themselves are
    ## unchanged (mirrors the ldBlockExportTable precedent's own
    ## Dprime/nUsed-unchanged assertion).
    rawRoh <- result$sequenceRohTable()
    expect_equal(sort(exportedRoh$fRoh), sort(rawRoh$fRoh))

    manifest <- result$sequenceExportManifest()
    expect_s3_class(manifest, "data.frame")
    expect_equal(nrow(manifest), 1L)
    expect_true(all(c("timestamp", "packageVersion", "nIndividuals", "nLoci",
                       "minSnp", "minBp", "warningText") %in% names(manifest)))
  })
})

test_that("modMarkerGenetics's sequence export stays NULL after Generate Export Preview with no pedigree loaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    session$setInputs(sequenceExportPreview = 1)

    expect_null(result$sequenceExportGenotypeMatrix())
  })
})

test_that("modMarkerGenetics's sequenceExportConfirmed becomes TRUE after the full confirm sequence", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    session$setInputs(sequenceExportPreview = 1)
    session$setInputs(sequenceConfirmExport = 1)
    session$setInputs(sequenceConfirmExportOk = 1)

    expect_true(result$sequenceExportConfirmed())
  })
})

## RED (issue #148 Slice 4): the module gains an 8th tab, "MHC Haplotype
## Reporting" (plan D8), with its OWN dedicated upload (`mhcHaplotypeFile`
## -- designation-by-upload, D2; never the shared genotypeFile input, per
## the #153 Slice 5 empirical lesson), two visible rarity-threshold inputs
## (D4, Dragon 1), a persistent descriptive-only caveat (D7), summary +
## rare-carrier tables (D5), a counts/denominator line, a pedigree
## -coverage line, and a confirm-gated de-identified export (D6: ALL MHC
## exports gated, Dragon 4) of 3 artifacts -- summary, aliased carrier
## list, manifest. Owner-ratified at PRE-RED (S708): (1) Generate Preview
## pre-checks that every MHC-file animal is in the loaded pedigree and, if
## not, builds nothing and says why -- never letting
## obfuscateMhcHaplotypes()'s stop() end the session (Dragon 5); (2) the
## carrier table lists rare haplotypes only (the function's own default);
## (3) a doc-coverage test pins that every returned reactive is documented
## in the server's @return (repairing the stale "fourteen" count).
## Existing 7 tabs / 4 uploads / 19 returned reactives: untouched (D8).

i148MhcFilePath <- system.file(
  "extdata", "examples", "obfuscated_rhesus_mhc_breeder_genotypes.csv",
  package = "nprcgenekeepr"
)
i148MhcIds <- rhesusGenotypes$id
i148ExpectedSummary <- mhcHaplotypeFrequency(rhesusGenotypes)$summary
i148ExpectedCarriers <- mhcHaplotypeCarriers(rhesusGenotypes)

## Founders-only pedigrees built solely to give obfuscatePed(map = TRUE) a
## real alias map (the i152RohPed convention above): one covering all 31
## MHC-file animals, one missing the first two (Dragon 5's precondition).
i148FullPed <- data.frame(
  id = i148MhcIds,
  sire = NA_character_,
  dam = NA_character_,
  stringsAsFactors = FALSE
)
i148PartialPed <- i148FullPed[-(1L:2L), ]

i148MalformedFilePath <- tempfile(fileext = ".csv")
write.csv(data.frame(id = "A1", haplotype1 = "H1", haplotype2 = "H2",
                     extra = "X"),
          i148MalformedFilePath, row.names = FALSE)

i148Upload <- function(session, path = i148MhcFilePath) {
  session$setInputs(mhcHaplotypeFile = list(
    name = "obfuscated_rhesus_mhc_breeder_genotypes.csv", datapath = path
  ))
}

i148Html <- function(x) paste(unlist(x), collapse = " ")

test_that("modMarkerGeneticsUI has an MHC Haplotype Reporting tab with its controls; the existing tabs and uploads are unchanged", {
  ui_html <- as.character(modMarkerGeneticsUI("test"))

  expect_true(grepl("MHC Haplotype Reporting", ui_html, fixed = TRUE))
  for (control in c("mhcHaplotypeFile", "mhcRareFrequencyThreshold",
                    "mhcRareCarrierThreshold", "mhcCountsSummary",
                    "mhcPedigreeCoverage", "mhcSummaryTable",
                    "mhcCarrierTable", "mhcExportPreview",
                    "mhcExportGuidance", "mhcConfirmExport",
                    "downloadMhcSummary", "downloadMhcCarriers",
                    "downloadMhcManifest")) {
    expect_true(grepl(paste0("test-", control), ui_html, fixed = TRUE),
                info = control)
  }
  ## D7: the persistent caveat is static markup, not a dismissable alert.
  expect_true(grepl("descriptive haplotype reporting", ui_html,
                    fixed = TRUE))
  expect_true(grepl("performs no MHC inference", ui_html, fixed = TRUE))

  ## D8 zero-changes: the existing 7 tabs and 4 uploads are all still here.
  for (tab in c("Kinship Comparison", "Heterozygosity",
                "Parentage Exclusion", "Cross-Center",
                "Candidate Parent Assignment",
                "Linkage and LD Block Metrics", "Genomic ROH (F_ROH)")) {
    expect_true(grepl(tab, ui_html, fixed = TRUE), info = tab)
  }
  for (upload in c("genotypeFile", "genotypeFileB", "linkageGenotypeFile",
                   "locusMetadataFile")) {
    expect_true(grepl(paste0("\"test-", upload, "\""), ui_html,
                      fixed = TRUE), info = upload)
  }
})

test_that("modMarkerGenetics's MHC tables are not ready before an MHC file is uploaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148FullPed)), {
    result <- session$getReturned()
    expect_null(result$mhcHaplotypeSummaryTable())
    expect_null(result$mhcHaplotypeCarrierTable())
  })
})

test_that("modMarkerGenetics's MHC tables match mhcHaplotypeFrequency/Carriers on the bundled file at the D4 defaults", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    i148Upload(session)

    summary <- result$mhcHaplotypeSummaryTable()
    expect_identical(summary, i148ExpectedSummary)
    expect_identical(nrow(summary), 33L)
    expect_identical(sum(summary$isRare), 26L)

    ## Rare haplotypes only (owner-ratified, S708): the function default.
    carriers <- result$mhcHaplotypeCarrierTable()
    expect_identical(carriers, i148ExpectedCarriers)
    expect_identical(nrow(carriers), 32L)
  })
})

test_that("modMarkerGenetics's MHC summary table rounds the frequency column for display only (S708 polish)", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()

    ## Unchanged edge: before an upload the render is not ready.
    expect_error(output$mhcSummaryTable)

    i148Upload(session)

    ## The rendered widget's JSON payload declares a DT::formatRound()
    ## column renderer on the frequency column -- 0-based index 5 (the
    ## rownames column is 0) -- showing 4 decimal places. DataTables
    ## applies it only when asked for the display value, so sorting,
    ## filtering, and the delivered data keep full precision.
    payloadJson <- output$mhcSummaryTable
    formatterDef <- "\"targets\":5,\"render\""
    expect_true(grepl(formatterDef, payloadJson, fixed = TRUE))
    expect_true(grepl("DTWidget.formatRound(data, 4", payloadJson,
                      fixed = TRUE))
    expect_true(grepl("type !== 'display' ? data :", payloadJson,
                      fixed = TRUE))

    ## Display-only: the returned reactive (and so the CSV export the
    ## other tests pin against it) keeps full precision.
    expect_identical(result$mhcHaplotypeSummaryTable(), i148ExpectedSummary)
  })
})

test_that("modMarkerGenetics's MHC rarity flags follow the two threshold inputs", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    i148Upload(session)

    ## Carrier leg off: the frequency leg alone flags 0 at 2N = 60 (D4).
    session$setInputs(mhcRareFrequencyThreshold = 0.01,
                      mhcRareCarrierThreshold = 0)
    expect_identical(sum(result$mhcHaplotypeSummaryTable()$isRare), 0L)
    expect_identical(nrow(result$mhcHaplotypeCarrierTable()), 0L)

    ## Frequency leg wide open: every haplotype is rare, every carrier row
    ## (61 on the bundled file, pinned S706) is listed.
    session$setInputs(mhcRareFrequencyThreshold = 1,
                      mhcRareCarrierThreshold = 0)
    expect_identical(sum(result$mhcHaplotypeSummaryTable()$isRare), 33L)
    expect_identical(nrow(result$mhcHaplotypeCarrierTable()), 61L)
  })
})

test_that("modMarkerGenetics's MHC tables are not ready while a threshold input is invalid", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    i148Upload(session)

    session$setInputs(mhcRareFrequencyThreshold = -0.5,
                      mhcRareCarrierThreshold = 2)
    expect_null(result$mhcHaplotypeSummaryTable())
    expect_null(result$mhcHaplotypeCarrierTable())

    session$setInputs(mhcRareFrequencyThreshold = 0.01,
                      mhcRareCarrierThreshold = NA)
    expect_null(result$mhcHaplotypeSummaryTable())
    expect_null(result$mhcHaplotypeCarrierTable())
  })
})

test_that("modMarkerGenetics surfaces a malformed MHC upload as a real reactive error", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    i148Upload(session, path = i148MalformedFilePath)
    expect_error(result$mhcHaplotypeSummaryTable(),
                 "exactly three columns")
  })
})

test_that("modMarkerGenetics keeps the MHC upload and the shared marker upload independent (D8)", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    i148Upload(session)
    expect_null(result$markerGenotype())
    expect_null(result$comparisonTable())
  })
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "marker_genotypes.csv", datapath = genotypeFilePath
    ))
    expect_false(is.null(result$comparisonTable()))
    expect_null(result$mhcHaplotypeSummaryTable())
  })
})

test_that("modMarkerGenetics reports the MHC counts and frequency denominator", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(NULL)), {
    i148Upload(session)
    countsHtml <- i148Html(output$mhcCountsSummary)
    expect_match(countsHtml, "31 animals", fixed = TRUE)
    expect_match(countsHtml, "2 uncertain", fixed = TRUE)
    expect_match(countsHtml, "60 certain", fixed = TRUE)
  })
})

test_that("modMarkerGenetics reports pedigree coverage of the MHC file, flagging animals absent from the pedigree", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(rhesusPedigree)), {
    i148Upload(session)
    coverageHtml <- i148Html(output$mhcPedigreeCoverage)
    expect_match(coverageHtml, "31 of 375", fixed = TRUE)
    expect_false(grepl("not in the loaded pedigree", coverageHtml,
                       fixed = TRUE))
  })
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148PartialPed)), {
    i148Upload(session)
    coverageHtml <- i148Html(output$mhcPedigreeCoverage)
    expect_match(coverageHtml, "29 of 29", fixed = TRUE)
    expect_match(coverageHtml, "not in the loaded pedigree", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's MHC export is not ready and not confirmed before Generate Preview", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148FullPed)), {
    result <- session$getReturned()
    expect_false(result$mhcExportConfirmed())
    i148Upload(session)
    expect_null(result$mhcExportTables())
    ## Dragon 5: the guidance names the pedigree precondition up front.
    guidanceHtml <- i148Html(output$mhcExportGuidance)
    expect_match(guidanceHtml, "in the loaded pedigree", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's MHC export aliases every id, keeps haplotype labels, and builds a manifest", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148FullPed)), {
    result <- session$getReturned()
    i148Upload(session)
    session$setInputs(mhcExportPreview = 1)

    exported <- result$mhcExportTables()
    expect_named(exported, c("summary", "carriers", "manifest"),
                 ignore.order = TRUE)

    displayed <- result$mhcHaplotypeCarrierTable()
    expect_identical(nrow(exported$carriers), nrow(displayed))
    expect_false(any(exported$carriers$id %in% i148MhcIds))
    expect_identical(exported$carriers$haplotype, displayed$haplotype)
    expect_identical(exported$carriers$uncertain, displayed$uncertain)

    ## D6/Dragon 4: the summary is gated too; it carries no ids to alias.
    expect_identical(exported$summary, result$mhcHaplotypeSummaryTable())

    manifest <- exported$manifest
    expect_s3_class(manifest, "data.frame")
    expect_identical(nrow(manifest), 1L)
    expect_identical(manifest$rareFrequencyThreshold, 0.01)
    expect_identical(as.numeric(manifest$rareCarrierThreshold), 2)
    expect_identical(as.integer(manifest$denominator), 60L)
  })
})

test_that("modMarkerGenetics's MHC export is a snapshot taken at Generate Preview", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148FullPed)), {
    result <- session$getReturned()
    i148Upload(session)
    session$setInputs(mhcRareFrequencyThreshold = 0.01,
                      mhcRareCarrierThreshold = 2)
    session$setInputs(mhcExportPreview = 1)
    session$setInputs(mhcRareCarrierThreshold = 0)

    expect_identical(nrow(result$mhcHaplotypeCarrierTable()), 0L)
    expect_identical(nrow(result$mhcExportTables()$carriers), 32L)
    expect_identical(
      as.numeric(result$mhcExportTables()$manifest$rareCarrierThreshold), 2
    )
  })
})

test_that("modMarkerGenetics's MHC export stays NULL after Generate Preview with no pedigree loaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    i148Upload(session)
    session$setInputs(mhcExportPreview = 1)
    expect_null(result$mhcExportTables())
  })
})

test_that("modMarkerGenetics blocks the MHC export, and says why, when MHC-file animals are absent from the pedigree", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148PartialPed)), {
    result <- session$getReturned()
    i148Upload(session)
    session$setInputs(mhcExportPreview = 1)

    expect_null(result$mhcExportTables())
    guidanceHtml <- i148Html(output$mhcExportGuidance)
    expect_match(guidanceHtml, "not in the loaded pedigree", fixed = TRUE)
    expect_match(guidanceHtml, "2 animal", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's MHC export confirm sequence sets mhcExportConfirmed; a new preview resets it", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148FullPed)), {
    result <- session$getReturned()
    i148Upload(session)
    session$setInputs(mhcExportPreview = 1)
    session$setInputs(mhcConfirmExport = 1)
    session$setInputs(mhcConfirmExportOk = 1)
    expect_true(result$mhcExportConfirmed())

    session$setInputs(mhcExportPreview = 2)
    expect_false(result$mhcExportConfirmed())
  })
})

test_that("modMarkerGenetics's three MHC downloads write the previewed, de-identified artifacts", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148FullPed)), {
    i148Upload(session)
    session$setInputs(mhcExportPreview = 1)
    session$setInputs(mhcConfirmExport = 1)
    session$setInputs(mhcConfirmExportOk = 1)

    summaryCsv <- read.csv(output$downloadMhcSummary,
                           stringsAsFactors = FALSE)
    expect_identical(nrow(summaryCsv), 33L)
    expect_identical(summaryCsv$haplotype, i148ExpectedSummary$haplotype)

    carriersCsv <- read.csv(output$downloadMhcCarriers,
                            stringsAsFactors = FALSE)
    expect_identical(nrow(carriersCsv), 32L)
    expect_false(any(carriersCsv$id %in% i148MhcIds))

    manifestCsv <- read.csv(output$downloadMhcManifest,
                            stringsAsFactors = FALSE)
    expect_identical(nrow(manifestCsv), 1L)
    expect_identical(as.integer(manifestCsv$denominator), 60L)
    expect_false(any(unlist(manifestCsv) %in% i148MhcIds))
  })
})

test_that("modMarkerGeneticsServer's @return documents every reactive it returns", {
  rdPath <- testthat::test_path("..", "..", "man",
                                "modMarkerGeneticsServer.Rd")
  skip_if(!file.exists(rdPath), "man/*.Rd not available (installed package)")
  skip_if_not_installed("shiny")

  rd <- tools::parse_Rd(rdPath)
  tags <- vapply(rd, function(x) attr(x, "Rd_tag"), character(1L))
  valueSection <- rd[[which(tags == "\\value")]]
  codeTerms <- function(x) {
    if (!is.list(x)) {
      return(character(0L))
    }
    if (identical(attr(x, "Rd_tag"), "\\code")) {
      return(paste(unlist(x), collapse = ""))
    }
    unlist(lapply(x, codeTerms))
  }
  documented <- codeTerms(valueSection)

  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(NULL)), {
    returned <- names(session$getReturned())
    undocumented <- setdiff(returned, documented)
    expect_identical(undocumented, character(0L),
                     info = paste(undocumented, collapse = ", "))
  })
})

## ---------------------------------------------------------------------
## RED (S709, BACKLOG Up Next): an uncaught error inside an export-preview
## observeEvent() ends the user's Shiny session (Learning 758). Three
## reachable crash paths exist: (1) the sequence export preview calls
## obfuscateGenotypeMatrix()/obfuscateGenomicROH(), which stop() on a
## genotype id absent from the pedigree's alias map; (2) every preview
## observer re-throws an uploaded file's validation error through
## req(<validating reactive>()); (3) req(pedigree()) re-throws an upstream
## pedigree error (every OTHER pedigree read in this module already goes
## through safeRead()). The fix ports the MHC tab's owner-ratified Dragon 5
## pattern (S708): pre-check missing ids, build nothing, and say why in the
## tab's export guidance; and reads every upstream reactive error-safely
## inside the three observers. The LD-block tab's own missing-id path is
## structurally unreachable (markerLdBlock() subsets its matrix to
## founderIds drawn from the same pedigree -- R/markerLdBlock.R:236), so it
## gets the error-defusal only, no dead pre-check (owner-ratified S709).
## Learning 758 refinement (S709 probe): shiny::testServer() swallows the
## observer error at setInputs() time but DESTROYS the module session, so
## any later reactive read errors with "module session has been destroyed"
## -- the blocks below therefore pin session survival directly, plus the
## guidance text.

s709PartialRohPed <- i152RohPed[i152RohPed$id != "I3", ]

s709MalformedGenotypePath <- tempfile(fileext = ".csv")
write.csv(data.frame(id = "I1", locus = "L1", allele1 = "A",
                     stringsAsFactors = FALSE),
          s709MalformedGenotypePath, row.names = FALSE)

test_that("modMarkerGenetics's sequence export preview blocks, says why, and survives when genotype animals are absent from the pedigree", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(s709PartialRohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    session$setInputs(sequenceExportPreview = 1)

    ## Session survival: on the unfixed code, obfuscateGenotypeMatrix()'s
    ## stop() destroys the module session and every read below errors.
    expect_null(result$sequenceExportGenotypeMatrix())
    expect_null(result$sequenceExportRohTable())
    expect_null(result$sequenceExportManifest())
    guidanceHtml <- i148Html(output$sequenceExportGuidance)
    expect_match(guidanceHtml, "not in the loaded pedigree", fixed = TRUE)
    expect_match(guidanceHtml, "1 animal", fixed = TRUE)
    expect_match(guidanceHtml, "export was not generated", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's sequence export preview survives a malformed genotype upload and says the files could not be processed", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    session$setInputs(genotypeFile = list(
      name = "malformed_genotype.csv", datapath = s709MalformedGenotypePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    session$setInputs(sequenceExportPreview = 1)

    expect_null(result$sequenceExportGenotypeMatrix())
    guidanceHtml <- i148Html(output$sequenceExportGuidance)
    expect_match(guidanceHtml, "could not be processed", fixed = TRUE)
    expect_match(guidanceHtml, "no export preview", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's sequence export preview survives an erroring pedigree reactive", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(stop("pedigree not ready"))), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    session$setInputs(sequenceExportPreview = 1)

    expect_null(result$sequenceExportGenotypeMatrix())
    guidanceHtml <- i148Html(output$sequenceExportGuidance)
    expect_match(guidanceHtml, "Load a pedigree", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's LD block export preview survives a malformed linkage upload and says the files could not be processed", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i153FoundersPed)), {
    result <- session$getReturned()
    session$setInputs(linkageGenotypeFile = list(
      name = "malformed_genotype.csv", datapath = s709MalformedGenotypePath
    ))
    session$setInputs(locusMetadataFile = list(
      name = "example_locus_metadata.csv", datapath = i153LocusMetadataFilePath
    ))
    session$setInputs(ldBlockExportPreview = 1)

    expect_null(result$ldBlockExportTable())
    guidanceHtml <- i148Html(output$ldBlockExportGuidance)
    expect_match(guidanceHtml, "could not be processed", fixed = TRUE)
    expect_match(guidanceHtml, "no export preview", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's MHC export preview survives a malformed MHC upload and says the file could not be processed", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(NULL),
                pedigree = shiny::reactive(i148FullPed)), {
    result <- session$getReturned()
    i148Upload(session, path = i148MalformedFilePath)
    session$setInputs(mhcExportPreview = 1)

    expect_null(result$mhcExportTables())
    guidanceHtml <- i148Html(output$mhcExportGuidance)
    expect_match(guidanceHtml, "could not be processed", fixed = TRUE)
    expect_match(guidanceHtml, "no export preview", fixed = TRUE)
  })
})

## Existing-state guard (passes by design on unfixed source): a valid
## upload with a fully-covering pedigree must never show the new blocked
## states, and the preview must still build -- pins that the pre-check and
## the error-defusal cannot false-positive on the happy path.
test_that("modMarkerGenetics's sequence export preview still builds, with no blocked-state guidance, on valid input", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    session$setInputs(sequenceExportPreview = 1)

    expect_false(is.null(result$sequenceExportGenotypeMatrix()))
    guidanceHtml <- i148Html(output$sequenceExportGuidance)
    expect_match(guidanceHtml, "confirm the export", fixed = TRUE)
    expect_false(grepl("not in the loaded pedigree", guidanceHtml,
                       fixed = TRUE))
    expect_false(grepl("could not be processed", guidanceHtml,
                       fixed = TRUE))
  })
})

## RED (S1010, BACKLOG.md:190): Generate Preview does nothing when every
## animal has at least one missing allele. The observer's
## req(gmat, rohTable, ped) runs shiny::isTruthy() on the character genotype
## matrix, and isTruthy() drops every row that holds an NA before it asks
## whether anything is left. Since S977 a missing allele is NA, so a matrix
## in which no animal's row is complete is "not ready": the observer exits
## with no preview and no message. i152RohGenotype leaves out ONE row for
## ONE animal (I2's L3), so I1 and I3 keep complete matrix rows and no older
## test reached the condition. These fixtures write a missing allele the way
## the bundled example_sequence_genotypes.csv does, as the text NA: one per
## animal (4 NA cells with I2's absent L3), and every allele (all 27 cells).

s1010WriteGenotype <- function(genotype) {
  path <- tempfile(fileext = ".csv")
  write.csv(genotype, path, row.names = FALSE)
  path
}

s1010OnePerAnimal <- i152RohGenotype
s1010OnePerAnimal$allele2[
  s1010OnePerAnimal$id == "I1" & s1010OnePerAnimal$locus == "L9"] <- "NA"
s1010OnePerAnimal$allele2[
  s1010OnePerAnimal$id == "I2" & s1010OnePerAnimal$locus == "L1"] <- "NA"
s1010OnePerAnimal$allele2[
  s1010OnePerAnimal$id == "I3" & s1010OnePerAnimal$locus == "L5"] <- "NA"
s1010OnePerAnimalPath <- s1010WriteGenotype(s1010OnePerAnimal)

s1010AllMissing <- i152RohGenotype
s1010AllMissing$allele1 <- "NA"
s1010AllMissing$allele2 <- "NA"
s1010AllMissingPath <- s1010WriteGenotype(s1010AllMissing)

## A header row and no animals (a 0 x 0 matrix).
s1010HeaderOnlyPath <- s1010WriteGenotype(i152RohGenotype[0L, ])

test_that("modMarkerGenetics's sequence export preview builds when every animal has a missing allele", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "s1010_one_missing_allele_each.csv",
      datapath = s1010OnePerAnimalPath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)

    ## The fixture reaches the condition: no animal's row is complete.
    expect_equal(unname(apply(genotypeMatrixR(), 1L, anyNA)), rep(TRUE, 3L))

    session$setInputs(sequenceExportPreview = 1)

    exportedMatrix <- result$sequenceExportGenotypeMatrix()
    expect_equal(dim(exportedMatrix), c(3L, 9L))
    expect_length(rownames(exportedMatrix), 3L)
    expect_false(any(grepl("^I[1-3]$", rownames(exportedMatrix))))
    ## De-identification changes ids only; every cell, missing or not, stays.
    expect_equal(sum(is.na(exportedMatrix)), 4L)

    exportedRoh <- result$sequenceExportRohTable()
    expect_s3_class(exportedRoh, "data.frame")
    expect_false(any(grepl("^I[1-3]$", exportedRoh$id)))

    manifest <- result$sequenceExportManifest()
    expect_equal(manifest$nIndividuals, 3L)
    expect_equal(manifest$nLoci, 9L)
  })
})

test_that("modMarkerGenetics's sequence export preview names the animals absent from the pedigree when every animal has a missing allele", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(s709PartialRohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "s1010_one_missing_allele_each.csv",
      datapath = s1010OnePerAnimalPath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    session$setInputs(sequenceExportPreview = 1)

    expect_null(result$sequenceExportGenotypeMatrix())
    expect_null(result$sequenceExportRohTable())
    expect_null(result$sequenceExportManifest())
    guidanceHtml <- i148Html(output$sequenceExportGuidance)
    expect_match(guidanceHtml, "not in the loaded pedigree", fixed = TRUE)
    expect_match(guidanceHtml, "1 animal", fixed = TRUE)
    expect_match(guidanceHtml, "export was not generated", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's sequence export preview builds when every allele in the file is missing", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "s1010_all_alleles_missing.csv",
      datapath = s1010AllMissingPath
    )))
    session$setInputs(locusMetadataFile = list(
      name = "i152_roh_locus_metadata.csv",
      datapath = i152RohLocusMetadataFilePath
    ))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)

    ## The fixture reaches the condition: every cell is missing.
    expect_true(all(is.na(genotypeMatrixR())))

    session$setInputs(sequenceExportPreview = 1)

    exportedMatrix <- result$sequenceExportGenotypeMatrix()
    expect_equal(dim(exportedMatrix), c(3L, 9L))
    expect_equal(sum(is.na(exportedMatrix)), 27L)

    exportedRoh <- result$sequenceExportRohTable()
    expect_s3_class(exportedRoh, "data.frame")
    expect_equal(nrow(exportedRoh), 3L)
    expect_equal(result$sequenceExportManifest()$nIndividuals, 3L)
  })
})

## Kept behavior (owner ruled, S1010): a genotype file with a header row and
## no animals gives a 0 x 0 matrix. The old req() exited quietly for it
## (isTruthy() of an empty matrix is FALSE), so the explicit NULL test must
## not start building an empty preview that could be confirmed and
## downloaded.
test_that("modMarkerGenetics's sequence export preview stays blank for a genotype file with no animals", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    ## computeGenomicROH() warns about every locus an empty matrix lacks.
    suppressWarnings({
      session$setInputs(genotypeFile = list(
        name = "s1010_header_only.csv", datapath = s1010HeaderOnlyPath
      ))
      session$setInputs(locusMetadataFile = list(
        name = "i152_roh_locus_metadata.csv",
        datapath = i152RohLocusMetadataFilePath
      ))
      session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
    })

    ## The fixture reaches the condition: a matrix with no cells.
    expect_equal(dim(genotypeMatrixR()), c(0L, 0L))

    suppressWarnings(session$setInputs(sequenceExportPreview = 1))

    expect_null(result$sequenceExportGenotypeMatrix())
    expect_null(result$sequenceExportRohTable())
    expect_null(result$sequenceExportManifest())
  })
})

## Kept behavior (found by a mutation run, S1010): a genotype file with no
## locus file gives no F_ROH table, so the preview has nothing to
## de-identify and exits quietly, as the old req(rohTable) did. Passes before
## and after the fix.
test_that("modMarkerGenetics's sequence export preview stays blank when a genotype file is loaded but no locus file", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(i152RohPed)), {
    result <- session$getReturned()
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i152_roh_genotype.csv", datapath = i152RohGenotypeFilePath
    )))
    session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)

    ## The fixture reaches the condition: a matrix, but no F_ROH table.
    expect_true(is.matrix(genotypeMatrixR()))
    expect_null(sequenceRohTable())

    session$setInputs(sequenceExportPreview = 1)

    expect_null(result$sequenceExportGenotypeMatrix())
    expect_null(result$sequenceExportRohTable())
    expect_null(result$sequenceExportManifest())
  })
})

## RED (S948, BACKLOG.md:57): the Candidate Parent Assignment tab says why it
## is blank when the pedigree has no "fromCenter" column. getPotentialParents()
## returns NULL without that column, so no candidate is ever found; the
## Potential Parents tab already says so (found S944 in the real app: the
## Candidate tab showed "No data available in table" with no reason). The
## notice is the shared fromCenterNotice() sentence, in a slot of its own
## inside the Candidate tab. It reads the pedigree only, so it shows whether
## or not a genotype file has been loaded. The other blank cases (nothing
## flagged, no eligible candidate) are not covered; the owner chose the
## missing-column notice only.

noticePedNoColumn <- data.frame(
  id = c("P", "C", "U"), sire = c(NA, NA, NA), dam = c(NA, "P", NA),
  stringsAsFactors = FALSE
)
noticePedWithColumn <- cbind(noticePedNoColumn, fromCenter = c(TRUE, TRUE, TRUE))
noticeSentence <- paste0(
  "This dataset has no colony-origin ('fromCenter') field, so ",
  "potential parents cannot be identified."
)
## The rendered HTML may break the sentence across lines (htmltools indents
## separate children); a browser shows the same words, so compare the text
## with its whitespace collapsed.
noticeText <- function(x) gsub("\\s+", " ", i148Html(x))

test_that("modMarkerGeneticsUI puts the candidate notice inside the Candidate Parent Assignment tab, above its table, and in no other tab", {
  ui_html <- as.character(modMarkerGeneticsUI("test"))
  panes <- strsplit(ui_html, '<div class="tab-pane', fixed = TRUE)[[1L]][-1L]
  paneNames <- sub('data-value="([^"]+)"', "\\1",
                   regmatches(panes, regexpr('data-value="[^"]+"', panes)))
  names(panes) <- paneNames

  expect_true("Candidate Parent Assignment" %in% paneNames)
  candidatePane <- panes[["Candidate Parent Assignment"]]
  noticeAt <- regexpr("test-candidateNotice", candidatePane, fixed = TRUE)
  tableAt <- regexpr("test-candidateAssignmentTable", candidatePane,
                     fixed = TRUE)
  expect_true(noticeAt > 0L)
  expect_true(tableAt > 0L)
  expect_true(noticeAt < tableAt)
  for (other in setdiff(paneNames, "Candidate Parent Assignment")) {
    expect_false(grepl("candidateNotice", panes[[other]], fixed = TRUE),
                 info = other)
  }
})

test_that("modMarkerGenetics's candidate notice says there is no fromCenter field when the pedigree has no such column and a genotype file is loaded", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(noticePedNoColumn)), {
    session$setInputs(genotypeFile = list(
      name = "markerGenotype.csv", datapath = genotypeFilePath
    ))
    noticeHtml <- noticeText(output$candidateNotice)

    expect_true(grepl(noticeSentence, noticeHtml, fixed = TRUE))
    expect_true(grepl('class="alert alert-warning"', noticeHtml, fixed = TRUE))
  })
})

test_that("modMarkerGenetics's candidate notice shows before any genotype file is loaded, because it reads the pedigree only", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(noticePedNoColumn)), {
    expect_true(grepl(noticeSentence, noticeText(output$candidateNotice),
                      fixed = TRUE))
  })
})

test_that("modMarkerGenetics's candidate notice is empty when the pedigree has a fromCenter column", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(noticePedWithColumn)), {
    session$setInputs(genotypeFile = list(
      name = "markerGenotype.csv", datapath = genotypeFilePath
    ))

    expect_null(output$candidateNotice)
  })
})

noticeNotAPedigree <- list(
  "NULL" = shiny::reactive(NULL),
  "not a data frame" = shiny::reactive("no pedigree yet"),
  "a data frame with no rows" = shiny::reactive(noticePedNoColumn[0L, ]),
  "an error" = shiny::reactive(stop("pedigree not ready"))
)
for (noticeCase in names(noticeNotAPedigree)) {
  local({
    caseName <- noticeCase
    caseReactive <- noticeNotAPedigree[[noticeCase]]
    test_that(paste0("modMarkerGenetics's candidate notice is empty, and does not fail, when the pedigree is ",
                     caseName), {
      skip_if_not_installed("shiny")
      shiny::testServer(modMarkerGeneticsServer,
        args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                    pedigree = caseReactive), {
        expect_null(output$candidateNotice)
      })
    })
  })
}

test_that("modMarkerGenetics's candidate notice follows the pedigree: it goes when the pedigree gains the column and returns when it loses it", {
  skip_if_not_installed("shiny")
  pedRv <- shiny::reactiveVal(noticePedNoColumn)
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = pedRv), {
    expect_true(grepl(noticeSentence, noticeText(output$candidateNotice),
                      fixed = TRUE))

    pedRv(noticePedWithColumn)
    session$flushReact()
    expect_null(output$candidateNotice)

    pedRv(noticePedNoColumn)
    session$flushReact()
    expect_true(grepl(noticeSentence, noticeText(output$candidateNotice),
                      fixed = TRUE))
  })
})

test_that("modMarkerGenetics's candidate notice takes its sentence from fromCenterNotice(), so the two tabs cannot drift", {
  skip_if_not_installed("shiny")
  ## A stand-in whose text differs from the real sentence: if the module wrote
  ## the sentence itself, the stand-in would not appear.
  testthat::local_mocked_bindings(
    fromCenterNotice = function() shiny::div("STAND-IN SENTENCE"),
    .package = "nprcgenekeepr"
  )
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(noticePedNoColumn)), {
    noticeHtml <- noticeText(output$candidateNotice)

    expect_true(grepl("STAND-IN SENTENCE", noticeHtml, fixed = TRUE))
    expect_false(grepl("colony-origin", noticeHtml, fixed = TRUE))
  })
})

## RED (S978; BACKLOG.md:139, S976 audit finding 2, the owner's S976 ruling
## "warn and show a notice"): when the locus file lists loci (with a chromosome
## and a position) that the genotype file does not hold, every animal's F_ROH
## is divided by a shorter genome length than the locus file describes, and the
## tab said nothing. The Genomic ROH tab now shows a notice above its table
## naming how many such loci there are and which; every number stays (the
## function's own warning is pinned in test_computeGenomicROH.R). The LD Block
## table gets no notice (the owner's S978 pre-RED answer: F_ROH only).
##
## Fixture: the i152Roh* files above (9 loci, 3 animals, two chromosomes),
## with L8 and L9 (or L9 alone) left out of the genotype file. With L9 absent
## the genome length is 2,000,000 + 400,000 = 2,400,000 (it was 2,000,000 +
## 900,000 = 2,900,000); at minSnp 3 and minBp 1e6 I1's one segment is
## 1,100,000 (11/24), I2 has none (0), and I3's is 2,000,000 (20/24).

i978GenotypeWithout <- function(loci) {
  path <- tempfile(fileext = ".csv")
  write.csv(i152RohGenotype[!i152RohGenotype$locus %in% loci, ], path,
            row.names = FALSE)
  path
}
i978LacksL8L9Path <- i978GenotypeWithout(c("L8", "L9"))
i978LacksL9Path <- i978GenotypeWithout("L9")

## A tenth locus with a chromosome but no position ("partial" coverage) that
## the genotype file does not hold.
i978PartialLocusMetadata <- rbind(
  i152RohLocusMetadata,
  data.frame(locus = "L10", chrom = "2", pos = NA_real_,
             stringsAsFactors = FALSE)
)
i978PartialLocusMetadataPath <- tempfile(fileext = ".csv")
write.csv(i978PartialLocusMetadata, i978PartialLocusMetadataPath,
          row.names = FALSE)

## No allele columns at all: the upload fails validation.
i978BadGenotypePath <- tempfile(fileext = ".csv")
write.csv(data.frame(foo = 1L:2L, bar = 3L:4L), i978BadGenotypePath,
          row.names = FALSE)

## No locus column at all: the locus file fails validation.
i978BadLocusPath <- tempfile(fileext = ".csv")
write.csv(data.frame(foo = 1L:2L, bar = 3L:4L), i978BadLocusPath,
          row.names = FALSE)

## 14 loci in the locus file (one chromosome), 3 animals typed at the first 2
## only: 12 loci the genotype file lacks, more than the 10 the notice names.
i978FourteenLocusMetadata <- data.frame(
  locus = sprintf("L%02d", 1L:14L),
  chrom = rep("1", 14L),
  pos = seq(0, by = 100000, length.out = 14L),
  stringsAsFactors = FALSE
)
i978FourteenLocusMetadataPath <- tempfile(fileext = ".csv")
write.csv(i978FourteenLocusMetadata, i978FourteenLocusMetadataPath,
          row.names = FALSE)
i978TwoLocusGenotypePath <- tempfile(fileext = ".csv")
write.csv(
  data.frame(
    id = rep(c("I1", "I2", "I3"), each = 2L),
    locus = rep(c("L01", "L02"), 3L),
    allele1 = rep("A", 6L), allele2 = rep("A", 6L),
    stringsAsFactors = FALSE
  ),
  i978TwoLocusGenotypePath, row.names = FALSE
)

## Under testServer() the table's output observer runs on every upload, so
## computeGenomicROH()'s warning for a missing locus is raised by the
## setInputs() of the second file, not by a later read of the table; `quiet`
## says whether to hush it. The genotype upload is always hushed (I3 is
## homozygous everywhere, see the fixture note above).
i978Upload <- function(session, genotypePath = NULL, locusPath = NULL,
                       quiet = TRUE) {
  hush <- if (quiet) suppressWarnings else identity
  if (!is.null(genotypePath)) {
    suppressWarnings(session$setInputs(genotypeFile = list(
      name = "i978_genotype.csv", datapath = genotypePath
    )))
  }
  if (!is.null(locusPath)) {
    hush(session$setInputs(locusMetadataFile = list(
      name = "i978_locus_metadata.csv", datapath = locusPath
    )))
  }
}

## The notice's text, or "ERROR: <message>": a missing or failing output must
## fail an expectation (RED), not stop the file.
i978Notice <- function(output) {
  tryCatch(trimws(noticeText(output$sequenceRohNotice)),
           error = function(e) paste("ERROR:", conditionMessage(e)))
}

test_that("modMarkerGeneticsUI puts the F_ROH notice inside the Genomic ROH tab, above its table, and in no other tab", {
  ui_html <- as.character(modMarkerGeneticsUI("test"))
  panes <- strsplit(ui_html, '<div class="tab-pane', fixed = TRUE)[[1L]][-1L]
  paneNames <- sub('data-value="([^"]+)"', "\\1",
                   regmatches(panes, regexpr('data-value="[^"]+"', panes)))
  names(panes) <- paneNames

  expect_true("Genomic ROH (F_ROH)" %in% paneNames)
  rohPane <- panes[["Genomic ROH (F_ROH)"]]
  noticeAt <- regexpr("test-sequenceRohNotice", rohPane, fixed = TRUE)
  tableAt <- regexpr("test-sequenceRohTable", rohPane, fixed = TRUE)
  expect_true(noticeAt > 0L)
  expect_true(tableAt > 0L)
  expect_true(noticeAt < tableAt)
  for (other in setdiff(paneNames, "Genomic ROH (F_ROH)")) {
    expect_false(grepl("sequenceRohNotice", panes[[other]], fixed = TRUE),
                 info = other)
  }
})

test_that("modMarkerGenetics's F_ROH notice says how many locus-file loci are not in the genotype file and names them", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, i978LacksL8L9Path, i152RohLocusMetadataFilePath)
    notice <- i978Notice(output)

    expect_match(notice, "alert-warning", fixed = TRUE)
    expect_match(notice, "2 loci", fixed = TRUE)
    expect_match(notice, "L8, L9", fixed = TRUE)
    expect_match(notice, "file are not in the genotype file", fixed = TRUE)
    expect_match(notice, "calculated without them", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's F_ROH notice says '1 locus', not '1 loci', for one missing locus", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, i978LacksL9Path, i152RohLocusMetadataFilePath)
    notice <- i978Notice(output)

    expect_match(notice, "1 locus", fixed = TRUE)
    expect_false(grepl("1 loci", notice, fixed = TRUE))
    expect_match(notice, "L9", fixed = TRUE)
    expect_match(notice, "file is not in the genotype file", fixed = TRUE)
    expect_match(notice, "calculated without it", fixed = TRUE)
  })
})

test_that("modMarkerGenetics's F_ROH table keeps its hand-checked numbers when a locus is missing, and the function's warning still reaches the console", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    i978Upload(session, genotypePath = i978LacksL9Path)
    seen <- character(0L)
    tbl <- withCallingHandlers({
      i978Upload(session, locusPath = i152RohLocusMetadataFilePath,
                 quiet = FALSE)
      session$setInputs(rohMinSnp = 3, rohMinBp = 1000000)
      result$sequenceRohTable()
    }, warning = function(w) {
      seen <<- c(seen, conditionMessage(w))
      invokeRestart("muffleWarning")
    })

    expect_true(any(grepl("not columns of genotypeMatrix", seen, fixed = TRUE)))
    byId <- function(col) stats::setNames(tbl[[col]], tbl$id)
    expect_equal(byId("totalRohLength")[["I1"]], 1100000)
    expect_equal(byId("fRoh")[["I1"]], 11 / 24, tolerance = 1e-6)
    expect_equal(byId("nSegments")[["I2"]], 0L)
    expect_equal(byId("fRoh")[["I2"]], 0, tolerance = 1e-6)
    expect_equal(byId("totalRohLength")[["I3"]], 2000000)
    expect_equal(byId("fRoh")[["I3"]], 20 / 24, tolerance = 1e-6)
  })
})

test_that("modMarkerGenetics's F_ROH notice is empty when the genotype file holds every locus of the locus file", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, i152RohGenotypeFilePath, i152RohLocusMetadataFilePath)

    expect_equal(i978Notice(output), "")
  })
})

test_that("modMarkerGenetics's F_ROH notice does not count a locus-file locus that has no position", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, i152RohGenotypeFilePath, i978PartialLocusMetadataPath)

    expect_equal(i978Notice(output), "")
  })
})

test_that("modMarkerGenetics's F_ROH notice is empty, and nothing fails, while a file is missing or the genotype upload is invalid", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    expect_equal(i978Notice(output), "")
  })
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, genotypePath = i978LacksL9Path)
    expect_equal(i978Notice(output), "")
  })
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, locusPath = i152RohLocusMetadataFilePath)
    expect_equal(i978Notice(output), "")
  })
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, i978BadGenotypePath, i152RohLocusMetadataFilePath)
    expect_equal(i978Notice(output), "")
  })
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, i152RohGenotypeFilePath, i978BadLocusPath)
    expect_equal(i978Notice(output), "")
  })
})

test_that("modMarkerGenetics's F_ROH notice names the first 10 loci and says how many more when the genotype file lacks 12", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    i978Upload(session, i978TwoLocusGenotypePath,
               i978FourteenLocusMetadataPath)
    notice <- i978Notice(output)

    expect_match(notice, "12 loci", fixed = TRUE)
    expect_match(notice,
                 "(L03, L04, L05, L06, L07, L08, L09, L10, L11, L12, and 2 more)",
                 fixed = TRUE)
    expect_false(grepl("L13", notice, fixed = TRUE))
  })
})

## ---------------------------------------------------------------------
## RED (S999, CB5 of docs/audits/DOCS_AUDIT_PART2_SLICE_6D_RECHECK_2026-10-14.md):
## the returned isReady() is `!is.null(comparison())`, so for a shared
## genotype file the module cannot use (the wrong columns, a row too short to
## read, an empty file) it THROWS instead of answering. The data-ready
## observer has read comparison() through safeRead() since S709; isReady()
## must answer FALSE the same way. comparisonTable() and the on-screen table
## keep surfacing the real error (the comment at the top of
## modMarkerGeneticsServer()), so that stays pinned. Each isReady() read is
## wrapped so a throw shows as a failed expectation carrying the message.

cb5RaggedGenotypePath <- tempfile(fileext = ".csv")
writeLines(c("id,locus,allele1,allele2", "P,L1,A,B", "C,L1,A", "U,L1,B,B"),
           cb5RaggedGenotypePath)
cb5EmptyGenotypePath <- tempfile(fileext = ".csv")
invisible(file.create(cb5EmptyGenotypePath))

cb5Read <- function(f) {
  tryCatch(f(), error = function(e) paste("threw:", conditionMessage(e)))
}

cb5Upload <- function(session, path) {
  session$setInputs(genotypeFile = list(
    name = basename(path), datapath = path
  ))
}

test_that("modMarkerGenetics's isReady is FALSE, not an error, when the genotype file has the wrong columns", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    cb5Upload(session, s709MalformedGenotypePath)
    got <- cb5Read(result$isReady)
    expect_identical(got, FALSE, info = paste("isReady() gave:", got))
  })
})

test_that("modMarkerGenetics's isReady is FALSE, not an error, when the genotype file has a row too short to read or is empty", {
  skip_if_not_installed("shiny")
  paths <- c(ragged = cb5RaggedGenotypePath, empty = cb5EmptyGenotypePath)
  for (kind in names(paths)) {
    path <- paths[[kind]]
    shiny::testServer(modMarkerGeneticsServer,
      args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                  pedigree = shiny::reactive(NULL)), {
      result <- session$getReturned()
      cb5Upload(session, path)
      got <- cb5Read(result$isReady)
      expect_identical(got, FALSE,
                       info = paste(kind, "file, isReady() gave:", got))
    })
  }
})

test_that("modMarkerGenetics still surfaces an unusable genotype file as a real error from comparisonTable()", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    cb5Upload(session, s709MalformedGenotypePath)
    expect_error(result$comparisonTable(), "exactly four columns")
    cb5Upload(session, cb5RaggedGenotypePath)
    expect_error(result$comparisonTable(), "did not have 4 elements")
  })
})

test_that("modMarkerGenetics's isReady goes from FALSE to TRUE when a good genotype file replaces one it cannot read", {
  skip_if_not_installed("shiny")
  shiny::testServer(modMarkerGeneticsServer,
    args = list(kinshipMatrix = shiny::reactive(pedKinshipMatrix),
                pedigree = shiny::reactive(NULL)), {
    result <- session$getReturned()
    cb5Upload(session, cb5RaggedGenotypePath)
    got <- cb5Read(result$isReady)
    expect_identical(got, FALSE, info = paste("isReady() gave:", got))
    cb5Upload(session, genotypeFilePath)
    got <- cb5Read(result$isReady)
    expect_identical(got, TRUE, info = paste("isReady() gave:", got))
    expect_s3_class(result$comparisonTable(), "data.frame")
  })
})
