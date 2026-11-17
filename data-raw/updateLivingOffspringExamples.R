## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Update script for three shipped genetic value results: qcPedGvReport,
## pedWithGenotypeReport and finalRpt (Mark's ruling D4, S1178; BACKLOG.md
## "What `livingOffspring` and "Live Offspring" count").
##
## Since S1178 a report's livingOffspring column counts each animal's living
## offspring (isLivingAnimal()), whether or not they were analyzed, and
## reportGV() returns nLivingOffspring, the number of different living animals
## whose sire or dam was analyzed. These three objects were made before that
## (see R/data.R), from all 280 animals of qcPed or pedWithGenotype, so this
## script gives them the new counts and changes nothing else: no new gene drop
## is run, so gu, fe, fg and every other value stay as they were. It stops
## unless every other value is identical to the saved one.
##
## Run from the project root: Rscript data-raw/updateLivingOffspringExamples.R

pkgload::load_all(".", quiet = TRUE)

## The living offspring of each id, as offspringCounts(considerPop = TRUE)
## counts them; the column keeps its saved type (integer or double).
livingCounts <- function(ids, ped, like) {
  counts <- offspringCounts(ids, ped, considerPop = TRUE)$livingOffspring
  counts <- unname(counts)
  storage.mode(counts) <- storage.mode(like)
  counts
}

## The number of different living animals whose sire or dam is in ids, as
## reportGV() counts nLivingOffspring.
distinctLiving <- function(ids, ped) {
  hasAnalyzedParent <- idsAsText(ped$sire) %in% ids |
    idsAsText(ped$dam) %in% ids
  length(unique(idsAsText(ped$id)[isLivingAnimal(ped) & hasAnalyzedParent]))
}

## A data frame's attributes in name order: assigning a column can reorder
## them (row.names after class) without changing any of them.
sortedAttributes <- function(x) {
  a <- attributes(x)
  a[order(names(a))]
}

## Stop unless old and new differ only in the named report column and the
## added element.
checkOnlyCountsChanged <- function(old, new, name) {
  others <- setdiff(names(old$report), "livingOffspring")
  stopifnot(
    identical(names(new), c(names(old), "nLivingOffspring")),
    identical(class(new), class(old)),
    identical(old[setdiff(names(old), "report")],
              new[setdiff(names(new), c("report", "nLivingOffspring"))]),
    identical(old$report[others], new$report[others]),
    identical(sortedAttributes(old$report), sortedAttributes(new$report))
  )
  message(name, ": ", sum(old$report$livingOffspring !=
                            new$report$livingOffspring),
          " of ", nrow(new$report), " livingOffspring values changed; ",
          "nLivingOffspring ", new$nLivingOffspring)
}

updateResult <- function(gv, ped) {
  stopifnot(is.null(gv$nLivingOffspring))
  gv$report$livingOffspring <-
    livingCounts(gv$report$id, ped, gv$report$livingOffspring)
  gv$nLivingOffspring <- distinctLiving(gv$report$id, ped)
  gv
}

oldQc <- nprcgenekeepr::qcPedGvReport
qcPedGvReport <- updateResult(oldQc, nprcgenekeepr::qcPed)
checkOnlyCountsChanged(oldQc, qcPedGvReport, "qcPedGvReport")

oldGeno <- nprcgenekeepr::pedWithGenotypeReport
pedWithGenotypeReport <- updateResult(oldGeno, nprcgenekeepr::pedWithGenotype)
checkOnlyCountsChanged(oldGeno, pedWithGenotypeReport, "pedWithGenotypeReport")

oldFinal <- nprcgenekeepr::finalRpt
finalRpt <- oldFinal
for (part in names(finalRpt)) {
  finalRpt[[part]]$livingOffspring <-
    livingCounts(finalRpt[[part]]$id, nprcgenekeepr::qcPed,
                 finalRpt[[part]]$livingOffspring)
  others <- setdiff(names(oldFinal[[part]]), "livingOffspring")
  stopifnot(identical(oldFinal[[part]][others], finalRpt[[part]][others]),
            identical(sortedAttributes(oldFinal[[part]]),
                      sortedAttributes(finalRpt[[part]])))
  message("finalRpt$", part, ": ",
          sum(oldFinal[[part]]$livingOffspring !=
                finalRpt[[part]]$livingOffspring),
          " of ", nrow(finalRpt[[part]]), " livingOffspring values changed")
}
stopifnot(identical(names(finalRpt), names(oldFinal)))

save(qcPedGvReport, file = file.path("data", "qcPedGvReport.RData"),
     compress = "gzip")
save(pedWithGenotypeReport,
     file = file.path("data", "pedWithGenotypeReport.RData"), compress = "gzip")
save(finalRpt, file = file.path("data", "finalRpt.RData"), compress = "gzip")
