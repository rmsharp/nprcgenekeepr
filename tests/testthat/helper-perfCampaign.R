## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Inputs and messages shared by the performance and memory campaign's tests
## (docs/planning/performance-memory-campaign-plan.md, section 5): the
## equivalence tests (test_rareAlleleCounts.R, test_geneDropEquivalence.R,
## test_convertRelationshipsEquivalence.R) and the opt-in budget tests
## (test_perfBudget_*.R), test_groupAddAssignEquivalence.R and
## test_founderStatsEquivalence.R and test_diagramSolverEquivalence.R, the
## founder table's allocation counts
## (test_calcFounderContributions_tableOnce.R), the app-memory tests
## (test_kinshipForAnimals.R, test_kinshipForConsumers.R) and
## the measuring tools' tests (test_perfHarness.R, test_perfAppSession.R). The
## frozen copies of today's functions are in helper-perfReference.R.

## The example studbook QC'd as the app does, with the living animals as the
## population, untrimmed (all 3,694 animals): R/modPedigree.R's path, which
## tools/perf/harness.R appAnalysisPed() also takes, but tools/ is not in a
## built package, and these tests must run on every CI platform. Built once,
## on first use.
exampleLivingPed <- local({
  ped <- NULL
  function() {
    if (is.null(ped)) {
      sb <- qcStudbook(nprcgenekeepr::examplePedigree,
                       minSireAge = 2L, minDamAge = 2L,
                       reportChanges = FALSE, reportErrors = FALSE)
      p <- setPopulation(sb, sb$id[isLivingAnimal(sb)])
      p$pedNum <- findPedigreeNumber(p$id, p$sire, p$dam)
      if (!"gen" %in% names(p)) {
        p$gen <- findGeneration(p$id, p$sire, p$dam)
      }
      ped <<- p
    }
    ped
  }
})

## The example studbook as the app trims it for the Genetic Value analysis
## (R/modGeneticValue.R). Built once, on first use.
exampleAnalysisPed <- local({
  ped <- NULL
  function() {
    if (is.null(ped)) {
      ped <<- trimToAnalysisPopulation(exampleLivingPed())
    }
    ped
  }
})

## The example studbook as the app's Summary Statistics sees it, untrimmed,
## with the kinship matrix of the whole pedigree (R/appServer.R
## sharedKinshipMatrix; tools/perf/harness.R exampleLiving() and pedKinship()
## do the same for the relationship-table rows). Built once, on first use.
exampleColony <- local({
  colony <- NULL
  function() {
    if (is.null(colony)) {
      p <- exampleLivingPed()
      colony <<- list(
        ped = p,
        kmat = kinship(p$id, p$sire, p$dam, p$gen, sparse = FALSE)
      )
    }
    colony
  }
})

## The same pedigree as the app holds it after upload, its whole kinship
## matrix and its living animals, for the app-memory tests (Phase 9).
examplePed <- function() exampleLivingPed()
exampleFull <- function() exampleColony()$kmat
exampleLivingIds <- function() {
  ped <- examplePed()
  ped$id[isLivingAnimal(ped)]
}

## tools/ and BACKLOG.md are build-ignored, so the measuring tools' tests skip
## outside the source tree (tools/perf/ is not in a built package).
skipUnlessSourceTree <- function() {
  skip_if_not(file.exists(testthat::test_path("..", "..", "BACKLOG.md")),
              "not the source tree: tools/perf/ is not in a built package")
}

## The relationship table's input for the example's first `n` animals: their
## rows and columns of the whole pedigree's kinship matrix, and the whole
## pedigree (tools/perf/harness.R convertRelationshipsScenario()).
exampleRelationsInput <- function(n) {
  colony <- exampleColony()
  ids <- rownames(colony$kmat)[seq_len(n)]
  list(kmat = colony$kmat[ids, ids], ped = colony$ped)
}

## Group formation as the tutorial sets it up (tools/perf/harness.R
## groupAddAssignScenario(), the ratchet gate perf_groupAddAssign_1000_seconds):
## the living animals with a recorded parent, trimmed to their ancestors (704
## animals), with that pedigree's kinship matrix; the candidates are the
## animals born before 2013 and alive (280). Built once, on first use.
exampleGroupInput <- local({
  input <- NULL
  function() {
    if (is.null(input)) {
      sb <- qcStudbook(nprcgenekeepr::examplePedigree,
                       minSireAge = 2L, minDamAge = 2L,
                       reportChanges = FALSE, reportErrors = FALSE)
      focal <- sb$id[!(is.na(sb$sire) & is.na(sb$dam)) & is.na(sb$exit)]
      ped <- trimPedigree(focal, sb)
      input <<- list(
        ped = ped,
        kmat = kinship(ped$id, ped$sire, ped$dam, ped$gen, sparse = FALSE),
        candidates = ped$id[!is.na(ped$birth) &
                              ped$birth < as.Date("2013-01-01") &
                              is.na(ped$exit)]
      )
    }
    input
  }
})

## The relatives list groupAddAssign() builds with its default settings
## (kinship above 0.015625, female pairs ignored, minimum age 1) and hands to
## fillGroupMembers(): each candidate's relatives among `candidates`.
defaultRelatives <- function(candidates, kmat, ped) {
  addAnimalsWithNoRelative(
    getAnimalsWithHighKinship(filterKinMatrix(candidates, kmat), ped,
                              0.015625, list(character(0L)),
                              list(c("F", "F")), 1.0),
    candidates
  )
}

## The value, error message and warnings of one call, from a fixed seed (1 by
## default): the equivalence tests compare today's function and the new code on
## unusual inputs with it (test_rareAlleleCounts.R has its own one-argument
## outcome()).
outcome <- function(f, args, seed = 1L) {
  warnings <- character()
  withr::with_seed(seed, tryCatch(
    withCallingHandlers(
      list(value = do.call(f, args), warnings = warnings),
      warning = function(w) {
        warnings <<- c(warnings, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) {
      list(error = conditionMessage(e), warnings = warnings)
    }
  ))
}

## A pedigree with its id, sire and dam as factors: the unusual-input tests
## check that each function takes such ids as their text (owner ruling S1083;
## toCharacter() gives the text).
pedIdsAsFactors <- function(ped) {
  for (h in c("id", "sire", "dam")) {
    ped[[h]] <- factor(ped[[h]])
  }
  ped
}

## The same with one factor level set, every animal, for id, sire and dam,
## where pedIdsAsFactors() gives each column the values it holds (S1084).
pedIdsAsSharedFactors <- function(ped) {
  ids <- sort(unique(c(ped$id, ped$sire, ped$dam)))
  for (h in c("id", "sire", "dam")) {
    ped[[h]] <- factor(ped[[h]], levels = ids)
  }
  ped
}

## Genotype codes as integers: pedWithGenotype ships its codes as doubles, and
## the plan's grid runs both.
integerCodes <- function(genotype) {
  genotype$first <- as.integer(genotype$first)
  genotype$second <- as.integer(genotype$second)
  genotype
}

## The load average, for a budget test's failure message: wall-clock limits
## fail under desktop load.
loadAverage <- function() {
  tryCatch(paste(system2("uptime", stdout = TRUE), collapse = " "),
           error = function(e) "unavailable", warning = function(w) {
             "unavailable"
           })
}

## The .solveJointQP() calls makePedigreeMatingLayout() makes for `ped`, as
## lists of their arguments, each answered by the package's own solver. The
## tests that compare positions read their inputs and results from the
## results saved in cleanroom/spec/C instead (savedSolver(), below; Mark's
## rulings C3 and C18), so these calls feed only the tests that need a
## realistic input built from the package's data.
diagramSolverCalls <- function(ped) {
  calls <- list()
  solve <- .solveJointQP
  answer <- function(provisionalPos, matingUnits, duplicates, childEdges,
                     ...) {
    calls[[length(calls) + 1L]] <<- list(provisionalPos, matingUnits,
                                         duplicates, childEdges, ...)
    solve(provisionalPos, matingUnits, duplicates, childEdges, ...)
  }
  testthat::with_mocked_bindings(
    suppressMessages(suppressWarnings(
      makePedigreeMatingLayout(ped, edgeStyle = "direct")
    )),
    .solveJointQP = answer, .package = "nprcgenekeepr"
  )
  calls
}

## The penalty table one .solveJointQP() call multiplies by itself (pmat, one
## row per penalty term): the table it hands to .penaltyCrossprod(). args is
## forced first, so that a call building it (diagramSolverCalls()) does not
## run inside the stand-in.
penaltyMatrixOf <- function(args) {
  force(args)
  handed <- list()
  multiply <- .penaltyCrossprod
  testthat::with_mocked_bindings(
    do.call(.solveJointQP, args),
    .penaltyCrossprod = function(pmat, ...) {
      handed[[length(handed) + 1L]] <<- pmat
      multiply(pmat, ...)
    },
    .package = "nprcgenekeepr"
  )
  stopifnot(length(handed) == 1L)
  handed[[1L]]
}

## The layout solver's results saved by tools/cleanroom/makeAcceptanceData.R
## (today's code at 499280c15, S1138) in cleanroom/spec/C/cases/ and
## expected/solveJointQP.rds: the grid of test_diagramSolverEquivalence.R
## ("grid: <pedigree>, call <i>") and the example as the app trims it
## ("example: the app's trimmed example, call 1"). cleanroom/ is not in the
## built package, so the tests reading them skip without it.
savedSolverDir <- file.path(testthat::test_path("..", ".."), "cleanroom",
                            "spec", "C")

skipUnlessSavedSolver <- function() {
  skip_on_cran()
  skip_if_not(dir.exists(savedSolverDir), "no cleanroom/: not the source tree")
}

## The saved solver cases whose names start with prefix, and their results.
savedSolver <- function(prefix) {
  read <- function(folder) {
    readRDS(file.path(savedSolverDir, folder, "solveJointQP.rds"))
  }
  cases <- read("cases")
  expected <- read("expected")
  keep <- startsWith(names(cases), prefix)
  list(cases = cases[keep], expected = expected[keep])
}

## Expects .solveJointQP() to give each saved case its saved positions, as
## Mark's ruling C18 accepts them: id and gen identical, each x within 1e-4
## raw units, and no warning.
expectSavedPositions <- function(saved) {
  expect_gt(length(saved$cases), 0L)
  for (name in names(saved$cases)) {
    run <- outcome(.solveJointQP, saved$cases[[name]])
    expected <- saved$expected[[name]]
    expect_named(run, c("value", "warnings"), info = name)
    expect_identical(run$warnings, character(0L), info = name)
    expect_identical(run$value[c("id", "gen")], expected[c("id", "gen")],
                     info = name)
    expect_lte(max(abs(run$value$x - expected$x)), 1e-4, label = name)
  }
}
