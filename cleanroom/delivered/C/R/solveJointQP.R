## The nodes' row positions in the order of SPEC.md's separation rules: by
## gen, then by first position x, then by id in byte order.
.separationOrder <- function(id, x, gen) {
  order(gen, x, id, method = "radix")
}

## The separation constraints x[right] - x[left] >= gap, as a data frame of
## the row positions left and right and the gap, in SPEC.md's numbering.
.separationConstraints <- function(id, x, gen, isUnion, minSep) {
  ord <- .separationOrder(id, x, gen)
  left <- ord[-length(ord)]
  right <- ord[-1L]
  same <- gen[left] == gen[right]
  left <- left[same]
  right <- right[same]
  gap <- minSep / c(1.0, 2.0, 4.0)[1L + isUnion[left] + isUnion[right]]
  data.frame(left = left, right = right, gap = as.double(gap))
}

## The row position of the reference node: the leftmost node of the row with
## the most nodes, the first such row by gen.
.referenceNode <- function(id, x, gen) {
  ord <- .separationOrder(id, x, gen)
  rowsGen <- sort(unique(gen))
  counts <- tabulate(match(gen, rowsGen), length(rowsGen))
  widest <- rowsGen[which.max(counts)]
  ord[gen[ord] == widest][1L]
}

## The rows of P for one placed mating (mates, union, offspring), each a
## list of its columns and values; NULL when the mating is not placed.
.matingTerms <- function(m, id, matingUnits, duplicates, childEdges,
                         wSpouse, alignChild, wUnion) {
  anchor <- matingUnits$anchor[m]
  if (is.na(anchor)) return(NULL)
  unionId <- matingUnits$id[m]
  nonAnchor <- matingUnits$nonAnchor[m]
  dupRow <- which(duplicates$realId %in% nonAnchor &
                    duplicates$matingUnitId %in% unionId)
  other <- if (length(dupRow) > 0L) duplicates$id[dupRow[1L]] else nonAnchor
  s <- match(other, id)
  if (is.na(s)) return(NULL)
  a <- match(anchor, id)
  u <- match(unionId, id)
  offspring <- match(childEdges$to[childEdges$from %in% unionId], id)
  offspring <- offspring[!is.na(offspring)]
  w <- sqrt(length(offspring)^(-alignChild))
  c(
    list(list(cols = c(a, s), vals = c(sqrt(wSpouse), -sqrt(wSpouse))),
         list(cols = c(u, a, s),
              vals = c(sqrt(wUnion), -sqrt(wUnion) / 2.0,
                       -sqrt(wUnion) / 2.0))),
    lapply(offspring, function(o) {
      list(cols = c(o, a, s), vals = c(w, -w / 2.0, -w / 2.0))
    })
  )
}

## The penalty table P of SPEC.md's objective: one row per term, one column
## per node, in the nodes' row order.
.penaltyMatrix <- function(id, matingUnits, duplicates, childEdges,
                           reference, wSpouse, alignChild, wUnion, wDup) {
  matingTerms <- lapply(seq_len(nrow(matingUnits)), .matingTerms, id = id,
                        matingUnits = matingUnits, duplicates = duplicates,
                        childEdges = childEdges, wSpouse = wSpouse,
                        alignChild = alignChild, wUnion = wUnion)
  singleParents <- setdiff(childEdges$from, matingUnits$id)
  pulled <- duplicates$realId %in% id &
    !(duplicates$realId %in% childEdges$to) &
    !(duplicates$realId %in% singleParents)
  dupTerms <- lapply(which(pulled), function(r) {
    list(cols = match(c(duplicates$id[r], duplicates$realId[r]), id),
         vals = c(sqrt(wDup), -sqrt(wDup)))
  })
  terms <- c(unlist(matingTerms, recursive = FALSE), dupTerms,
             list(list(cols = reference, vals = 1e-5)))
  cols <- lapply(terms, `[[`, "cols")
  pmat <- matrix(0.0, length(terms), length(id))
  pmat[cbind(rep(seq_along(terms), lengths(cols)), unlist(cols))] <-
    unlist(lapply(terms, `[[`, "vals"))
  pmat
}

## The nodes' final horizontal positions: a data frame of id, x and gen in
## the row order of provisionalPos, from one quadratic program (SPEC.md).
.solveJointQP <- function(provisionalPos, matingUnits, duplicates,
                          childEdges, wSpouse = 2.0, alignChild = 1.5,
                          wUnion = 2.0, wDup = 1.0, minSep = 1.0) {
  id <- provisionalPos$id
  x <- provisionalPos$x
  gen <- provisionalPos$gen
  n <- length(id)
  isUnion <- id %in% matingUnits$id
  cons <- .separationConstraints(id, x, gen, isUnion, minSep)
  pmat <- .penaltyMatrix(id, matingUnits, duplicates, childEdges,
                         .referenceNode(id, x, gen), wSpouse, alignChild,
                         wUnion, wDup)
  # nolint next: object_usage_linter. Supplied in helpers/penaltyCrossprod.R.
  dmat <- .penaltyCrossprod(pmat)
  diag(dmat) <- diag(dmat) + 1e-8
  low <- pmin(cons$left, cons$right)
  high <- pmax(cons$left, cons$right)
  leftFirst <- cons$left < cons$right
  aind <- matrix(c(rep(2L, nrow(cons)), low, high), nrow = 3L, byrow = TRUE)
  amat <- matrix(c(ifelse(leftFirst, -1.0, 1.0), ifelse(leftFirst, 1.0, -1.0)),
                 nrow = 2L, byrow = TRUE)
  fit <- quadprog::solve.QP.compact(Dmat = dmat, dvec = numeric(n),
                                    Amat = amat, Aind = aind,
                                    bvec = cons$gap, meq = 0L)
  data.frame(id = id, x = fit$solution, gen = gen)
}
