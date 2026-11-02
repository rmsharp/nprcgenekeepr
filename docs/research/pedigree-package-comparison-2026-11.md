# Pedigree package comparison, Part A: computation (2026-11)

**Date:** 2026-11-02 · **Session:** S1122 · **Plan:** `docs/planning/standalone-pedigree-package-plan.md`,
Phase 1 (rulings R4-R6). **Status:** Part A's function table, input checks and agreement checks are done.
Timing, memory and capacity (Phase 1 steps 4-5) were not run this session and are the next session's work
(section 7). Part B (drawing) is Phase 2.

**Surface:** this Mac only: Apple M2 Max, 12 cores, 96 GiB, R 4.6.2. Every check here is about results, not
speed, so it does not depend on the machine; the few seconds quoted are single runs, for orientation only.

**Versions** (`comparisonVersions()` in `tools/pedigreeComparison/setupComparison.R`):

| Package | Version | Source |
|---|---|---|
| nprcgenekeepr | 3.0.0.9000, commit `8ea447dfd` | this repository, `pkgload::load_all()` |
| kinship2 | 1.9.6.2 | CRAN |
| Pedixplorer | 1.8.0 | Bioconductor 3.23 |
| ggpedigree | 1.2.0 | CRAN |
| BGmisc | 1.6.0.1 | CRAN (installed with ggpedigree, its computation companion) |

The comparators were installed into a scratch library, not renv or the personal library
(`tools/pedigreeComparison/installComparators.R`; afterward the personal library still held the same 2
packages and nothing in R's own library was newer than the install).

---

## 1. Findings

1. **Autosomal kinship: kinship2, Pedixplorer and nprcgenekeepr agree exactly** (largest difference 0) on all
   seven pedigrees checked, 7 to 10,000 animals, and all three match a hand-computed case.
2. **BGmisc's `ped2add()` gets some self-kinship values wrong.** In the hand case, X has an inbred sire and an
   unrelated dam, so X is not inbred: K(X,X) is 0.5. BGmisc gives 0.53125, while its K(C,C) and K(X,Y) are
   right. On the real and synthetic pedigrees it differs from the other three by up to 0.0977
   (`synthetic_1000`); on `rhesus375`, 107 of 140,625 cells differ, 33 of them diagonal. It agrees on the three
   small pedigrees. Measured with `ped2add()`'s default arguments (`max_gen = 25`) except `sparse = FALSE`;
   why it differs was not diagnosed.
3. **BGmisc returns wrong numbers without an error** for a cycle, an animal that is its own parent, a parent
   with no row, and `"0"` or `""` as the missing-parent code (section 4). Its `checkIDs()`,
   `checkParentIDs()` and `checkPedigreeNetwork()` do flag these, but only when called separately.
4. **X-chromosome kinship: kinship2, Pedixplorer and nprcgenekeepr agree exactly**, including which cells are
   unknown (an animal of unknown sex: 33 cells in `lacy1989Ped`, 671,265 in `examplePedigree`). kinship2 and
   Pedixplorer refuse an animal with one known parent here ("subscript out of bounds"), though they accept it
   for autosomal kinship; with a placeholder parent added they agree. BGmisc has no X-chromosome export.
5. **Generation depth and families agree everywhere**: all four packages, all nine pedigrees, up to 100,000
   animals. BGmisc's `ped2gen()` counts founders as generation 1, not 0; compared after subtracting 1.
6. **MZ twins:** K(MZ pair) = 0.5 in every package that accepts the twins. Pedixplorer refuses the whole twins
   file because one UZ pair are founders (no recorded parents); without that pair it agrees exactly.
7. **Shrinking differs, for two reasons.** kinship2 breaks ties at random (2 different kept sets over seeds 1-5
   on `sample.ped` family 1; 5 different sets over 5 seeds on `rhesus375`). nprcgenekeepr breaks them
   deterministically, and its set is one of kinship2's on family 1 and identical on family 2. Pedixplorer
   reproduces kinship2's seed-1 result on family 1, but on family 2 it keeps two available animals (203, 211)
   that kinship2 and nprcgenekeepr remove as uninformative (11 kept against 9), so its rule for available but
   uninformative animals differs from kinship2's.
8. **Unrelated sets:** kinship2's and Pedixplorer's are valid on all three pedigrees (mutually unrelated,
   maximal, all available) and the same size on every seed. nprcgenekeepr's copy set has no such function
   (`groupAddAssign()` stays here, R9).
9. **Input checks:** nprcgenekeepr's computation functions check almost nothing; a bad pedigree gives a raw R
   error ("NAs are not allowed in subscripted assignments") or an NA generation with a warning.
   `qcStudbook()`, which stays here (R9), reports each problem by name. Pedixplorer silently changes the sex
   of a parent coded with the wrong sex, and refuses most bad input by returning a data frame of problems
   with a warning rather than stopping. kinship2's `pedigree()` is strict; its vector `kinship()` is lenient.
   This sizes R9's "short pedigree checker": section 4 is its list of cases.
10. **Loading ggpedigree replaces four of kinship2's S3 methods** (`[.pedigree`, `[.pedigreeList`,
    `print.pedigree`, `print.pedigreeList`; R's own load message). Its `pedigree()` is its own copy of
    kinship2's, with one more argument (`max_message_n`).

---

## 2. Method and files

All under `tools/pedigreeComparison/` (build-ignored, `.Rbuildignore:57`). Run from the project root with
`CMP_LIB` naming the scratch library: `CMP_LIB=<scratch>/rlib Rscript tools/pedigreeComparison/<script>.R`.

| File | What it does | Tested |
|---|---|---|
| `installComparators.R` | installs the four comparators into `CMP_LIB`; stops unless `CMP_LIB` is first on the library path and neither renv nor the personal library is on it | -- |
| `setupComparison.R` | loads nprcgenekeepr and finds the comparators after renv's library | -- |
| `comparisonFormats.R` | reads and writes the comparison CSV; converts it to kinship2's, Pedixplorer's and BGmisc's coding; adds placeholder parents; derives sex | `tests/test_comparisonFormats.R`, 18 tests |
| `generateColonyPedigree.R` | the seeded synthetic colony | `tests/test_generateColonyPedigree.R`, 18 tests |
| `probeInputs.R` | section 4 | -- |
| `savePedigrees.R` | writes the test pedigrees, `results/pedigreeFiles.csv` | -- |
| `runAgreement.R` | section 5, `results/agreement.csv` | -- |

The tests live beside the scripts, not in the package suite (Mark's ruling, S1122):
`Rscript -e 'testthat::test_file("tools/pedigreeComparison/tests/test_generateColonyPedigree.R")'` and the same
for `test_comparisonFormats.R`.

### 2.1 Test pedigrees

One CSV each under `data/`: id, sire, dam, sex (M, F, U or H), optional birth; empty cell = unknown parent.
The five real pedigrees are committed; the synthetic ones are rebuilt by `savePedigrees.R` and ignored by git
(Mark's ruling, S1122). md5 from `results/pedigreeFiles.csv`.

| File | Animals | md5 | Source |
|---|---:|---|---|
| `samplePed.csv` | 55 | `0a0d87d1` | kinship2 `sample.ped` (2 families; affected, avail) |
| `smallPed.csv` | 17 | `2e754b21` | nprcgenekeepr `smallPed` (1 animal with one known parent) |
| `lacy1989Ped.csv` | 7 | `e780e67a` | nprcgenekeepr `lacy1989Ped`; no sex column, so sires M, dams F, the rest U |
| `rhesus375.csv` | 375 | `d045f56b` | `inst/extdata/examples/obfuscated_rhesus_mhc_ped.csv` |
| `rhesus375_twinRelations.csv` | 3 pairs | `d07d76f2` | the same pedigree's twin file: 1 MZ, 1 DZ, 1 UZ pair |
| `examplePedigree.csv` | 3,694 | `e7454c6c` | nprcgenekeepr `examplePedigree` (125 of unknown sex) |
| `synthetic_1000.csv` | 1,000 | `cc654ad1` | `generateColonyPedigree(1000, seed = 1)` |
| `synthetic_10000.csv` | 10,000 | `1799ecd0` | seed 1 |
| `synthetic_30000.csv` | 30,000 | `36944e72` | seed 1 |
| `synthetic_100000.csv` | 100,000 | `b1d45f93` | seed 1 (the four synthetic files total 5.1 MB) |

### 2.2 The synthetic colony

`generateColonyPedigree(n, seed, importRate = 0.02)` simulates a colony a year at a time. Founders of
breeding age start it; females join the breeding pool at 4 and males at 5 if there is room under caps that
grow with n (the rest never breed); each pool female gives birth with probability 0.7, to a sire drawn by an
uneven per-male weight; imports with unknown parents arrive at `importRate` of each year's births; births
fall in a 90-day season. Every animal has both parents or neither, so all four packages accept it. Measured
with seed 1:

| Animals | Build time | Female | Unknown parents | Offspring per sire | Offspring per dam | Deepest generation | Most generations born in one year |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1,000 | 0.05 s | 51% | 4.3% | 50 | 6.3 | 7 | 5 |
| 10,000 | 0.07 s | 50% | 3.8% | 42 | 6.7 | 8 | 7 |
| 30,000 | 0.20 s | 50% | 4.0% | 43 | 6.7 | 8 | 8 |
| 100,000 | 0.68 s | 50% | 3.8% | 42 | 6.6 | 8 | 8 |

BGmisc has a pedigree simulator too (`simulatePedigree()`), but it models human families (couples, discrete
generations), not a colony with a few sires and overlapping generations.

---

## 3. Function table

One row per computation; arguments as `formals()` reports them (Pedixplorer's S4 methods read through
their internal `.local` functions). ggpedigree's only computations are drawing helpers, so its column is
merged with BGmisc's, which it uses for its pedigree work. Layout rows are listed for completeness;
comparing layouts is Phase 2.

| Computation | kinship2 1.9.6.2 | Pedixplorer 1.8.0 | ggpedigree 1.2.0 / BGmisc 1.6.0.1 | nprcgenekeepr copy set |
|---|---|---|---|---|
| Build a pedigree object | `pedigree(id, dadid, momid, sex, affected, status, relation, famid, missid)`, S3 `pedigree` / `pedigreeList` | `Pedigree(obj, dadid, momid, sex, famid, fertility, miscarriage, deceased, avail, evaluated, consultand, proband, affections, carrier, asymptomatic, adopted, dateofbirth, dateofdeath, rel_df, missid = c(NA, "0"), col_aff, normalize = TRUE, ...)`, S4 `Pedigree` (`ped`, `rel`, `scales`, `hints`); also `Ped()`, `Rel()`, `norm_ped()`, `norm_rel()` | ggpedigree `pedigree()` (kinship2's, plus `max_message_n`); BGmisc uses plain data frames (`ID`, `momID`, `dadID`, `sex`) | none: plain data frames (`id`, `sire`, `dam`, `sex`) |
| Check a pedigree | inside `pedigree()` | inside `Pedigree()` (`normalize`); `is_disconnected(id, dadid, momid)` | BGmisc `checkIDs(ped, verbose, repair)`, `checkParentIDs(ped, ..., repair, repairsex, addphantoms, ...)`, `checkSex()`, `checkPedigreeNetwork()`, `repairIDs()`, `repairSex()`, `recodeSex()` | none; `qcStudbook()` stays here (R9) |
| Repair parentage | `fixParents(id, dadid, momid, sex, missid)` | `fix_parents(obj, dadid, momid, sex, famid, missid)`; data-frame method `(obj, del_parents, filter, missid)` | BGmisc `checkParentIDs(repair = TRUE, addphantoms = TRUE)`, `addPersonToPed()` | `addParents(ped)`, `addBackSecondParents(uPed, ped)`, `correctParentSex(id, sire, dam, sex, recordStatus, reportErrors)`, `getIdsWithOneParent(uPed)` |
| Generation depth | `kindepth(id, dad.id, mom.id, align)`, founders 0 | `kindepth(obj, dadid, momid, align_parents, force)`, founders 0 | BGmisc `ped2gen(ped, max_gen, ...)`, founders 1 | `findGeneration(id, sire, dam)`, founders 0 |
| Family (connected component) | `makefamid(id, father.id, mother.id)` (an unconnected animal gets 0); `familycheck(famid, id, father.id, mother.id, newfam)` | `make_famid(obj, dadid, momid)` (unconnected: NA); `get_famid()`, `upd_famid()`, `family_check()` | BGmisc `ped2fam(ped, personID, momID, dadID, famID, twinID)` (warns that character ids "became NA"; give it numbers), `ped2graph()` | `findPedigreeNumber(id, sire, dam)` |
| Kinship, autosomal | `kinship(id, dadid, momid, sex, chrtype = "autosome")` and pedigree / pedigreeList methods; `makekinship(famid, id, father.id, mother.id, unrelated)` (block-sparse by family) | `kinship(obj, dadid, momid, sex, chrtype = "autosome")` and `Ped` / `Pedigree` methods | BGmisc `ped2add(ped, max_gen = 25, sparse = TRUE, ..., mz_twins, mz_method)`: the additive relationship, twice kinship, sparse by default; also `ped2mit()`, `ped2cn()`, `ped2ce()`, `ped2com()`. ggpedigree `ggRelatednessMatrix()` draws a matrix, computes none | `kinship(id, father.id, mother.id, pdepth, sparse = FALSE, twinRelations, chrtype = "autosome", sex)`; `pdepth` from `findGeneration()` |
| Kinship, X chromosome | `chrtype = "X"`, needs sex | `chrtype = "X"`, needs sex | none | `chrtype = "x"`, `sex` |
| Twins | `pedigree(relation = )`: id1, id2, code 1 MZ, 2 DZ, 3 UZ, 4 spouse | `Rel` / `rel_df`: id1, id2, code "MZ twin", "DZ twin", "UZ twin", "Spouse" | BGmisc `twinID` and `zygosity` columns, `ped2add(mz_twins = TRUE)`, `makeTwins()` | `readTwinRelations(fileName, sep)`, `checkTwinRelations(ped, twinRelations)`, `kinship(twinRelations = )` |
| Shrink to a bit-size budget | `pedigree.shrink(ped, avail, affected, maxBits)`, `bitSize(ped)`, `findAvailAffected()`, `findAvailNonInform()`, `findUnavailable()` | `shrink(obj, avail, affected, max_bits = 16)`, `bit_size()`, `find_avail_affected()`, `find_avail_noninform()`, `find_unavailable()` | none | `shrinkPedigree(ped, genotyped, affected, maxBits = 16L)`; its helpers are internal (`R/shrinkPedigree.R:203-339`; R3 exports them) |
| Trim | `pedigree.trim(removeID, ped)` (remove listed animals) | `subset()`, `useful_inds(obj, keep_infos, reset, max_dist)`, `is_informative(obj, col_aff, informative = "AvAf")`, `min_dist_inf()` | none | `trimPedigree(probands, ped, removeUninformative, addBackParents)`, `getProbandPedigree(probands, ped)`, `getDescendantPedigree(probands, ped)`, `removeUnknownAnimals(ped)`, `removeUninformativeFounders(ped)` |
| Unrelated set | `pedigree.unrelated(ped, avail)` | `unrelated(obj, avail)` | none | none; `groupAddAssign()` stays here (R9) |
| IBD matrix from outside estimates | `ibdMatrix(id1, id2, x, idmap, diagonal)` | `ibd_matrix(id1, id2, ibd, idmap, diagonal)` | none | none |
| Relatives and lookups | none exported | `ancestors(idx, momx, dadx)` (row numbers), `descendants(idlist, obj, ...)`, `parent_of()`, `num_child()`, `is_founder(momid, dadid, missid)`, `is_parent()`, `spouse()` | ggpedigree `countOffspring()`, `countSiblings()`, `generateSpouseList()`; BGmisc `ped2maternal()`, `ped2paternal()`, `summarizePedigrees()` | `getParents(pedSourceDf, ids)`, `getOffspring(pedSourceDf, ids)`, `getFounders(ped)`, `isFounder(ped)`, `hasBothParents(id, ped)`, `addIdRecords(ids, fullPed, partialPed)`, `toCharacter(df, headers)` |
| Read files | none | `plink_to_pedigree(path, sep, quote, header, na_values)` | BGmisc `readGedcom()`, `readWikifamilytree()` | `readTwinRelations()` (with a `readxl` / `stringi` chain) |
| Simulate a pedigree | none | none | BGmisc `simulatePedigree(kpc, Ngen, sexR, marR, ...)` | none (section 2.2's generator is a tool here, not package code) |
| Layout (Phase 2) | `align.pedigree(ped, packed, width, align, hints)`, `autohint()` | `align(obj, packed, width, align, hints, ...)`, `auto_hint()`, `best_hint()`, `compute_stress()` | ggpedigree `calculateCoordinates()`, `calculateConnections()` | `makePedigreeMatingLayout(ped, edgeStyle, twinRelations, kinshipMatrix)`, `makePedigreeDiagramData(ped, twinRelations)`, `drawPedigreeDiagram(layout, edgeStyle, onClick)` |

Exports outside these rows: of Pedixplorer's 247 exported names, 140 are functions (the rest are S4 class
and method-table objects; it defines 103 S4 generics and 11 classes). Of those functions, 60 are slot
accessors (30 getter-setter pairs such as `affected()` and `affected<-`); the rest outside the table are colour and fill
helpers (`generate_colors()`, `generate_fill()`, `generate_border()`) and its Shiny app (`ped_shiny()` and
the module demos), which are Phase 2. BGmisc's 58 exports include behavior-genetics model tools
(`buildPedigreeModelCovariance()`, `fitPedigreeModel()`, `fitComponentModel()`, `identifyComponentModel()`,
`calculateCIs()`, `inferRelatedness()`, `related_coef()`, `com2links()`, `sliceFamilies()`) with no
counterpart in the other three packages.

---

## 4. What each package accepts and refuses

`probeInputs.R` feeds one 7-animal pedigree (G inbred: its parents are full sibs) and 12 variants to each
entry point; full text in `results/probeInputs.csv` (13 cases x 14 entry points). The right answer where it is
defined: K(D,E) 0.25 and K(G,G) 0.625; with one parent of D unknown, 0.125 and 0.5625.

| Case | kinship2 `pedigree()` | kinship2 `kinship()` on vectors | Pedixplorer `Pedigree()` | BGmisc `ped2add()` | BGmisc checks | nprcgenekeepr `kinship()` | `qcStudbook()` (stays, R9) |
|---|---|---|---|---|---|---|---|
| One known parent | refuses | right | refuses (data frame + warning) | right | `single_parents` | right (legal here) | no error |
| Parent with no row | refuses | right (as unknown) | refuses | **wrong**, K(G,G) 0.5312 | `rowless_parents` | raw error | no error |
| Dam coded male | refuses | right | **changes her sex to female, no warning** | right | `wrong_sex_moms` | right | `maleDams` |
| Sire of unknown sex | refuses | right | changes it to male, no warning | right | `wrong_sex_dads` | right | no error |
| Duplicate id | refuses | refuses | refuses (data frame) | raw error | `non_unique_ids` | refuses ("All id values must be unique") | `duplicateIds` |
| Cycle | accepts | refuses ("own ancestor") | accepts | **wrong** | `cyclic_relationships` | raw error | `suspiciousParents` |
| Own parent | accepts | refuses | refuses (data frame) | **wrong** | `is_own_father_ids`, `cyclic_relationships` | raw error | `suspiciousParents` |
| Missing parent as `"0"` | refuses | right | accepts | **wrong** | `rowless_parents` | raw error | `sireAndDam` |
| Missing parent as `""` | accepts | right | refuses (data frame) | **wrong** | `rowless_parents` | raw error | `sireAndDam` |
| Unknown sex (a non-parent) | accepts, sex 3 | right | accepts, "unknown" | right | none | right | no error |
| Hermaphrodite `"H"` | accepts as unknown, no warning | right | accepts as unknown | right | none | right (H is a code here) | no error |
| Integer ids | accepts | right | accepts | right | none | right | no error |

kinship2's own refusal messages read "Impossible pedegree: someone is their own ancestor" (its spelling);
Pedixplorer's read "Impossible Pedigree: no progress made at iteration3". nprcgenekeepr's raw errors come from
`kinship()` after `findGeneration()` leaves NA generations, with the warning "findGeneration: 2 id(s) could not
be assigned a generation; the pedigree may contain a cycle or a parent ID absent as an ego ID".

---

## 5. Agreement

`runAgreement.R`; full rows in `results/agreement.csv` (160 rows). "=" agrees with nprcgenekeepr exactly
(largest difference below 1e-12); a number is the largest difference; "refuses" gives the error; "--" no such
export.

### 5.1 Kinship

| Pedigree | Animals | kinship2 | Pedixplorer | BGmisc | X: kinship2 | X: Pedixplorer |
|---|---:|---|---|---|---|---|
| hand case | 9 | right | right | K(X,X) 0.53125, should be 0.5 | -- | -- |
| samplePed | 55 | = | = | = | = | = |
| smallPed | 17 | = | = | = (5.6e-17) | refuses; = with a placeholder parent | refuses; = with a placeholder parent |
| lacy1989Ped | 7 | = | = | = | = (33 unknown cells, as nprcgenekeepr) | = |
| rhesus375 | 375 | = | = | 0.0312 | = | = |
| examplePedigree | 3,694 | = | = | 0.0156 | = (671,265 unknown cells, as nprcgenekeepr) | = |
| synthetic_1000 | 1,000 | = | = | 0.0977 | = | = |
| synthetic_10000 | 10,000 | = | = | 0.0625 | = | = |

MZ twins (`rhesus375` with its twin file): kinship2 =, BGmisc 0.0312 (its plain difference on this pedigree;
the MZ pair is 0.5 in all), Pedixplorer refuses the file ("missing value where TRUE/FALSE needed", caused by
the UZ pair of founders) and = without that pair. Dense kinship was not run above 10,000 animals: that is the
capacity question of section 7.

### 5.2 Generation depth and families

Every cell agrees exactly with nprcgenekeepr. Families are compared as groupings, not labels; kinship2 gives an
unconnected animal family 0 and Pedixplorer gives it NA, and both are read as a family of one. BGmisc counts
founders as generation 1, so its numbers are compared after subtracting 1.

| Pedigree | Animals | Generations | Families | Depth: kinship2, Pedixplorer, BGmisc | Families: kinship2, Pedixplorer, BGmisc |
|---|---:|---:|---:|---|---|
| samplePed | 55 | 4 | 3 | = = = | = = = |
| smallPed | 17 | 4 | 1 | = = = | = = = |
| lacy1989Ped | 7 | 3 | 1 | = = = | = = = |
| rhesus375 | 375 | 9 | 5 | = = = | = = = |
| examplePedigree | 3,694 | 9 | 271 | = = = | = = = |
| synthetic_1000 | 1,000 | 8 | 22 | = = = | = = = |
| synthetic_10000 | 10,000 | 9 | 197 | = = = | = = = |
| synthetic_30000 | 30,000 | 9 | 670 | = = = | = = = |
| synthetic_100000 | 100,000 | 9 | 1,981 | = = = | = = = |

The synthetic colonies' many families are mostly imports that never bred, each a family of one.

### 5.3 Shrink to 16 bits

| Pedigree | kinship2 (seed 1) | Pedixplorer (seed 1) | nprcgenekeepr | Kept sets over seeds 1-5 |
|---|---|---|---|---|
| samplePed family 1 (avail, affected as given) | 18 kept, bit sizes 46 to 15 in 7 steps | the same 18 as kinship2 | 18 kept, a different 18, same bit sizes | kinship2 2, Pedixplorer 2; nprcgenekeepr's set is one of them |
| samplePed family 2 | 9 kept, 16 to 9 | **11 kept**, 16 to 10 | the same 9 as kinship2 | 1 each |
| rhesus375 (seed 42: 30% available, 10% affected) | 56 kept, 378 to 16 in 48 steps | 56 kept, 378 to 16 in 52 steps | 56 kept, 378 to 16 in 47 steps | kinship2 5, Pedixplorer 5; nprcgenekeepr's set is none of them |

On `rhesus375`, Pedixplorer differs from the first step: once the unavailable and the uninformative animals
are removed its bit size is 247, against 237 for kinship2 and nprcgenekeepr, the same rule difference as on
family 2. kinship2 and nprcgenekeepr part later, at step 11 (140 against 147), where kinship2's random
tie-break picks another animal. Single-run seconds on `rhesus375`: Pedixplorer 62.6, kinship2 3.7,
nprcgenekeepr 2.1.

### 5.4 Unrelated sets and subsets

kinship2's and Pedixplorer's unrelated sets are valid on all three pedigrees and the same size on every seed:
4 on family 1, 2 on family 2, 44 on `rhesus375`. nprcgenekeepr's `trimPedigree()` (5 probands and their
ancestors) and `getDescendantPedigree()` give exactly the animals Pedixplorer's `ancestors()` and
`descendants()` give, on `rhesus375` (74, 17), `examplePedigree` (80, 5) and `synthetic_10000` (62, 5).

---

## 6. What this means for the new package (input to Phases 2-4, not a decision)

- The kinship, generation and family code to copy agrees exactly with kinship2 and Pedixplorer; nothing found
  here argues for changing it before the copy.
- R9's short pedigree checker has a measured case list (section 4). Where it should stop and where it should
  repair is open; the three comparators make three different choices.
- `shrinkPedigree()`'s deterministic tie-break is a real difference from both comparators, as S741 recorded,
  and Pedixplorer differs from kinship2 too, so "matches kinship2" and "matches Pedixplorer" are different
  claims.
- BGmisc's kinship should not be used as a reference.

---

## 7. Not done this session: timing, memory, capacity (Phase 1 steps 4-5)

The next session runs them as the plan says: a fresh `Rscript` per measurement, one warm-up, median of 3;
elapsed seconds, R heap peak (`tools/perf/harness.R:45-49`) and process peak memory (`/usr/bin/time -l`);
`uptime` first. The load average was 3.9-8.9 during this session's runs, so none of the seconds above is a
timing measurement. Capacity: the largest size finishing in 120 s and 32 GB. Two single-run figures worth
checking: `findPedigreeNumber()` took 12.8 s on 100,000 animals against 0.26-0.65 s for the other three, and
Pedixplorer's `shrink()` 62.6 s on 375 animals. The synthetic CSVs are rebuilt with `savePedigrees.R`; their
md5 values are in section 2.1.
