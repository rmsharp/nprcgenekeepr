# Rank animals by the app's Combined (kinship - uniqueness) score

Part of Genetic Value Analysis

## Usage

``` r
rankCombined(report)
```

## Arguments

- report:

  a data.frame of genetic value results with numeric columns
  `indivMeanKin` and `gu`, such as the `report` element of the list
  [`reportGV`](https://github.com/rmsharp/nprcgenekeepr/reference/reportGV.md)
  returns. A `value` column is optional; when present, its
  `"Undetermined"` animals are ranked last. Every other column is
  returned unchanged.

## Value

`report` in the Combined order, with its `rank` column (added last when
absent) set to the integers 1 to the number of rows.

## Details

Puts a genetic value report in the order the Genetic Value Analysis tab
shows by default, its *Combined (kinship - uniqueness)* ranking scheme.
[`reportGV`](https://github.com/rmsharp/nprcgenekeepr/reference/reportGV.md)
itself orders its report in tiers, the tab's *Categorical (priority
order)* scheme; the tab calls this function for its default, so a script
and the app rank animals the same way.

Each animal's score is its mean kinship (`indivMeanKin`) minus its
genome uniqueness (`gu`), each measured in standard deviations from the
average of all the animals in `report`, the `"Undetermined"` ones too,
as
[`reportGV`](https://github.com/rmsharp/nprcgenekeepr/reference/reportGV.md)'s
`zScores` column is for mean kinship. Animals are ranked from the
smallest score up. Measured this way both values count: genome
uniqueness is a percentage and mean kinship a much smaller coefficient,
so their plain difference would rank animals by genome uniqueness alone.
When every animal has the same value of one of the two, the other alone
decides the order. Animals that
[`reportGV`](https://github.com/rmsharp/nprcgenekeepr/reference/reportGV.md)
rates `"Undetermined"` in its `value` column (founders with no recorded
origin) come last, in score order among themselves. Animals with equal
scores keep the order they had in `report`, and an animal missing either
value comes after every scored animal but before the `"Undetermined"`
ones.

## See also

[`reportGV`](https://github.com/rmsharp/nprcgenekeepr/reference/reportGV.md),
[`rankSubjects`](https://github.com/rmsharp/nprcgenekeepr/reference/rankSubjects.md)

## Examples

``` r
library(nprcgenekeepr)
focal <- as.character(nprcgenekeepr::focalAnimals$id)
ped <- setPopulation(nprcgenekeepr::examplePedigree, focal)
ped <- trimPedigree(probands = focal, ped = ped)
set.seed(1L)
rpt <- reportGV(ped, guIter = 200L)$report
combined <- rankCombined(rpt)
head(combined[, c("id", "indivMeanKin", "gu", "value", "rank")])
#>        id indivMeanKin    gu      value rank
#> 2  KZM9RB  0.003292539 72.25 High Value    1
#> 5  01QRQ4  0.003727064 56.75 High Value    2
#> 1  1SPLS8  0.010663266 76.75 High Value    3
#> 3  WK89I9  0.012121545 67.50 High Value    4
#> 40 RVHVTZ  0.005431382 44.50 High Value    5
#> 4  CFD12A  0.011388376 59.75 High Value    6
```
