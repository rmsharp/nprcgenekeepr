## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## What livingOffspring counts (Mark's rulings S1178, BACKLOG.md "What
## `livingOffspring` and "Live Offspring" count"): each analyzed animal's
## offspring that are alive (isLivingAnimal(): status ALIVE, or with no status
## column no exit date), whether or not the offspring were analyzed (D1, D3);
## summary()'s "Live Offspring" line counts each living offspring once (D2).

## Ten animals. The analyzed animals (population TRUE) are A, B, C, E and F.
## A sires D, E, F, G and I; B is the dam of D, E and I; C of F and G; F is the
## dam of J, whose sire K is not analyzed. E died (an exit date); every other
## animal is alive. D, G, I and J are alive but not analyzed.
## Living offspring: A 4 (D, F, G, I), B 2 (D, I), C 2 (F, G), E 0, F 1 (J);
## the distinct living offspring of the analyzed animals are D, F, G, I and J
## (5), while the per-animal counts add up to 9.
## Today's rule (offspring among the analyzed animals, alive or not) gives
## A 2 (E, F), B 1 (E), C 1 (F), E 0, F 0, and a summary line of 4.
livingOffspringStudbook <- function() {
  data.frame(
    id = c("A", "B", "C", "K", "D", "E", "F", "G", "I", "J"),
    sire = c(NA, NA, NA, NA, "A", "A", "A", "A", "A", "K"),
    dam = c(NA, NA, NA, NA, "B", "B", "C", "C", "B", "F"),
    sex = c("M", "F", "F", "M", "M", "F", "F", "M", "F", "M"),
    gen = c(0L, 0L, 0L, 0L, 1L, 1L, 1L, 1L, 1L, 2L),
    exit = as.Date(c(NA, NA, NA, NA, NA, "2020-06-01", NA, NA, NA, NA)),
    population = c(TRUE, TRUE, TRUE, FALSE, FALSE, TRUE, TRUE, FALSE, FALSE,
                   FALSE),
    stringsAsFactors = FALSE
  )
}

## reportGV() on the studbook above (seed 1, 50 iterations), the result
## test_reportGV.R and test_summary.nprcgenekeeprGV.R both read.
livingOffspringReport <- function() {
  withr::with_seed(1L, reportGV(livingOffspringStudbook(), guIter = 50L))
}

## The living-offspring counts the studbook above is built to give, in the
## order of livingOffspringProbands.
livingOffspringProbands <- c("A", "B", "C", "E", "F")
livingOffspringExpected <- c(4L, 2L, 2L, 0L, 1L)

## Each id's offspring in ped that isLivingAnimal() takes as alive, counted
## with plain vector tests (no findOffspring()), sire and dam read as text.
countLivingOffspring <- function(ids, ped) {
  alive <- isLivingAnimal(ped)
  sires <- as.character(ped$sire)
  dams <- as.character(ped$dam)
  vapply(as.character(ids), function(parent) {
    sum(alive & ((!is.na(sires) & sires == parent) |
                   (!is.na(dams) & dams == parent)))
  }, integer(1L), USE.NAMES = FALSE)
}

## The number of different animals in ped that isLivingAnimal() takes as
## alive and whose sire or dam is one of ids.
countDistinctLivingOffspring <- function(ids, ped) {
  ids <- as.character(ids)
  alive <- isLivingAnimal(ped)
  hasParent <- as.character(ped$sire) %in% ids |
    as.character(ped$dam) %in% ids
  length(unique(as.character(ped$id[alive & hasParent])))
}
