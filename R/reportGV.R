## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Generate a genetic value report for a pedigree
#'
#' This is the main function for the Genetic Value Analysis.
#'
#' The pedigree \code{ped} must have the columns \code{id}, \code{sire},
#' \code{dam}, \code{gen} (generation number) and \code{sex}. If any is
#' missing, \code{reportGV} stops before doing any calculation, with a message
#' naming every missing column.
#'
#' The population of interest (see \code{pop}) must hold at least 2 animals,
#' because the report ranks animals against one another. With fewer,
#' \code{reportGV} stops before doing any calculation, with a message giving
#' the number of animals.
#'
#' Reported genome uniqueness (\code{gu}) is set to 0 for "Undetermined"
#' animals -- those with both parents unknown (U-id aware) and no recorded
#' origin -- because their apparent uniqueness is an artifact of unknown
#' parentage (decline-to-credit policy). Imports (both parents
#' unknown but with a recorded origin) and all other animals are unaffected,
#' and \code{\link{calcGU}} itself is unchanged.
#'
#' @param ped The pedigree information in data.frame format
#' @param guIter Integer indicating the number of iterations for the gene-drop
#'  analysis. Default is 1000 iterations
#' @param guThresh Integer indicating the threshold number of animals for
#' defining a unique allele. Default considers an allele "unique"
#' if it is found in only 1 animal.
#' @param pop Character vector with animal IDs to consider as the population of
#' interest. The default is NULL: an existing \code{population} column of
#' \code{ped} is used if there is one, otherwise all animals.
#' @param byID Logical variable of length 1 that is passed through to
#' eventually be used by \code{alleleFreq()}, which calculates the count of each
#'  allele in the provided vector. If \code{byID} is TRUE and ids are provided,
#'  the function will only count the unique alleles for an individual
#'   (homozygous alleles will be counted as 1).
#' @param updateProgress Function or NULL. If this function is defined, it
#' will be called once at the start and then once for each animal processed
#' by the gene drop, to update a \code{shiny::Progress} object.
#' @param breedingTable Optional data.frame overriding the bundled per-species
#' minimum breeding ages used by the unknown-parent mean-kinship correction.
#' \code{NULL} (the default) uses the bundled
#' \code{\link{speciesGestation}} table.
#' @param gestationTable Optional data.frame overriding the bundled per-species
#' gestation windows used by the correction's conception window. \code{NULL}
#' uses the bundled table.
#' @param breedingAgeDefault Optional numeric fallback minimum breeding age
#' (years) for species absent from the table. \code{NULL} uses the built-in
#' 2 years.
#' @param gestationDefault Optional integer fallback gestation window (days) for
#' species absent from the table. \code{NULL} uses the built-in 210 days.
#' @param twinRelations Optional data.frame of declared twin pairs
#' (\code{id1}, \code{id2}, \code{code}) passed straight through to the
#' internal \code{\link{kinship}} call; only \code{code == "MZ twin"} rows
#' affect the computed matrix. \code{NULL} (the default) is a complete
#' no-op, matching today's behavior. See \code{\link{kinship}}'s own
#' \code{twinRelations} documentation for the full correction mechanism and
#' precondition.
#' @param kinshipOverrides Optional data.frame of outside-information kinship
#' overrides (\code{id1}, \code{id2}, \code{kinship}; the coefficient \emph{f},
#' not relatedness \emph{r}) applied to the kinship matrix before mean kinship
#' and the unknown-parent correction. \code{NULL} (the default)
#' leaves the pedigree-derived matrix unchanged. Ids outside the analysis
#' set are warn-dropped (the run is not aborted). An override REFINES the
#' named kinship cell; it does not suppress the \code{+ sexMean / 2}
#' unknown-parent correction, which is kept for every animal missing one
#' parent. See \code{\link{applyKinshipOverrides}}.
#' @param guCutoff Optional numeric genome-uniqueness threshold passed through
#' to \code{orderReport} (internal), above which an animal qualifies
#' for the high-uniqueness ranking tier. \code{NULL} (the default) resolves to
#' \code{10L}. Not to be confused with \code{guThresh}, above, which is the
#' unrelated allele-rarity threshold used to \emph{compute} \code{gu} itself.
#' @param zScoreCutoff Optional numeric mean-kinship z-score threshold passed
#' through to \code{orderReport} (internal), at or below which an
#' animal qualifies for the low-kinship ranking tier. \code{NULL} (the
#' default) resolves to \code{0.25}.
#' @param axisPriority Optional string, one of \code{"gu"} or \code{"mk"},
#' passed through to \code{orderReport} (internal), naming which axis's
#' cutoff-filter is applied first when ranking. \code{NULL} (the default)
#' resolves to \code{"gu"}, today's behavior.
#' @param offspringPed Pedigree to count each analyzed animal's offspring in,
#' for \code{totalOffspring}, \code{livingOffspring} and
#' \code{nLivingOffspring}. It needs \code{id}, \code{sire} and \code{dam}
#' columns and every analyzed animal. \code{NULL} (the default) counts in
#' \code{ped}. The Genetic Value tab passes the pedigree it received, before
#' cutting it to the analyzed animals and their ancestors.
#' @return An object of class \code{nprcgenekeeprGV}: a list with elements
#' \code{report} (a dataframe with the genetic value report, with animals
#' ranked in order of descending value; it carries both a \code{gu} column and a
#' \code{guSE} column -- the Monte Carlo sampling standard error of each genome
#' uniqueness estimate, see \code{\link{calcGUSE}}), \code{kinship} (the kinship
#' matrix), \code{gu} (a dataframe with a \code{gu} column of genome uniqueness
#' values and a \code{guSE} column of their standard errors; \code{gu} and
#' \code{guSE} are reported as 0 for unknown-origin both-unknown "Undetermined"
#' animals, whose apparent uniqueness is an artifact of unknown parentage),
#' \code{fe} (founder equivalents),
#' \code{fg} (founder genome equivalents), \code{fgSE} (the Monte Carlo sampling
#' standard error of \code{fg}, computed from the same gene drop as
#' \code{fg}; a single colony-level number, \code{NA} when a contributing
#' founder is retained in zero gene-drop iterations -- see
#' \code{\link{calcFGSE}}), \code{neGD} (gene
#' diversity retained in the founding gene pool, \code{1 - 1 / (2 * fg)}; a
#' colony-level scalar beside \code{fg}, \code{NA} when \code{fg} is \code{NA};
#' see \code{\link{calcGeneDiversity}}), \code{neSexRatio} (the demographic
#' sex-ratio effective size, \code{4 * nMale * nFemale / (nMale + nFemale)},
#' over the current living breeders -- a different population than \code{fg} and
#' \code{neGD}; \code{0} when a breeding sex is absent; see
#' \code{\link{calcNeSexRatio}}), \code{neVariance} (the variance effective
#' size, the mean-adjusted Crow-Kimura form
#' \code{(N * kbar - 1) / (kbar - 1 + Vk / kbar)} over the same current living
#' breeders; \code{NA} when fewer than two living breeders; see
#' \code{\link{calcNeVariance}}), \code{maleFounders}
#' and
#' \code{femaleFounders} (dataframes of the known male and female founder
#' records), \code{nMaleFounders} and \code{nFemaleFounders} (the counts of
#' those founders), \code{total} (the total number of known founders), and
#' \code{nLivingOffspring} (the number of different living animals in
#' \code{offspringPed} whose sire or dam is in the population; \code{summary()}
#' prints it as Live Offspring).
#' The report's \code{totalOffspring} column counts each animal's offspring in
#' \code{offspringPed}, and \code{livingOffspring} those of them that are
#' living, whether or not they are in the population. An animal is living
#' when its \code{status} is \code{"ALIVE"} or, with no \code{status} column,
#' when it has no \code{exit} date.
#' \code{fg}, \code{fgSE} and \code{neGD} come from a gene drop that ignores
#' genotypes; it is the same gene drop that gives \code{gu} when the pedigree
#' has none.
#' The founder lists hold only \emph{known} founders: an animal with both
#' parents unknown whose id was generated to stand in for an unknown parent is
#' left out, because that placeholder may be a known founder, another animal
#' in the population, or an animal outside it. \code{fe} and \code{fg}, by
#' contrast, count every animal with both parents unknown as a separate,
#' unrelated founder (see \code{\link{calcFEFG}}), so they can differ from
#' \code{total}.
#' \code{report} also carries a \code{flagged} column (issue #127):
#' \code{TRUE} for a one-unknown-parent animal left uncorrected by
#' \code{correctUnknownParentMeanKinship()} for lack of an eligible
#' breeding-age peer cohort (or a missing birth date); \code{FALSE} for every
#' other animal, including one-unknown-parent animals that were successfully
#' corrected and all fully-known/both-unknown animals (which are never
#' candidates for this correction).
#'
#' @export
#' @examples
#' library(nprcgenekeepr)
#' examplePedigree <- nprcgenekeepr::examplePedigree
#' breederPed <- qcStudbook(examplePedigree,
#'   minSireAge = 2, minDamAge = 2,
#'   reportChanges = FALSE,
#'   reportErrors = FALSE
#' )
#' focalAnimals <- breederPed$id[!(is.na(breederPed$sire) &
#'   is.na(breederPed$dam)) &
#'   is.na(breederPed$exit)]
#' ped <- setPopulation(ped = breederPed, ids = focalAnimals)
#' trimmedPed <- trimPedigree(probands = focalAnimals, ped = breederPed)
#' probands <- ped$id[ped$population]
#' ped <- trimPedigree(probands = probands, ped = ped,
#'   removeUninformative = FALSE,
#'   addBackParents = FALSE
#' )
#' ## guIter = 50 only keeps the example fast. With so few iterations `fg` and
#' ## `fgSE` can be degenerate, and a warning about that may be printed.
#' geneticValue <- reportGV(ped,
#'   guIter = 50, # should be >= 1000
#'   guThresh = 3,
#'   byID = TRUE,
#'   updateProgress = NULL
#' )
#' trimmedGeneticValue <- reportGV(trimmedPed,
#'   guIter = 50, # should be >= 1000
#'   guThresh = 3,
#'   byID = TRUE,
#'   updateProgress = NULL
#' )
#' rpt <- trimmedGeneticValue[["report"]]
#' kmat <- trimmedGeneticValue[["kinship"]]
#' f <- trimmedGeneticValue[["total"]]
#' mf <- trimmedGeneticValue[["maleFounders"]]
#' ff <- trimmedGeneticValue[["femaleFounders"]]
#' nmf <- trimmedGeneticValue[["nMaleFounders"]]
#' nff <- trimmedGeneticValue[["nFemaleFounders"]]
#' fe <- trimmedGeneticValue[["fe"]]
#' fg <- trimmedGeneticValue[["fg"]]
reportGV <- function(ped, guIter = 1000L, guThresh = 1L, pop = NULL,
                     byID = TRUE, updateProgress = NULL,
                     breedingTable = NULL, gestationTable = NULL,
                     breedingAgeDefault = NULL, gestationDefault = NULL,
                     kinshipOverrides = NULL, twinRelations = NULL,
                     guCutoff = NULL, zScoreCutoff = NULL,
                     axisPriority = NULL, offspringPed = NULL) {
  # Generates a genetic value report for a provided pedigree

  # NEW-28 (issue #123 XARCH-5 for 'sex'): name every missing required column
  # before any other work, rather than failing later with a base-R message
  # (id, sire, dam, gen: the kinship step) or after kinship() and geneDrop()
  # have run ('sex': the founder lists). Chosen on purpose (owner, S889): a
  # pedigree missing 'sex' that also has an animal with one known parent now
  # gets this message, not calcFEFG()'s partial-parentage one, which is why
  # the partial-parentage test in test_calcFEFG.R gives its pedigree a sex
  # column.
  assertRequiredColsPresent(
    names(ped), c("id", "sire", "dam", "gen", "sex"), "reportGV(ped)"
  )

  ## If user has limited the population of interest by defining 'pop',
  ## that information is incorporated via the 'population' column.
  ped$population <- getGVPopulation(ped, pop)

  # Get the list of animals in the population to consider
  probands <- as.character(ped$id[ped$population])
  # S924: a ranking needs at least 2 animals (with one, the report would run
  # but its z-score would be NaN), so a smaller population stops here, before
  # kinship(), with the count.
  assertPopulationSize(length(probands), "reportGV(ped)")

  # S1179 (Mark's rulings D1, D2): the offspring figures count in
  # offspringPed, the pedigree given when it is NULL, checked here before
  # kinship().
  if (is.null(offspringPed)) {
    offspringPed <- ped
  } else {
    assertRequiredColsPresent(
      names(offspringPed), c("id", "sire", "dam"), "reportGV(offspringPed)"
    )
    missingIds <- setdiff(probands, idsAsText(offspringPed$id))
    if (length(missingIds) > 0L) {
      stop("nprcgenekeepr: analyzed animal(s) missing in ",
           "reportGV(offspringPed): ", toString(missingIds), ".",
           call. = FALSE)
    }
  }

  ## Extract genotype data if available otherwise NULL is returned.
  genotype <- getGVGenotype(ped)

  # Generate the kinship matrix and filter down to the animals of interest
  kmat <- filterKinMatrix(probands, kinship(
    ped$id, ped$sire, ped$dam,
    ped$gen,
    twinRelations = twinRelations
  ))

  # Issue 13 / issue 95 keep-all revert: validate the outside-information
  # overrides, warn-drop rows naming ids outside the proband matrix (D5), and
  # apply the survivors to the matrix BEFORE mean kinship and the issue-9
  # correction. The override REFINES the named kinship cell; it never suppresses
  # the +sexMean/2 unknown-parent prior, which is kept for every one-unknown
  # animal. Shared with gvaConvergence via prepareKinshipOverrides so the report
  # and the convergence diagnostic cannot drift. kinship is untouched.
  prepared <- prepareKinshipOverrides(kmat, kinshipOverrides)
  kmat <- prepared$kmat

  # Calculate the mean kinship, and convert to z-scores
  indivMeanKin <- meanKinship(kmat)
  indivMeanKin <- indivMeanKin[probands] # making sure the order is correct

  # Issue #9 Slice 2: raise the mean kinship of animals missing exactly one
  # parent toward the mean of their contemporaneous breeding-age peers of the
  # missing parent's sex (+ sexMean / 2), so a single unknown (U-id) parent no
  # longer falsely elevates an animal's genetic value. Known and both-unknown
  # animals are left unchanged. This feeds both the z-scores below and the
  # report column, so both rank paths reflect it; kinship() is untouched.
  mkCorrection <-
    correctUnknownParentMeanKinship(indivMeanKin, ped,
      gestationTable = gestationTable,
      breedingTable = breedingTable,
      breedingAgeDefault = breedingAgeDefault,
      gestationDefault = gestationDefault
    )
  indivMeanKin <- mkCorrection$indivMeanKin
  # nolint start: commented_code_linter.
  # Issue #127: probands %in% mkCorrection$flagged (not the reverse) keeps
  # flagged a plain logical vector in probands order, ready to cbind()
  # alongside indivMeanKin/zScores/gu/etc. with no name-alignment step.
  # nolint end
  flagged <- probands %in% mkCorrection$flagged

  zScores <- scale(indivMeanKin)

  # Perform the gene drop simulation
  alleles <- geneDrop(
    ids = ped$id, sires = ped$sire, dams = ped$dam,
    gen = ped$gen, genotype = genotype, n = guIter,
    updateProgress = updateProgress
  )

  notifyProgress(
    updateProgress,
    detail = "Calculating Genome Uniqueness", value = 1L, reset = TRUE
  )

  # Count the probands' rare alleles once, as calcGU() and calcGUSE() each did
  # (performance plan Phase 1).
  probandAlleles <- alleles[alleles$id %in% probands, ]
  rare <- rareAlleleCounts(probandAlleles, threshold = guThresh, byID = byID)
  iterations <- sum(iterationColumns(alleles))

  # Calculate genome uniqueness and order the rows of the returned data.frame
  gu <- guFromRare(rare, iterations)
  gu <- gu[probands, , drop = FALSE]

  # Issue #2 Slice 1: the per-animal Monte Carlo sampling standard error of the
  # gu estimate, computed from the same rare matrix gu averages (so it is
  # correct for any guThresh / byID). Carried alongside gu into both the report
  # and the returned $gu element.
  guSE <- guSEFromRare(rare, iterations)
  guSE <- guSE[probands, , drop = FALSE]

  notifyProgress(
    updateProgress,
    detail = "Calculating Numbers of Offspring", value = 1L, reset = TRUE
  )

  # Get a data.frame of offspring counts for the probands
  offspring <- offspringCounts(probands, offspringPed, considerPop = TRUE)

  includeCols <- intersect(getIncludeColumns(), names(ped))

  # Subsetting out the needed demographic information from the pedigree.
  # sire and dam are included so the report shows which animals have unknown
  # (U-id) parents (issue #9 / S3). They are always present because kinship()
  # above requires ped$sire and ped$dam.
  rownames(ped) <- ped$id
  demographics <- ped[probands, c(includeCols, "sire", "dam")]

  notifyProgress(
    updateProgress,
    detail = "Calculating Founder Equivalents", value = 1L, reset = TRUE
  )

  # S975 (BACKLOG.md:139): founder genome equivalents come from a gene drop that
  # ignores the genotypes. A genotyped animal starts from its own real alleles,
  # so a founder whose only descendants are genotyped passes no simulated allele
  # on, is retained in 0 iterations, and FG, fgSE and neGD were NA. The drop
  # above (which gu uses) is that drop when no animal has a code; otherwise a
  # second, silent one is made after it, so gu keeps its random numbers.
  hasCodes <- !is.null(genotype) &&
    any(!is.na(genotype$first) | !is.na(genotype$second))
  founderAlleles <- if (hasCodes) {
    geneDrop(
      ids = ped$id, sires = ped$sire, dams = ped$dam,
      gen = ped$gen, genotype = NULL, n = guIter,
      updateProgress = NULL
    )
  } else {
    alleles
  }

  # Calculating founder equivalents and founder genome equivalents, as
  # calcFEFG() does, from one build of the founder contributions and one
  # retention scan (performance plan Phase 5).
  founderStats <- founderStatistics(ped, founderAlleles)
  feFg <- founderStats$feFg

  # Issue #82 Slice 3: the Monte Carlo sampling standard error of the founder
  # genome equivalents (FG), computed from the SAME gene drop that produces fg
  # (as guSE reuses gu's alleles), as calcFGSE() does. FG is a colony-level
  # scalar, so fgSE is one number that rides next to fg -- it is NOT a
  # per-animal report column. NA (with a warning) when a contributing founder
  # is retained in zero iterations, the same degeneracy calcFEFG reports for FG
  # itself.
  fgSE <- founderStats$fgSE

  # Calculating known founders
  founders <- ped[isFounder(ped), ]
  males <- founders[(founders$sex == sexCodes[["male"]]) &
    !isGeneratedUnknownId(founders$id, ped = ped), ]
  females <- founders[(founders$sex == sexCodes[["female"]]) &
    !isGeneratedUnknownId(founders$id, ped = ped), ]

  # Issue #9 Slice 3: classify each proband's parentage (U-id aware) so the
  # report can flag both-unknown founders and the displayed rank can demote
  # those lacking a recorded origin. Both-known and one-unknown animals rank
  # normally; kinship() is untouched.
  parentage <- classifyParentage(demographics$sire, demographics$dam,
                                 ped = ped)

  # Issue #76 (Reading A): decline to credit genome uniqueness whose apparent
  # rarity is an artifact of unknown parentage. Both-unknown animals (U-id
  # aware, via parentage above) that lack a recorded origin -- the
  # "Undetermined" / noParentage set orderReport() demotes -- have both
  # gene-drop alleles minted from unknown-parent phantom founders, so their
  # reported genome uniqueness is set to 0. Imports (both-unknown WITH a
  # recorded origin) and all known / one-unknown animals are preserved.
  # calcGU() itself is unchanged; this is a report-layer colony policy.
  # Mutating gu here updates BOTH the report's gu column (via the cbind below)
  # and the returned $gu element.
  origin <- if ("origin" %in% names(demographics)) {
    demographics$origin
  } else {
    rep(NA_character_, nrow(demographics))
  }
  undetermined <- parentage == "both unknown" & is.na(origin)
  gu$gu[undetermined] <- 0.0
  # The de-inflated gu is a policy constant (issue #76), not a Monte Carlo
  # estimate, so its sampling standard error is identically 0.
  guSE$guSE[undetermined] <- 0.0

  # S1178 (Mark's ruling D2): the living offspring of the analyzed animals,
  # each once, for summary()'s Live Offspring line.
  hasAnalyzedParent <- idsAsText(offspringPed$sire) %in% probands |
    idsAsText(offspringPed$dam) %in% probands
  nLivingOffspring <- length(unique(
    idsAsText(offspringPed$id)[isLivingAnimal(offspringPed) & hasAnalyzedParent]
  ))

  finalData <- cbind(
    demographics, indivMeanKin, zScores, gu, guSE, offspring, parentage,
    flagged
  )
  finalData <- list(
    report = orderReport(finalData, ped,
                         guCutoff = guCutoff, zScoreCutoff = zScoreCutoff,
                         axisPriority = axisPriority),
    kinship = kmat,
    gu = cbind(gu, guSE),
    fe = feFg$FE,
    fg = feFg$FG,
    fgSE = fgSE,
    # Issue #118 Slice 1 (E1): gene diversity retained in the founding gene
    # pool, GD = 1 - 1/(2*FG), a deterministic colony-level scalar riding beside
    # fg (same analysis-set population as FG). NA propagates from a degenerate
    # (NA) FG.
    neGD = calcGeneDiversity(feFg$FG),
    # Issue #118 Slice 2 (E2): demographic sex-ratio effective size,
    # 4*nMale*nFemale/(nMale+nFemale), over the CURRENT LIVING BREEDERS in ped
    # -- a different population than fg/neGD (the analysis set). Deterministic
    # (no gene drop); 0 when a breeding sex is absent (see calcNeSexRatio).
    neSexRatio = calcNeSexRatio(ped),
    # Issue #118 Slice 3 (E3): variance effective size, the mean-adjusted
    # Crow-Kimura form (N*kbar - 1)/(kbar - 1 + Vk/kbar), over the SAME current
    # living breeders (all sexes). Deterministic; NA when fewer than 2 living
    # breeders (see calcNeVariance).
    neVariance = calcNeVariance(ped),
    maleFounders = males,
    femaleFounders = females,
    nMaleFounders = nrow(males),
    nFemaleFounders = nrow(females),
    total = (nrow(males) + nrow(females)),
    nLivingOffspring = nLivingOffspring
  )
  class(finalData) <- append(class(finalData), "nprcgenekeeprGV")

  finalData
}
