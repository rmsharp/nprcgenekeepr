## Copyright(c) 2017-2026 R. Mark Sharp
# This file is part of nprcgenekeepr
library(testthat)
qcPed <- nprcgenekeepr::qcPed
gvReport <- reportGV(qcPed, guIter = 20L)
test_that("reportGV forms correct genetic value report", {
  expect_named(gvReport, c(
    "report", "kinship", "gu", "fe", "fg", "fgSE", "neGD", "neSexRatio",
    "neVariance", "maleFounders", "femaleFounders",
    "nMaleFounders", "nFemaleFounders", "total", "nLivingOffspring"
  ))
  expect_named(gvReport$report,
    c(
      "id", "sex", "age", "birth", "exit", "population", "sire", "dam",
      "indivMeanKin", "zScores", "gu", "guSE", "totalOffspring",
      "livingOffspring", "parentage", "flagged", "value", "rank"
    )
  )
  expect_identical(nrow(gvReport$report), nrow(qcPed))
  expect_identical(nrow(gvReport$gu), nrow(qcPed))
  expect_identical(gvReport$nMaleFounders, 20L)
  expect_identical(gvReport$nFemaleFounders, 61L)
})
updateProgress <- function(n = 1L, detail = NULL, value = 0L, reset = FALSE) {
  "stub"
}

gvReport <- reportGV(qcPed, guIter = 20L, updateProgress = updateProgress)
test_that(
  "reportGV forms correct genetic value report with updateProgress defined",
  {
    expect_named(gvReport, c(
      "report", "kinship", "gu", "fe", "fg", "fgSE", "neGD", "neSexRatio",
      "neVariance", "maleFounders", "femaleFounders",
      "nMaleFounders", "nFemaleFounders", "total", "nLivingOffspring"
    ))
    expect_named(gvReport$report,
      c(
        "id", "sex", "age", "birth", "exit", "population", "sire", "dam",
        "indivMeanKin", "zScores", "gu", "guSE", "totalOffspring",
        "livingOffspring", "parentage", "flagged", "value", "rank"
      )
    )
    expect_identical(nrow(gvReport$report), nrow(qcPed))
    expect_identical(nrow(gvReport$gu), nrow(qcPed))
    expect_identical(gvReport$nMaleFounders, 20L)
    expect_identical(gvReport$nFemaleFounders, 61L)
  }
)

# ---------------------------------------------------------------------------
# Issue #118 Slice 1 (E1): reportGV carries gene diversity (GD) as a
# colony-level SCALAR neGD alongside fg, GD = 1 - 1/(2*FG). Like fgSE it is one
# number that rides next to fg -- NOT a per-animal column in $report or $gu. GD
# is over the SAME population as FG (the analysis set), so it is reported beside
# FG, not in the living-breeder Ne block E2/E3 will add. neGD is a deterministic
# function of the bundle's own fg, so the relation holds regardless of the
# gene-drop RNG; fe/fg golden-master values (asserted elsewhere) are unchanged.
# ---------------------------------------------------------------------------
test_that("reportGV carries scalar neGD = 1 - 1/(2*fg) beside fg (issue #118 Slice 1 E1)", {
  gv <- reportGV(qcPed, guIter = 20L)

  expect_true("neGD" %in% names(gv))
  expect_length(gv$neGD, 1L)
  expect_true(is.numeric(gv$neGD))

  ## neGD is exactly the closed-form GD of the bundle's own fg
  expect_equal(gv$neGD, calcGeneDiversity(gv$fg))
  expect_equal(gv$neGD, 1 - 1 / (2 * gv$fg))

  ## a proper diversity proportion on qcPed: finite, strictly inside (0, 1)
  expect_true(is.finite(gv$neGD))
  expect_gt(gv$neGD, 0)
  expect_lt(gv$neGD, 1)

  ## GD is a colony-level scalar like fg -- it must NOT be a per-animal column
  expect_false("neGD" %in% names(gv$report))
  expect_false("neGD" %in% names(gv$gu))
})

# ---------------------------------------------------------------------------
# Issue #118 Slice 2 (E2): reportGV carries the demographic sex-ratio effective
# size (Ne_sr = 4 * Nm * Nf / (Nm + Nf)) as a colony-level SCALAR neSexRatio,
# computed over the CURRENT LIVING BREEDERS in the pedigree -- a DIFFERENT
# population than fg / neGD (which are over the analysis set). Like fgSE / neGD
# it is one number riding beside them, NOT a per-animal column. It is a
# deterministic function of the pedigree's own demographics (no gene drop), so
# it must equal the standalone calcNeSexRatio(ped) on the same pedigree.
# ---------------------------------------------------------------------------
test_that("reportGV carries scalar neSexRatio over living breeders (issue #118 Slice 2 E2)", {
  gv <- reportGV(qcPed, guIter = 20L)

  expect_true("neSexRatio" %in% names(gv))
  expect_length(gv$neSexRatio, 1L)
  expect_true(is.numeric(gv$neSexRatio))

  ## exactly the standalone E2 computed on the same pedigree (living breeders)
  expect_equal(gv$neSexRatio, calcNeSexRatio(qcPed))

  ## a finite, non-negative effective size on qcPed
  expect_true(is.finite(gv$neSexRatio))
  expect_gte(gv$neSexRatio, 0)

  ## Ne_sr is a colony-level scalar -- it must NOT be a per-animal column
  expect_false("neSexRatio" %in% names(gv$report))
  expect_false("neSexRatio" %in% names(gv$gu))
})

# ---------------------------------------------------------------------------
# Issue #118 Slice 3 (E3): reportGV carries the variance effective size
# (Ne_v = (N*kbar - 1)/(kbar - 1 + Vk/kbar), the ratified mean-adjusted
# Crow-Kimura form) as a colony-level SCALAR neVariance, computed over the
# CURRENT LIVING BREEDERS -- the same living-breeder population as neSexRatio
# and a DIFFERENT population than fg / neGD (the analysis set). Like the other
# Ne scalars it is one number riding beside them, NOT a per-animal column, and
# it must equal the standalone calcNeVariance(ped) on the same pedigree.
# ---------------------------------------------------------------------------
test_that("reportGV carries scalar neVariance over living breeders (issue #118 Slice 3 E3)", {
  gv <- reportGV(qcPed, guIter = 20L)

  expect_true("neVariance" %in% names(gv))
  expect_length(gv$neVariance, 1L)
  expect_true(is.numeric(gv$neVariance))

  ## exactly the standalone E3 computed on the same pedigree (living breeders)
  expect_equal(gv$neVariance, calcNeVariance(qcPed))

  ## a finite, positive effective size on qcPed
  expect_true(is.finite(gv$neVariance))
  expect_gt(gv$neVariance, 0)

  ## Ne_v is a colony-level scalar -- it must NOT be a per-animal column
  expect_false("neVariance" %in% names(gv$report))
  expect_false("neVariance" %in% names(gv$gu))
})

# ---------------------------------------------------------------------------
# Issue #9 Slice 2: animals missing exactly one parent receive a peer-cohort
# mean-kinship floor (+ sexMean / 2). The expected correction is recomputed
# independently in base R from the uncorrected baseline so the assertion does
# not depend on the implementation. On qcPed all 43 one-unknown animals are
# missing the sire (male cohort), the pedigree has no species column (so the
# breeding-age cutoff is the default 2, not rhesus 4), and the strict cohort is
# never empty -- the fallback does not fire (plan section 8-A/E).
# ---------------------------------------------------------------------------
test_that("reportGV raises one-unknown animals' mean kinship by sexMean/2 (issue #9 Slice 2)", {
  ped <- nprcgenekeepr::qcPed
  probands <- as.character(ped$id) # population defaults to all animals
  mk0 <- meanKinship(
    nprcgenekeepr:::filterKinMatrix(
      probands, kinship(ped$id, ped$sire, ped$dam, ped$gen)
    )
  )[probands]

  gvr <- reportGV(ped, guIter = 20L)
  imk <- stats::setNames(gvr$report$indivMeanKin, as.character(gvr$report$id))
  imk <- imk[probands] # align to ped order

  isU <- function(x) is.na(x) | nprcgenekeepr:::isGeneratedUnknownId(x)
  sireMiss <- isU(ped$sire)
  damMiss <- isU(ped$dam)
  oneU <- xor(sireMiss, damMiss)
  unchanged <- !oneU
  expect_true(any(oneU)) # guard: the fixture must exercise the path

  ## independent base-R recomputation of the expected one-unknown correction
  dYear <- 365L
  expected <- mk0
  for (i in which(oneU)) {
    bf <- ped$birth[i]
    missingSex <- if (sireMiss[i]) "M" else "F"
    minAge <- 2L # qcPed carries no species column -> default cutoff
    gest <- 210L # getSpeciesGestation(NA) default window
    cand <- ped$sex == missingSex &
      !is.na(ped$birth) & ped$birth <= (bf - dYear * minAge) &
      (is.na(ped$exit) | ped$exit >= (bf - gest)) &
      ped$id != ped$id[i]
    cohort <- as.character(ped$id[cand])
    cohort <- cohort[cohort %in% probands]
    sexMean <- mean(mk0[cohort])
    expected[ped$id[i]] <- min(mk0[ped$id[i]] + sexMean / 2, 1)
  }

  ## one-unknown animals raised to exactly the expected peer-cohort floor
  expect_equal(unname(imk[ped$id[oneU]]), unname(expected[ped$id[oneU]]))
  expect_true(all(imk[ped$id[oneU]] >= mk0[ped$id[oneU]]))
  expect_true(mean(imk[ped$id[oneU]]) > mean(mk0[ped$id[oneU]]))
  ## known and both-unknown animals are untouched
  expect_equal(unname(imk[ped$id[unchanged]]), unname(mk0[ped$id[unchanged]]))
  ## [0,1] invariant preserved
  expect_true(all(imk >= 0))
  expect_true(all(imk <= 1))
})

# ---------------------------------------------------------------------------
# Issue #9 Slice 3: reportGV carries a parentage classification column
# (U-id aware), and on qcPed -- which has no origin column -- every both-unknown
# founder is flagged as noParentage ("Undetermined") so the displayed rank can
# demote them. One-unknown and known animals are not flagged.
# ---------------------------------------------------------------------------
test_that("reportGV classifies parentage and flags both-unknown founders (issue #9 Slice 3)", {
  ped <- nprcgenekeepr::qcPed
  rpt <- reportGV(ped, guIter = 20L)$report
  expect_true("parentage" %in% names(rpt))
  expect_identical(sum(rpt$parentage == "both unknown"), 124L)
  expect_identical(sum(rpt$parentage == "one unknown parent"), 43L)
  expect_identical(sum(rpt$parentage == "known"), 113L)
  ## qcPed has no origin -> all 124 both-unknown founders become Undetermined
  expect_true(all(rpt$value[rpt$parentage == "both unknown"] == "Undetermined"))
  ## known and one-unknown animals are not flagged as no-parentage
  expect_true(all(rpt$value[rpt$parentage != "both unknown"] != "Undetermined"))
})

# ---------------------------------------------------------------------------
# Issue #127: reportGV surfaces correctUnknownParentMeanKinship()'s previously
# silently-dropped `flagged` list as a boolean `flagged` report column -- TRUE
# for a one-unknown-parent animal left uncorrected for lack of an eligible
# breeding-age peer cohort, FALSE otherwise. flagPed (plan
# docs/planning/issue127-surface-uncorrected-kinship-flag-plan.md Sec 4.2) is a
# hand-verified 14-row fixture that survives reportGV()'s FULL pipeline
# (calcFEFG / calcFounderContributions need an explicit U-id row and a founder
# pool >= ~9, not a bare NA parent or a too-small pedigree -- see
# PROJECT_LEARNINGS.md Learning 401) and produces exactly one flagged animal:
# Q1 (sire U0003 unknown, dam known), whose only candidate male peers (M1/M2)
# are not 2+ years older than her.
# ---------------------------------------------------------------------------
makeFlagTestPed <- function() {
  flagPed <- data.frame(
    id    = c("U0001", "U0002", "M1", "F1", "M2", "F2", "P1", "O1", "O2", "O3",
              "too_young_male", "dam_known", "U0003", "Q1"),
    sire  = c(NA, NA, NA, NA, NA, NA, "U0001", "M1", "M2", "M1",
              NA, NA, NA, "U0003"),
    dam   = c(NA, NA, NA, NA, NA, NA, "U0002", "F1", "F2", "F2",
              NA, NA, NA, "dam_known"),
    sex   = c("M", "F", "M", "F", "M", "F", "M", "F", "M", "F",
              "M", "F", "M", "F"),
    origin = c(NA, NA, NA, NA, "CHINA", "CHINA", NA, NA, NA, NA,
               NA, NA, NA, NA),
    birth = as.Date(c(
      "2000-01-01", "2000-01-01", "2000-01-01", "2000-01-01",
      "2000-01-01", "2000-01-01", NA, "2010-01-01", "2010-01-01", "2010-01-01",
      "2009-06-01", "1995-01-01", NA, "2000-06-01"
    )),
    stringsAsFactors = FALSE
  )
  flagPed$gen <- findGeneration(flagPed$id, flagPed$sire, flagPed$dam)
  flagPed
}

test_that("reportGV surfaces a boolean flagged column for uncorrected one-unknown animals (issue #127)", {
  flagPed <- makeFlagTestPed()
  gv <- reportGV(flagPed, guIter = 5L)

  expect_true("flagged" %in% names(gv$report))
  expect_true(is.logical(gv$report$flagged))

  flg <- stats::setNames(gv$report$flagged, as.character(gv$report$id))
  expect_true(flg[["Q1"]])
  expect_false(any(flg[names(flg) != "Q1"]))
})

# ---------------------------------------------------------------------------
# Issue #73 Part 2 Slice 1: reportGV threads the user-configurable species
# overrides (breedingTable / gestationTable / breedingAgeDefault /
# gestationDefault) down to the unknown-parent mean-kinship correction. Each
# expected correction is recomputed independently in base R from the uncorrected
# baseline. On qcPed all 43 one-unknown animals are missing the sire (male
# cohort) and there is no species column, so the *Default params drive the
# cutoff/window directly; the *Table params bite only when a species column is
# present (so those two tests add species = "RHESUS").
# ---------------------------------------------------------------------------

# Independent base-R recomputation of the one-unknown correction at a given
# breeding-age cutoff (years) and gestation window (days).
recomputeCorrection <- function(ped, mk0, probands, minAgeYears, gestDays) {
  dYear <- 365L
  isU <- function(x) is.na(x) | nprcgenekeepr:::isGeneratedUnknownId(x)
  sireMiss <- isU(ped$sire)
  oneU <- xor(sireMiss, isU(ped$dam))
  expected <- mk0
  for (i in which(oneU)) {
    bf <- ped$birth[i]
    missingSex <- if (sireMiss[i]) "M" else "F"
    cand <- ped$sex == missingSex & !is.na(ped$birth) &
      ped$birth <= (bf - dYear * minAgeYears) &
      (is.na(ped$exit) | ped$exit >= (bf - gestDays)) &
      ped$id != ped$id[i]
    cohort <- as.character(ped$id[cand])
    cohort <- cohort[cohort %in% probands]
    if (length(cohort) == 0L) next
    expected[ped$id[i]] <- min(mk0[ped$id[i]] + mean(mk0[cohort]) / 2, 1)
  }
  expected
}

makeMk0 <- function(ped) {
  probands <- as.character(ped$id)
  meanKinship(nprcgenekeepr:::filterKinMatrix(
    probands, kinship(ped$id, ped$sire, ped$dam, ped$gen)
  ))[probands]
}

alignImk <- function(gvr, probands) {
  stats::setNames(
    gvr$report$indivMeanKin, as.character(gvr$report$id)
  )[probands]
}

test_that("reportGV threads breedingAgeDefault into the correction (#73 Part 2)", {
  ped <- nprcgenekeepr::qcPed
  probands <- as.character(ped$id)
  mk0 <- makeMk0(ped)
  isU <- function(x) is.na(x) | nprcgenekeepr:::isGeneratedUnknownId(x)
  oneU <- xor(isU(ped$sire), isU(ped$dam))
  expect_true(any(oneU))

  over <- reportGV(ped, guIter = 20L, breedingAgeDefault = 4)
  base <- reportGV(ped, guIter = 20L)
  imkOver <- alignImk(over, probands)
  imkBase <- alignImk(base, probands)

  expected <- recomputeCorrection(ped, mk0, probands, 4L, 210L)
  expect_equal(unname(imkOver[ped$id[oneU]]), unname(expected[ped$id[oneU]]))
  ## the override actually changed the result vs the default-2 baseline
  expect_false(isTRUE(all.equal(
    unname(imkOver[ped$id[oneU]]), unname(imkBase[ped$id[oneU]])
  )))
})

test_that("reportGV threads gestationDefault into the correction (#73 Part 2)", {
  ped <- nprcgenekeepr::qcPed
  probands <- as.character(ped$id)
  mk0 <- makeMk0(ped)
  isU <- function(x) is.na(x) | nprcgenekeepr:::isGeneratedUnknownId(x)
  oneU <- xor(isU(ped$sire), isU(ped$dam))

  over <- reportGV(ped, guIter = 20L, gestationDefault = 36500L)
  base <- reportGV(ped, guIter = 20L)
  imkOver <- alignImk(over, probands)
  imkBase <- alignImk(base, probands)

  expected <- recomputeCorrection(ped, mk0, probands, 2L, 36500L)
  expect_equal(unname(imkOver[ped$id[oneU]]), unname(expected[ped$id[oneU]]))
  expect_false(isTRUE(all.equal(
    unname(imkOver[ped$id[oneU]]), unname(imkBase[ped$id[oneU]])
  )))
})

# Issue #125 Slice 1: reportGV threads guCutoff/zScoreCutoff/axisPriority
# straight through to orderReport() with no branching (Dragon R2 -- orderReport
# itself resolves the NULL defaults).
test_that("reportGV threads guCutoff/zScoreCutoff/axisPriority into orderReport (#125 Slice 1)", {
  ped <- nprcgenekeepr::qcPed
  set.seed(1L)
  base <- reportGV(ped, guIter = 20L)
  set.seed(1L)
  over <- reportGV(
    ped, guIter = 20L,
    guCutoff = 0L, zScoreCutoff = 0L, axisPriority = "mk"
  )

  aligned <- merge(
    base$report[, c("id", "value", "rank")],
    over$report[, c("id", "value", "rank")],
    by = "id", suffixes = c(".base", ".over")
  )
  expect_true(
    any(aligned$value.base != aligned$value.over) ||
      any(aligned$rank.base != aligned$rank.over)
  )
})

test_that("reportGV with explicit default cutoffs matches the bare call (backward compat, #125 Slice 1)", {
  ped <- nprcgenekeepr::qcPed
  set.seed(1L)
  base <- reportGV(ped, guIter = 20L)
  set.seed(1L)
  explicit <- reportGV(
    ped, guIter = 20L,
    guCutoff = 10L, zScoreCutoff = 0.25, axisPriority = "gu"
  )
  expect_identical(base$report, explicit$report)
})

test_that("reportGV threads a custom breedingTable into the correction (#73 Part 2)", {
  ped <- nprcgenekeepr::qcPed
  pedSpp <- ped
  pedSpp$species <- "RHESUS"
  probands <- as.character(ped$id)
  mk0 <- makeMk0(ped)
  isU <- function(x) is.na(x) | nprcgenekeepr:::isGeneratedUnknownId(x)
  oneU <- xor(isU(ped$sire), isU(ped$dam))

  ## custom RHESUS male cutoff 2 (vs bundled 4); gestation 210 unchanged
  custom <- data.frame(
    species = "RHESUS", gestation = 210L,
    minMaleBreedingAge = 2.0, minFemaleBreedingAge = 2.0,
    stringsAsFactors = FALSE
  )
  over <- reportGV(pedSpp, guIter = 20L, breedingTable = custom)
  bundled <- reportGV(pedSpp, guIter = 20L) # bundled RHESUS male 4
  imkOver <- alignImk(over, probands)
  imkBundled <- alignImk(bundled, probands)

  ## custom cutoff 2 reproduces the default-2 baseline
  expected <- recomputeCorrection(ped, mk0, probands, 2L, 210L)
  expect_equal(unname(imkOver[ped$id[oneU]]), unname(expected[ped$id[oneU]]))
  ## bundled RHESUS cutoff 4 differs from the custom cutoff 2
  expect_false(isTRUE(all.equal(
    unname(imkOver[ped$id[oneU]]), unname(imkBundled[ped$id[oneU]])
  )))
})

test_that("reportGV threads a custom gestationTable into the correction (#73 Part 2)", {
  ped <- nprcgenekeepr::qcPed
  pedSpp <- ped
  pedSpp$species <- "RHESUS"
  probands <- as.character(ped$id)
  mk0 <- makeMk0(ped)
  isU <- function(x) is.na(x) | nprcgenekeepr:::isGeneratedUnknownId(x)
  oneU <- xor(isU(ped$sire), isU(ped$dam))

  ## fix the cutoff at 2 via a custom breedingTable, vary only the gestation
  ## window: a 10-day window (vs bundled RHESUS 210) excludes more exited peers.
  customAge <- data.frame(
    species = "RHESUS", gestation = 210L,
    minMaleBreedingAge = 2.0, minFemaleBreedingAge = 2.0,
    stringsAsFactors = FALSE
  )
  customGest <- data.frame(
    species = "RHESUS", gestation = 10L, stringsAsFactors = FALSE
  )
  over <- reportGV(pedSpp, guIter = 20L,
                   breedingTable = customAge, gestationTable = customGest)
  base <- reportGV(pedSpp, guIter = 20L, breedingTable = customAge)
  imkOver <- alignImk(over, probands)
  imkBase <- alignImk(base, probands)

  expected <- recomputeCorrection(ped, mk0, probands, 2L, 10L)
  expect_equal(unname(imkOver[ped$id[oneU]]), unname(expected[ped$id[oneU]]))
  expect_false(isTRUE(all.equal(
    unname(imkOver[ped$id[oneU]]), unname(imkBase[ped$id[oneU]])
  )))
})

test_that("reportGV with explicit NULL overrides equals the no-override default (#73 Part 2)", {
  ped <- nprcgenekeepr::qcPed
  a <- reportGV(ped, guIter = 20L)
  b <- reportGV(ped, guIter = 20L, breedingTable = NULL, gestationTable = NULL,
                breedingAgeDefault = NULL, gestationDefault = NULL)
  ## indivMeanKin is deterministic (kinship + correction; no gene-drop random);
  ## explicit-NULL overrides must reproduce today's behavior byte for byte.
  ia <- a$report$indivMeanKin[order(a$report$id)]
  ib <- b$report$indivMeanKin[order(b$report$id)]
  expect_equal(ia, ib)
})

# ---------------------------------------------------------------------------
# Issue #76 (Reading A): reportGV declines to credit genome uniqueness whose
# apparent rarity is an artifact of unknown parentage. Animals whose parentage
# is "both unknown" (U-id aware) AND that lack a recorded origin -- the
# "Undetermined" / noParentage set the displayed rank demotes (issue #9 Slice 3)
# -- have their reported genome uniqueness set to 0 in BOTH the report's gu
# column and the returned $gu element. Imports (both-unknown WITH a recorded
# origin) and all known / one-unknown animals are preserved. calcGU()/calcA()/
# geneDrop() are untouched -- this is a report-layer colony policy.
#
# A fixture WITH an origin column is required to exercise the import-preservation
# branch (qcPed has no origin column). guThresh = 2 so the both-unknown founders
# AND the U-id-parented proband carry strictly positive genome uniqueness on the
# pre-de-inflation code, making the change observable; a fixed seed keeps the
# preserved values deterministic. Only the discriminating properties are asserted
# (== 0 for targets, > 0 for preserved), so the test is robust to RNG / R-version
# differences.
# ---------------------------------------------------------------------------
makeOriginTestPed <- function() {
  ped <- data.frame(
    id = c("U0001", "U0002", "M1", "F1", "M2", "F2", "P1", "O1", "O2", "O3"),
    sire = c(NA, NA, NA, NA, NA, NA, "U0001", "M1", "M2", "M1"),
    dam = c(NA, NA, NA, NA, NA, NA, "U0002", "F1", "F2", "F2"),
    sex = c("M", "F", "M", "F", "M", "F", "M", "F", "M", "F"),
    origin = c(NA, NA, NA, NA, "CHINA", "CHINA", NA, NA, NA, NA),
    stringsAsFactors = FALSE
  )
  ped$gen <- findGeneration(ped$id, ped$sire, ped$dam)
  ped
}

## The 3 tests below all call reportGV() on this identical fixture with the
## same seed/guIter/guThresh; compute it once and share it rather than
## repeating the same guIter = 1000L gene-drop 3x.
originTestPed <- makeOriginTestPed()
set.seed(17L)
originTestGv <- reportGV(originTestPed, guIter = 1000L, guThresh = 2L)

test_that("reportGV de-inflates gu to 0 for unknown-origin both-unknown animals, preserving imports (issue #76)", {
  gv <- originTestGv

  rptGu <- stats::setNames(gv$report$gu, as.character(gv$report$id))
  eltGu <- stats::setNames(gv$gu$gu, rownames(gv$gu))

  ## ONPRC-born both-unknown founders (origin NA) -> de-inflated to 0 in BOTH
  ## the report's gu column and the returned $gu element.
  expect_equal(unname(rptGu[c("M1", "F1")]), c(0, 0))
  expect_equal(unname(eltGu[c("M1", "F1")]), c(0, 0))

  ## imports (both-unknown WITH a recorded origin) -> preserved, not de-inflated
  expect_true(all(rptGu[c("M2", "F2")] > 0))
  expect_equal(unname(rptGu[c("M2", "F2")]), unname(eltGu[c("M2", "F2")]))

  ## a fully-known animal is left unchanged (not forced to 0)
  expect_true(rptGu[["O2"]] > 0)
  expect_equal(rptGu[["O2"]], eltGu[["O2"]])
})

test_that("reportGV gu de-inflation predicate is U-id aware, not raw is.na (issue #76)", {
  gv <- originTestGv

  rptGu <- stats::setNames(gv$report$gu, as.character(gv$report$id))
  eltGu <- stats::setNames(gv$gu$gu, rownames(gv$gu))

  ## P1's parents are generated U-ids (U0001 / U0002), not literal NA, and P1
  ## has no recorded origin. classifyParentage() treats U-ids as unknown, so P1
  ## is "both unknown" / Undetermined and must be de-inflated to 0. A raw
  ## is.na(sire) & is.na(dam) predicate would wrongly leave P1's gu > 0.
  expect_identical(
    as.character(gv$report$parentage[gv$report$id == "P1"]),
    "both unknown"
  )
  expect_equal(rptGu[["P1"]], 0)
  expect_equal(eltGu[["P1"]], 0)
})

# ---------------------------------------------------------------------------
# Issue #2 Slice 1: reportGV carries a per-animal genome-uniqueness standard
# error (guSE) -- the Monte Carlo sampling SE of the gene-drop gu estimate --
# in BOTH the report data.frame and the returned $gu element. guSE is computed
# from the same rare matrix calcGU() uses, so it is correct for any guThresh /
# byID. The issue #76 "Undetermined" set (gu de-inflated to 0) also has guSE
# set to 0: a policy constant has no sampling error. A fixed seed and
# guThresh = 2 keep the discriminating properties (== 0 for de-inflated, > 0
# somewhere) deterministic; the fixture has a recorded-origin import branch.
# ---------------------------------------------------------------------------
test_that("reportGV carries a guSE column in $report and $gu (issue #2 Slice 1)", {
  gv <- originTestGv

  ## both surfaces carry a numeric guSE column
  expect_true("guSE" %in% names(gv$report))
  expect_true("guSE" %in% names(gv$gu))
  expect_true(is.numeric(gv$report$guSE))
  expect_true(is.numeric(gv$gu$guSE))

  rptSE <- stats::setNames(gv$report$guSE, as.character(gv$report$id))
  eltSE <- stats::setNames(gv$gu$guSE, rownames(gv$gu))

  ## guSE >= 0 everywhere, and the SE is genuinely computed (not hardcoded 0)
  expect_true(all(rptSE >= 0))
  expect_true(any(rptSE > 0))

  ## the issue #76 Undetermined set (gu == 0 policy) also has guSE == 0 in BOTH
  ## surfaces -- M1 / F1 (origin NA both-unknown) and P1 (U-id parents, no
  ## origin); imports M2 / F2 (origin CHINA) are NOT de-inflated.
  expect_equal(unname(rptSE[c("M1", "F1", "P1")]), c(0, 0, 0))
  expect_equal(unname(eltSE[c("M1", "F1", "P1")]), c(0, 0, 0))

  ## the report's guSE and the $gu element's guSE agree per animal
  expect_equal(unname(rptSE[names(eltSE)]), unname(eltSE))

  ## the de-inflated animals keep gu == 0 in step with guSE == 0
  rptGu <- stats::setNames(gv$report$gu, as.character(gv$report$id))
  expect_equal(unname(rptGu[c("M1", "F1", "P1")]), c(0, 0, 0))
})

test_that("reportGV defaults guIter to 1000 iterations (issue #2 Slice 3)", {
  ## Issue #2 D3 (RATIFIED S196): the reportGV/geneDrop function default is
  ## aligned DOWN from 5000 to 1000, to match the Shiny UI default and the
  ## NEWS/CHANGELOG claim. The effective default number of gene-drop
  ## iterations is the contract a scripting user inherits when guIter is
  ## omitted.
  expect_identical(eval(formals(reportGV)[["guIter"]]), 1000L)
})

# ---------------------------------------------------------------------------
# Issue #86 (Session 206): the bundled genetic-value reports embed the
# name-aligned (correct) founder genome equivalent. calcFEFG paired the founder
# contribution vector p (row order) and retention r (id-sorted) BY POSITION, so
# the shipped qcPedGvReport$fg and pedWithGenotypeReport$fg were the wrong
# positional 39.92 -- both pedigrees have unsorted founders. The fix plus a full
# regeneration (set_seed(10); reportGV(ped, guIter = 10000)) replaces them with
# the aligned ~52.75 and refreshes the otherwise-stale objects (they predated
# guSE / nMaleFounders / parentage). FE (no retention term) is unchanged.
# Session 210: S206 had saved a NON-reproducible fg=52.7641277 (a contaminated
# RNG state at save time); the documented recipe deterministically yields
# 52.7546854 (display 52.75). S210 regenerated to that reproducible value.
# Session 431 (issue #127): regenerating the bundled objects (to add the new
# flagged column) via the SAME documented recipe (set.seed(10);
# reportGV(ped, guIter = 10000)) in this environment (R 4.6.1) reproduces
# 52.7641277282 -- an exact match, to every digit quoted above, of S206's
# "non-reproducible, contaminated" value, NOT S210's "reproducible" one.
# Confirmed via a stashed/unstashed differential test that this drift is
# pre-existing (present on unmodified reportGV() at the prior commit too),
# not caused by the flagged-column change. The recipe is evidently sensitive
# to the R version / RNG implementation (or intervening code that changed the
# gene-drop RNG stream) in a way S210 did not anticipate; fg is re-pinned to
# this session's reproducible value rather than left stale against a value
# that itself may not have been the last word on reproducibility.
# ---------------------------------------------------------------------------
test_that("bundled GV reports embed the name-aligned fg (issue #86)", {
  for (rpt in list(nprcgenekeepr::qcPedGvReport,
                   nprcgenekeepr::pedWithGenotypeReport)) {
    expect_gt(rpt$fg, 50) # not the old positional 39.92
    expect_equal(rpt$fg, 52.7641277, tolerance = 1e-6) # reproducible value (S431)
    expect_equal(rpt$fe, 77.0402760, tolerance = 1e-6) # FE unaffected
  }
})

test_that("bundled GV reports are regenerated to the current reportGV structure (issue #86)", {
  for (rpt in list(nprcgenekeepr::qcPedGvReport,
                   nprcgenekeepr::pedWithGenotypeReport)) {
    expect_true(all(c("nMaleFounders", "nFemaleFounders") %in% names(rpt)))
    expect_true("guSE" %in% names(rpt$gu))
    expect_true(all(c("guSE", "parentage", "flagged") %in% names(rpt$report)))
  }
})

# ---------------------------------------------------------------------------
# Session 210: the bundled GV reports were regenerated (set_seed(10);
# reportGV(ped, guIter = 10000)) AFTER fgSE was added to reportGV()'s return
# (issue #82 Slice 3, S208), so they now carry the founder-genome-equivalent
# sampling SE as a finite, positive colony-level scalar alongside fg.
# ---------------------------------------------------------------------------
test_that("bundled GV reports carry a finite positive scalar fgSE (issue #82, S210)", {
  for (rpt in list(nprcgenekeepr::qcPedGvReport,
                   nprcgenekeepr::pedWithGenotypeReport)) {
    expect_true("fgSE" %in% names(rpt))
    expect_length(rpt$fgSE, 1L)
    expect_true(is.finite(rpt$fgSE))
    expect_gt(rpt$fgSE, 0)
  }
})

# ---------------------------------------------------------------------------
# Issue #82 Slice 3: reportGV carries the founder-genome-equivalent sampling
# standard error (fgSE) as a colony-level SCALAR alongside fg, computed from the
# SAME gene drop that produces fg. Unlike guSE (per-animal), fgSE is one number,
# so it rides next to fg and is NOT a column in $report or $gu (plan F2). qcPed
# has real retention variance and no degeneracy at K = 1000 (seed 1), giving a
# finite, strictly positive SE.
# ---------------------------------------------------------------------------
test_that("reportGV carries a scalar fgSE alongside fg (issue #82 Slice 3)", {
  skip_on_cran()
  set.seed(1L)
  gv <- reportGV(nprcgenekeepr::qcPed, guIter = 1000L)

  expect_true("fgSE" %in% names(gv))
  expect_true(is.numeric(gv$fgSE))
  expect_length(gv$fgSE, 1L)
  expect_true(is.finite(gv$fgSE))
  expect_gt(gv$fgSE, 0)

  ## fg itself stays a scalar and is unchanged (additive)
  expect_length(gv$fg, 1L)

  ## FG is a colony-level scalar: fgSE must NOT be a per-animal column
  expect_false("fgSE" %in% names(gv$report))
  expect_false("fgSE" %in% names(gv$gu))
})

# ---------------------------------------------------------------------------
# Issue #13 Slice 1: reportGV accepts an optional kinshipOverrides frame
# (id1, id2, kinship) that REPLACES the named off-diagonal cells of the kinship
# matrix (and the symmetric twin) immediately after the matrix is built and
# BEFORE mean kinship / the issue-#9 correction, so outside information changes
# GV mean-kinship rankings from a script. Properties pinned:
#  - D10: the no-override path is byte-identical to today.
#  - D5: a non-proband override id is warn-dropped, never aborting the run.
#  - Keep-all (RATIFIED S234, revert of D11): an override REFINES a kinship cell
#    but NEVER drops a focal's +sexMean/2 prior -- every one-unknown animal
#    keeps its correction, and an overridden animal stays a valid cohort peer.
# Expected values are recomputed independently in base R from the *overridden*
# matrix so the assertions do not depend on the implementation. qcPed has no
# species column (default cutoff 2 years, gestation 210 days) and all 43
# one-unknown animals are sire-missing (male cohorts).
# ---------------------------------------------------------------------------

# Independent base-R one-unknown correction on a given (possibly overridden)
# mean-kinship vector. Keep-all (issue #95 revert, S234): EVERY one-unknown
# animal is corrected -- no override ever suppresses the +sexMean/2 add.
i13_correctKeepAll <- function(ped, original, probands) {
  isU <- function(x) is.na(x) | nprcgenekeepr:::isGeneratedUnknownId(x)
  sireMiss <- isU(ped$sire)
  oneU <- xor(sireMiss, isU(ped$dam))
  corrected <- original
  for (i in which(oneU)) {
    id <- as.character(ped$id[i])
    bf <- ped$birth[i]
    cand <- ped$sex == "M" & !is.na(ped$birth) &
      ped$birth <= (bf - 365L * 2L) &
      (is.na(ped$exit) | ped$exit >= (bf - 210L)) &
      ped$id != ped$id[i]
    cohort <- as.character(ped$id[cand])
    cohort <- cohort[cohort %in% probands]
    if (length(cohort) == 0L) next
    corrected[id] <- min(original[id] + mean(original[cohort]) / 2, 1)
  }
  corrected
}

test_that("reportGV no-override path is byte-identical to today (issue #13 D10)", {
  ped <- nprcgenekeepr::qcPed
  a <- reportGV(ped, guIter = 20L)
  b <- reportGV(ped, guIter = 20L, kinshipOverrides = NULL)
  ## indivMeanKin is deterministic (kinship + correction; no gene-drop random)
  ia <- a$report$indivMeanKin[order(a$report$id)]
  ib <- b$report$indivMeanKin[order(b$report$id)]
  expect_equal(ia, ib)
  ## the returned kinship matrix is unchanged by an absent override
  expect_equal(b$kinship, a$kinship)
})

test_that("reportGV applies an outside kinship override and KEEPS the #9 add for the overridden one-unknown animal (issue #95 keep-all revert)", {
  ped <- nprcgenekeepr::qcPed
  probands <- as.character(ped$id)
  isU <- function(x) is.na(x) | nprcgenekeepr:::isGeneratedUnknownId(x)
  oneU <- xor(isU(ped$sire), isU(ped$dam))

  X <- "0K7VJN" # male, one-unknown (sire missing)
  Y <- "N2XF08" # known parentage
  Z <- "K0ACWS" # one-unknown (sire missing); X is in its male cohort
  ## fixture guards: if qcPed changes, fail loudly instead of mis-testing
  expect_true(all(c(X, Y, Z) %in% probands))
  expect_true(oneU[ped$id == X])
  expect_true(oneU[ped$id == Z])
  expect_false(oneU[ped$id == Y])
  expect_identical(as.character(ped$sex[ped$id == X]), "M")

  ov <- data.frame(id1 = X, id2 = Y, kinship = 0.25, stringsAsFactors = FALSE)

  ## independent expectation: apply (X, Y) = 0.25, recompute mean kinship, then
  ## the keep-all #9 correction (every one-unknown animal keeps +sexMean/2).
  kmat <- nprcgenekeepr:::filterKinMatrix(
    probands, kinship(ped$id, ped$sire, ped$dam, ped$gen)
  )
  kmat[X, Y] <- kmat[Y, X] <- 0.25
  original <- meanKinship(kmat)[probands]
  expected <- i13_correctKeepAll(ped, original, probands)

  gvr <- suppressMessages(
    reportGV(ped, guIter = 20L, kinshipOverrides = ov)
  )
  imk <- stats::setNames(
    gvr$report$indivMeanKin, as.character(gvr$report$id)
  )[probands]

  ## backbone: the whole indivMeanKin vector matches the independent model
  expect_equal(unname(imk[probands]), unname(expected[probands]))

  ## the returned matrix carries the symmetric override
  expect_equal(gvr$kinship[X, Y], 0.25)
  expect_equal(gvr$kinship[Y, X], 0.25)

  ## the overridden one-unknown animal KEEPS its +sexMean/2 prior (the opposite
  ## of the reverted rule (i); the override refines `original`, not the prior)
  expect_gt(imk[[X]], original[[X]])
  ## a non-overridden one-unknown animal still gets its correction
  expect_gt(imk[[Z]], original[[Z]])
})

test_that("reportGV keeps an overridden animal as a valid cohort peer (issue #95 keep-all)", {
  ped <- nprcgenekeepr::qcPed
  probands <- as.character(ped$id)
  X <- "0K7VJN" # male one-unknown, a peer in Z's male cohort
  Y <- "N2XF08"
  Z <- "K0ACWS"
  ov <- data.frame(id1 = X, id2 = Y, kinship = 0.25, stringsAsFactors = FALSE)

  over <- suppressMessages(reportGV(ped, guIter = 20L, kinshipOverrides = ov))
  base <- reportGV(ped, guIter = 20L)
  imkOver <- stats::setNames(
    over$report$indivMeanKin, as.character(over$report$id)
  )
  imkBase <- stats::setNames(
    base$report$indivMeanKin, as.character(base$report$id)
  )
  ## Z's correction rises because peer X's override-raised value flows through
  ## its sexMean cohort (the cell-write refines `original`, which the cohort
  ## averages over).
  expect_gt(imkOver[[Z]], imkBase[[Z]])
})

test_that("reportGV warn-drops a non-proband override id rather than aborting the run (issue #13 D5)", {
  ped <- nprcgenekeepr::qcPed
  probands <- as.character(ped$id)
  bogus <- "NOT_A_PROBAND_ID"
  expect_false(bogus %in% probands)
  ov <- data.frame(
    id1 = c("0K7VJN", "0K7VJN"),
    id2 = c("N2XF08", bogus), # second pair references a non-member id
    kinship = c(0.25, 0.25),
    stringsAsFactors = FALSE
  )
  ## the run completes (not aborted) and warns about the dropped id
  expect_warning(
    gvr <- suppressMessages(
      reportGV(ped, guIter = 20L, kinshipOverrides = ov)
    )
  )
  expect_s3_class(gvr$report, "data.frame")
  ## the surviving real override still took effect
  expect_equal(gvr$kinship["0K7VJN", "N2XF08"], 0.25)
})

# ---------------------------------------------------------------------------
# Issue #123 (XARCH-5) Phase 1: today, reportGV() called on a pedigree missing
# 'sex' returns SUCCESSFULLY with no error/warning, silently dropping 'sex'
# from $report and corrupting nMaleFounders/nFemaleFounders/total to 0/0/0
# (reproduced by execution, docs/planning/issue123-xarch5-column-schema-plan.md
# S2.3). After the fix, the same call must instead error clearly, naming the
# missing column, before any founder-count corruption occurs.
# ---------------------------------------------------------------------------
test_that("reportGV errors clearly when 'sex' is missing instead of silently corrupting founder counts (issue #123 / XARCH-5)", {
  pedNoSex <- nprcgenekeepr::qcPed
  pedNoSex$sex <- NULL
  expect_error(
    reportGV(pedNoSex, guIter = 20L, guThresh = 3L, byID = TRUE,
             updateProgress = NULL),
    "required column\\(s\\) missing.*sex"
  )
})

# ---------------------------------------------------------------------------
# NEW-28 (PED_GV audit, owner decision S888, Decision record 10): reportGV()
# names every missing required column up front, in one message, before the
# kinship step. Before this, a pedigree missing id, sire, dam or gen stopped
# with a base-R message ("'dimnames' applied to non-array", "arguments imply
# differing number of rows", "result would be too long a vector"), and a
# missing sex was named only after kinship() and geneDrop() had finished
# (issue #123 above). Required: id, sire, dam, gen (the kinship step) and sex
# (the founder lists). birth, exit, age and population are not required.
# ---------------------------------------------------------------------------
for (col in c("id", "sire", "dam", "gen")) {
  test_that(paste0("reportGV names a missing '", col, "' column, not a base-R message (NEW-28)"), {
    pedMissing <- qcPed
    pedMissing[[col]] <- NULL
    expect_error(
      reportGV(pedMissing, guIter = 20L, guThresh = 3L, byID = TRUE,
               updateProgress = NULL),
      paste0("required column\\(s\\) missing in reportGV\\(ped\\): ", col, "\\.")
    )
  })
}

test_that("reportGV names every missing required column in one message, in the order id, sire, dam, gen, sex (NEW-28)", {
  pedNoGenSex <- qcPed
  pedNoGenSex$gen <- NULL
  pedNoGenSex$sex <- NULL
  expect_error(
    reportGV(pedNoGenSex, guIter = 20L, guThresh = 3L, byID = TRUE,
             updateProgress = NULL),
    "required column\\(s\\) missing in reportGV\\(ped\\): gen, sex\\."
  )
  pedNoneRequired <- qcPed[, c("birth", "exit", "age")]
  expect_error(
    reportGV(pedNoneRequired, guIter = 20L, guThresh = 3L, byID = TRUE,
             updateProgress = NULL),
    "required column\\(s\\) missing in reportGV\\(ped\\): id, sire, dam, gen, sex\\."
  )
})

test_that("reportGV checks the required columns before it starts the kinship step (NEW-28)", {
  local_mocked_bindings(kinship = function(...) stop("kinship ran"))
  for (col in c("sex", "gen")) {
    pedMissing <- qcPed
    pedMissing[[col]] <- NULL
    expect_error(
      reportGV(pedMissing, guIter = 20L, guThresh = 3L, byID = TRUE,
               updateProgress = NULL),
      paste0("required column\\(s\\) missing in reportGV\\(ped\\): ", col, "\\.")
    )
  }
})

## Characterization guard (passes before and after the change): the check must
## not demand columns reportGV() does not use.
for (col in c("birth", "exit", "age", "population")) {
  test_that(paste0("reportGV still runs without a '", col, "' column (NEW-28 guard)"), {
    pedMissing <- qcPed
    pedMissing[[col]] <- NULL
    expect_s3_class(
      reportGV(pedMissing, guIter = 20L, guThresh = 3L, byID = TRUE,
               updateProgress = NULL),
      "nprcgenekeeprGV"
    )
  })
}

# ---------------------------------------------------------------------------
# BL-N Slice 2 (twinRelations-into-kinship() plan, docs/planning/
# twin-relations-kinship-computation-plan.md sec 4): reportGV() threads an
# optional twinRelations = NULL parameter straight through to its internal
# kinship() call (sec 2.4 call site #1), so a declared MZ-twin pair's genetic
# identity is reflected in the returned $kinship matrix -- the same fixture
# and ground-truth values test_kinship.R's own Slice 1 tests pin (subjects 8
# and 9 declared MZ twins; 10 is a child of twin 8, the propagation case).
# ---------------------------------------------------------------------------
twinGvPed <- data.frame(
  id   = as.character(1:10),
  sire = c(NA, NA, "1", "1", NA, NA, "3", "6", "6", "8"),
  dam  = c(NA, NA, "2", "2", NA, NA, "5", "4", "4", "7"),
  sex  = c("M", "F", "M", "F", "M", "F", "F", "M", "M", "F"),
  stringsAsFactors = FALSE
)
twinGvPed$gen <- findGeneration(twinGvPed$id, twinGvPed$sire, twinGvPed$dam)
twinGvTwins <- data.frame(id1 = "8", id2 = "9", code = "MZ twin",
  stringsAsFactors = FALSE)

test_that("reportGV threads twinRelations into its returned kinship matrix (Slice 2)", {
  gv <- reportGV(twinGvPed, guIter = 5L, twinRelations = twinGvTwins)
  expect_equal(gv$kinship["8", "9"], 0.5)
  expect_equal(gv$kinship["9", "10"], 0.28125)
})

test_that("reportGV without twinRelations is unaffected (backward compatibility, Slice 2)", {
  gv <- reportGV(twinGvPed, guIter = 5L)
  expect_equal(gv$kinship["8", "9"], 0.25)
  expect_equal(gv$kinship["9", "10"], 0.15625)
})


# ---------------------------------------------------------------------------
# Placeholder-marking plan Slice 1 (D3 (b), S807): a real animal whose id
# merely starts with "U" (U1, Uma, U123 -- shorter than the "U" + 4 capitals/
# digits of a placeholder) is counted as a founder, and its offspring's
# parentage is "known". The shipped ancestry example has such a founder, U1.
# ---------------------------------------------------------------------------
test_that("reportGV counts the shipped ancestry example's real founder U1", {
  old <- getOption("nprcgenekeepr.autoIdFormat")
  on.exit(options(nprcgenekeepr.autoIdFormat = old), add = TRUE)
  options(nprcgenekeepr.autoIdFormat = NULL)
  ped <- qcStudbook(utils::read.csv(
    system.file("extdata", "examples", "example_ancestry_pedigree.csv",
                package = "nprcgenekeepr"),
    stringsAsFactors = FALSE, na.strings = c("", "NA")
  ))
  set_seed(1L)
  gv <- reportGV(ped, guIter = 10L)
  expect_setequal(gv$femaleFounders$id, c("C2", "I2", "J2", "U1"))
  expect_identical(gv$nFemaleFounders, 4L)
  expect_setequal(gv$maleFounders$id, c("C1", "I1", "J1", "O1"))
})

test_that("reportGV counts real U-leading founders and calls their offspring known", {
  old <- getOption("nprcgenekeepr.autoIdFormat")
  on.exit(options(nprcgenekeepr.autoIdFormat = old), add = TRUE)
  options(nprcgenekeepr.autoIdFormat = NULL)
  ped <- qcStudbook(data.frame(
    id = c("R1", "R2", "Uma", "U123", "K1", "K2", "K3"),
    sire = c(NA, NA, NA, NA, "U123", "R1", "R1"),
    dam = c(NA, NA, NA, NA, "Uma", "R2", "Uma"),
    sex = c("M", "F", "F", "M", "F", "M", "F"),
    birth = as.Date(c(rep("2000-01-01", 4L), rep("2008-01-01", 3L))),
    stringsAsFactors = FALSE
  ))
  set_seed(1L)
  gv <- reportGV(ped, guIter = 10L)
  expect_setequal(gv$femaleFounders$id, c("R2", "Uma"))
  expect_setequal(gv$maleFounders$id, c("R1", "U123"))
  parentage <- stats::setNames(as.character(gv$report$parentage),
                               as.character(gv$report$id))
  expect_identical(parentage[["K1"]], "known") # U123 x Uma
  expect_identical(parentage[["K3"]], "known") # R1 x Uma
})

# S924 (BACKLOG item found S923): a population of fewer than 2 animals stops
# reportGV() before any calculation, with a message that names the count.
# Measured on qcPed before the change: one animal stopped in calcGU() ("'x' must
# be an array of at least two dimensions"), none in alleleFreq() ("'names'
# attribute [2] must be the same length as the vector [1]") and a one-row
# pedigree in kinship() ("'dimnames' applied to non-array"). Two animals ran.
popSizeMsg <- function(n) {
  paste0(
    "reportGV\\(ped\\) needs at least 2 animals in the population; ",
    "the population has ", n, "\\."
  )
}

test_that("reportGV stops, naming the count, when pop holds one animal (S924)", {
  ped <- nprcgenekeepr::qcPed
  expect_error(
    reportGV(ped, guIter = 20L, pop = ped$id[10L]), popSizeMsg(1L)
  )
})

test_that("reportGV stops, naming the count, when pop matches no animal (S924)", {
  ped <- nprcgenekeepr::qcPed
  expect_error(
    reportGV(ped, guIter = 20L, pop = "NO_SUCH_ANIMAL"), popSizeMsg(0L)
  )
  expect_error(
    reportGV(ped, guIter = 20L, pop = character(0L)), popSizeMsg(0L)
  )
})

test_that("reportGV stops, naming the count, when the population column marks one animal (S924)", {
  ped <- nprcgenekeepr::qcPed
  ped$population <- FALSE
  ped$population[10L] <- TRUE
  expect_error(reportGV(ped, guIter = 20L), popSizeMsg(1L))
})

test_that("reportGV stops with the same message for a one-row pedigree (S924)", {
  one <- data.frame(
    id = "A", sire = NA_character_, dam = NA_character_, sex = "M",
    gen = 0L, stringsAsFactors = FALSE
  )
  expect_error(reportGV(one, guIter = 20L), popSizeMsg(1L))
})

test_that("reportGV still returns a report for a population of two animals (S924)", {
  ped <- nprcgenekeepr::qcPed
  set_seed(1L)
  gv <- reportGV(ped, guIter = 20L, pop = ped$id[10:11])
  expect_identical(nrow(gv$report), 2L)
  expect_identical(nrow(gv$gu), 2L)
})

## Mark's rulings S1178 (BACKLOG.md "What `livingOffspring` and "Live
## Offspring" count"): livingOffspring counts each analyzed animal's living
## offspring, analyzed or not (D1), and nLivingOffspring the different living
## offspring of the analyzed animals, each once (D2). The studbook is in
## helper-livingOffspring.R; today's rule gives 2, 1, 1, 0, 0.
test_that("reportGV() counts each analyzed animal's living offspring", {
  gv <- livingOffspringReport()
  rpt <- gv$report[match(livingOffspringProbands, gv$report$id), ]
  expect_identical(rpt$totalOffspring, c(5L, 3L, 2L, 0L, 1L))
  expect_identical(rpt$livingOffspring, livingOffspringExpected)
  ## D, F, G, I and J, while the per-animal counts add up to 9.
  expect_identical(gv$nLivingOffspring, 5L)
})

## Mark's rulings S1179 (BACKLOG.md "The Genetic Value tab counts offspring
## only among the analyzed animals and their ancestors"): totalOffspring and
## livingOffspring both count in the whole studbook (D1), through an optional
## reportGV() argument offspringPed, the pedigree to count offspring in, which
## defaults to the pedigree given (D2). The cut studbook and the counts are in
## helper-livingOffspring.R.
test_that("reportGV() has an offspringPed argument, NULL by default", {
  expect_true("offspringPed" %in% names(formals(reportGV)))
  expect_null(formals(reportGV)[["offspringPed"]])
})

test_that("reportGV() counts offspring in offspringPed, not in the pedigree analyzed", {
  gv <- withr::with_seed(1L, reportGV(livingOffspringTrimmed(),
    guIter = 50L,
    offspringPed = livingOffspringStudbook()
  ))
  rpt <- gv$report[match(livingOffspringProbands, gv$report$id), ]
  expect_identical(rpt$totalOffspring, livingOffspringTotalExpected)
  expect_identical(rpt$livingOffspring, livingOffspringExpected)
  ## D, F, G, I and J.
  expect_identical(gv$nLivingOffspring, 5L)
})

test_that("reportGV() counts offspring in the pedigree given when offspringPed is NULL", {
  gv <- withr::with_seed(1L, reportGV(livingOffspringTrimmed(),
    guIter = 50L,
    offspringPed = NULL
  ))
  rpt <- gv$report[match(livingOffspringProbands, gv$report$id), ]
  expect_identical(rpt$totalOffspring, c(2L, 1L, 1L, 0L, 0L))
  expect_identical(rpt$livingOffspring, c(1L, 0L, 1L, 0L, 0L))
  ## F only: E, the other offspring there, is dead.
  expect_identical(gv$nLivingOffspring, 1L)
})

test_that("offspringPed changes only the offspring figures of reportGV()", {
  without <- withr::with_seed(1L, reportGV(livingOffspringTrimmed(),
    guIter = 50L
  ))
  with <- withr::with_seed(1L, reportGV(livingOffspringTrimmed(),
    guIter = 50L,
    offspringPed = livingOffspringStudbook()
  ))
  expect_identical(names(with), names(without))
  others <- setdiff(names(without), c("report", "nLivingOffspring"))
  expect_identical(with[others], without[others])
  expect_identical(with$report$id, without$report$id)
  keep <- setdiff(names(without$report),
                  c("totalOffspring", "livingOffspring"))
  expect_identical(with$report[, keep], without$report[, keep])
  expect_false(identical(with$report$totalOffspring,
                         without$report$totalOffspring))
})

test_that("reportGV() reads offspringPed's sire and dam given as factors as their text", {
  studbook <- livingOffspringStudbook()
  studbook$sire <- factor(studbook$sire)
  studbook$dam <- factor(studbook$dam)
  gv <- withr::with_seed(1L, reportGV(livingOffspringTrimmed(),
    guIter = 50L,
    offspringPed = studbook
  ))
  rpt <- gv$report[match(livingOffspringProbands, gv$report$id), ]
  expect_identical(rpt$totalOffspring, livingOffspringTotalExpected)
  expect_identical(rpt$livingOffspring, livingOffspringExpected)
  expect_identical(gv$nLivingOffspring, 5L)
})

test_that("with no status or exit column in offspringPed every offspring counts as living", {
  studbook <- livingOffspringStudbook()
  studbook$exit <- NULL
  gv <- withr::with_seed(1L, reportGV(livingOffspringTrimmed(),
    guIter = 50L,
    offspringPed = studbook
  ))
  rpt <- gv$report[match(livingOffspringProbands, gv$report$id), ]
  expect_identical(rpt$totalOffspring, livingOffspringTotalExpected)
  expect_identical(rpt$livingOffspring, livingOffspringTotalExpected)
  ## D, E, F, G, I and J: E's exit date went with the column.
  expect_identical(gv$nLivingOffspring, 6L)
})

test_that("reportGV() stops when offspringPed is not a pedigree table", {
  expect_error(
    reportGV(livingOffspringTrimmed(), guIter = 50L,
             offspringPed = "studbook.csv"),
    "nprcgenekeepr: required column(s) missing in reportGV(offspringPed): id, sire, dam.",
    fixed = TRUE
  )
})

test_that("reportGV() stops, naming them, when offspringPed lacks sire and dam", {
  studbook <- livingOffspringStudbook()
  studbook <- studbook[, setdiff(names(studbook), c("sire", "dam"))]
  expect_error(
    reportGV(livingOffspringTrimmed(), guIter = 50L, offspringPed = studbook),
    "nprcgenekeepr: required column(s) missing in reportGV(offspringPed): sire, dam.",
    fixed = TRUE
  )
})

test_that("reportGV() stops, naming them, when offspringPed lacks analyzed animals", {
  studbook <- livingOffspringStudbook()
  studbook <- studbook[!studbook$id %in% c("E", "F"), ]
  expect_error(
    reportGV(livingOffspringTrimmed(), guIter = 50L, offspringPed = studbook),
    "nprcgenekeepr: analyzed animal(s) missing in reportGV(offspringPed): E, F.",
    fixed = TRUE
  )
})
