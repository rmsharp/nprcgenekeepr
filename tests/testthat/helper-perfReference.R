## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Frozen copies of functions the performance and memory campaign changes
## (docs/planning/performance-memory-campaign-plan.md section 5.1, decision
## D1: every phase gives exactly today's results for the same inputs and
## seed). Each copy is the function's text at commit 520bd5dc8, the last
## commit before the campaign changed package code (`git show
## 520bd5dc8:R/<file>.R`), renamed <name>Reference(); the only other edits
## point a copy's calls at the other frozen copies, so the oracle never runs
## the code under test. The equivalence tests compare the new code with
## these copies using identical(). Never edit a copy to make a test pass.

## Phase 1 (genome uniqueness): R/calcA.R at 520bd5dc8.
calcAReference <- function(alleles, threshold = 1L, byID = FALSE) {
  ids <- alleles$id
  alleles <- alleles[, !(names(alleles) %in% c("id", "parent"))]

  countRare <- function(a) {
    if (byID) {
      f <- alleleFreq(a, ids)
    } else {
      f <- alleleFreq(a)
    }
    rareAlleles <- f$allele[f$freq <= threshold]
    a <- (a %in% rareAlleles)
    tapply(a, ids, sum)
  }

  # S925: cbind keeps one row per animal; apply()'s own simplification turned
  # a single animal's row into a bare vector and dropped its id.
  do.call(cbind, apply(alleles, 2L, countRare, simplify = FALSE))
}

## Phase 1 (genome uniqueness): R/calcGU.R at 520bd5dc8.
calcGUReference <- function(alleles, threshold = 1L, byID = FALSE, pop = NULL) {
  if (!is.null(pop)) {
    alleles <- alleles[alleles$id %in% pop, ]
  }

  # Calculate the number of an individual's alleles that are rare in
  # each simulation and average across all simulated alleles.
  rare <- calcAReference(alleles, threshold, byID)
  iterations <- sum(!(colnames(alleles) %in% c("id", "parent")))
  gu <- rowSums(rare) / (2L * iterations)

  # convert to a percentage
  gu <- gu * 100L
  gu <- as.data.frame(gu)

  gu
}

## Phase 1 (genome uniqueness): R/calcGUSE.R at 520bd5dc8.
calcGUSEReference <- function(alleles, threshold = 1L, byID = FALSE, pop = NULL) {
  if (!is.null(pop)) {
    alleles <- alleles[alleles$id %in% pop, ]
  }

  # The per-iteration rare-allele counts calcGU() averages. m_ik = rare[i, k]/2
  # is the iteration-k value whose mean over iterations equals gu_i / 100.
  rare <- calcAReference(alleles, threshold, byID)
  iterations <- sum(!(colnames(alleles) %in% c("id", "parent")))
  perColumn <- rare / 2L

  # Exact Monte Carlo standard error of the mean, on the gu percentage scale.
  guSE <- sqrt(apply(perColumn, 1L, stats::var) / iterations) * 100L
  guSE <- as.data.frame(guSE)

  guSE
}

## Phase 1 (genome uniqueness): R/reportGV.R at 520bd5dc8.
## Phase 2 points its two geneDrop() calls at geneDropReference().
## Phase 5 points its calcFEFG() and calcFGSE() calls at calcFEFGReference()
## and calcFGSEReference(). Phase 6 pointed its kinship() call at
## kinshipReference(), which the clean-room rewrite deleted (plan Phase 8,
## Mark's C3: kinship()'s tests compare with saved results), so it calls the
## live kinship() again.
reportGVReference <- function(ped, guIter = 1000L, guThresh = 1L, pop = NULL,
                     byID = TRUE, updateProgress = NULL,
                     breedingTable = NULL, gestationTable = NULL,
                     breedingAgeDefault = NULL, gestationDefault = NULL,
                     kinshipOverrides = NULL, twinRelations = NULL,
                     guCutoff = NULL, zScoreCutoff = NULL,
                     axisPriority = NULL) {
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
  alleles <- geneDropReference(
    ids = ped$id, sires = ped$sire, dams = ped$dam,
    gen = ped$gen, genotype = genotype, n = guIter,
    updateProgress = updateProgress
  )

  notifyProgress(
    updateProgress,
    detail = "Calculating Genome Uniqueness", value = 1L, reset = TRUE
  )

  # Calculate genome uniqueness and order the rows of the returned data.frame
  gu <- calcGUReference(alleles, threshold = guThresh, byID = byID, pop = probands)
  gu <- gu[probands, , drop = FALSE]

  # Issue #2 Slice 1: the per-animal Monte Carlo sampling standard error of the
  # gu estimate, computed from the same rare matrix calcGU() averages (so it is
  # correct for any guThresh / byID). Carried alongside gu into both the report
  # and the returned $gu element. (calcGUSE recomputes the rare matrix today;
  # factoring it out of calcA so gu and guSE share one build is Slice 2's job.)
  guSE <- calcGUSEReference(alleles, threshold = guThresh, byID = byID, pop = probands)
  guSE <- guSE[probands, , drop = FALSE]

  notifyProgress(
    updateProgress,
    detail = "Calculating Numbers of Offspring", value = 1L, reset = TRUE
  )

  # Get a data.frame of offspring counts for the probands
  offspring <- offspringCounts(probands, ped, considerPop = TRUE)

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
    geneDropReference(
      ids = ped$id, sires = ped$sire, dams = ped$dam,
      gen = ped$gen, genotype = NULL, n = guIter,
      updateProgress = NULL
    )
  } else {
    alleles
  }

  # Calculating founder equivalents and founder genome equivalents
  feFg <- calcFEFGReference(ped, founderAlleles)

  # Issue #82 Slice 3: the Monte Carlo sampling standard error of the founder
  # genome equivalents (FG), computed from the SAME gene drop that produces fg
  # (as guSE reuses gu's alleles). FG is a colony-level scalar, so fgSE is one
  # number that rides next to fg -- it is NOT a per-animal report column. NA
  # (with a warning) when a contributing founder is retained in zero iterations,
  # the same degeneracy calcFEFG reports for FG itself.
  fgSE <- calcFGSEReference(ped, founderAlleles)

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
    # S1178 (Mark's ruling D2), added to this frozen copy with the change: the
    # number of different living offspring of the analyzed animals, which
    # summary() prints as "Live Offspring".
    nLivingOffspring = length(unique(as.character(
      ped$id[isLivingAnimal(ped) & (as.character(ped$sire) %in% probands |
                                      as.character(ped$dam) %in% probands)]
    )))
  )
  class(finalData) <- append(class(finalData), "nprcgenekeeprGV")

  finalData
}

## Phase 2 (the gene drop): R/geneDrop.R at 520bd5dc8. It calls the live
## hasInvalidIdChar(), toCharacter(), notifyProgress(), assignAlleles() and
## getGenoDefinedParentGenotypes(), which Phase 2 does not change.
geneDropReference <- function(ids, sires, dams, gen, genotype = NULL, n = 1000L,
                     updateProgress = NULL) {
  badIds <- hasInvalidIdChar(as.character(ids))
  if (any(badIds)) {
    stop("geneDrop(): animal IDs must not contain a period ('.'); ",
         "offending id(s): ", toString(unique(as.character(ids)[badIds])))
  }
  dupIds <- duplicated(as.character(ids))
  if (any(dupIds)) {
    stop("geneDrop(): animal IDs must be unique; ",
         "duplicated id(s): ", toString(unique(as.character(ids)[dupIds])))
  }
  ## Sort the IDs by generation so older generations are first
  ped <- data.frame(
    id = ids, sire = sires, dam = dams, gen,
    stringsAsFactors = FALSE
  )
  ped <- toCharacter(ped, headers = c("id", "sire", "dam"))
  rownames(ped) <- ids
  ped <- ped[order(gen), ]
  if (!is.null(genotype)) {
    genotype <- genotype[!(is.na(genotype$first) & is.na(genotype$second)), ]
    genoDefined <- TRUE
  } else {
    genoDefined <- FALSE
  }

  alleles <- list(alleles = list(), counter = 1L)

  notifyProgress(
    updateProgress,
    detail = "Performing Gene-drop Simulation", value = 0L, reset = TRUE
  )

  ## Iterate through each ID and get the maternal and paternal alleles
  for (id in ped$id) {
    alleles$alleles[[id]] <- list()
    sire <- ped[id, "sire"]
    dam <- ped[id, "dam"]
    assigned <- FALSE
    if (genoDefined && any(genotype$id == id)) {
      alleles <- getGenoDefinedParentGenotypes(alleles, genotype, id, sire,
                                               dam, n)
      assigned <- TRUE
    }
    if (!assigned) {
      alleles <- assignAlleles(alleles, "sire", sire, id, n)
      alleles <- assignAlleles(alleles, "dam", dam, id, n)
    }

    notifyProgress(updateProgress, n = nrow(ped))
  }

  # Convert the list of alleles to a data.frame
  alleles <- as.data.frame(t(data.frame(alleles$alleles, check.names = FALSE)))
  keys <- strsplit(rownames(alleles), ".", fixed = TRUE)

  id <- character(0L)
  parent <- character(0L)
  for (i in seq_along(keys)) {
    key <- keys[[i]]
    id <- c(id, key[1L])
    parent <- c(parent, key[2L])
  }

  alleles$id <- id
  alleles$parent <- parent
  rownames(alleles) <- seq_len(nrow(alleles))
  alleles
}

## Phase 3 (the relationship table): R/convertRelationships.R at 520bd5dc8. It
## calls the live filterKinMatrix(), makeCEPH(), allTrueNoNA(), isEmpty(),
## relationClassNames and notifyProgress(), which Phase 3 does not change; its
## kinMatrix2LongForm() call is pointed at kinMatrix2LongFormReference(), since
## Phase 6 changes that function.
convertRelationshipsReference <- function(kmat, ped, ids = NULL, updateProgress = NULL) {
  if (!is.null(ids)) {
    kmat <- filterKinMatrix(ids, kmat)
  }
  # No id of `ids` is in `kmat`: a matrix with no cells has no pairs to name.
  if (length(kmat) == 0L) {
    return(data.frame(
      id1 = character(0L), id2 = character(0L), kinship = numeric(0L),
      relation = character(0L), stringsAsFactors = FALSE
    ))
  }
  kin <- kinMatrix2LongFormReference(kmat, removeDups = TRUE)
  ped <- makeCEPH(ped$id, ped$sire, ped$dam)
  r <- character(0L)

  for (i in seq_len(nrow(kin))) {
    id1 <- kin$id1[i]
    id2 <- kin$id2[i]

    ceph1 <- ped[[id1]]
    ceph2 <- ped[[id2]]

    if (id1 == id2) {
      relation <- relationClassNames[["self"]]
    } else if (allTrueNoNA(ceph1$parents == ceph2$parents)) {
      relation <- relationClassNames[["fullSiblings"]]
    } else if (id1 %in% ceph2$parents || id2 %in% ceph1$parents) {
      # one animal is the parent of the other
      relation <- relationClassNames[["parentOffspring"]]
    } else if (!isEmpty(intersect(ceph1$parents, ceph2$parents))) {
      # at least 1 parent is shared
      relation <- relationClassNames[["halfSiblings"]]
    } else if (id1 %in% c(ceph2$pgp, ceph2$mgp) ||
      id2 %in% c(ceph1$pgp, ceph1$mgp)) {
      # one animals is the grandparent of the other
      relation <- relationClassNames[["grandparentGrandchild"]]
    } else if (allTrueNoNA(ceph1$pgp == ceph2$pgp) ||
      allTrueNoNA(ceph1$pgp == ceph2$mgp) ||
      allTrueNoNA(ceph1$mgp == ceph2$pgp) ||
      allTrueNoNA(ceph1$mgp == ceph2$mgp)) {
      # When a full set of grandparents are shared
      relation <- relationClassNames[["fullCousins"]]
    } else if (!isEmpty(intersect(
      c(ceph1$pgp, ceph1$mgp),
      c(ceph2$pgp, ceph2$mgp)
    ))) {
      # When at least one grandparent is in common
      relation <- relationClassNames[["cousinOther"]]
    } else if (allTrueNoNA(ceph1$parents == ceph2$pgp) ||
      allTrueNoNA(ceph1$parents == ceph2$mgp) ||
      allTrueNoNA(ceph2$parents == ceph1$pgp) ||
      allTrueNoNA(ceph2$parents == ceph1$mgp)) {
      # When parents of one proband are the grandparents of the other
      relation <- relationClassNames[["fullAvuncular"]]
    } else if (!isEmpty(intersect(ceph1$parents, c(ceph2$pgp, ceph2$mgp))) ||
      !isEmpty(intersect(ceph2$parents, c(ceph1$pgp, ceph1$mgp)))) {
      # When at least one parent of a proband is the grandparent of the other
      relation <- relationClassNames[["avuncularOther"]]
    } else if (kin$kinship[i] > 0L) {
      relation <- relationClassNames[["other"]]
    } else {
      relation <- relationClassNames[["noRelation"]]
    }

    r <- c(r, relation)

    notifyProgress(updateProgress)
  }
  kin["relation"] <- r
  kin
}

## Phase 4 (group formation): R/fillGroupMembers.R at 520bd5dc8, its
## fillGroupMembersWithSexRatio() call pointed at
## fillGroupMembersWithSexRatioReference() and, since S1072, its
## makeGroupMembers() call at makeGroupMembersReference() (below). It calls the
## live makeGroupNum(), removePotentialSires(), makeAvailable(),
## removeGroupIfNoAvailableAnimals(),
## removeSelectedAnimalFromAvailableAnimals() and isEmpty(), which Phase 4 and
## S1072 do not change.
fillGroupMembersReference <- function(candidates,
                                      currentGroups,
                                      kin,
                                      ped,
                                      harem,
                                      minAge,
                                      numGp,
                                      sexRatio) {
  groupMembers <- makeGroupMembersReference(
    numGp, currentGroups, candidates, ped,
    harem, minAge
  )
  grpNum <- makeGroupNum(numGp)

  if (harem) {
    # Sires were added to groupMembers
    candidates <- removePotentialSires(candidates, minAge, ped)
  }
  if (sexRatio != 0.0) {
    groupMembers <- fillGroupMembersWithSexRatioReference(
      candidates,
      groupMembers,
      grpNum,
      kin,
      ped,
      minAge,
      numGp,
      sexRatio
    )
    return(groupMembers)
  }
  available <- makeAvailable(candidates, numGp)

  # Whoever is already in a group (a harem's sampled sire, a supplied seed
  # animal) keeps his relatives out of that group's pool, as an animal the
  # loop places does below; a group left with no pool is finished. `[`, not
  # `[[`: a member with no relatives is absent from `kin` and gives nothing.
  for (i in seq_len(numGp)) {
    available[[i]] <- setdiff(available[[i]], unlist(kin[groupMembers[[i]]]))
  }
  grpNum <- removeGroupIfNoAvailableAnimals(grpNum, available)

  repeat {
    if (isEmpty(grpNum)) {
      break
    }

    # Select a group at random
    i <- sample(grpNum, 1L)[[1L]]

    # Select an animal that can be added to this group and add it
    id <- sample(available[[i]], 1L)
    groupMembers[[i]] <- c(groupMembers[[i]], id)
    available <-
      removeSelectedAnimalFromAvailableAnimals(available, id, numGp)

    # Remove all relatives from consideration for the group it was added to
    available[[i]] <- setdiff(available[[i]], kin[[id]])
    grpNum <- removeGroupIfNoAvailableAnimals(grpNum, available)
  }
  groupMembers
}

## Phase 4 (group formation): R/fillGroupMembersWithSexRatio.R at 520bd5dc8. It
## calls the live getPotentialSires(), makeAvailable(), calculateSexRatio(),
## removeSelectedAnimalFromAvailableAnimals(),
## removeGroupIfNoAvailableAnimals(), isEmpty() and sexCodes, which Phase 4
## does not change.
fillGroupMembersWithSexRatioReference <-
  function(candidates, groupMembers, grpNum, kin, ped, minAge, numGp,
           sexRatio) {
    potentialSires <- getPotentialSires(candidates, ped, minAge)
    # A male who is not a potential sire (under minAge, or with no birth date)
    # is placed nowhere: calculateSexRatio() counts every male as a male, so he
    # must not fill the female pool.
    males <- ped$id[ped$sex %in% sexCodes[["male"]]]
    availableMales <- makeAvailable(potentialSires, numGp)
    availableFemales <- makeAvailable(setdiff(candidates, males), numGp)

    repeat {
      if (isEmpty(grpNum)) {
        break
      }

      # Select a group at random
      i <- sample(grpNum, 1L)[[1L]]

      # Select an animal that can be added to this group and add it
      ratio <- calculateSexRatio(groupMembers[[i]], ped)
      if (is.na(ratio)) {
        ratio <- 0.0
      } ## no seed animals

      if (ratio < sexRatio) { ## need female
        id <- sample(availableFemales[[i]], 1L)
        availableFemales <-
          removeSelectedAnimalFromAvailableAnimals(availableFemales, id, numGp)
      } else if (abs(sexRatio - calculateSexRatio(groupMembers[[i]], ped,
        additionalMales = 1L
      )) <
        abs(sexRatio - calculateSexRatio(groupMembers[[i]], ped,
          additionalFemales = 1L
        ))) { # may need male
        id <- sample(availableMales[[i]], 1L)
        availableMales <-
          removeSelectedAnimalFromAvailableAnimals(availableMales, id, numGp)
      } else {
        id <- sample(availableFemales[[i]], 1L)
        availableFemales <-
          removeSelectedAnimalFromAvailableAnimals(availableFemales, id,
                                                   numGp)
      }
      groupMembers[[i]] <- c(groupMembers[[i]], id)
      # Remove all relatives from consideration for the group it was added to
      availableMales[[i]] <- setdiff(availableMales[[i]], kin[[id]])
      availableFemales[[i]] <- setdiff(availableFemales[[i]], kin[[id]])
      grpNum <- removeGroupIfNoAvailableAnimals(grpNum, availableMales)
      grpNum <- removeGroupIfNoAvailableAnimals(grpNum, availableFemales)
    }
    groupMembers
  }

## Harem trials (S1072, BACKLOG.md "Breeding Groups: harem trials redo their
## set-up work every trial"): R/initializeHaremGroups.R and R/makeGroupMembers.R
## at 520bd5dc8, the latter's initializeHaremGroups() call pointed at the copy
## here. They call the live getPotentialSires(), groupsWithoutSire() and
## groupSeeds(), which S1072 does not change.
initializeHaremGroupsReference <- function(numGp, currentGroups, candidates,
                                           ped, minAge) {
  groupMembers <- list()
  if (length(currentGroups) > 0L) {
    for (i in seq_along(currentGroups)) {
      currentGroup <- currentGroups[[i]]
      if (length(getPotentialSires(currentGroup, ped, minAge)) > 1L) {
        stop(
          "User selected to form harems with more than one male, ",
          "There are ",
          length(getPotentialSires(currentGroup, ped, minAge)),
          " at least ", minAge, " years old in the current group ",
          i, "."
        )
      }
    }
  }
  needsSire <- groupsWithoutSire(numGp, currentGroups, ped, minAge)
  availableSires <- setdiff(
    getPotentialSires(candidates, ped, minAge), unlist(currentGroups)
  )
  if (length(availableSires) < sum(needsSire)) {
    stop(
      "User selected to form harems in ", numGp, " groups with ",
      "only ", length(availableSires),
      " males at least ",
      minAge, " years old in the list of candidates."
    )
  }

  sires <- character(0L)
  if (any(needsSire)) {
    sires <- sample(availableSires, sum(needsSire), replace = FALSE)
  }
  seeds <- groupSeeds(numGp, currentGroups)
  nextSire <- 0L
  for (i in seq_len(numGp)) {
    if (needsSire[i]) {
      nextSire <- nextSire + 1L
      groupMembers[[i]] <- c(sires[nextSire], seeds[[i]])
    } else {
      groupMembers[[i]] <- seeds[[i]]
    }
  }
  groupMembers
}

makeGroupMembersReference <- function(numGp, currentGroups, candidates, ped,
                                      harem, minAge) {
  groupMembers <- list()
  if (harem) {
    ## Since harems only have a single male, they are inserted during
    ## initialization.
    groupMembers <- initializeHaremGroupsReference(
      numGp, currentGroups, candidates,
      ped, minAge
    )
  } else {
    for (i in seq_len(numGp)) {
      if (length(currentGroups) >= i) {
        groupMembers[[i]] <- currentGroups[[i]]
      } else {
        groupMembers[[i]] <- vector()
      }
    }
  }
  groupMembers
}

## groupAddAssign(): R/groupAddAssign.R at 520bd5dc8, its fillGroupMembers()
## and getAnimalsWithHighKinship() calls pointed at the frozen copies above and
## below. Until S1072 groupAddAssign() itself did not change, so this was
## groupAddAssign() run with those two swapped by mocking (Phases 4 and 6);
## S1072 changes it (the harem set-up is built once per call), so it is a copy.
## It calls the live filterKinMatrix(), checkAncestryRules(),
## .ancestryConflictPairs(), .mergeAncestryBlockPairs(),
## addAnimalsWithNoRelative(), .groupAddAssignExhaustive(), getPotentialSires(),
## groupsWithoutSire(), canonicalizePartition(), notifyProgress(),
## addGroupOfUnusedAnimals() and groupMembersReturn(), which S1072 does not
## change.
groupAddAssignReference <- function(candidates,
                                    kmat,
                                    ped,
                                    currentGroups = list(character(0L)),
                                    threshold = 0.015625, ignore = list(c("F", "F")),
                                    minAge = 1.0, iter = 1000L,
                                    numGp = 1L, harem = FALSE,
                                    sexRatio = 0.0, withKin = FALSE,
                                    maxCandidates = 5L,
                                    exhaustive = FALSE,
                                    maxExhaustiveCandidates = 20L,
                                    exhaustiveTimeLimit = 10.0,
                                    ancestryRules = NULL,
                                    updateProgress = NULL) {
  if (length(currentGroups) > numGp) {
    stop(
      "Cannot have more groups with seed animals than number of ",
      "groups to be formed."
    )
  }
  kmat <- filterKinMatrix(union(candidates, unlist(currentGroups)), kmat)
  kin <- getAnimalsWithHighKinshipReference(
    kmat, ped, threshold, currentGroups, ignore,
    minAge
  )

  # Ancestry guardrails (issue #168, D3/D7): block-severity rules merge
  # their conflicting pairs into `kin` HERE -- upstream of the current-group
  # conflict filter below (seeds never pass through the fill loop, so only
  # that filter can exclude seed-blocked candidates) and upstream of the
  # sampling/exhaustive mode fork, never inside the iter loop (RNG-stream
  # neutrality). Flag rules never touch the search;
  # reportAncestryViolations() computes them post-formation.
  if (!is.null(ancestryRules)) {
    ancestryRules <- checkAncestryRules(ancestryRules)
    if (!("ancestry" %in% names(ped))) {
      stop("nprcgenekeepr: ancestryRules were supplied, but the pedigree ",
        "has no 'ancestry' column.",
        call. = FALSE
      )
    }
    blocked <- .ancestryConflictPairs(
      union(candidates, unlist(currentGroups)), ped, ancestryRules,
      severity = "block"
    )
    # pairs already within the current groups mirror the kinship treatment
    # (getAnimalsWithHighKinship): formation cannot undo an existing
    # co-housing, so they do not constrain the search
    bothInGroups <- blocked$id1 %in% unlist(currentGroups) &
      blocked$id2 %in% unlist(currentGroups)
    kin <- .mergeAncestryBlockPairs(
      kin, blocked[!bothInGroups, , drop = FALSE]
    )
  }

  # Filtering out candidates related to current group members
  conflicts <- unique(c(
    unlist(kin[unlist(currentGroups)]),
    unlist(currentGroups)
  ))
  candidates <- setdiff(candidates, conflicts)


  kin <- addAnimalsWithNoRelative(kin, candidates)

  # Exhaustive mode (issue #146 Slice 2) is a parallel search strategy that
  # bypasses the random-sampling loop below entirely -- scope (D2) and
  # feasibility (D5) are checked, then enumeration replaces sampling.
  if (exhaustive) {
    return(.groupAddAssignExhaustive(
      candidates, kin, currentGroups, ped, minAge, numGp, harem, sexRatio,
      withKin, kmat, maxCandidates, maxExhaustiveCandidates,
      exhaustiveTimeLimit
    ))
  }

  if (harem && sexRatio != 0.0) {
    stop(
      "A harem (harem = TRUE) cannot be formed with a non-zero sexRatio ",
      "(got sexRatio = ", sexRatio, "); use one or the other."
    )
  }

  if (harem &&
      length(getPotentialSires(candidates, ped, minAge)) <
        sum(groupsWithoutSire(numGp, currentGroups, ped, minAge))) {
    stop(
      "User selected to form ",
      numGp,
      " harems with only ",
      length(getPotentialSires(candidates, ped, minAge)),
      " males at least ",
      minAge,
      " years old in the list of candidates."
    )
  }

  # Starting the group assignment simulation. Up to maxCandidates distinct
  # candidate solutions are retained (default 5; issue #125, configurable per
  # issue #146 Slice 1), deduplicated by canonicalized partition content --
  # not merely by score, since two trials with the same score but different
  # membership both count (see canonicalizePartition() below, Dragon R4).
  # Each new trial is compared only against the current up-to-maxCandidates
  # retained candidates, not the full trial history so far
  # (O(iter x maxCandidates), not O(iter^2)): safe because a partition's
  # score is a pure function of its own membership, so a partition once
  # evicted for scoring no better than the retained set can never later
  # re-qualify at that same score.
  retained <- list()

  for (k in 1L:iter) {
    groupMembers <- fillGroupMembersReference(
      candidates, currentGroups, kin, ped, harem,
      minAge, numGp, sexRatio
    )

    # Score the resulting groups
    score <- min(lengths(groupMembers))
    signature <- canonicalizePartition(groupMembers)

    alreadyRetained <- any(vapply(
      retained, function(r) identical(r$signature, signature), logical(1L)
    ))

    if (!alreadyRetained) {
      if (length(retained) < maxCandidates) {
        retained[[length(retained) + 1L]] <- list(
          groupMembers = groupMembers, score = score, signature = signature
        )
      } else {
        retainedScores <- vapply(retained, function(r) r$score, numeric(1L))
        worstIdx <- which.min(retainedScores)
        if (score > retainedScores[worstIdx]) {
          retained[[worstIdx]] <- list(
            groupMembers = groupMembers, score = score, signature = signature
          )
        }
      }
    }

    # Updating the progress bar, if applicable
    notifyProgress(updateProgress)
  }

  # Best candidate first; ties broken by discovery order (order() is not
  # guaranteed stable for all methods, so break ties explicitly rather than
  # relying on it).
  retainedScores <- vapply(retained, function(r) r$score, numeric(1L))
  retained <- retained[order(-retainedScores, seq_along(retained))]

  retained <- lapply(retained, function(r) {
    r$groupMembers <- addGroupOfUnusedAnimals(
      r$groupMembers, candidates, ped, minAge, harem
    )
    r
  })

  groupMembersReturn(retained, withKin, kmat)
}

## Phase 5 (founder statistics): R/calcFounderContributions.R,
## R/calcRetention.R, R/calcFE.R, R/calcFG.R, R/calcFEFG.R and R/calcFGSE.R at
## 520bd5dc8, their calls to each other pointed at these copies. They call the
## live toCharacter(), getFounders() and checkFgDegeneracy(), which Phase 5
## does not change.
calcFounderContributionsReference <- function(ped, caller = "calcFEFG") {
  ped <- toCharacter(ped, headers = c("id", "sire", "dam"))
  partial <- xor(is.na(ped$sire), is.na(ped$dam))
  if (any(partial)) {
    stop(caller, " requires complete parentage (no partial parentage): ",
         "id(s) with exactly one known parent: ", toString(ped$id[partial]),
         ". Resolve partial parentage upstream ",
         "(e.g., qcStudbook() or addUIds()) before calling ", caller, "().")
  }
  founders <- getFounders(ped)
  descendants <- ped$id[!(ped$id %in% founders)]

  d <- matrix(0L, nrow = length(descendants), ncol = length(founders))
  colnames(d) <- founders
  rownames(d) <- descendants

  founderMatrix <- diag(length(founders))
  colnames(founderMatrix) <- rownames(founderMatrix) <- founders

  d <- rbind(founderMatrix, d)
  ## Free the founders-by-founders identity block before the generation loop:
  ## it has been copied into d above and is never referenced again.
  founderMatrix <- NULL
  ## Note: skips generation 0.
  ## The references inside matrix d do not work if ped$sire and ped$dam and
  ## thus gen$sire and gen$dam are factors. See test_calcFE.R
  for (i in seq_len(max(ped$gen))) {
    gen <- ped[(ped$gen == i), ]

    for (j in seq_len(nrow(gen))) {
      ego <- gen$id[j]
      sire <- gen$sire[j]
      dam <- gen$dam[j]
      ## Mendelian 1/2: an individual's founder contributions are the mean of
      ## its two parents' (each parent transmits half of its genome).
      d[ego, ] <- (d[sire, ] + d[dam, ]) / 2L
    }
  }

  currentDesc <- ped$id[ped$population & !(ped$id %in% founders)]
  ## drop = FALSE keeps a single living descendant a one-row matrix (S925).
  d <- d[currentDesc, , drop = FALSE]
  p <- colMeans(d)

  list(p = p, ped = ped)
}

calcRetentionReference <- function(ped, alleles) {
  # ASSUME: Pedigree has no partial parentage
  founders <- getFounders(ped)
  descendants <- ped$id[ped$population & !(ped$id %in% founders)]

  founders <- alleles[(alleles$id %in% founders), c("id", "V1")]
  colnames(founders) <- c("id", "allele")

  alleles <- alleles[
    (alleles$id %in% descendants),
    !(colnames(alleles) %in% c("id", "parent"))
  ]

  retained <- apply(alleles, 2L, function(a) {
    founders$allele %in% a
  })
  retained <- rowSums(retained, na.rm = TRUE) / ncol(retained)
  founders <- cbind(founders, retained)

  founders <- tapply(founders$retained, founders$id, mean)
  founders
}

calcFEFGReference <- function(ped, alleles) {
  ## Founder-contribution algorithm + partial-parentage guard are shared with
  ## calcFE()/calcFG() via calcFounderContributions() (NEW-13/NEW-23). fc$ped is
  ## the toCharacter()-coerced pedigree, fed to calcRetention() exactly as the
  ## pre-refactor code did.
  fc <- calcFounderContributionsReference(ped, "calcFEFG") # nolint: object_usage_linter
  r <- calcRetentionReference(fc$ped, alleles)
  ## Align retention to contributions by NAME before dividing (issue #86,
  ## Dragon D-3): r is id-sorted while fc$p is in getFounders() pedigree-row
  ## order, so a positional p^2 / r yields a silently wrong FG on any
  ## unsorted-founder pedigree. FE (1 / sum(p^2)) has no retention term and is
  ## unaffected by the ordering.
  r <- r[names(fc$p)]
  fe <- 1L / sum(fc$p^2L)
  ## FE is deterministic and always returned; FG hard-fails (NA + warning)
  ## on the same zero-retention silent collapse calcFG guards against.
  if (checkFgDegeneracy(fc$p, r)) {
    return(list(FE = fe, FG = NA_real_))
  }
  list(FE = fe, FG = 1L / sum((fc$p^2L) / r, na.rm = TRUE))
}

calcFGSEReference <- function(ped, alleles) {
  ## Founder contributions (deterministic) and the toCharacter()-coerced
  ## pedigree, shared with calcFG()/calcFEFG() via calcFounderContributions().
  fc <- calcFounderContributionsReference(ped, "calcFG")
  pedc <- fc$ped
  founders <- getFounders(pedc)
  descendants <- pedc$id[pedc$population & !(pedc$id %in% founders)]

  ## Rebuild the per-iteration retention matrix calcRetention() averages: for
  ## each founder allele copy, a 0/1 indicator of presence among the descendant
  ## alleles in each iteration column.
  founderAlleles <- alleles[alleles$id %in% founders, c("id", "V1")]
  colnames(founderAlleles) <- c("id", "allele")
  descAlleles <- alleles[
    alleles$id %in% descendants,
    !(colnames(alleles) %in% c("id", "parent"))
  ]
  retained <- apply(descAlleles, 2L, function(a) founderAlleles$allele %in% a)
  storage.mode(retained) <- "numeric"
  ## Collapse the two copies per founder: F x K matrix in {0, 0.5, 1}; its row
  ## means equal calcRetention() and its rows are founder-id-sorted.
  retentionMatrix <- rowsum(retained, founderAlleles$id) / 2L
  rhat <- rowMeans(retentionMatrix)
  p <- fc$p[names(rhat)] # align contributions to retention rows by NAME
  k <- ncol(retentionMatrix)

  ## Hard-fail: a contributing founder retained in zero drops leaves FG
  ## (and its gradient) undefined -- return NA rather than a finite SE for
  ## a collapsed FG.
  if (checkFgDegeneracy(p, rhat)) {
    return(NA_real_)
  }

  ## Drop non-contributing (p == 0 -> 0/0) and any missing-retention founders so
  ## the SE refers to the same founder set as FG.
  keep <- !is.na(rhat) & rhat > 0L & !is.na(p)
  fg <- 1L / sum((p[keep]^2L) / rhat[keep])
  gradient <- numeric(length(rhat))
  gradient[keep] <- fg^2L * (p[keep]^2L) / (rhat[keep]^2L)
  influence <- as.numeric(crossprod(gradient, retentionMatrix)) # length K
  stats::sd(influence) / sqrt(k)
}

calcFEReference <- function(ped) {
  ## Founder-contribution algorithm + partial-parentage guard are shared with
  ## calcFG()/calcFEFG() via calcFounderContributions() (NEW-13/NEW-23).
  1L / sum(calcFounderContributionsReference(ped, "calcFE")$p^2L) # nolint: object_usage_linter
}

calcFGReference <- function(ped, alleles) {
  ## Founder-contribution algorithm + partial-parentage guard are shared with
  ## calcFE()/calcFEFG() via calcFounderContributions() (NEW-13/NEW-23). fc$ped
  ## is the toCharacter()-coerced pedigree, fed to calcRetention() as before.
  fc <- calcFounderContributionsReference(ped, "calcFG") # nolint: object_usage_linter
  r <- calcRetentionReference(fc$ped, alleles)
  ## Align retention to contributions by NAME before dividing (issue #86,
  ## Dragon D-3): calcRetention() returns r id-sorted (tapply) while fc$p is in
  ## getFounders() pedigree-row order, so a positional p^2 / r pairs the wrong
  ## founders -- a silently wrong FG (e.g. a collapse to 0) on any pedigree
  ## whose founders are not already in sorted id order.
  r <- r[names(fc$p)]
  ## Hard-fail (NA + warning) the silent FG collapse when a contributing founder
  ## is retained in zero drops; the point estimate is unchanged otherwise.
  if (checkFgDegeneracy(fc$p, r)) {
    return(NA_real_)
  }
  1L / sum((fc$p^2L) / r, na.rm = TRUE)
}

## Phase 6 (kinship memory): R/kinMatrix2LongForm.R and
## R/getAnimalsWithHighKinship.R at 520bd5dc8, getAnimalsWithHighKinship()'s
## kinMatrix2LongForm() call pointed at kinMatrix2LongFormReference(). They
## call the live filterThreshold(), filterPairs() and filterAge(), which
## Phase 6 does not change. Phase 6's frozen kinship(), kinshipReference(),
## was deleted by the clean-room rewrite (plan Phase 8, Mark's C3).
kinMatrix2LongFormReference <- function(kinMatrix, removeDups = FALSE) {
  if (removeDups) {
    kinMatrix[upper.tri(kinMatrix)] <- NA
  }

  kmat <- as.data.frame(kinMatrix)
  k <- stack(kmat)
  k["id2"] <- row.names(kmat)

  colnames(k) <- c("kinship", "id1", "id2")
  k$id1 <- as.character(k$id1)

  k <- k[!is.na(k$kinship), ]

  k[, c("id1", "id2", "kinship")]
}

getAnimalsWithHighKinshipReference <- function(kmat, ped, threshold,
                                               currentGroups, ignore, minAge) {
  kin <- kinMatrix2LongFormReference(kmat)

  kin <- filterThreshold(kin, threshold = threshold)
  kin <- filterPairs(kin, ped, ignore = ignore)
  kin <- filterAge(kin, ped, minAge = minAge)

  # Filter out self kinships
  kin <- kin[(kin$id1 != kin$id2), ]

  # Ignore kinship between current group members
  kin <- kin[!((kin$id1 %in% unlist(currentGroups)) &
    (kin$id2 %in% unlist(currentGroups))), ]

  # Converting the kinships to a list
  kin <- tapply(kin$id2, kin$id1, c)
  kin
}

## Mate Pair (S1081, BACKLOG.md:203): reportMatePairs() from
## R/reportMatePairs.R at 520bd5dc8. S1081 changes how it builds its pairs;
## the copy calls the live checkMatePairAncestryArgs(), matchAncestryPairs(),
## emptyMateResult() and .ancestryCoverage(), which S1081 does not change.
## Only the copy's name and its signature's line breaks differ.
reportMatePairsReference <- function(ped, kmat, markerKmat = NULL,
                                     geneticValues = NULL,
                                     minAge = 1L, populationIds = NULL,
                                     exclude = character(0L),
                                     ancestryRules = NULL,
                                     overriddenRules = NULL) {
  assertRequiredColsPresent(
    names(ped), c("id", "sire", "dam", "sex", "age"),
    "reportMatePairs(ped)"
  )
  if (!is.matrix(kmat)) {
    stop("nprcgenekeepr: kmat must be a matrix, as returned by kinship().",
         call. = FALSE)
  }

  # Validated up front and once, so a bad rules argument fails identically on
  # every path below -- including the two early returns. NULL when no rules
  # were given: every ancestry branch below is then skipped.
  ancestry <- checkMatePairAncestryArgs(ped, ancestryRules, overriddenRules)

  if (!is.null(populationIds)) {
    kmat <- filterKinMatrix(populationIds, kmat)
  }
  # Only animals recorded male or female are paired. The Mate Pair page counts
  # the rest with the same function, so the two cannot disagree.
  paired <- !rownames(kmat) %in% matePairLeftOutIds(ped, kmat)
  kmat <- kmat[paired, paired, drop = FALSE]

  if (nrow(kmat) == 0L || ncol(kmat) == 0L) {
    return(emptyMateResult(ped, ancestry))
  }

  kin <- kinMatrix2LongForm(kmat, removeDups = TRUE)
  kin <- filterPairs(kin, ped, ignore = list(
    c(sexCodes[["male"]], sexCodes[["male"]]),
    c(sexCodes[["female"]], sexCodes[["female"]])
  ))

  if (nrow(kin) == 0L) {
    return(emptyMateResult(ped, ancestry))
  }

  # Normalize id1/id2 (whichever happened to land where in the matrix) to
  # sireId (male) / damId (female) -- only animals recorded male or female
  # reach filterPairs() above, which drops male-male and female-female pairs,
  # so every surviving row is opposite-sex.
  sex1 <- ped$sex[match(kin$id1, ped$id)]
  isSire1 <- sex1 == sexCodes[["male"]]
  kin <- data.frame(
    sireId = ifelse(isSire1, kin$id1, kin$id2),
    damId = ifelse(isSire1, kin$id2, kin$id1),
    kinship = kin$kinship,
    stringsAsFactors = FALSE
  )
  # Every candidate pair, before any screen: its animals are the coverage
  # universe (the same animals as pairs + excluded, by conservation).
  candidateIds <- unique(c(kin$sireId, kin$damId))

  sireAge <- ped$age[match(kin$sireId, ped$id)]
  damAge <- ped$age[match(kin$damId, ped$id)]
  ageOk <- ((sireAge >= minAge) | is.na(sireAge)) &
    ((damAge >= minAge) | is.na(damAge))

  excludedAge <- kin[!ageOk, c("sireId", "damId"), drop = FALSE]
  excludedAge$reason <- rep("under minimum age", nrow(excludedAge))
  kin <- kin[ageOk, , drop = FALSE]

  userOk <- !(kin$sireId %in% exclude | kin$damId %in% exclude)
  excludedUser <- kin[!userOk, c("sireId", "damId"), drop = FALSE]
  excludedUser$reason <- rep("user-excluded", nrow(excludedUser))
  kin <- kin[userOk, , drop = FALSE]

  excluded <- rbind(excludedAge, excludedUser)
  rownames(excluded) <- NULL

  # The ancestry screen runs LAST (D5): a pair that already failed the age or
  # user screen keeps that reason and is not counted as an ancestry match, and
  # marker/genetic-value enrichment below is never computed for a blocked
  # pair. block => excluded (reason "ancestry rule"); flag, and a block rule
  # the caller overrode, stay in `pairs` and are annotated further below.
  if (!is.null(ancestry)) {
    hit <- matchAncestryPairs(kin$sireId, kin$damId, ped, ancestry$rules)
    overridden <- !is.na(hit$rule) & hit$rule %in% ancestry$overrideKeys
    blocked <- !is.na(hit$severity) & hit$severity == "block" & !overridden
    ancestryStatus <- rep(NA_character_, nrow(kin))
    ancestryStatus[!is.na(hit$rule)] <- "violation"
    ancestryStatus[overridden] <- "overridden"

    excluded$ancestryRule <- rep(NA_character_, nrow(excluded))
    excluded <- rbind(excluded, data.frame(
      sireId = kin$sireId[blocked], damId = kin$damId[blocked],
      reason = rep("ancestry rule", sum(blocked)),
      ancestryRule = hit$rule[blocked], stringsAsFactors = FALSE
    ))
    rownames(excluded) <- NULL

    ancestryRule <- hit$rule[!blocked]
    ancestrySeverity <- hit$severity[!blocked]
    ancestryStatus <- ancestryStatus[!blocked]
    kin <- kin[!blocked, , drop = FALSE]
  }

  # kin may legitimately be 0-row here (every candidate pair excluded). The
  # merges below are 0-row-safe by construction (match()/%in%/any() on empty
  # vectors resolve to correct no-ops) -- but the scalar-recycling assumption
  # for a brand-new column is NOT: `df$col <- NA_real_` errors ("replacement
  # has 1 row, data has 0") on a 0-row data.frame rather than recycling, so
  # every new column below is explicitly length-matched via rep(..., nrow()).
  kin$markerKinship <- rep(NA_real_, nrow(kin))
  if (!is.null(markerKmat)) {
    bothGenotyped <- kin$sireId %in% rownames(markerKmat) &
      kin$damId %in% rownames(markerKmat)
    if (any(bothGenotyped)) {
      kin$markerKinship[bothGenotyped] <- markerKmat[
        cbind(kin$sireId[bothGenotyped], kin$damId[bothGenotyped])
      ]
    }
  }

  kin$sireIndivMeanKin <- rep(NA_real_, nrow(kin))
  kin$sireGu <- rep(NA_real_, nrow(kin))
  kin$damIndivMeanKin <- rep(NA_real_, nrow(kin))
  kin$damGu <- rep(NA_real_, nrow(kin))
  if (!is.null(geneticValues) && !is.null(geneticValues$report)) {
    rpt <- geneticValues$report
    sireIdx <- match(kin$sireId, rpt$id)
    damIdx <- match(kin$damId, rpt$id)
    kin$sireIndivMeanKin <- rpt$indivMeanKin[sireIdx]
    kin$sireGu <- rpt$gu[sireIdx]
    kin$damIndivMeanKin <- rpt$indivMeanKin[damIdx]
    kin$damGu <- rpt$gu[damIdx]
  }

  rownames(kin) <- NULL
  if (is.null(ancestry)) {
    return(list(pairs = kin, excluded = excluded))
  }
  # Appended AFTER the existing eight columns so consumers indexing them are
  # undisturbed when rules are active (D6c).
  kin$ancestryRule <- ancestryRule
  kin$ancestrySeverity <- ancestrySeverity
  kin$ancestryStatus <- ancestryStatus
  list(
    pairs = kin, excluded = excluded,
    ancestryCoverage = .ancestryCoverage(candidateIds, ped, ancestry$rules)
  )
}

## Realized Relatedness (S1082, BACKLOG.md:203): markerRealizedRelatednessVariance()
## from R/markerRealizedRelatednessVariance.R at 520bd5dc8 (unchanged until
## S1082). S1082 changes which pairs it lists; the copy calls the live
## convertRelationships() and .hillWeirVarianceR(), which S1082 does not change
## (Phase 3's equivalence tests pin convertRelationships() to
## convertRelationshipsReference(), which takes minutes on the example). Only
## the copy's name and its signature's line breaks differ.
markerRealizedRelatednessVarianceReference <- function(kmat, ped, nChr,
                                                       mapLength, ids = NULL) {
  if (is.null(ped) || !is.data.frame(ped) ||
    !all(c("id", "sire", "dam") %in% names(ped))) {
    stop("markerRealizedRelatednessVariance() requires a pedigree data ",
         "frame with 'id', 'sire', and 'dam' columns.")
  }
  if (!is.numeric(nChr) || length(nChr) != 1L || is.na(nChr) || nChr <= 0L) {
    stop("nChr must be a single positive integer (chromosome count).")
  }
  if (!is.numeric(mapLength) || length(mapLength) != 1L || is.na(mapLength) ||
    mapLength <= 0L) {
    stop("mapLength must be a single positive number (total genetic map ",
         "length in Morgans).")
  }

  rel <- convertRelationships(kmat, ped, ids)
  l <- mapLength / nChr

  rel$R <- 2L * rel$kinship
  rel$varR <- vapply(rel$relation, .hillWeirVarianceR, numeric(1L),
                      l = l, nChr = nChr)
  rel$sdR <- sqrt(rel$varR)
  rel[c("id1", "id2", "kinship", "relation", "R", "varR", "sdR")]
}

## CRAN plan Phase 2 (S1095, BACKLOG.md:16): .getAncestorsOnPath() from
## R/getAncestors.R at 520bd5dc8 (unchanged until S1095). S1095 makes the walk
## look each animal up once, where the copy searches every id of the tree at
## each step (findLoops() and countLoops() on the example take about 1.0 and
## 1.3 s with it). Only the copy's name and its two recursive calls differ.
getAncestorsOnPathReference <- function(id, ptree, path) {
  if (is.na(id) || !id %in% names(ptree)) {
    return(character(0L))
  }

  if (id %in% path) {
    cycle <- c(path[match(id, path):length(path)], id)
    stop(
      "getAncestors: the pedigree contains a cycle (an animal is its own ",
      "ancestor): ", paste(cycle, collapse = " -> "), ". Each id is a sire ",
      "or dam of the one before it; correct the sire and dam entries for ",
      "these ids.",
      call. = FALSE
    )
  }
  path <- c(path, id)

  sire <- ptree[[id]]$sire
  dam <- ptree[[id]]$dam

  if (!is.na(sire)) {
    sAnc <- getAncestorsOnPathReference(sire, ptree, path)
    sireLineage <- c(sire, sAnc)
  } else {
    sireLineage <- character(0L)
  }

  if (!is.na(dam)) {
    dAnc <- getAncestorsOnPathReference(dam, ptree, path)
    damLineage <- c(dam, dAnc)
  } else {
    damLineage <- character(0L)
  }

  c(sireLineage, damLineage)
}
