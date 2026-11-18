## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Correction script for the dataset smallPed (N1, S1189; pedkindraw's
## docs/planning/gaps-and-shared-code-plan.md section 3.4, ruling R99).
##
## smallPed's gen column differed from findGeneration()'s in 8 of its 17
## animals: B, E, J, K, N and O, which have no recorded parent, were stored at
## generation 1 or 2, and L and M at the generation of one of their parents.
## kinship() computes a generation's animals in row order, so dam N, stored at
## her son M's generation but after him, reset their kinship to 0 (0.25 with
## findGeneration()'s generations). This script sets gen to findGeneration()'s
## generations, kept as doubles, and changes nothing else. It stops unless
## every other part of the data frame is identical to the saved one, and it
## refuses to run on a smallPed that is already corrected.
##
## Run from the project root: Rscript data-raw/correctSmallPedGen.R

pkgload::load_all(".", quiet = TRUE)

old <- local({
  env <- new.env()
  load(file.path("data", "smallPed.RData"), envir = env)
  env$smallPed
})
corrected <- findGeneration(old$id, old$sire, old$dam)
if (isTRUE(all(old$gen == corrected))) {
  stop("smallPed's gen is already findGeneration()'s; nothing to correct.")
}

smallPed <- old
smallPed$gen <- as.numeric(corrected)

others <- setdiff(names(old), "gen")
stopifnot(
  identical(names(smallPed), names(old)),
  identical(attributes(smallPed), attributes(old)),
  identical(smallPed[others], old[others]),
  is.double(smallPed$gen),
  sum(smallPed$gen != old$gen) == 8L
)

save(smallPed, file = file.path("data", "smallPed.RData"), compress = "gzip",
     version = 2L)
