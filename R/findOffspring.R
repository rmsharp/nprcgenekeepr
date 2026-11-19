## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Count total offspring for each animal
#'
#' Part of Genetic Value Analysis
#'
#' @param probands character vector of egos for which offspring should be
#' counted and returned.
#' @param ped the pedigree information in datatable format.  Pedigree
#' (req. fields: id, sire, dam).
#' This requires complete pedigree information.
#' Ids given as numbers or as a factor in \code{sire} and \code{dam} are taken
#' as their text.
#' @return A named integer vector containing the offspring counts for each
#' animal in \code{probands}. The names are set to the IDs from
#' \code{probands}, and an ID that is not a parent in \code{ped} gets 0.
#'
#' @export
#' @examples
#' library(nprcgenekeepr)
#' examplePedigree <- nprcgenekeepr::examplePedigree
#' breederPed <- qcStudbook(examplePedigree,
#'   minSireAge = 2,
#'   minDamAge = 2,
#'   reportChanges = FALSE,
#'   reportErrors = FALSE
#' )
#' focalAnimals <- breederPed$id[!(is.na(breederPed$sire) &
#'   is.na(breederPed$dam)) &
#'   is.na(breederPed$exit)]
#' ped <- setPopulation(ped = breederPed, ids = focalAnimals)
#' trimmedPed <- trimPedigree(probands = focalAnimals, ped = breederPed)
#' probands <- ped$id[ped$population]
#' totalOffspring <- findOffspring(probands, ped)
findOffspring <- function(probands, ped) {
  sires <- tapply(ped$id, idsAsText(ped$sire), length)
  dams <- tapply(ped$id, idsAsText(ped$dam), length)
  offspring <- c(sires, dams)

  idx <- match(probands, names(offspring))
  offspring <- offspring[idx]
  names(offspring)[is.na(idx)] <- probands[is.na(idx)]
  offspring[is.na(idx)] <- 0L

  offspring
}
