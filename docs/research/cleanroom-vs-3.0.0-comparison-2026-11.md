# nprcgenekeepr 3.0.0 against the clean-room code: speed, memory and numeric output

**Session:** S1141, 2026-11-09 (Mark's request: "Compare memory footprint and speed performance between
nprcgenekeepr 3.0.0 code and new code without kinship2 code", with the numeric output compared too).
**Status:** DONE (timed runs 2026-11-09 17:04-23:00, 30.7 minutes of it measuring and the rest waiting for a quiet
machine; one untimed-limit 3.0.0 run 23:01-23:10).

## 1. Answer

- **Numeric output: the same.** Every saved 3.0.0 result (363 cases, section 3.1) and every result of this session's
  runs (20 of 20 case-and-input pairs, 300 to 30,000 animals, section 3.2) is identical: the same values, names and
  attributes, bit for bit, including the Diagram tab's layout positions on this Mac.
- **Speed: the same, except shrinking, which is much faster.** `kinship()` (whole matrix, X chromosome, sparse),
  `reportGV()` and the Diagram tab's layout take the same time to within a few percent (largest: sparse kinship
  6% slower at 3,000 animals, 3% faster at 10,000; the layout 2% faster). `shrinkPedigree()` is 6.7 times faster at
  300 animals and 5.6 times at 1,000, and finishes 3,000 in 92 s, where 3.0.0 passed the 120 s limit (one 3.0.0 run
  without the limit took 548 s, about 6 times as long).
- **Memory: the same or lower.** Peak memory is the same for the whole-matrix and X-chromosome kinship, the largest
  footprints (about 13 GB at 30,000 animals in both), and for `reportGV()`. `shrinkPedigree()` uses about a third.
  Sparse kinship's peak resident memory is 9-23% lower from 1,000 animals up, but R's own heap peak is the same in
  both (within 8 MB), so the saving is not in what R holds at its garbage collections; whether it is memory freed
  between them or held outside R's heap is not measured (section 4.2). The layout uses 5% less.

## 2. What was compared

| | 3.0.0 | new |
|---|---|---|
| Source | tag `v3.0.0` (`fa1f2849e`, 2026-10-31), the release CRAN published on 2026-11-01 | the package code at `d280dc8e8` (S1140's close-out; unchanged through this session's commits, which touch only `tools/` and `docs/`) |
| Version | 3.0.0 | 3.0.0.9000 |
| Holds | the kinship2- and kinship-derived code | the clean-room rewrite (`docs/planning/cleanroom-rewrite-plan.md`, complete S1140) |

Six files under `R/` differ between the two, only in the rewritten parts (`git diff --stat v3.0.0 d280dc8e8 -- R/`),
plus `DESCRIPTION` (the version, and `methods` added to the imports) and `NAMESPACE` (the `stringi` import the old
`dataframe2string()` used, gone); `data/`, `inst/` and every other function are the same:

| Rewritten part | Where | Exported |
|---|---|---|
| `kinship()` and its helpers (whole file) | `R/kinship.R` | yes |
| `mzTwinGroups()` | `R/mzTwinGroups.R` | no |
| `shrinkPedigree()` and its helpers | `R/shrinkPedigree.R` | yes |
| `.solveJointQP()`, the Diagram tab's layout solver | `R/makePedigreeDiagramData.R` | no |
| `dataframe2string()` | `R/dataframe2string.R` | yes |
| `.extractKinship2Structure()` (test support) | `R/comparePedigreeStructure.R` | no |

Both versions were installed the same way, each into its own scratch library, from a `git archive` copy with
`R CMD INSTALL --no-docs` (byte-compiled), and each timed child process loaded its own copy (checked: 3.0.0 has the
old `kinshipGeneral()`, the new one does not). Dependencies (Matrix 1.7.6 and the rest) came from the project's renv
library for both. Machine: Apple M2 Max, 12 cores, 96 GB, macOS 27.2; R 4.6.2 with R's own BLAS.

## 3. Numeric output

### 3.1 Already checked during the rewrite (saved results)

Each batch's expected results were saved from the old code before its rewrite, at a commit where that batch's files
were byte-identical to `v3.0.0` (checked with `git diff v3.0.0 <commit> -- <file>`: batch A `1279815db`, B
`815b7cb08`, C `dbb7313c3` and `8c8dbde92`). The package suite checks the kinship and layout sets
(`test_kinshipMemoryEquivalence.R`, `test_diagramSolverEquivalence.R`, `test_perfBudget_diagramSolver.R`, through
`helper-cleanroomSaved.R`); the plan's acceptance rules (section 4.5) cover every set. This session re-ran every set
against today's code (`24241c3c1`, package code as at `d280dc8e8`) with a one-off script, under Mark's acceptance
rules (C3, C18): each case's result against its saved one, warnings counted.

| Part | Cases | Largest input | Rule | Result (S1141) |
|---|---:|---|---|---|
| `kinship()` (autosomal, X, sparse, twins) | 171 | 280 animals | `identical()` | 171 identical |
| `kinship()`, large cases by digest | 4 | 3,694 (whole example), 708 (app trim, autosomal and X), 6,090 (synthetic) | identical digest | 4 identical |
| `kinship()` errors | 11 | -- | identical message | 11 identical |
| `mzTwinGroups()` | 12 | small | `identical()` | 12 identical |
| `shrinkPedigree()` | 45 | 3,694 animals | `identical()` | 45 identical |
| `shrinkPedigree()` errors | 13 | -- | identical message | 13 identical |
| `.solveJointQP()` | 46 | 1,489 nodes (the example's layout) | same ids and generations; positions within 1e-4 units (0.012 px) | 46 identical (bit for bit on this Mac) |
| `dataframe2string()` | 37 | small | `identical()` text | 37 identical |
| `.extractKinship2Structure()` | 24 | small | `identical()` | 24 identical |

All 363 cases identical, with no warning.

### 3.2 This session: both versions on the same inputs

Each version's warm-up run kept its result: an xxhash64 digest of the whole serialized result (`valueDigest()`), and
the result itself when at most 256 MB. Equal digests mean the same bytes: the same values, names and attributes.
Unequal digests would have been followed by a part-by-part comparison of the kept results (`outputDifference()`);
none was needed. `versionOutputs.csv` holds both digests for each pair.

| Case | Inputs | Verdict |
|---|---|---|
| `kinship()`, whole matrix | synthetic 300, 1,000, 3,000, 10,000, 30,000 | 5 of 5 identical |
| `kinship()`, sparse | the same five | 5 of 5 identical |
| `kinship()`, X chromosome | the same five | 5 of 5 identical |
| `shrinkPedigree()` to 16 bits | synthetic 300, 1,000 | 2 of 2 identical |
| `shrinkPedigree()` to 16 bits | synthetic 3,000 | identical (3.0.0's result from one run without the time limit, below) |
| Diagram layout (`makePedigreeMatingLayout()`, direct edges) | the example's app trim (708 animals, 1,489 drawn nodes) | identical |
| `reportGV()`, 1,000 iterations, seed 1 | the example's app trim | identical |

3.0.0 passed the 120 s limit at 3,000 animals, so the timed runs have no 3.0.0 result there. One more 3.0.0 run of the
same child (`timeVersion.R`) without the limit, after the timed runs, took 548.3 s and kept its result: digest
`7252cf23fdfdbb84`, the new code's digest, and `outputDifference()` on the two kept results reports them identical
(3,000 animals shrunk to 27; 2,973 trimmed).

## 4. Speed and memory

### 4.1 Method

The harness of the standalone-package comparison (`tools/pedigreeComparison/`, S1122-S1123), with one child script
and one driver added (`timeVersion.R`, `runVersionTiming.R`):

- **One fresh R process per run**, under `/usr/bin/time -l`. The child loads nprcgenekeepr and Matrix and builds the
  input before the clock; the time is the one call only (`measure()`, `tools/perf/harness.R`).
- **Per case and input:** one warm-up run per version, which also keeps the result for section 3.2 and is the capacity
  test (stopped past 120 s from the call's start, or past 32 GB, as in S1123), then three measured runs with the
  versions alternating (3.0.0, new, 3.0.0, new, 3.0.0, new), so that a change in the machine's load falls on both.
  Figures are the medians of the three. A version stops at its first failing input.
- **Memory:** the call's footprint is the process's peak resident memory (from `time`) minus its resident memory just
  before the call; it includes memory R freed during the call but had not given back. The heap peak (R's own `gc()`
  high-water mark above the start) is a lower bound and is sampled only at collections, so it is reported but not used
  to rank.
- **Quiet machine (Mark, S1141: "wait for a largely idle machine"):** before every run, the driver waits, with no time
  limit, until at least 80% of the CPU is idle (`top`) and at least 50% of memory is free (`memory_pressure`); each
  run's starting idle share, free memory and load are in `versionRuns.csv`.
- **Cases:** the S1123 calls for the rewritten parts, unchanged -- `kinship()` whole, sparse and X chromosome on
  seeded synthetic colonies of 300 to 30,000 animals (`findGeneration()` inside the timed call, as a user runs it), and
  `shrinkPedigree()` to 16 bits at 300 to 3,000 (3.0.0 passed 120 s at 3,000 in S1123) -- plus two paths an app user
  runs, on the example's app trim (708 animals): the Diagram tab's layout (`makePedigreeMatingLayout()`, direct
  edges, which calls `.solveJointQP()`) and `reportGV()` with 1,000 gene-drop iterations (which calls `kinship()`).
  `dataframe2string()`, `mzTwinGroups()` and `.extractKinship2Structure()` are not timed: they run on a handful of
  rows.

### 4.2 Results

157 runs: 40 warm-ups (one, 3.0.0's shrinking at 3,000, passed 120 s) and 117 measured runs, all of which finished.
Every run started with at least 80.1% of the CPU idle and at least 50% of memory free. Seconds are the median of three
measured runs; MiB is the call's footprint (peak resident memory minus the resident memory before the call, median);
the speed ratio is 3.0.0's time over the new one (above 1: the new code is faster), the memory ratio the new
footprint over 3.0.0's (below 1: the new code uses less). Printed by `summarizeVersionTiming.R`:

|Case           |Input       | 3.0.0 s|  new s| Speed (3.0.0 / new)| 3.0.0 MiB| new MiB| Memory (new / 3.0.0)|Output    |
|:--------------|:-----------|-------:|------:|-------------------:|---------:|-------:|--------------------:|:---------|
|npg_kin        |300         |   0.002|  0.002|                1.00|         3|       2|                 0.77|identical |
|npg_kin        |1000        |   0.016|  0.016|                1.00|        34|      34|                 1.00|identical |
|npg_kin        |3000        |   0.225|  0.222|                1.01|       105|     105|                 1.00|identical |
|npg_kin        |10000       |   2.778|  2.746|                1.01|     1,580|   1,539|                 0.97|identical |
|npg_kin        |30000       |  28.176| 28.065|                1.00|    13,246|  13,266|                 1.00|identical |
|npg_kin_sparse |300         |   0.007|  0.007|                1.00|         6|       7|                 1.08|identical |
|npg_kin_sparse |1000        |   0.110|  0.112|                0.98|        79|      61|                 0.77|identical |
|npg_kin_sparse |3000        |   0.750|  0.798|                0.94|       533|     423|                 0.79|identical |
|npg_kin_sparse |10000       |   6.042|  5.842|                1.03|     5,346|   4,191|                 0.78|identical |
|npg_kin_sparse |30000       |  53.488| 50.365|                1.06|    25,614|  23,414|                 0.91|identical |
|npg_kinX       |300         |   0.002|  0.002|                1.00|         2|       2|                 1.04|identical |
|npg_kinX       |1000        |   0.014|  0.015|                0.93|        34|      34|                 1.00|identical |
|npg_kinX       |3000        |   0.191|  0.191|                1.00|       105|     106|                 1.00|identical |
|npg_kinX       |10000       |   2.279|  2.249|                1.01|     1,229|   1,223|                 0.99|identical |
|npg_kinX       |30000       |  22.835| 22.567|                1.01|    13,279|  13,272|                 1.00|identical |
|npg_shrink     |300         |   0.703|  0.105|                6.70|       156|      57|                 0.37|identical |
|npg_shrink     |1000        |  20.516|  3.688|                5.56|       291|     101|                 0.35|identical |
|npg_shrink     |3000        |    time| 92.038|                  --|        --|     128|                   --|no result |
|npg_layout     |exampleTrim |   3.397|  3.319|                1.02|       258|     244|                 0.95|identical |
|npg_reportGV   |exampleTrim |   0.182|  0.181|                1.01|       100|     101|                 1.00|identical |

**Which differences are beyond the run-to-run spread** (the three measured runs' lowest and highest, from
`versionRuns.csv`):

- **Not beyond it:** the whole-matrix and X-chromosome kinship at every size, and `reportGV()`. Their time ranges
  overlap or sit within 2% of each other, and R's heap peaks are within 2 MB (1,134 MB in both at 10,000 animals,
  9,926 against 9,928 at 30,000). Ratios at 300 and 1,000 animals compare milliseconds and single MiB.
- **`shrinkPedigree()`: beyond it, by far.** 300 animals 0.697-0.805 s against 0.104-0.107 s; 1,000 animals
  20.41-20.56 s against 3.67-3.71 s; footprint 156 against 57 MiB and 291 against 101 MiB (heap peak 154 against
  42 MB at 1,000). At 3,000 the new code takes 91.7-92.4 s and 128 MiB.
- **Sparse kinship time: small, and not one direction.** At 3,000 animals the new code is slower (0.794-0.803 s
  against 0.738-0.754 s, 6%); at 10,000 faster (5.84-5.86 s against 6.01-6.11 s, 3%); at 30,000 the ranges overlap
  (50.2-53.2 s against 52.2-53.9 s).
- **Sparse kinship memory: lower in every run from 1,000 animals, with the same heap peak.** Footprints 61 against
  79 MiB, 423 against 533 MiB, 4,105-4,456 against 5,087-5,366 MiB, and 18,898-23,648 against 25,344-25,820 MiB at
  30,000; R's heap peak is the same (44 against 43, 366 and 366, 3,451 against 3,454, 24,483 against 24,491 MB). The
  heap peak counts what R holds at its garbage collections, so the saving is in memory used and freed between them
  or outside R's heap. Which of the two is not measured.
- **The Diagram layout: small but beyond it.** 3.314-3.362 s against 3.382-3.412 s (2%); footprint 244-247 against
  257-261 MiB, heap peak 118 against 147 MB.

**Against S1123's figures** (`tools/pedigreeComparison/results/timing.csv`, 2026-11-02, code then identical to 3.0.0
in these parts, at least half the CPU idle): whole-matrix kinship at 30,000 took 29.2 s then against 28.2 s now for
3.0.0. S1123 stopped 3.0.0's sparse kinship at 30,000 for passing 32 GB (30,518 MiB) of resident memory; tonight
its peak was about 25,600-26,100 MiB (footprint plus about 260 MiB before the call), with about half of the 96 GB
free. The difference is not explained; macOS's resident figure leaves out compressed memory, so it can vary with the
machine's memory state.

**3.0.0's shrinking at 3,000 animals, one run without the limit** (23:01-23:10, after the timed runs, not under the
quiet rule; one run, not a median): 548.3 s, footprint about 884 MiB (peak 1,145 MiB, 262 MiB before the call), heap
peak 211 MB, against the new code's 92.0 s, 128 MiB and 40 MB: 6.0 times the time and 6.9 times the footprint.

## 5. Found along the way

**`qcStudbook()` fails unless nprcgenekeepr is attached, in 3.0.0 and today.** `nprcgenekeepr::qcStudbook(
nprcgenekeepr::examplePedigree)` with the package loaded but not attached stops with "object 'speciesGestation' not
found": `getSpeciesMinBreedingAge()` (`R/getSpeciesMinBreedingAge.R:41`), `getSpeciesGestation()`
(`R/getSpeciesGestation.R:30`) and `loadSpeciesOverrides()` (`R/loadSpeciesOverrides.R:133`) read the data set by its
bare name, which only an attached package finds (`utils::globalVariables()` silences the check note). After
`library(nprcgenekeepr)` it works. Not fixed here; recorded in `BACKLOG.md`. The comparison attaches the package
before building the example input, as `library()` and the app do (`versionInput()`).

## 6. Rerunning

From the project root, with `<s>` a scratch folder:

```sh
mkdir -p <s>/src-3.0.0 <s>/src-head <s>/lib-3.0.0 <s>/lib-head
git archive v3.0.0 | tar -x -C <s>/src-3.0.0
git archive HEAD | tar -x -C <s>/src-head
R CMD INSTALL --no-docs --library=<s>/lib-3.0.0 <s>/src-3.0.0
R CMD INSTALL --no-docs --library=<s>/lib-head <s>/src-head
OLD_LIB=<s>/lib-3.0.0 NEW_LIB=<s>/lib-head VALUES_DIR=<s>/values \
  Rscript tools/pedigreeComparison/runVersionTiming.R
Rscript tools/pedigreeComparison/summarizeVersionTiming.R
## 3.0.0's shrinking at 3,000 without the limit (section 4.2):
/usr/bin/time -l Rscript tools/pedigreeComparison/timeVersion.R <s>/lib-3.0.0 \
  npg_shrink synthetic_3000 <s>/values/npg_shrink_synthetic_3000_3.0.0
```

Tests (beside the scripts, Mark's ruling S1122): `NPG_LIB=<s>/lib-head Rscript -e 'testthat::test_file(
"tools/pedigreeComparison/tests/test_versionTiming.R")'` (35 blocks; 3 need `NPG_LIB`), and `test_timingHarness.R`
(31 blocks; 3 need the comparators' `CMP_LIB`).

## 7. Files

`tools/pedigreeComparison/results/version/`: `versionRuns.csv` (every run), `versionCells.csv` (one row per case,
input and version), `versionOutputs.csv` (each case and input's two digests and the verdict), `versionMachine.txt`
(the busiest processes at the start and the end). The kept results are not committed (scratch only). The one 3.0.0
shrinking run at 3,000 without the limit is not in these files (`versionOutputs.csv` still says "no result" for that
pair); its figures are in section 4.2 and its digest in section 3.2.
