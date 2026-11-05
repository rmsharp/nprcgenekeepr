# Returns a list of the parent-child edges, the ordered mate pairs with
# their numbers of children, and the reported individuals as text.
.extractKinship2Structure <- function(pedLike, displayedIds = pedLike$id) {
  id <- pedLike$id
  findex <- pedLike$findex
  mindex <- pedLike$mindex
  withFather <- which(findex > 0L)
  withMother <- which(mindex > 0L)
  parentChildEdges <- data.frame(
    child = id[c(withFather, withMother)],
    parent = id[c(findex[withFather], mindex[withMother])],
    role = rep(c("father", "mother"),
               c(length(withFather), length(withMother))),
    stringsAsFactors = FALSE
  )
  withBoth <- which(findex > 0L & mindex > 0L)
  pairKey <- paste(findex[withBoth], mindex[withBoth])
  distinctKeys <- unique(pairKey)
  firstChild <- withBoth[match(distinctKeys, pairKey)]
  matePairs <- data.frame(
    parent1 = id[findex[firstChild]],
    parent2 = id[mindex[firstChild]],
    nChildren = tabulate(match(pairKey, distinctKeys), length(distinctKeys)),
    stringsAsFactors = FALSE
  )
  list(
    parentChildEdges = parentChildEdges,
    matePairs = matePairs,
    individuals = as.character(displayedIds)
  )
}
