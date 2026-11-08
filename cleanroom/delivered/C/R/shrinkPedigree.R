## The bit size of the present rows: 2 per non-founder less 1 per founder,
## an integer. sireIdx and damIdx are the parents' row positions (NA when
## unknown) and present marks the rows still in the pedigree.
.bitSize <- function(sireIdx, damIdx, present) {
  founder <- is.na(sireIdx[present]) & is.na(damIdx[present])
  as.integer(2L * sum(!founder) - sum(founder))
}

## Which rows are parents of a present row: a logical vector over all rows.
.isParent <- function(sireIdx, damIdx, present) {
  parent <- logical(length(present))
  parents <- c(sireIdx[present], damIdx[present])
  parent[parents[!is.na(parents)]] <- TRUE
  parent & present
}

## The removal pass of SPEC.md on rows given by their parents' positions:
## returns a list of present, sireIdx and damIdx after the pass (promoted
## offspring with both parents NA) and removed, the positions of the rows
## removed, in the order removed.
.removalPass <- function(sireIdx, damIdx, present, avail) {
  removed <- integer(0L)
  ## 1. unavailable leaves, until there is none
  repeat {
    leaves <- which(present & !avail &
                      !.isParent(sireIdx, damIdx, present))
    if (length(leaves) == 0L) break
    present[leaves] <- FALSE
    removed <- c(removed, leaves)
  }
  ## 2. couples, listed and qualified once
  both <- which(present & !is.na(sireIdx) & !is.na(damIdx))
  if (length(both) > 0L) {
    key <- paste(sireIdx[both], damIdx[both])
    first <- !duplicated(key)
    coupleSire <- sireIdx[both][first]
    coupleDam <- damIdx[both][first]
    nChildren <- tabulate(match(key, key[first]), sum(first))
    sireCount <- tabulate(match(coupleSire, coupleSire), length(coupleSire))
    damCount <- tabulate(match(coupleDam, coupleDam), length(coupleDam))
    qualify <- which(nChildren == 1L &
                       sireCount[match(coupleSire, coupleSire)] == 1L &
                       damCount[match(coupleDam, coupleDam)] == 1L)
    child <- both[first]
    for (j in qualify) {
      s <- coupleSire[j]
      d <- coupleDam[j]
      founders <- is.na(sireIdx[c(s, d)]) & is.na(damIdx[c(s, d)])
      if (all(founders) && !avail[s] && !avail[d]) {
        sireIdx[child[j]] <- NA_integer_
        damIdx[child[j]] <- NA_integer_
        present[c(s, d)] <- FALSE
        removed <- c(removed, s, d)
      }
    }
  }
  ## 3. childless founders, once
  childless <- which(present & is.na(sireIdx) & is.na(damIdx) &
                       !.isParent(sireIdx, damIdx, present))
  present[childless] <- FALSE
  list(present = present, sireIdx = sireIdx, damIdx = damIdx,
       removed = c(removed, childless))
}

## Stops with SPEC.md's message for the first check the input fails;
## returns list(genotyped, affected) read as logical vectors.
.checkShrinkInput <- function(ped, genotyped, affected, maxBits) {
  missingCols <- setdiff(c("id", "sire", "dam"), names(ped))
  if (length(missingCols) > 0L) {
    stop("Pedigree is missing ", toString(missingCols), call. = FALSE)
  }
  if (!is.data.frame(ped)) stop("ped must be a data frame", call. = FALSE)
  n <- nrow(ped)
  if (length(genotyped) != n) {
    stop("genotyped must be the same length as nrow(ped) (", n, ")",
         call. = FALSE)
  }
  genotyped <- as.logical(genotyped)
  if (anyNA(genotyped)) {
    stop("NA values not allowed in genotyped vector.", call. = FALSE)
  }
  if (is.null(affected)) affected <- ped[["affected"]]
  if (is.null(affected)) affected <- rep(FALSE, n)
  if (length(affected) != n) {
    stop("affected must be the same length as nrow(ped) (", n, ")",
         call. = FALSE)
  }
  affected <- suppressWarnings(as.logical(affected))
  if (!is.numeric(maxBits) || length(maxBits) != 1L || is.na(maxBits)) {
    stop("maxBits must be one number", call. = FALSE)
  }
  id <- as.character(ped$id)
  sire <- as.character(ped$sire)
  dam <- as.character(ped$dam)
  if (anyNA(id) || !all(nzchar(id))) {
    stop("No id may be missing or empty", call. = FALSE)
  }
  if (anyDuplicated(id) > 0L) stop("No id may appear twice", call. = FALSE)
  parents <- c(sire, dam)
  if (!all(parents[!is.na(parents)] %in% id)) {
    stop("Every sire and dam must be NA or an id in ped", call. = FALSE)
  }
  if (length(intersect(sire[!is.na(sire)], dam[!is.na(dam)])) > 0L) {
    stop("An animal cannot be both a sire and a dam", call. = FALSE)
  }
  list(genotyped = genotyped, affected = affected)
}

## The pedigree trimmed to the animals that keep it informative, with the
## ids removed by each trim, the bit sizes and the pedigree sizes (SPEC.md).
shrinkPedigree <- function(ped, genotyped, affected = NULL, maxBits = 16L) {
  read <- .checkShrinkInput(ped, genotyped, affected, maxBits)
  genotyped <- read$genotyped
  affected <- read$affected
  p <- ped
  p$id <- as.character(p$id)
  p$sire <- as.character(p$sire)
  p$dam <- as.character(p$dam)
  id <- p$id
  n <- length(id)
  state <- list(present = rep(TRUE, n), sireIdx = match(p$sire, id),
                damIdx = match(p$dam, id), removed = integer(0L))
  bitSize <- .bitSize(state$sireIdx, state$damIdx, state$present)

  ## first trim
  state <- .removalPass(state$sireIdx, state$damIdx, state$present,
                        genotyped)
  unavail <- state$removed

  ## second trim
  noninform <- integer(0L)
  while (any(state$present)) {
    leaf <- state$present &
      !.isParent(state$sireIdx, state$damIdx, state$present)
    parentsAvail <- !is.na(state$sireIdx) & !is.na(state$damIdx) &
      genotyped[state$sireIdx] & genotyped[state$damIdx]
    parentsAvail[is.na(parentsAvail)] <- FALSE
    hide <- leaf & genotyped & (is.na(affected) | !affected) & parentsAvail
    state <- .removalPass(state$sireIdx, state$damIdx, state$present,
                          genotyped & !hide)
    if (length(state$removed) == 0L) break
    noninform <- c(noninform, state$removed)
  }
  pedSizeIntermed <- sum(state$present)
  bitSize <- c(bitSize, .bitSize(state$sireIdx, state$damIdx, state$present))

  ## third trim
  third <- integer(0L)
  while (bitSize[length(bitSize)] > maxBits && any(state$present)) {
    candidate <- state$present & genotyped &
      !.isParent(state$sireIdx, state$damIdx, state$present)
    known <- !is.na(affected)
    tiers <- list(!known, known & !affected, known & affected)
    pool <- integer(0L)
    for (tier in tiers) {
      pool <- which(candidate & tier)
      if (length(pool) > 0L) break
    }
    if (length(pool) == 0L) break
    pool <- pool[order(id[pool], method = "radix")]
    best <- NULL
    bestSize <- NA_integer_
    for (k in pool) {
      avail <- genotyped
      avail[k] <- FALSE
      trial <- .removalPass(state$sireIdx, state$damIdx, state$present,
                            avail)
      size <- .bitSize(trial$sireIdx, trial$damIdx, trial$present)
      if (is.null(best) || size < bestSize) {
        best <- trial
        bestSize <- size
      }
    }
    state <- best
    third <- c(third, best$removed)
    bitSize <- c(bitSize, bestSize)
  }

  keep <- which(state$present)
  promoted <- is.na(state$sireIdx) & is.na(state$damIdx)
  p$sire[promoted] <- NA_character_
  p$dam[promoted] <- NA_character_
  keptGenotyped <- genotyped[keep]
  names(keptGenotyped) <- id[keep]
  list(
    ped = p[keep, , drop = FALSE],
    idTrimmed = id[c(unavail, noninform, third)],
    idList = list(unavail = id[unavail], noninform = id[noninform],
                  affected = id[third]),
    bitSize = bitSize,
    genotyped = keptGenotyped,
    pedSizeOriginal = n,
    pedSizeIntermed = pedSizeIntermed,
    pedSizeFinal = length(keep)
  )
}
