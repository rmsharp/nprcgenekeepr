# Genetic-value report for qcPed

qcPedGvReport is a genetic value report for illustrative purposes only.
It is used in examples and unit tests with the nprcgenekeepr package. It
was created using the following commands.

- set.seed(10)

- qcPedGvReport \<- reportGV(nprcgenekeepr::qcPed, guIter = 10000)

- save(qcPedGvReport, file = "data/qcPedGvReport.RData")

Its `livingOffspring` column and `nLivingOffspring` were later updated
to what `reportGV` now gives, without a new gene drop; every other value
is as the commands above made it.

## Usage

``` r
qcPedGvReport
```

## Format

An object of class `list` (inherits from `nprcgenekeeprGV`) of length
15.

## Examples

``` r
qcPedGvReport <- nprcgenekeepr::qcPedGvReport
```
