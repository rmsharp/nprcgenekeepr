# Simulated Kinships with Partial Parentage

## Introduction

This vignette provides a quick example of how to estimate kinship
coefficients using simulation. The same setup is run with 10, 100 and
500 simulations to illustrate the type of kinship coefficient estimate
variance you can expect with a simple pedigree exhibiting partial
parentage for some of the members.

### Anticipation of further uses of this kinship estimation method

Retention of founder alleles is a primary driving force behind this
package of utilities. This example is intentionally overly simplistic to
clearly illustrate this one aspect of the methodology used with
realistic pedigrees.

In this example, some of the potential parents are not members of the
example pedigree and thus, by definition, have a kinship coefficient of
0.0 with all other pedigree members.

In practice most or all of the potential parents will be members of the
same pedigree and will potentially have nonzero kinship coefficients
with other pedigree members.

#### Identification of potential parents

This example writes its lists of potential parents by hand.
**getPotentialParents** builds them from a pedigree: for each animal
born at the center that has a birth date and a missing sire or dam, it
lists the animals old enough, and present at the right time, to be that
parent, from the birth and exit dates and the species’ breeding ages and
gestation length. Each element of its result holds *id*, *sires* and
*dams*, as the lists in *allSimParents* below do, so the result can be
passed to **createSimKinships** as it is. The Potential Parents tab of
the Shiny application shows the same lists.

A planned capability will also use timestamped transactional location
data to identify potential parents for animals with a missing parent.

### Creation of example pedigree[^1]

The example uses the package’s small pedigree, **smallPed**, which is
shown after the setup code below. All of its animals have identifiers
that are single letters of the alphabet.

Each `simParent_n` list names one animal (*id*) and the animals that
could be its sire (*sires*) and its dam (*dams*). In each simulated
pedigree, a parent that is not recorded is drawn at random from the
animal’s list, and a recorded parent is always kept. This example gives
lists to *B*, *E*, *J*, *K* and *N*, which have neither parent recorded,
and to *A*, which has no recorded dam. *A*’s sire, *Q*, is recorded, so
the *Q* in `simParent_1` changes nothing. *O* and *Q* have no list and
stay founders. Potential parents can come from the pedigree itself or
from outside it: the identifiers with an underscore, such as `s1_1` and
`d3_1`, are not in **smallPed**.

To give some potential parents more weight than others, list them more
than once: each is drawn in proportion to the number of times it is
listed.

``` r

knitr::opts_chunk$set(echo = TRUE)
library(knitr) # nolint: undesirable_function_linter
library(nprcgenekeepr) # nolint: undesirable_function_linter
library(stringi) # nolint: undesirable_function_linter
## kableExtra is optional: it styles the tables when it is installed.
kable_styling <- if (requireNamespace("kableExtra", quietly = TRUE)) { # nolint: object_name_linter
  kableExtra::kable_styling
} else {
  function(kable_input, ...) kable_input
}

ped <- nprcgenekeepr::smallPed
simParent_1 <- list( # nolint: object_name_linter
  id = "A", # nolint: object_name_linter
  sires = "Q",
  dams = c("d1_1", "d1_2", "d1_3", "d1_4")
)
simParent_2 <- list( # nolint: object_name_linter
  id = "B", # nolint: object_name_linter
  sires = c("s1_1", "s1_2", "s1_3"),
  dams = c("d1_1", "d1_2", "d1_3", "d1_4")
)
simParent_3 <- list( # nolint: object_name_linter
  id = "E", # nolint: object_name_linter
  sires = c("A", "C", "s1_1"),
  dams = c("d3_1", "B")
)
simParent_4 <- list( # nolint: object_name_linter
  id = "J", # nolint: object_name_linter
  sires = c("A", "C", "s1_1"),
  dams = c("d3_1", "B")
)
simParent_5 <- list( # nolint: object_name_linter
  id = "K", # nolint: object_name_linter
  sires = c("A", "C", "s1_1"),
  dams = c("d3_1", "d1_2")
)
simParent_6 <- list( # nolint: object_name_linter
  id = "N", # nolint: object_name_linter
  sires = c("A", "C", "s1_2"),
  dams = c("d3_1", "B")
)
allSimParents <- list(
  simParent_1, simParent_2, simParent_3,
  simParent_4, simParent_5, simParent_6
)

extractKValue <- function(kValue, id1, id2, simulation) {
  row <- kValue$id_1 == id1 & kValue$id_2 == id2
  vapply(paste0("sim_", simulation), function(column) kValue[[column]][row],
         numeric(1L))
}
```

``` r

ped[, c("id", "sire", "dam", "sex")]
```

    ##    id sire  dam sex
    ## 1   A    Q <NA>   M
    ## 2   B <NA> <NA>   F
    ## 3   C    A    B   M
    ## 4   D    A    B   M
    ## 5   E <NA> <NA>   F
    ## 6   F    D    E   F
    ## 7   G    D    E   F
    ## 8   H    A    B   M
    ## 9   I    A    J   F
    ## 10  J <NA> <NA>   F
    ## 11  K <NA> <NA>   F
    ## 12  L    C    K   F
    ## 13  M    A    N   M
    ## 14  N <NA> <NA>   F
    ## 15  O <NA> <NA>   F
    ## 16  P    M    O   F
    ## 17  Q <NA> <NA>   M

### Small Example

This is the simulation. Only the pairs whose kinship varies between the
simulated pedigrees are counted, and the first 10 of them are printed.
The last column, `se`, is the standard error of each pair’s mean
kinship: its standard deviation divided by the square root of the number
of simulations. It says how far the mean could still move if many more
simulations were run.

Before running these simulations, take time to look at the help pages of
the package functions used here to see what they expect as arguments and
what they return. (*extractKValue* is defined in the setup code above,
not in the package.)

``` r

?createSimKinships
?kinshipMatricesToKValues
?countKinshipValues
?summarizeKinshipValues
```

``` r

# Only set this seed if you want to get the same simulation results each time.
set.seed(1L)
n <- 10L
simKinships <- createSimKinships(ped, allSimParents, pop = ped$id, n = n)
kValues <- kinshipMatricesToKValues(simKinships)
extractKValue(kValues, id1 = "A", id2 = "F", simulation = 1L:n)
```

    ##  sim_1  sim_2  sim_3  sim_4  sim_5  sim_6  sim_7  sim_8  sim_9 sim_10 
    ## 0.1875 0.1875 0.1875 0.1250 0.2500 0.1875 0.1875 0.2500 0.2500 0.1875

``` r

counts <- countKinshipValues(kValues)
counts$kIds[1L:3L]
```

    ## [[1]]
    ## [1] "A" "A"
    ## 
    ## [[2]]
    ## [1] "A" "B"
    ## 
    ## [[3]]
    ## [1] "A" "C"

``` r

counts$kValues[1L:3L]
```

    ## [[1]]
    ## [1] 0.5
    ## 
    ## [[2]]
    ## [1] 0
    ## 
    ## [[3]]
    ## [1] 0.25

``` r

counts$kCounts[1L:3L]
```

    ## [[1]]
    ## [1] 10
    ## 
    ## [[2]]
    ## [1] 10
    ## 
    ## [[3]]
    ## [1] 10

``` r

stats_10 <- summarizeKinshipValues(counts)
nrow(stats_10[stats_10$sd > 0.0, ])
```

    ## [1] 113

``` r

kable(head(stats_10[stats_10$sd > 0.0, ], 10L), longtable = TRUE) |>
  kable_styling(
    latex_options = c("striped", "repeat_header"),
    repeat_header_method = "replace",
    repeat_header_text = "\\textit{(continued)}"
  )
```

|  | id_1 | id_2 | min | secondQuartile | mean | median | thirdQuartile | max | sd | se |
|:---|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | A | E | 0.000 | 0.1250 | 0.15000 | 0.12500 | 0.25000 | 0.2500 | 0.0790569 | 0.0250000 |
| 6 | A | F | 0.125 | 0.1875 | 0.20000 | 0.18750 | 0.25000 | 0.2500 | 0.0395285 | 0.0125000 |
| 7 | A | G | 0.125 | 0.1875 | 0.20000 | 0.18750 | 0.25000 | 0.2500 | 0.0395285 | 0.0125000 |
| 9 | A | I | 0.250 | 0.2500 | 0.32500 | 0.34375 | 0.37500 | 0.3750 | 0.0574335 | 0.0181621 |
| 10 | A | J | 0.000 | 0.0000 | 0.15000 | 0.18750 | 0.25000 | 0.2500 | 0.1148671 | 0.0363242 |
| 11 | A | K | 0.000 | 0.1250 | 0.11250 | 0.12500 | 0.12500 | 0.1250 | 0.0395285 | 0.0125000 |
| 12 | A | L | 0.125 | 0.1875 | 0.18125 | 0.18750 | 0.18750 | 0.1875 | 0.0197642 | 0.0062500 |
| 13 | A | M | 0.250 | 0.2500 | 0.28750 | 0.25000 | 0.31250 | 0.3750 | 0.0527046 | 0.0166667 |
| 14 | A | N | 0.000 | 0.0000 | 0.07500 | 0.00000 | 0.12500 | 0.2500 | 0.1054093 | 0.0333333 |
| 16 | A | P | 0.125 | 0.1250 | 0.14375 | 0.12500 | 0.15625 | 0.1875 | 0.0263523 | 0.0083333 |

A larger simulation

``` r

set.seed(1L)
n <- 100L
simKinships <- createSimKinships(ped, allSimParents, pop = ped$id, n = n)
kValues <- kinshipMatricesToKValues(simKinships)
extractKValue(kValues, id1 = "A", id2 = "F", simulation = 1L:10L)
```

    ##  sim_1  sim_2  sim_3  sim_4  sim_5  sim_6  sim_7  sim_8  sim_9 sim_10 
    ## 0.1875 0.1875 0.1875 0.1250 0.2500 0.1875 0.1875 0.2500 0.2500 0.1875

``` r

counts <- countKinshipValues(kValues)
counts$kIds[1L:3L]
```

    ## [[1]]
    ## [1] "A" "A"
    ## 
    ## [[2]]
    ## [1] "A" "B"
    ## 
    ## [[3]]
    ## [1] "A" "C"

``` r

counts$kValues[1L:3L]
```

    ## [[1]]
    ## [1] 0.5
    ## 
    ## [[2]]
    ## [1] 0
    ## 
    ## [[3]]
    ## [1] 0.25

``` r

counts$kCounts[1L:3L]
```

    ## [[1]]
    ## [1] 100
    ## 
    ## [[2]]
    ## [1] 100
    ## 
    ## [[3]]
    ## [1] 100

``` r

stats_100 <- summarizeKinshipValues(counts)
nrow(stats_100[stats_100$sd > 0.0, ])
```

    ## [1] 113

``` r

kable(head(stats_100[stats_100$sd > 0.0, ], 10L), longtable = TRUE) |>
  kable_styling(
    latex_options = c("striped", "repeat_header"),
    repeat_header_method = "replace",
    repeat_header_text = "\\textit{(continued)}"
  )
```

|  | id_1 | id_2 | min | secondQuartile | mean | median | thirdQuartile | max | sd | se |
|:---|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | A | E | 0.000 | 0.06250 | 0.1350000 | 0.12500 | 0.2500 | 0.2500 | 0.0951474 | 0.0095147 |
| 6 | A | F | 0.125 | 0.15625 | 0.1925000 | 0.18750 | 0.2500 | 0.2500 | 0.0475737 | 0.0047574 |
| 7 | A | G | 0.125 | 0.15625 | 0.1925000 | 0.18750 | 0.2500 | 0.2500 | 0.0475737 | 0.0047574 |
| 9 | A | I | 0.250 | 0.25000 | 0.3156250 | 0.31250 | 0.3750 | 0.3750 | 0.0535771 | 0.0053577 |
| 10 | A | J | 0.000 | 0.00000 | 0.1312500 | 0.12500 | 0.2500 | 0.2500 | 0.1071541 | 0.0107154 |
| 11 | A | K | 0.000 | 0.00000 | 0.1250000 | 0.12500 | 0.2500 | 0.2500 | 0.0940127 | 0.0094013 |
| 12 | A | L | 0.125 | 0.12500 | 0.1875000 | 0.18750 | 0.2500 | 0.2500 | 0.0470063 | 0.0047006 |
| 13 | A | M | 0.250 | 0.25000 | 0.3093750 | 0.31250 | 0.3750 | 0.3750 | 0.0520833 | 0.0052083 |
| 14 | A | N | 0.000 | 0.00000 | 0.1187500 | 0.12500 | 0.2500 | 0.2500 | 0.1041667 | 0.0104167 |
| 16 | A | P | 0.125 | 0.12500 | 0.1546875 | 0.15625 | 0.1875 | 0.1875 | 0.0260417 | 0.0026042 |

A much larger simulation

``` r

set.seed(1L)
n <- 500L
simKinships <- createSimKinships(ped, allSimParents, pop = ped$id, n = n)
kValues <- kinshipMatricesToKValues(simKinships)
extractKValue(kValues, id1 = "A", id2 = "F", simulation = 1L:10L)
```

    ##  sim_1  sim_2  sim_3  sim_4  sim_5  sim_6  sim_7  sim_8  sim_9 sim_10 
    ## 0.1875 0.1875 0.1875 0.1250 0.2500 0.1875 0.1875 0.2500 0.2500 0.1875

``` r

counts <- countKinshipValues(kValues)
counts$kIds[1L:3L]
```

    ## [[1]]
    ## [1] "A" "A"
    ## 
    ## [[2]]
    ## [1] "A" "B"
    ## 
    ## [[3]]
    ## [1] "A" "C"

``` r

counts$kValues[1L:3L]
```

    ## [[1]]
    ## [1] 0.5
    ## 
    ## [[2]]
    ## [1] 0
    ## 
    ## [[3]]
    ## [1] 0.25

``` r

counts$kCounts[1L:3L]
```

    ## [[1]]
    ## [1] 500
    ## 
    ## [[2]]
    ## [1] 500
    ## 
    ## [[3]]
    ## [1] 500

``` r

stats_500 <- summarizeKinshipValues(counts)
nrow(stats_500[stats_500$sd > 0.0, ])
```

    ## [1] 113

``` r

kable(head(stats_500[stats_500$sd > 0.0, ], 10L), longtable = TRUE) |>
  kable_styling(
    latex_options = c("striped", "repeat_header"),
    repeat_header_method = "replace",
    repeat_header_text = "\\textit{(continued)}"
  )
```

|  | id_1 | id_2 | min | secondQuartile | mean | median | thirdQuartile | max | sd | se |
|:---|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | A | E | 0.000 | 0.000 | 0.128500 | 0.12500 | 0.2500 | 0.2500 | 0.1018995 | 0.0045571 |
| 6 | A | F | 0.125 | 0.125 | 0.189250 | 0.18750 | 0.2500 | 0.2500 | 0.0509498 | 0.0022785 |
| 7 | A | G | 0.125 | 0.125 | 0.189250 | 0.18750 | 0.2500 | 0.2500 | 0.0509498 | 0.0022785 |
| 9 | A | I | 0.250 | 0.250 | 0.311875 | 0.31250 | 0.3750 | 0.3750 | 0.0516625 | 0.0023104 |
| 10 | A | J | 0.000 | 0.000 | 0.123750 | 0.12500 | 0.2500 | 0.2500 | 0.1033249 | 0.0046208 |
| 11 | A | K | 0.000 | 0.000 | 0.122750 | 0.12500 | 0.2500 | 0.2500 | 0.1014731 | 0.0045380 |
| 12 | A | L | 0.125 | 0.125 | 0.186375 | 0.18750 | 0.2500 | 0.2500 | 0.0507365 | 0.0022690 |
| 13 | A | M | 0.250 | 0.250 | 0.313250 | 0.31250 | 0.3750 | 0.3750 | 0.0502006 | 0.0022450 |
| 14 | A | N | 0.000 | 0.000 | 0.126500 | 0.12500 | 0.2500 | 0.2500 | 0.1004012 | 0.0044901 |
| 16 | A | P | 0.125 | 0.125 | 0.156625 | 0.15625 | 0.1875 | 0.1875 | 0.0251003 | 0.0011225 |

Comparing the values and variation found for the various kinship values:
each table gives both runs’ standard errors (`seKin_short`,
`seKin_long`), and the number printed above it counts the pairs whose
two means are more than twice their combined standard error apart, a gap
chance alone makes for only about one pair in twenty when the standard
errors are good estimates.

``` r

stats_short <- stats_10[stats_10$sd > 0.0, ]
stats_long <- stats_500[stats_500$sd > 0.0, ]

## Align the short and long summaries by animal pair: the sd > 0 sets can
## differ in size between simulation lengths, so join on the ID pair rather
## than by row position.
merged <- merge(stats_short, stats_long, by = c("id_1", "id_2"),
                suffixes = c("_short", "_long"))

comparison <- data.frame(
  id_1 = merged$id_1,
  id_2 = merged$id_2,
  meanKin_short = merged$mean_short,
  meanKin_long = merged$mean_long,
  meanKinDelta = abs(merged$mean_short - merged$mean_long),
  seKin_short = merged$se_short,
  seKin_long = merged$se_long,
  sdKin_short = merged$sd_short,
  sdKin_long = merged$sd_long,
  sdKinDelta = abs(merged$sd_short - merged$sd_long)
)

## Pairs whose two means are more than twice their combined standard error
## apart
sum(comparison$meanKinDelta >
      2.0 * sqrt(comparison$seKin_short^2L + comparison$seKin_long^2L))
```

    ## [1] 29

``` r

kable(comparison,
  longtable = TRUE,
  digits = c(0L, 0L, 4L, 4L, 4L, 4L, 4L, 4L, 4L, 4L),
  caption = stri_c(
    "Comparison of estimated kinships between simulations ",
    "of 10 (short) and 500 (long)"
  )
) |>
  kable_styling(
    latex_options = c("striped", "repeat_header"),
    repeat_header_method = "replace",
    repeat_header_text = "\\textit{(continued)}",
    font_size = 10L
  )
```

| id_1 | id_2 | meanKin_short | meanKin_long | meanKinDelta | seKin_short | seKin_long | sdKin_short | sdKin_long | sdKinDelta |
|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| A | E | 0.1500 | 0.1285 | 0.0215 | 0.0250 | 0.0046 | 0.0791 | 0.1019 | 0.0228 |
| A | F | 0.2000 | 0.1892 | 0.0108 | 0.0125 | 0.0023 | 0.0395 | 0.0509 | 0.0114 |
| A | G | 0.2000 | 0.1892 | 0.0108 | 0.0125 | 0.0023 | 0.0395 | 0.0509 | 0.0114 |
| A | I | 0.3250 | 0.3119 | 0.0131 | 0.0182 | 0.0023 | 0.0574 | 0.0517 | 0.0058 |
| A | J | 0.1500 | 0.1238 | 0.0262 | 0.0363 | 0.0046 | 0.1149 | 0.1033 | 0.0115 |
| A | K | 0.1125 | 0.1227 | 0.0102 | 0.0125 | 0.0045 | 0.0395 | 0.1015 | 0.0619 |
| A | L | 0.1812 | 0.1864 | 0.0051 | 0.0062 | 0.0023 | 0.0198 | 0.0507 | 0.0310 |
| A | M | 0.2875 | 0.3132 | 0.0257 | 0.0167 | 0.0022 | 0.0527 | 0.0502 | 0.0025 |
| A | N | 0.0750 | 0.1265 | 0.0515 | 0.0333 | 0.0045 | 0.1054 | 0.1004 | 0.0050 |
| A | P | 0.1437 | 0.1566 | 0.0129 | 0.0083 | 0.0011 | 0.0264 | 0.0251 | 0.0013 |
| B | E | 0.2250 | 0.1675 | 0.0575 | 0.0408 | 0.0062 | 0.1291 | 0.1391 | 0.0100 |
| B | F | 0.2375 | 0.2087 | 0.0287 | 0.0204 | 0.0031 | 0.0645 | 0.0696 | 0.0050 |
| B | G | 0.2375 | 0.2087 | 0.0287 | 0.0204 | 0.0031 | 0.0645 | 0.0696 | 0.0050 |
| B | I | 0.0875 | 0.0781 | 0.0094 | 0.0250 | 0.0031 | 0.0791 | 0.0693 | 0.0097 |
| B | J | 0.1750 | 0.1562 | 0.0187 | 0.0500 | 0.0062 | 0.1581 | 0.1386 | 0.0195 |
| B | K | 0.1125 | 0.0428 | 0.0698 | 0.0125 | 0.0027 | 0.0395 | 0.0594 | 0.0198 |
| B | L | 0.1812 | 0.1464 | 0.0349 | 0.0062 | 0.0013 | 0.0198 | 0.0297 | 0.0099 |
| B | M | 0.0375 | 0.0825 | 0.0450 | 0.0212 | 0.0030 | 0.0672 | 0.0671 | 0.0001 |
| B | N | 0.0750 | 0.1650 | 0.0900 | 0.0425 | 0.0060 | 0.1344 | 0.1342 | 0.0002 |
| B | P | 0.0187 | 0.0412 | 0.0225 | 0.0106 | 0.0015 | 0.0336 | 0.0335 | 0.0001 |
| C | E | 0.2625 | 0.1900 | 0.0725 | 0.0292 | 0.0053 | 0.0922 | 0.1185 | 0.0263 |
| C | F | 0.2562 | 0.2200 | 0.0362 | 0.0146 | 0.0027 | 0.0461 | 0.0593 | 0.0132 |
| C | G | 0.2562 | 0.2200 | 0.0362 | 0.0146 | 0.0027 | 0.0461 | 0.0593 | 0.0132 |
| C | I | 0.2188 | 0.2149 | 0.0039 | 0.0192 | 0.0026 | 0.0607 | 0.0586 | 0.0021 |
| C | J | 0.1875 | 0.1798 | 0.0078 | 0.0384 | 0.0052 | 0.1215 | 0.1173 | 0.0042 |
| C | K | 0.2250 | 0.1255 | 0.0995 | 0.0250 | 0.0046 | 0.0791 | 0.1032 | 0.0241 |
| C | L | 0.3625 | 0.3127 | 0.0498 | 0.0125 | 0.0023 | 0.0395 | 0.0516 | 0.0121 |
| C | M | 0.1750 | 0.2201 | 0.0451 | 0.0224 | 0.0026 | 0.0710 | 0.0581 | 0.0129 |
| C | N | 0.1000 | 0.1902 | 0.0902 | 0.0449 | 0.0052 | 0.1419 | 0.1161 | 0.0258 |
| C | P | 0.0875 | 0.1101 | 0.0226 | 0.0112 | 0.0013 | 0.0355 | 0.0290 | 0.0064 |
| D | E | 0.1875 | 0.1480 | 0.0395 | 0.0208 | 0.0038 | 0.0659 | 0.0843 | 0.0184 |
| D | F | 0.3438 | 0.3240 | 0.0197 | 0.0104 | 0.0019 | 0.0329 | 0.0422 | 0.0092 |
| D | G | 0.3438 | 0.3240 | 0.0197 | 0.0104 | 0.0019 | 0.0329 | 0.0422 | 0.0092 |
| D | I | 0.2062 | 0.1950 | 0.0112 | 0.0133 | 0.0018 | 0.0422 | 0.0412 | 0.0010 |
| D | J | 0.1625 | 0.1400 | 0.0225 | 0.0267 | 0.0037 | 0.0844 | 0.0824 | 0.0020 |
| D | K | 0.1125 | 0.0828 | 0.0297 | 0.0125 | 0.0026 | 0.0395 | 0.0592 | 0.0197 |
| D | L | 0.1812 | 0.1664 | 0.0149 | 0.0062 | 0.0013 | 0.0198 | 0.0296 | 0.0098 |
| D | M | 0.1625 | 0.1979 | 0.0354 | 0.0167 | 0.0019 | 0.0527 | 0.0418 | 0.0109 |
| D | N | 0.0750 | 0.1457 | 0.0707 | 0.0333 | 0.0037 | 0.1054 | 0.0836 | 0.0218 |
| D | P | 0.0813 | 0.0989 | 0.0177 | 0.0083 | 0.0009 | 0.0264 | 0.0209 | 0.0055 |
| E | E | 0.5375 | 0.5215 | 0.0160 | 0.0191 | 0.0021 | 0.0604 | 0.0472 | 0.0132 |
| E | F | 0.3625 | 0.3348 | 0.0277 | 0.0182 | 0.0026 | 0.0574 | 0.0586 | 0.0012 |
| E | G | 0.3625 | 0.3348 | 0.0277 | 0.0182 | 0.0026 | 0.0574 | 0.0586 | 0.0012 |
| E | H | 0.1875 | 0.1480 | 0.0395 | 0.0208 | 0.0038 | 0.0659 | 0.0843 | 0.0184 |
| E | I | 0.1531 | 0.1116 | 0.0416 | 0.0183 | 0.0034 | 0.0579 | 0.0771 | 0.0192 |
| E | J | 0.1562 | 0.0946 | 0.0616 | 0.0326 | 0.0041 | 0.1031 | 0.0921 | 0.0110 |
| E | K | 0.1125 | 0.0539 | 0.0586 | 0.0182 | 0.0027 | 0.0574 | 0.0602 | 0.0028 |
| E | L | 0.1875 | 0.1219 | 0.0656 | 0.0198 | 0.0034 | 0.0625 | 0.0767 | 0.0142 |
| E | M | 0.1062 | 0.1109 | 0.0047 | 0.0141 | 0.0033 | 0.0447 | 0.0746 | 0.0299 |
| E | N | 0.0625 | 0.0934 | 0.0309 | 0.0264 | 0.0039 | 0.0833 | 0.0882 | 0.0048 |
| E | P | 0.0531 | 0.0555 | 0.0023 | 0.0071 | 0.0017 | 0.0223 | 0.0373 | 0.0150 |
| E | Q | 0.0750 | 0.0643 | 0.0107 | 0.0125 | 0.0023 | 0.0395 | 0.0509 | 0.0114 |
| F | F | 0.5938 | 0.5740 | 0.0198 | 0.0104 | 0.0019 | 0.0329 | 0.0422 | 0.0092 |
| F | G | 0.3531 | 0.3294 | 0.0238 | 0.0140 | 0.0022 | 0.0443 | 0.0497 | 0.0053 |
| F | H | 0.2188 | 0.1990 | 0.0197 | 0.0104 | 0.0019 | 0.0329 | 0.0422 | 0.0092 |
| F | I | 0.1797 | 0.1533 | 0.0264 | 0.0132 | 0.0023 | 0.0418 | 0.0509 | 0.0090 |
| F | J | 0.1594 | 0.1173 | 0.0421 | 0.0277 | 0.0035 | 0.0877 | 0.0784 | 0.0093 |
| F | K | 0.1125 | 0.0683 | 0.0442 | 0.0141 | 0.0024 | 0.0447 | 0.0541 | 0.0094 |
| F | L | 0.1844 | 0.1442 | 0.0402 | 0.0104 | 0.0020 | 0.0328 | 0.0441 | 0.0113 |
| F | M | 0.1344 | 0.1544 | 0.0200 | 0.0130 | 0.0022 | 0.0411 | 0.0482 | 0.0071 |
| F | N | 0.0688 | 0.1196 | 0.0508 | 0.0290 | 0.0034 | 0.0918 | 0.0769 | 0.0149 |
| F | P | 0.0672 | 0.0772 | 0.0100 | 0.0065 | 0.0011 | 0.0206 | 0.0241 | 0.0035 |
| F | Q | 0.1000 | 0.0946 | 0.0054 | 0.0062 | 0.0011 | 0.0198 | 0.0255 | 0.0057 |
| G | G | 0.5938 | 0.5740 | 0.0198 | 0.0104 | 0.0019 | 0.0329 | 0.0422 | 0.0092 |
| G | H | 0.2188 | 0.1990 | 0.0197 | 0.0104 | 0.0019 | 0.0329 | 0.0422 | 0.0092 |
| G | I | 0.1797 | 0.1533 | 0.0264 | 0.0132 | 0.0023 | 0.0418 | 0.0509 | 0.0090 |
| G | J | 0.1594 | 0.1173 | 0.0421 | 0.0277 | 0.0035 | 0.0877 | 0.0784 | 0.0093 |
| G | K | 0.1125 | 0.0683 | 0.0442 | 0.0141 | 0.0024 | 0.0447 | 0.0541 | 0.0094 |
| G | L | 0.1844 | 0.1442 | 0.0402 | 0.0104 | 0.0020 | 0.0328 | 0.0441 | 0.0113 |
| G | M | 0.1344 | 0.1544 | 0.0200 | 0.0130 | 0.0022 | 0.0411 | 0.0482 | 0.0071 |
| G | N | 0.0688 | 0.1196 | 0.0508 | 0.0290 | 0.0034 | 0.0918 | 0.0769 | 0.0149 |
| G | P | 0.0672 | 0.0772 | 0.0100 | 0.0065 | 0.0011 | 0.0206 | 0.0241 | 0.0035 |
| G | Q | 0.1000 | 0.0946 | 0.0054 | 0.0062 | 0.0011 | 0.0198 | 0.0255 | 0.0057 |
| H | I | 0.2062 | 0.1950 | 0.0112 | 0.0133 | 0.0018 | 0.0422 | 0.0412 | 0.0010 |
| H | J | 0.1625 | 0.1400 | 0.0225 | 0.0267 | 0.0037 | 0.0844 | 0.0824 | 0.0020 |
| H | K | 0.1125 | 0.0828 | 0.0297 | 0.0125 | 0.0026 | 0.0395 | 0.0592 | 0.0197 |
| H | L | 0.1812 | 0.1664 | 0.0149 | 0.0062 | 0.0013 | 0.0198 | 0.0296 | 0.0098 |
| H | M | 0.1625 | 0.1979 | 0.0354 | 0.0167 | 0.0019 | 0.0527 | 0.0418 | 0.0109 |
| H | N | 0.0750 | 0.1457 | 0.0707 | 0.0333 | 0.0037 | 0.1054 | 0.0836 | 0.0218 |
| H | P | 0.0813 | 0.0989 | 0.0177 | 0.0083 | 0.0009 | 0.0264 | 0.0209 | 0.0055 |
| I | I | 0.5750 | 0.5619 | 0.0131 | 0.0182 | 0.0023 | 0.0574 | 0.0517 | 0.0058 |
| I | J | 0.3375 | 0.3214 | 0.0161 | 0.0191 | 0.0025 | 0.0604 | 0.0564 | 0.0039 |
| I | K | 0.0938 | 0.0856 | 0.0082 | 0.0132 | 0.0030 | 0.0417 | 0.0681 | 0.0264 |
| I | L | 0.1562 | 0.1502 | 0.0060 | 0.0121 | 0.0022 | 0.0383 | 0.0484 | 0.0101 |
| I | M | 0.2031 | 0.2093 | 0.0062 | 0.0229 | 0.0021 | 0.0725 | 0.0481 | 0.0245 |
| I | N | 0.0813 | 0.1067 | 0.0255 | 0.0349 | 0.0034 | 0.1104 | 0.0766 | 0.0338 |
| I | P | 0.1016 | 0.1047 | 0.0031 | 0.0115 | 0.0011 | 0.0363 | 0.0240 | 0.0122 |
| I | Q | 0.1625 | 0.1559 | 0.0066 | 0.0091 | 0.0012 | 0.0287 | 0.0258 | 0.0029 |
| J | J | 0.5250 | 0.5190 | 0.0060 | 0.0167 | 0.0020 | 0.0527 | 0.0449 | 0.0078 |
| J | K | 0.0750 | 0.0484 | 0.0266 | 0.0182 | 0.0027 | 0.0574 | 0.0596 | 0.0021 |
| J | L | 0.1312 | 0.1141 | 0.0172 | 0.0250 | 0.0034 | 0.0791 | 0.0770 | 0.0020 |
| J | M | 0.1187 | 0.1054 | 0.0134 | 0.0315 | 0.0034 | 0.0997 | 0.0764 | 0.0233 |
| J | N | 0.0875 | 0.0870 | 0.0005 | 0.0419 | 0.0041 | 0.1324 | 0.0917 | 0.0408 |
| J | P | 0.0594 | 0.0527 | 0.0067 | 0.0158 | 0.0017 | 0.0498 | 0.0382 | 0.0116 |
| J | Q | 0.0750 | 0.0619 | 0.0131 | 0.0182 | 0.0023 | 0.0574 | 0.0517 | 0.0058 |
| K | L | 0.3625 | 0.3127 | 0.0498 | 0.0125 | 0.0023 | 0.0395 | 0.0516 | 0.0121 |
| K | M | 0.0813 | 0.0873 | 0.0061 | 0.0141 | 0.0031 | 0.0447 | 0.0688 | 0.0242 |
| K | N | 0.0500 | 0.0519 | 0.0019 | 0.0224 | 0.0027 | 0.0710 | 0.0603 | 0.0107 |
| K | P | 0.0406 | 0.0437 | 0.0030 | 0.0071 | 0.0015 | 0.0223 | 0.0344 | 0.0121 |
| K | Q | 0.0562 | 0.0614 | 0.0051 | 0.0062 | 0.0023 | 0.0198 | 0.0507 | 0.0310 |
| L | L | 0.6125 | 0.5628 | 0.0498 | 0.0125 | 0.0023 | 0.0395 | 0.0516 | 0.0121 |
| L | M | 0.1281 | 0.1537 | 0.0256 | 0.0179 | 0.0022 | 0.0565 | 0.0494 | 0.0071 |
| L | N | 0.0750 | 0.1211 | 0.0461 | 0.0337 | 0.0035 | 0.1064 | 0.0771 | 0.0293 |
| L | P | 0.0641 | 0.0769 | 0.0128 | 0.0089 | 0.0011 | 0.0282 | 0.0247 | 0.0035 |
| L | Q | 0.0906 | 0.0932 | 0.0026 | 0.0031 | 0.0011 | 0.0099 | 0.0254 | 0.0155 |
| M | M | 0.5375 | 0.5632 | 0.0258 | 0.0167 | 0.0022 | 0.0527 | 0.0502 | 0.0025 |
| M | N | 0.2938 | 0.3228 | 0.0290 | 0.0187 | 0.0025 | 0.0593 | 0.0549 | 0.0044 |
| M | P | 0.2688 | 0.2816 | 0.0129 | 0.0083 | 0.0011 | 0.0264 | 0.0251 | 0.0013 |
| M | Q | 0.1437 | 0.1566 | 0.0129 | 0.0083 | 0.0011 | 0.0264 | 0.0251 | 0.0013 |
| N | N | 0.5125 | 0.5190 | 0.0065 | 0.0125 | 0.0020 | 0.0395 | 0.0449 | 0.0054 |
| N | P | 0.1469 | 0.1614 | 0.0145 | 0.0094 | 0.0012 | 0.0296 | 0.0274 | 0.0022 |
| N | Q | 0.0375 | 0.0632 | 0.0258 | 0.0167 | 0.0022 | 0.0527 | 0.0502 | 0.0025 |
| P | Q | 0.0719 | 0.0783 | 0.0064 | 0.0042 | 0.0006 | 0.0132 | 0.0126 | 0.0006 |

Comparison of estimated kinships between simulations of 10 (short) and
500 (long) {.table .table
style="font-size: 10px; margin-left: auto; margin-right: auto;"}

``` r

stats_short <- stats_100[stats_100$sd > 0.0, ]
stats_long <- stats_500[stats_500$sd > 0.0, ]

## Align the short and long summaries by animal pair: the sd > 0 sets can
## differ in size between simulation lengths, so join on the ID pair rather
## than by row position.
merged <- merge(stats_short, stats_long, by = c("id_1", "id_2"),
                suffixes = c("_short", "_long"))

comparison <- data.frame(
  id_1 = merged$id_1,
  id_2 = merged$id_2,
  meanKin_short = merged$mean_short,
  meanKin_long = merged$mean_long,
  meanKinDelta = abs(merged$mean_short - merged$mean_long),
  seKin_short = merged$se_short,
  seKin_long = merged$se_long,
  sdKin_short = merged$sd_short,
  sdKin_long = merged$sd_long,
  sdKinDelta = abs(merged$sd_short - merged$sd_long)
)

## Pairs whose two means are more than twice their combined standard error
## apart
sum(comparison$meanKinDelta >
      2.0 * sqrt(comparison$seKin_short^2L + comparison$seKin_long^2L))
```

    ## [1] 3

``` r

kable(comparison,
  longtable = TRUE,
  digits = c(0L, 0L, 4L, 4L, 4L, 4L, 4L, 4L, 4L, 4L),
  caption = stri_c(
    "Comparison of estimated kinships between simulations ",
    "of 100 (short) and 500 (long)"
  )
) |>
  kable_styling(
    latex_options = c("striped", "repeat_header"),
    repeat_header_method = "replace",
    repeat_header_text = "\\textit{(continued)}",
    font_size = 10L
  )
```

| id_1 | id_2 | meanKin_short | meanKin_long | meanKinDelta | seKin_short | seKin_long | sdKin_short | sdKin_long | sdKinDelta |
|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|
| A | E | 0.1350 | 0.1285 | 0.0065 | 0.0095 | 0.0046 | 0.0951 | 0.1019 | 0.0068 |
| A | F | 0.1925 | 0.1892 | 0.0033 | 0.0048 | 0.0023 | 0.0476 | 0.0509 | 0.0034 |
| A | G | 0.1925 | 0.1892 | 0.0033 | 0.0048 | 0.0023 | 0.0476 | 0.0509 | 0.0034 |
| A | I | 0.3156 | 0.3119 | 0.0037 | 0.0054 | 0.0023 | 0.0536 | 0.0517 | 0.0019 |
| A | J | 0.1312 | 0.1238 | 0.0075 | 0.0107 | 0.0046 | 0.1072 | 0.1033 | 0.0038 |
| A | K | 0.1250 | 0.1227 | 0.0023 | 0.0094 | 0.0045 | 0.0940 | 0.1015 | 0.0075 |
| A | L | 0.1875 | 0.1864 | 0.0011 | 0.0047 | 0.0023 | 0.0470 | 0.0507 | 0.0037 |
| A | M | 0.3094 | 0.3132 | 0.0039 | 0.0052 | 0.0022 | 0.0521 | 0.0502 | 0.0019 |
| A | N | 0.1187 | 0.1265 | 0.0078 | 0.0104 | 0.0045 | 0.1042 | 0.1004 | 0.0038 |
| A | P | 0.1547 | 0.1566 | 0.0019 | 0.0026 | 0.0011 | 0.0260 | 0.0251 | 0.0009 |
| B | E | 0.1850 | 0.1675 | 0.0175 | 0.0139 | 0.0062 | 0.1393 | 0.1391 | 0.0002 |
| B | F | 0.2175 | 0.2087 | 0.0088 | 0.0070 | 0.0031 | 0.0697 | 0.0696 | 0.0001 |
| B | G | 0.2175 | 0.2087 | 0.0088 | 0.0070 | 0.0031 | 0.0697 | 0.0696 | 0.0001 |
| B | I | 0.0794 | 0.0781 | 0.0013 | 0.0070 | 0.0031 | 0.0704 | 0.0693 | 0.0011 |
| B | J | 0.1588 | 0.1562 | 0.0025 | 0.0141 | 0.0062 | 0.1409 | 0.1386 | 0.0022 |
| B | K | 0.0550 | 0.0428 | 0.0122 | 0.0062 | 0.0027 | 0.0624 | 0.0594 | 0.0030 |
| B | L | 0.1525 | 0.1464 | 0.0061 | 0.0031 | 0.0013 | 0.0312 | 0.0297 | 0.0015 |
| B | M | 0.0744 | 0.0825 | 0.0081 | 0.0068 | 0.0030 | 0.0681 | 0.0671 | 0.0010 |
| B | N | 0.1488 | 0.1650 | 0.0163 | 0.0136 | 0.0060 | 0.1361 | 0.1342 | 0.0020 |
| B | P | 0.0372 | 0.0412 | 0.0041 | 0.0034 | 0.0015 | 0.0340 | 0.0335 | 0.0005 |
| C | E | 0.2125 | 0.1900 | 0.0225 | 0.0119 | 0.0053 | 0.1185 | 0.1185 | 0.0000 |
| C | F | 0.2313 | 0.2200 | 0.0113 | 0.0059 | 0.0027 | 0.0593 | 0.0593 | 0.0000 |
| C | G | 0.2313 | 0.2200 | 0.0113 | 0.0059 | 0.0027 | 0.0593 | 0.0593 | 0.0000 |
| C | I | 0.2144 | 0.2149 | 0.0005 | 0.0056 | 0.0026 | 0.0564 | 0.0586 | 0.0023 |
| C | J | 0.1788 | 0.1798 | 0.0010 | 0.0113 | 0.0052 | 0.1127 | 0.1173 | 0.0045 |
| C | K | 0.1450 | 0.1255 | 0.0195 | 0.0105 | 0.0046 | 0.1047 | 0.1032 | 0.0015 |
| C | L | 0.3225 | 0.3127 | 0.0098 | 0.0052 | 0.0023 | 0.0523 | 0.0516 | 0.0008 |
| C | M | 0.2112 | 0.2201 | 0.0089 | 0.0062 | 0.0026 | 0.0620 | 0.0581 | 0.0040 |
| C | N | 0.1725 | 0.1902 | 0.0178 | 0.0124 | 0.0052 | 0.1241 | 0.1161 | 0.0079 |
| C | P | 0.1056 | 0.1101 | 0.0044 | 0.0031 | 0.0013 | 0.0310 | 0.0290 | 0.0020 |
| D | E | 0.1600 | 0.1480 | 0.0120 | 0.0083 | 0.0038 | 0.0835 | 0.0843 | 0.0008 |
| D | F | 0.3300 | 0.3240 | 0.0060 | 0.0042 | 0.0019 | 0.0417 | 0.0422 | 0.0004 |
| D | G | 0.3300 | 0.3240 | 0.0060 | 0.0042 | 0.0019 | 0.0417 | 0.0422 | 0.0004 |
| D | I | 0.1975 | 0.1950 | 0.0025 | 0.0039 | 0.0018 | 0.0394 | 0.0412 | 0.0017 |
| D | J | 0.1450 | 0.1400 | 0.0050 | 0.0079 | 0.0037 | 0.0789 | 0.0824 | 0.0035 |
| D | K | 0.0900 | 0.0828 | 0.0072 | 0.0056 | 0.0026 | 0.0564 | 0.0592 | 0.0028 |
| D | L | 0.1700 | 0.1664 | 0.0036 | 0.0028 | 0.0013 | 0.0282 | 0.0296 | 0.0014 |
| D | M | 0.1919 | 0.1979 | 0.0060 | 0.0046 | 0.0019 | 0.0464 | 0.0418 | 0.0046 |
| D | N | 0.1338 | 0.1457 | 0.0120 | 0.0093 | 0.0037 | 0.0928 | 0.0836 | 0.0091 |
| D | P | 0.0959 | 0.0989 | 0.0030 | 0.0023 | 0.0009 | 0.0232 | 0.0209 | 0.0023 |
| E | E | 0.5275 | 0.5215 | 0.0060 | 0.0052 | 0.0021 | 0.0520 | 0.0472 | 0.0048 |
| E | F | 0.3438 | 0.3348 | 0.0090 | 0.0061 | 0.0026 | 0.0606 | 0.0586 | 0.0020 |
| E | G | 0.3438 | 0.3348 | 0.0090 | 0.0061 | 0.0026 | 0.0606 | 0.0586 | 0.0020 |
| E | H | 0.1600 | 0.1480 | 0.0120 | 0.0083 | 0.0038 | 0.0835 | 0.0843 | 0.0008 |
| E | I | 0.1216 | 0.1116 | 0.0100 | 0.0073 | 0.0034 | 0.0734 | 0.0771 | 0.0038 |
| E | J | 0.1081 | 0.0946 | 0.0135 | 0.0098 | 0.0041 | 0.0981 | 0.0921 | 0.0060 |
| E | K | 0.0663 | 0.0539 | 0.0124 | 0.0066 | 0.0027 | 0.0664 | 0.0602 | 0.0061 |
| E | L | 0.1394 | 0.1219 | 0.0174 | 0.0080 | 0.0034 | 0.0796 | 0.0767 | 0.0030 |
| E | M | 0.1163 | 0.1109 | 0.0053 | 0.0075 | 0.0033 | 0.0749 | 0.0746 | 0.0003 |
| E | N | 0.0975 | 0.0934 | 0.0041 | 0.0097 | 0.0039 | 0.0966 | 0.0882 | 0.0085 |
| E | P | 0.0581 | 0.0555 | 0.0027 | 0.0037 | 0.0017 | 0.0374 | 0.0373 | 0.0001 |
| E | Q | 0.0675 | 0.0643 | 0.0033 | 0.0048 | 0.0023 | 0.0476 | 0.0509 | 0.0034 |
| F | F | 0.5800 | 0.5740 | 0.0060 | 0.0042 | 0.0019 | 0.0417 | 0.0422 | 0.0004 |
| F | G | 0.3369 | 0.3294 | 0.0075 | 0.0050 | 0.0022 | 0.0504 | 0.0497 | 0.0007 |
| F | H | 0.2050 | 0.1990 | 0.0060 | 0.0042 | 0.0019 | 0.0417 | 0.0422 | 0.0004 |
| F | I | 0.1595 | 0.1533 | 0.0063 | 0.0047 | 0.0023 | 0.0475 | 0.0509 | 0.0034 |
| F | J | 0.1266 | 0.1173 | 0.0092 | 0.0080 | 0.0035 | 0.0804 | 0.0784 | 0.0020 |
| F | K | 0.0781 | 0.0683 | 0.0098 | 0.0055 | 0.0024 | 0.0554 | 0.0541 | 0.0013 |
| F | L | 0.1547 | 0.1442 | 0.0105 | 0.0044 | 0.0020 | 0.0444 | 0.0441 | 0.0003 |
| F | M | 0.1541 | 0.1544 | 0.0003 | 0.0052 | 0.0022 | 0.0518 | 0.0482 | 0.0035 |
| F | N | 0.1156 | 0.1196 | 0.0039 | 0.0087 | 0.0034 | 0.0874 | 0.0769 | 0.0106 |
| F | P | 0.0770 | 0.0772 | 0.0002 | 0.0026 | 0.0011 | 0.0259 | 0.0241 | 0.0018 |
| F | Q | 0.0963 | 0.0946 | 0.0016 | 0.0024 | 0.0011 | 0.0238 | 0.0255 | 0.0017 |
| G | G | 0.5800 | 0.5740 | 0.0060 | 0.0042 | 0.0019 | 0.0417 | 0.0422 | 0.0004 |
| G | H | 0.2050 | 0.1990 | 0.0060 | 0.0042 | 0.0019 | 0.0417 | 0.0422 | 0.0004 |
| G | I | 0.1595 | 0.1533 | 0.0063 | 0.0047 | 0.0023 | 0.0475 | 0.0509 | 0.0034 |
| G | J | 0.1266 | 0.1173 | 0.0092 | 0.0080 | 0.0035 | 0.0804 | 0.0784 | 0.0020 |
| G | K | 0.0781 | 0.0683 | 0.0098 | 0.0055 | 0.0024 | 0.0554 | 0.0541 | 0.0013 |
| G | L | 0.1547 | 0.1442 | 0.0105 | 0.0044 | 0.0020 | 0.0444 | 0.0441 | 0.0003 |
| G | M | 0.1541 | 0.1544 | 0.0003 | 0.0052 | 0.0022 | 0.0518 | 0.0482 | 0.0035 |
| G | N | 0.1156 | 0.1196 | 0.0039 | 0.0087 | 0.0034 | 0.0874 | 0.0769 | 0.0106 |
| G | P | 0.0770 | 0.0772 | 0.0002 | 0.0026 | 0.0011 | 0.0259 | 0.0241 | 0.0018 |
| G | Q | 0.0963 | 0.0946 | 0.0016 | 0.0024 | 0.0011 | 0.0238 | 0.0255 | 0.0017 |
| H | I | 0.1975 | 0.1950 | 0.0025 | 0.0039 | 0.0018 | 0.0394 | 0.0412 | 0.0017 |
| H | J | 0.1450 | 0.1400 | 0.0050 | 0.0079 | 0.0037 | 0.0789 | 0.0824 | 0.0035 |
| H | K | 0.0900 | 0.0828 | 0.0072 | 0.0056 | 0.0026 | 0.0564 | 0.0592 | 0.0028 |
| H | L | 0.1700 | 0.1664 | 0.0036 | 0.0028 | 0.0013 | 0.0282 | 0.0296 | 0.0014 |
| H | M | 0.1919 | 0.1979 | 0.0060 | 0.0046 | 0.0019 | 0.0464 | 0.0418 | 0.0046 |
| H | N | 0.1338 | 0.1457 | 0.0120 | 0.0093 | 0.0037 | 0.0928 | 0.0836 | 0.0091 |
| H | P | 0.0959 | 0.0989 | 0.0030 | 0.0023 | 0.0009 | 0.0232 | 0.0209 | 0.0023 |
| I | I | 0.5656 | 0.5619 | 0.0038 | 0.0054 | 0.0023 | 0.0536 | 0.0517 | 0.0019 |
| I | J | 0.3250 | 0.3214 | 0.0036 | 0.0058 | 0.0025 | 0.0576 | 0.0564 | 0.0011 |
| I | K | 0.0897 | 0.0856 | 0.0041 | 0.0064 | 0.0030 | 0.0640 | 0.0681 | 0.0041 |
| I | L | 0.1520 | 0.1502 | 0.0018 | 0.0046 | 0.0022 | 0.0464 | 0.0484 | 0.0020 |
| I | M | 0.2080 | 0.2093 | 0.0013 | 0.0053 | 0.0021 | 0.0528 | 0.0481 | 0.0048 |
| I | N | 0.1003 | 0.1067 | 0.0064 | 0.0083 | 0.0034 | 0.0827 | 0.0766 | 0.0060 |
| I | P | 0.1040 | 0.1047 | 0.0007 | 0.0026 | 0.0011 | 0.0264 | 0.0240 | 0.0024 |
| I | Q | 0.1578 | 0.1559 | 0.0019 | 0.0027 | 0.0012 | 0.0268 | 0.0258 | 0.0010 |
| J | J | 0.5188 | 0.5190 | 0.0002 | 0.0045 | 0.0020 | 0.0449 | 0.0449 | 0.0001 |
| J | K | 0.0544 | 0.0484 | 0.0060 | 0.0061 | 0.0027 | 0.0613 | 0.0596 | 0.0017 |
| J | L | 0.1166 | 0.1141 | 0.0025 | 0.0077 | 0.0034 | 0.0769 | 0.0770 | 0.0001 |
| J | M | 0.1066 | 0.1054 | 0.0012 | 0.0078 | 0.0034 | 0.0785 | 0.0764 | 0.0020 |
| J | N | 0.0819 | 0.0870 | 0.0051 | 0.0091 | 0.0041 | 0.0913 | 0.0917 | 0.0003 |
| J | P | 0.0533 | 0.0527 | 0.0006 | 0.0039 | 0.0017 | 0.0392 | 0.0382 | 0.0010 |
| J | Q | 0.0656 | 0.0619 | 0.0038 | 0.0054 | 0.0023 | 0.0536 | 0.0517 | 0.0019 |
| K | L | 0.3225 | 0.3127 | 0.0098 | 0.0052 | 0.0023 | 0.0523 | 0.0516 | 0.0008 |
| K | M | 0.0909 | 0.0873 | 0.0036 | 0.0065 | 0.0031 | 0.0651 | 0.0688 | 0.0037 |
| K | N | 0.0569 | 0.0519 | 0.0050 | 0.0062 | 0.0027 | 0.0622 | 0.0603 | 0.0019 |
| K | P | 0.0455 | 0.0437 | 0.0018 | 0.0033 | 0.0015 | 0.0326 | 0.0344 | 0.0019 |
| K | Q | 0.0625 | 0.0614 | 0.0011 | 0.0047 | 0.0023 | 0.0470 | 0.0507 | 0.0037 |
| L | L | 0.5725 | 0.5628 | 0.0098 | 0.0052 | 0.0023 | 0.0523 | 0.0516 | 0.0008 |
| L | M | 0.1511 | 0.1537 | 0.0026 | 0.0054 | 0.0022 | 0.0541 | 0.0494 | 0.0047 |
| L | N | 0.1147 | 0.1211 | 0.0064 | 0.0086 | 0.0035 | 0.0856 | 0.0771 | 0.0084 |
| L | P | 0.0755 | 0.0769 | 0.0013 | 0.0027 | 0.0011 | 0.0270 | 0.0247 | 0.0023 |
| L | Q | 0.0938 | 0.0932 | 0.0006 | 0.0024 | 0.0011 | 0.0235 | 0.0254 | 0.0019 |
| M | M | 0.5594 | 0.5632 | 0.0039 | 0.0052 | 0.0022 | 0.0521 | 0.0502 | 0.0019 |
| M | N | 0.3175 | 0.3228 | 0.0052 | 0.0057 | 0.0025 | 0.0567 | 0.0549 | 0.0018 |
| M | P | 0.2797 | 0.2816 | 0.0019 | 0.0026 | 0.0011 | 0.0260 | 0.0251 | 0.0009 |
| M | Q | 0.1547 | 0.1566 | 0.0019 | 0.0026 | 0.0011 | 0.0260 | 0.0251 | 0.0009 |
| N | N | 0.5162 | 0.5190 | 0.0028 | 0.0042 | 0.0020 | 0.0422 | 0.0449 | 0.0027 |
| N | P | 0.1588 | 0.1614 | 0.0026 | 0.0028 | 0.0012 | 0.0283 | 0.0274 | 0.0009 |
| N | Q | 0.0594 | 0.0632 | 0.0039 | 0.0052 | 0.0022 | 0.0521 | 0.0502 | 0.0019 |
| P | Q | 0.0773 | 0.0783 | 0.0010 | 0.0013 | 0.0006 | 0.0130 | 0.0126 | 0.0005 |

Comparison of estimated kinships between simulations of 100 (short) and
500 (long) {.table .table
style="font-size: 10px; margin-left: auto; margin-right: auto;"}

Many more pairs differ by that much between 10 and 500 simulations than
between 100 and 500: ten simulations estimate the standard deviation
itself poorly, so at that size the standard error is only a rough guide.
The standard error falls with the square root of the number of
simulations, so four times as many simulations halve it; to reach a
chosen standard error, run about (`sd` / `se`)² simulations, using the
largest `sd` among the pairs you care about.

### Other ways to run the simulation

**cumulateSimKinships** runs the same simulation but returns only the
mean, standard deviation, minimum and maximum of each kinship
coefficient across the simulations, not every simulated kinship matrix.
It and **createSimKinships** both take a *twinRelations* table (see
[`?reportGV`](https://github.com/rmsharp/nprcgenekeepr/reference/reportGV.md)),
so animals declared identical (MZ) twins have their kinship corrected to
genetic identity in every simulated pedigree.

[^1]: This example is not realistic, particularly with regard to
    potential dams. Two infants can be switched near the time of birth,
    so that neither dam nor sire is known with certainty while the
    potential parents are still few, but this is not a common occurrence
    in colonies of which we are aware.
