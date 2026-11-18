## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' One simulation: a simulated pedigree and its kinship matrix
#'
#' Draws one simulated pedigree with \code{makeSimPed} and returns its kinship
#' matrix. \code{createSimKinships} and \code{cumulateSimKinships} each call it
#' once per simulation, so the two cannot drift apart. The draw comes first and
#' the kinship second; changing that order changes every seeded result.
#'
#' A drawn parent can come from its offspring's own or a later generation, so
#' the generations are computed for each simulated pedigree after the draw
#' (\code{simulatedGenerations}), not taken from \code{ped}.
#'
#' @param ped pedigree the caller has prepared (a data.frame or data.table with
#'        \code{id}, \code{sire} and \code{dam} columns; a \code{gen} column
#'        is not read).
#' @param allSimParents list made up of lists where the internal list has the
#'        offspring ID \code{id}, a vector of representative sires
#'        (\code{sires}), and a vector of representative dams (\code{dams}).
#' @param twinRelations optional data.frame of twin pairs passed to
#'        \code{kinship}; \code{NULL} (the default) means none.
#' @param verbose logical vector of length one that indicates whether to print
#'        a message when a sire or dam is unknown and has no representatives.
#' @return the kinship matrix of one simulated pedigree.
#'
#' @noRd
.simulateKinship <- function(ped, allSimParents, twinRelations = NULL,
                             verbose = FALSE) {
  simPed <- makeSimPed(ped, allSimParents, verbose = verbose)
  kinship(
    simPed$id, simPed$sire,
    simPed$dam, simulatedGenerations(ped, simPed),
    twinRelations = twinRelations
  )
}

#' The generations of one simulated pedigree
#'
#' \code{findGeneration} of the drawn pedigree, a parent that has no row read
#' as unknown, as \code{kinship} reads it. Stops when a draw makes an animal
#' its own ancestor (\code{drawnLoopStop}).
#'
#' @param ped the pedigree before the draw.
#' @param simPed the pedigree \code{makeSimPed} drew from \code{ped}, row for
#'        row.
#' @return the generation of each row of \code{simPed}.
#'
#' @noRd
simulatedGenerations <- function(ped, simPed) {
  ids <- simPed$id
  sire <- simPed$sire
  dam <- simPed$dam
  sire[!sire %in% ids] <- NA
  dam[!dam %in% ids] <- NA
  gen <- suppressWarnings(findGeneration(ids, sire, dam))
  if (anyNA(gen)) {
    drawnLoopStop(ped, ids, sire, dam, gen)
  }
  gen
}

#' Stop when a drawn parent makes an animal its own ancestor
#'
#' Names each animal whose drawn sire or dam is the animal itself or one of
#' its descendants, with that parent, and says where to look. An animal below
#' such a loop, with no generation only because of it, is not named.
#'
#' @param ped the pedigree before the draw.
#' @param ids the ids of the drawn pedigree.
#' @param sire,dam its sires and dams, a parent with no row as \code{NA}.
#' @param gen its generations, \code{NA} where none could be found.
#' @return nothing; it stops when it names an animal.
#'
#' @noRd
drawnLoopStop <- function(ped, ids, sire, dam, gen) {
  labels <- character(0L)
  for (row in which(is.na(gen))) {
    drawn <- c(sire = sire[[row]], dam = dam[[row]])
    drawn[!is.na(c(ped$sire[[row]], ped$dam[[row]]))] <- NA
    loops <- vapply(drawn, function(parent) {
      !is.na(parent) &&
        (parent == ids[[row]] ||
           ids[[row]] %in% ancestorsOf(parent, ids, sire, dam))
    }, logical(1L))
    if (any(loops)) {
      labels[[ids[[row]]]] <- paste0(
        ids[[row]], " (",
        paste(names(drawn)[loops], drawn[loops], collapse = ", "), ")"
      )
    }
  }
  if (length(labels) > 0L) {
    stop("A drawn parent makes an animal its own ancestor: ",
         toString(labels), ". Check the possible parents listed for ",
         toString(names(labels)), ".", call. = FALSE)
  }
}

#' All the ancestors of one animal
#'
#' Follows sires and dams up the pedigree; an id met again is not followed
#' twice, so a loop ends the walk.
#'
#' @param animal one id.
#' @param ids,sire,dam the pedigree's ids, sires and dams.
#' @return the ids of the animal's ancestors.
#'
#' @noRd
ancestorsOf <- function(animal, ids, sire, dam) {
  found <- character(0L)
  frontier <- animal
  while (length(frontier) > 0L) {
    rows <- match(frontier, ids)
    parents <- c(sire[rows], dam[rows])
    frontier <- setdiff(parents[!is.na(parents)], found)
    found <- c(found, frontier)
  }
  found
}
