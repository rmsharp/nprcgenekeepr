## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' Tabulate offspring counts, optionally with the living offspring
#'
#' Optionally also find the number of each proband's offspring that are alive.
#'
#' @param probands character vector of egos for which offspring should be
#' counted.
#' @param ped the pedigree information in datatable format.  Pedigree
#' (req. fields: id, sire, dam; \code{status} or \code{exit} is also read
#' when \code{considerPop} is \code{TRUE}).
#' This is the complete pedigree.
#' Ids given as numbers or as a factor in \code{sire} and \code{dam} are taken
#' as their text.
#' @param considerPop logical value indicating whether to add the number of
#' each proband's offspring that are alive (\code{livingOffspring}), whether
#' or not those offspring are in the population. An animal is alive as in
#' \code{\link{isLivingAnimal}}: its \code{status} is \code{"ALIVE"} or, in a
#' pedigree with no \code{status} column, it has no \code{exit} date; in a
#' pedigree with neither column every animal is. Default is \code{FALSE}.
#' @return A dataframe containing the column \code{totalOffspring} (and
#' \code{livingOffspring} when \code{considerPop} is \code{TRUE}). The animal
#' ids are the data frame row names when \code{probands} are unique;
#' duplicated \code{probands} give sequential row names.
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
#' trimmedPed <- trimPedigree(focalAnimals, breederPed)
#' probands <- ped$id[ped$population]
#' counts <- offspringCounts(probands, ped)
offspringCounts <- function(probands, ped, considerPop = FALSE) {
  totalOffspring <- findOffspring(probands, ped)
  results <- as.data.frame(totalOffspring)

  if (considerPop) {
    living <- ped[isLivingAnimal(ped), ]
    livingOffspring <- findOffspring(probands, living)
    results <- cbind(results, livingOffspring)
  }
  results
}
