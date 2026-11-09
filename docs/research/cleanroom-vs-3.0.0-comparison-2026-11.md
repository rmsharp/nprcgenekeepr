# nprcgenekeepr 3.0.0 against the clean-room code: speed, memory and numeric output

**Session:** S1141, 2026-11-09 (Mark's request: "Compare memory footprint and speed performance between
nprcgenekeepr 3.0.0 code and new code without kinship2 code", with the numeric output compared too).
**Status:** RESULTS PENDING -- the timed runs are in progress.

## 1. Answer

RESULTS PENDING.

## 2. What was compared

| | 3.0.0 | new |
|---|---|---|
| Source | tag `v3.0.0` (`fa1f2849e`, 2026-10-31), the release CRAN published on 2026-11-01 | the package code at `d280dc8e8` (S1140's close-out; unchanged through this session's commits, which touch only `tools/` and `docs/`) |
| Version | 3.0.0 | 3.0.0.9000 |
| Holds | the kinship2- and kinship-derived code | the clean-room rewrite (`docs/planning/cleanroom-rewrite-plan.md`, complete S1140) |

Only eight files under `R/` differ between the two, and only in the rewritten parts (`git diff --stat v3.0.0..HEAD
-- R/`; data, `inst/` and every other function are the same):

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

RESULTS PENDING.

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

RESULTS PENDING.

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
```

Tests (beside the scripts, Mark's ruling S1122): `NPG_LIB=<s>/lib-head Rscript -e 'testthat::test_file(
"tools/pedigreeComparison/tests/test_versionTiming.R")'` (35 blocks; 3 need `NPG_LIB`), and `test_timingHarness.R`
(31 blocks; 3 need the comparators' `CMP_LIB`).

## 7. Files

`tools/pedigreeComparison/results/version/`: `versionRuns.csv` (every run), `versionCells.csv` (one row per case,
input and version), `versionOutputs.csv` (each case and input's two digests and the verdict), `versionMachine.txt`
(the busiest processes at the start and the end). The kept results are not committed (scratch only).
