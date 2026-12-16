# Generate a genetic value report for a pedigree

This is the main function for the Genetic Value Analysis.

## Usage

``` r
reportGV(
  ped,
  guIter = 1000L,
  guThresh = 1L,
  pop = NULL,
  byID = TRUE,
  updateProgress = NULL,
  breedingTable = NULL,
  gestationTable = NULL,
  breedingAgeDefault = NULL,
  gestationDefault = NULL,
  kinshipOverrides = NULL,
  twinRelations = NULL,
  guCutoff = NULL,
  zScoreCutoff = NULL,
  axisPriority = NULL,
  offspringPed = NULL
)
```

## Arguments

- ped:

  The pedigree information in data.frame format

- guIter:

  Integer indicating the number of iterations for the gene-drop
  analysis. Default is 1000 iterations

- guThresh:

  Integer indicating the threshold number of animals for defining a
  unique allele. Default considers an allele "unique" if it is found in
  only 1 animal.

- pop:

  Character vector with animal IDs to consider as the population of
  interest. The default is NULL: an existing `population` column of
  `ped` is used if there is one, otherwise all animals.

- byID:

  Logical variable of length 1 that is passed through to eventually be
  used by
  [`alleleFreq()`](https://github.com/rmsharp/nprcgenekeepr/reference/alleleFreq.md),
  which calculates the count of each allele in the provided vector. If
  `byID` is TRUE and ids are provided, the function will only count the
  unique alleles for an individual (homozygous alleles will be counted
  as 1).

- updateProgress:

  Function or NULL. If this function is defined, it will be called once
  at the start and then once for each animal processed by the gene drop,
  to update a
  [`shiny::Progress`](https://rdrr.io/pkg/shiny/man/Progress.html)
  object.

- breedingTable:

  Optional data.frame overriding the bundled per-species minimum
  breeding ages used by the unknown-parent mean-kinship correction.
  `NULL` (the default) uses the bundled
  [`speciesGestation`](https://github.com/rmsharp/nprcgenekeepr/reference/speciesGestation.md)
  table.

- gestationTable:

  Optional data.frame overriding the bundled per-species gestation
  windows used by the correction's conception window. `NULL` uses the
  bundled table.

- breedingAgeDefault:

  Optional numeric fallback minimum breeding age (years) for species
  absent from the table. `NULL` uses the built-in 2 years.

- gestationDefault:

  Optional integer fallback gestation window (days) for species absent
  from the table. `NULL` uses the built-in 210 days.

- kinshipOverrides:

  Optional data.frame of outside-information kinship overrides (`id1`,
  `id2`, `kinship`; the coefficient *f*, not relatedness *r*) applied to
  the kinship matrix before mean kinship and the unknown-parent
  correction. `NULL` (the default) leaves the pedigree-derived matrix
  unchanged. Ids outside the analysis set are warn-dropped (the run is
  not aborted). An override REFINES the named kinship cell; it does not
  suppress the `+ sexMean / 2` unknown-parent correction, which is kept
  for every animal missing one parent. See
  [`applyKinshipOverrides`](https://github.com/rmsharp/nprcgenekeepr/reference/applyKinshipOverrides.md).

- twinRelations:

  Optional data.frame of declared twin pairs (`id1`, `id2`, `code`)
  passed straight through to the internal
  [`kinship`](https://github.com/rmsharp/nprcgenekeepr/reference/kinship.md)
  call; only `code == "MZ twin"` rows affect the computed matrix. `NULL`
  (the default) is a complete no-op, matching today's behavior. See
  [`kinship`](https://github.com/rmsharp/nprcgenekeepr/reference/kinship.md)'s
  own `twinRelations` documentation for the full correction mechanism
  and precondition.

- guCutoff:

  Optional numeric genome-uniqueness threshold passed through to
  `orderReport` (internal), above which an animal qualifies for the
  high-uniqueness ranking tier. `NULL` (the default) resolves to `10L`.
  Not to be confused with `guThresh`, above, which is the unrelated
  allele-rarity threshold used to *compute* `gu` itself.

- zScoreCutoff:

  Optional numeric mean-kinship z-score threshold passed through to
  `orderReport` (internal), at or below which an animal qualifies for
  the low-kinship ranking tier. `NULL` (the default) resolves to `0.25`.

- axisPriority:

  Optional string, one of `"gu"` or `"mk"`, passed through to
  `orderReport` (internal), naming which axis's cutoff-filter is applied
  first when ranking. `NULL` (the default) resolves to `"gu"`, today's
  behavior.

- offspringPed:

  Pedigree to count each analyzed animal's offspring in, for
  `totalOffspring`, `livingOffspring` and `nLivingOffspring`. It needs
  `id`, `sire` and `dam` columns and every analyzed animal. `NULL` (the
  default) counts in `ped`. The Genetic Value tab passes the pedigree it
  received, before cutting it to the analyzed animals and their
  ancestors.

## Value

An object of class `nprcgenekeeprGV`: a list with elements `report` (a
dataframe with the genetic value report, with animals ranked in order of
descending value; it carries both a `gu` column and a `guSE` column –
the Monte Carlo sampling standard error of each genome uniqueness
estimate, see
[`calcGUSE`](https://github.com/rmsharp/nprcgenekeepr/reference/calcGUSE.md)),
`kinship` (the kinship matrix), `gu` (a dataframe with a `gu` column of
genome uniqueness values and a `guSE` column of their standard errors;
`gu` and `guSE` are reported as 0 for unknown-origin both-unknown
"Undetermined" animals, whose apparent uniqueness is an artifact of
unknown parentage), `fe` (founder equivalents), `fg` (founder genome
equivalents), `fgSE` (the Monte Carlo sampling standard error of `fg`,
computed from the same gene drop as `fg`; a single colony-level number,
`NA` when a contributing founder is retained in zero gene-drop
iterations – see
[`calcFGSE`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFGSE.md)),
`neGD` (gene diversity retained in the founding gene pool,
`1 - 1 / (2 * fg)`; a colony-level scalar beside `fg`, `NA` when `fg` is
`NA`; see
[`calcGeneDiversity`](https://github.com/rmsharp/nprcgenekeepr/reference/calcGeneDiversity.md)),
`neSexRatio` (the demographic sex-ratio effective size,
`4 * nMale * nFemale / (nMale + nFemale)`, over the current living
breeders – a different population than `fg` and `neGD`; `0` when a
breeding sex is absent; see
[`calcNeSexRatio`](https://github.com/rmsharp/nprcgenekeepr/reference/calcNeSexRatio.md)),
`neVariance` (the variance effective size, the mean-adjusted Crow-Kimura
form `(N * kbar - 1) / (kbar - 1 + Vk / kbar)` over the same current
living breeders; `NA` when fewer than two living breeders; see
[`calcNeVariance`](https://github.com/rmsharp/nprcgenekeepr/reference/calcNeVariance.md)),
`maleFounders` and `femaleFounders` (dataframes of the known male and
female founder records), `nMaleFounders` and `nFemaleFounders` (the
counts of those founders), `total` (the total number of known founders),
and `nLivingOffspring` (the number of different living animals in
`offspringPed` whose sire or dam is in the population;
[`summary()`](https://rdrr.io/r/base/summary.html) prints it as Live
Offspring). The report's `totalOffspring` column counts each animal's
offspring in `offspringPed`, and `livingOffspring` those of them that
are living, whether or not they are in the population. An animal is
living when its `status` is `"ALIVE"` or, with no `status` column, when
it has no `exit` date. `fg`, `fgSE` and `neGD` come from a gene drop
that ignores genotypes; it is the same gene drop that gives `gu` when
the pedigree has none. The founder lists hold only *known* founders: an
animal with both parents unknown whose id was generated to stand in for
an unknown parent is left out, because that placeholder may be a known
founder, another animal in the population, or an animal outside it. `fe`
and `fg`, by contrast, count every animal with both parents unknown as a
separate, unrelated founder (see
[`calcFEFG`](https://github.com/rmsharp/nprcgenekeepr/reference/calcFEFG.md)),
so they can differ from `total`. `report` also carries a `flagged`
column (issue \#127): `TRUE` for a one-unknown-parent animal left
uncorrected by `correctUnknownParentMeanKinship()` for lack of an
eligible breeding-age peer cohort (or a missing birth date); `FALSE` for
every other animal, including one-unknown-parent animals that were
successfully corrected and all fully-known/both-unknown animals (which
are never candidates for this correction).

## Details

The pedigree `ped` must have the columns `id`, `sire`, `dam`, `gen`
(generation number) and `sex`. If any is missing, `reportGV` stops
before doing any calculation, with a message naming every missing
column.

The population of interest (see `pop`) must hold at least 2 animals,
because the report ranks animals against one another. With fewer,
`reportGV` stops before doing any calculation, with a message giving the
number of animals.

Reported genome uniqueness (`gu`) is set to 0 for "Undetermined" animals
– those with both parents unknown (U-id aware) and no recorded origin –
because their apparent uniqueness is an artifact of unknown parentage
(decline-to-credit policy). Imports (both parents unknown but with a
recorded origin) and all other animals are unaffected, and
[`calcGU`](https://github.com/rmsharp/nprcgenekeepr/reference/calcGU.md)
itself is unchanged.

## Examples

``` r
library(nprcgenekeepr)
examplePedigree <- nprcgenekeepr::examplePedigree
breederPed <- qcStudbook(examplePedigree,
  minSireAge = 2, minDamAge = 2,
  reportChanges = FALSE,
  reportErrors = FALSE
)
focalAnimals <- breederPed$id[!(is.na(breederPed$sire) &
  is.na(breederPed$dam)) &
  is.na(breederPed$exit)]
ped <- setPopulation(ped = breederPed, ids = focalAnimals)
trimmedPed <- trimPedigree(probands = focalAnimals, ped = breederPed)
probands <- ped$id[ped$population]
ped <- trimPedigree(probands = probands, ped = ped,
  removeUninformative = FALSE,
  addBackParents = FALSE
)
## guIter = 50 only keeps the example fast. With so few iterations `fg` and
## `fgSE` can be degenerate, and a warning about that may be printed.
geneticValue <- reportGV(ped,
  guIter = 50, # should be >= 1000
  guThresh = 3,
  byID = TRUE,
  updateProgress = NULL
)
#> Warning: Founder genome equivalents undefined: founder(s) with positive contribution were retained in 0 of the gene-drop iterations; raise the number of iterations (K).
#> Warning: Founder genome equivalents undefined: founder(s) with positive contribution were retained in 0 of the gene-drop iterations; raise the number of iterations (K).
trimmedGeneticValue <- reportGV(trimmedPed,
  guIter = 50, # should be >= 1000
  guThresh = 3,
  byID = TRUE,
  updateProgress = NULL
)
rpt <- trimmedGeneticValue[["report"]]
kmat <- trimmedGeneticValue[["kinship"]]
f <- trimmedGeneticValue[["total"]]
mf <- trimmedGeneticValue[["maleFounders"]]
ff <- trimmedGeneticValue[["femaleFounders"]]
nmf <- trimmedGeneticValue[["nMaleFounders"]]
nff <- trimmedGeneticValue[["nFemaleFounders"]]
fe <- trimmedGeneticValue[["fe"]]
fg <- trimmedGeneticValue[["fg"]]
```
