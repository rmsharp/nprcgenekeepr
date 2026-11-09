# Plan: clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT

**Date:** 2026-11-04 · **Session:** S1130 · **Type:** planning session
(`methodology/workstreams/ARCHITECTURE_WORKSTREAM.md`). No package code was written or changed.
**Item:** `BACKLOG.md`, "Clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, keep MIT" (Mark's ruling L1,
S1129). Scoping: `docs/planning/nprcgenekeepr-license-scoping.md` (cited below as "scoping doc").
**Measured at:** `8d4b116b9` (the S1130 claim). `R/`, `tests/`, `tools/` and `DESCRIPTION` are identical to
`88456e9aa`, where the scoping doc took its line numbers, so its section 4 line numbers hold.
**Claude gives no legal opinion.** This plan sets out a process and records what it can and cannot show. Whether
the result is enough is Mark's judgement (or counsel's).
**Status:** plan; Phase 1 DONE S1131 (the similarity checker, originals cache, calibration and Mark's ruling C4);
Phase 2 DONE S1132 (the container, the bundle scripts, the implementer brief and the dry run on toy batch Z, with
Mark's rulings C5-C8); Phase 3 DONE S1133 (the specification of batch A, approved by Mark and exported, with his
rulings C9-C10); Phase 4 DONE 2026-11-05 (Mark's container session on batch A); Phase 5 DONE S1134 (batch A
integrated: `dataframe2string()` and `.extractKinship2Structure()` are the clean-room code, with one stretch Mark
cleared under C4); Phase 6 DONE S1135 (the specification of batch B, approved by Mark and exported, with his
rulings C11-C13); Phase 7 DONE 2026-11-06 (Mark's container session on batch B); Phase 8 DONE S1136 (batch B
integrated: `kinship()` and `mzTwinGroups()` are the clean-room code, with two stretches Mark cleared under C4);
Phase 9 DONE S1137 (the specification of batch C, approved by Mark and kept for export with spec D, his rulings
C14-C17); Phase 12 DONE S1138 (the specification of batch D, written into batch C's bundle under C14 and approved
by Mark with spec C, his rulings C18-C21; batch C exported; his image rebuilt for C17); Phases 10 and 13 DONE
2026-11-07 (Mark's container session on batch C, C14); Phases 11 and 14 DONE S1139 (batch C integrated:
`shrinkPedigree()` and `.solveJointQP()` are the clean-room code, with nine stretches Mark cleared under C4); Phase
15 DONE S1140 (the whole-package sweep: no tracked file matches a third-party original; Mark's rulings C22-C25):
the plan is complete. Mark's rulings C1-C3 (section 2) were made in S1130.

---

## 1. Context

### 1.1 The problem

nprcgenekeepr's `DESCRIPTION` says `License: MIT + file LICENSE`, but it ships eight parts, about 1,100 lines, copied
or re-expressed from code under GPL (>= 2): Terry Therneau's `kinship` (2003), kinship2 1.9.6.2, and base R's
`print.data.frame()` (scoping doc section 4). Mark ruled L1 (S1129): rewrite those parts through a clean-room process
and keep MIT. This plan turns L1 into phases.

### 1.2 Constraints

- **Results do not change.** Every exported function keeps its arguments, defaults, results, errors and warnings
  (the performance campaign's rulings D1 and D3, which the current tests pin). Section 3.6 gives the measured basis
  for exact matching of kinship, and section 4.5 the one place exact matching is not required (layout positions, C3).
- **No quality gate is loosened** (`methodology/SAFEGUARDS.md`, Blast Radius Limits). The twelve gates in
  `methodology/.quality-gates.json` must pass after every integration phase.
- **Strict TDD** (`CLAUDE.md`) on both sides of the wall (section 4.6).
- **At most 5 files per commit** (`methodology/SAFEGUARDS.md`).
- **Release timing is Mark's.** No phase needs a release (section 4.9).
- **The limit L1 accepted:** Claude cannot verify its training data. kinship2 and Therneau's `kinship` have been
  public for over a decade, so that the model was trained on them is likely (an inference) and cannot be ruled out.
  The process records what the implementer was shown, not what it never saw (scoping doc section 9).

---

## 2. Rulings

| Id | Ruling | Session | By |
|---|---|---|---|
| L1 | Clean-room rewrite of the derived code (scoping doc section 4, rows 1-8); `License: MIT + file LICENSE` stays | S1129 | Mark |
| C1 | The implementer sessions run in a **Docker container** on Mark's Mac: only the specification bundle is mounted, the R library lacks kinship2, nprcgenekeepr and Pedixplorer, and the network reaches only Claude's own service. Picked over a sandboxed folder on the Mac and a claude.ai cloud session (section 6) | S1130 | Mark |
| C2 | **One rewrite, here.** pedkindraw takes its kinship2-free `kinship()`, twin grouping, `shrinkPedigree()`, layout solver and mate-pair step from this rewrite and copies them like any other nprcgenekeepr code; pedkindraw's own R11 rewrites are not done separately (scoping doc open item 3) | S1130 | Mark |
| C3 | The tests that compare new code with frozen copies of the old code (row 7) **compare with saved results instead**: before a part is rewritten, Claude runs today's code on each test input and saves the results as data; the frozen copies are then deleted. Exact for kinship and shrinking; within 1e-7 raw units for layout positions | S1130 | Mark |
| C4 | **The similarity pass rule:** a delivered file fails when, against any file in the originals cache, its raw containment at k = 15 (window 10) is above 0 or its longest run of normalized tokens is over 40 (the highest negative control reached 30). A fail goes to Mark, who may clear a stretch he judges trivial; each cleared stretch is listed with the batch's evidence. Picked over raw at k = 10 with a run of at most 30, and over reporting without a rule (`docs/research/cleanroom-similarity-calibration.md` section 5) | S1131 | Mark |
| C5 | **The deny rules are managed settings**, `/etc/claude-code/managed-settings.json` in the image, owned by root, which no other settings file or flag can override; not `/work/.claude/settings.json`, which the implementer could edit | S1132 | Mark |
| C6 | **The container holds only hashes of the fingerprint names** (`cleanroom/container/name-hashes.txt`, SHA-256 of each name's word part), so the implementer never sees the names; the self-check's line 3 hashes every word it finds. `[.pedigree` reduces to the plain word `pedigree`, already excluded, and drops out | S1132 | Mark |
| C7 | **Files of the base image that mention fingerprint names are deleted at build**, not listed as exceptions and not dropped from the list: twelve (font settings and their package's install scripts and dpkg records, R's extensions manual, two survival docs), none holding pedigree code. A new mention in a later base image fails line 3 | S1132 | Mark |
| C9 | **`dataframe2string()` keeps its one-column line:** with one column and the row names left out, every cell runs together on one line (`data.frame(a = 1:3)` gives `a123`); spec A requires it, so results do not change. A fix would be a separate item with its own NEWS line | S1133 | Mark |
| C10 | **`dataframe2string()` keeps base R's empty-table wording**, `data frame with 0 columns and N rows` (`row` for 1) and `<0 rows> (or 0-length row names)`, word for word; the two tests that pin them stay. A similarity flag around them may be cleared as trivial (C4). `.extractKinship2Structure()` has no messages of its own | S1133 | Mark |
| C11 | **`kinship()`'s malformed inputs get clear new errors:** the ten inputs today's code sends to its fallback (`id`, `father.id`, `mother.id` and `pdepth` of different lengths; no animals; a missing generation; generations that are not a vector; `sparse` not exactly `TRUE` or `FALSE`) stop with one plain message each, worded by Claude and approved at the spec B review, instead of R's internal messages (6) or a wrong matrix (3; `sparse = 0` gave the right one). Spec B states them; they are not today's results. A NEWS line at Phase 15. Picked over leaving them unspecified and over pinning today's outcome, which would describe the old code's steps | S1135 | Mark |
| C12 | **`kinship()` keeps two messages word for word:** `All id values must be unique` (also in Therneau's 2003 code, kinship 1.1.3 and kinship2) and `invalid sex vector` (kinship2). The twin message is the package's own and `match.arg()`'s is base R's; both stay too | S1135 | Mark |
| C13 | **`kinship()`'s parent arguments become `fatherId` and `motherId`** (were `father.id` and `mother.id`): Mark wants no new names with a dot, camelCase preferred. The dotted names came from Therneau's 2003 code (`6a05eeffd`), not kinship2 (whose `kinship()` takes `dadid` and `momid`); no call in `R/`, the tests or the vignettes passes them by name, but a user's script that does breaks, so Phase 8 changes the help page and the Phase 15 NEWS line names the change. CRAN reverse dependencies were not checked (the dated repository has no package index). An exception to constraint 1.2 for these two names | S1135 | Mark |
| C14 | **Batches C and D merge after their specifications:** spec C (Phase 9) and spec D (Phase 12) stay separate sessions, one function each, but both go into `cleanroom/spec/C/` and one bundle (batch C) is exported once spec D is approved; one container session (Phases 10 and 13 together) and one integration session (Phases 11 and 14 together) follow. About 4 sessions instead of 6 (the plan's estimate). Picked over keeping C and D separate (C lands first) and over merging the specifications too (one session writing both) | S1137 | Mark |
| C15 | **`shrinkPedigree()`'s bad inputs get clear new errors**, as C11 did for `kinship()`: a `ped` that is not a data frame, a missing, empty or repeated id, a sire or dam that is not an id of `ped`, an id used as both a sire and a dam (the same animal as both parents of a child included; added at the PRE-RED gate, Mark's pick: today it can stop with R's internal message, or list the id twice in `idTrimmed`), and a `maxBits` that is not one number stop with one plain message each, worded by Claude and approved at the spec C review, instead of R's internal messages (`missing value where TRUE/FALSE needed`, `argument is of length zero`, `'length = 2' in coercion to 'logical(1)'`) or an odd result. Today's four messages stay. Inputs that give a result today (a repeated id, some parents with no row, `maxBits` as text) stop instead. None of the package's datasets has any of them (measured S1137). A NEWS line at Phase 15. Picked over leaving them out of the specification and over pinning today's outcome | S1137 | Mark |
| C16 | **`shrinkPedigree()`'s ties go to the first id in byte order** (capitals before lower case, as `sort(method = "radix")` orders text), whatever the computer's language setting; today's `sort()` follows the locale (on this Mac and in the container, English with ICU: `a A A-1 a1 A1 b B`; byte order: `A A-1 A1 B a a1 b`). The same pick as today in all 310 ties measured on the package's data (S1137), whose ids are capitals and digits; it differs only for tied ids that differ in letter case or punctuation. A NEWS line at Phase 15; an exception to constraint 1.2 for those ties. Picked over keeping today's locale order | S1137 | Mark |
| C17 | **`bitSize` leaves the fingerprint list:** it is an element of the result of `shrinkPedigree()` (exported since 3.0.0, `man/shrinkPedigree.Rd`) and of kinship2's exported `pedigree.shrink()`, so it is public, like the 236 exports already left off; that kinship2 also has an internal function of that name made it list A's. `tools/cleanroom/results/fingerprints.txt`, `cleanroom/container/name-hashes.txt` and `runCalibration.R`'s exclusions change; the container image is rebuilt once before the container session. The other shrink names stay. Picked over renaming the element and over a batch-C exception | S1137 | Mark |
| C18 | **The layout solver's positions are accepted within 1e-4 raw units of the saved positions** (0.012 px), replacing C3's 1e-7 for positions only, and spec D fixes the order of the nodes (the solver's variables), of the separation constraints and of the penalty rows. Measured S1138 on the grid's 17 solves and the example's (1,489 nodes): today's code itself, run in the test container (OpenBLAS; the Mac uses R's own BLAS), missed the Mac's positions by up to 1.55e-6 (4 of 18 over 1e-7); another order of the penalty rows moved them up to 3.5e-6, of the constraints 4.1e-6, of both 2.25e-5 (8 orderings), of the variables 4.4e-4. The same `id` set, an identical `gen` and `test_solveJointQP.R`'s structural checks stay. Picked over 1e-5 with every order fixed and over 1e-4 with only the node order fixed | S1138 | Mark |
| C19 | **Spec D supplies only `R/penaltyCrossprod.R`** (in `common/helpers/`, unchanged); `SPEC.md` states the solve with quadprog's compact routine and the rule for the node drawn for a unit's non-anchor parent, and the implementer writes both. As helper files, `.solveSeparationQP()` (S1060) and `.nonAnchorNodeResolver()` (S673) each fail C4 at raw containment 1.00 against the cache's copy of this package's own `R/makePedigreeDiagramData.R`; `R/penaltyCrossprod.R` (S1073) passes. All three were read: no kinship2 origin. `.solveSeparationQP()` has no caller left after Phase 14; `.nonAnchorNodeResolver()` stays (two other callers). Picked over exempting supplied helpers from the cache's copies of this package's files | S1138 | Mark |
| C20 | **Inputs the diagram never makes are outside spec D**, among them the 17 hand-made inputs of `test_diagramSolverEquivalence.R` (missing, infinite, zero, negative or huge weights or spacing, spacing as text, no nodes, a repeated id, a missing position), which today give 8 values, 6 quadprog errors naming an argument by its position, 3 R internal errors and one warning; no exported function can pass them (`.positionMatingUnitForest()` fixes `minSep` at `1L`, the weights are the defaults). Spec D covers what the layout makes, plus one node and every node in its own row. Phase 14 retires the blocks that compare those inputs with the frozen copy and check which quadprog routine they reach. Picked over pinning today's outcomes and over clear new errors | S1138 | Mark |
| C21 | **The supplied helper keeps its argument name `pmat`**, word for word as C19 supplies it, although `pmat` is also kinship2 `alignped4()`'s name for its penalty matrix, inherited through this package's old solver: the fingerprint list holds function names only, the file passes C4 against every original, and a 15-token match at integration goes to Mark under C4 as before. Picked over renaming it to `x` in the supplied copy and at Phase 14 | S1138 | Mark |
| C8 | **A batch's transcript is committed as a cleaned copy** in `cleanroom/ledger/` (the conversation records only, reasoning signatures removed; no email or account ID); the original stays on Mark's Mac in `~/cleanroom-evidence/<batch>/`, its SHA-256 in the import record. Mark's screenshots of the session are committed | S1132 | Mark |
| C22 | **Terry Therneau stays an author (`aut`) for 3.x.x**, in `DESCRIPTION` and `CITATION.cff`, although the Phase 15 sweep finds none of his code. Mark: "Since we released 3.0.0 with his code, he will stay as an author for 3.x.x. We will revisit authorship if we remove his code from a release version." The next release is the first with none of his code (section 4.9), and as a 3.x.x release it keeps him. The author list is unchanged: no kinship2 author was proposed, since no code of theirs remains and the help pages cite Sinnwell, Therneau and Schaid (2014) for the method. Picked over `ctb` with a note (Claude's recommendation; `citation()` leaves out a `ctb`, measured S1140) and over removing him | S1140 | Mark |
| C23 | **`REUSE.toml` keeps its rule and gains a history note:** everything stays the project's own work under MIT (the sweep found nothing against it), with a comment that releases up to 3.0.0 included code derived from the GPL (>= 2) packages kinship and kinship2, rewritten in 2026 as recorded in `cleanroom/`. Picked over leaving the file unchanged | S1140 | Mark |
| C24 | **NEWS gets a rewrite line beside the four changes users see** (C11, C13, C15, C16), all under Kinship & Pedigree Calculations in the 3.0.0.9000 block, as Claude drafted them at S1140 (no wording change from Mark): the rewrite line first, saying the parts no longer contain code copied from kinship and kinship2 and their results are unchanged apart from the four. Picked over the four lines only | S1140 | Mark |
| C25 | **The sweep is kept:** `tools/cleanroom/runSweep.R` wires it up as `runCalibration.R` does, its new helpers go in `similarity.R` with tests first in `test_similarity.R` (strict TDD), and its tables go in `tools/cleanroom/results/`. It covers every tracked `.R` file but Posit's `renv/activate.R`, the vignettes' code chunks and the help pages' examples, against the originals cache: the third-party files whole, this package's old derived parts as their functions. Picked over recording the results only | S1140 | Mark |

**Still open (each is asked at the phase named):**
- **Error and warning text** that matches an original word for word (for example `"All id values must be unique"`):
  kept for compatibility or reworded. Asked at each spec phase's review, per part.
- **Attribution** and **the NEWS line**: ruled at Phase 15 (C22-C24).
- **Release timing** (L1 open item 1): Mark's, at any time; section 4.9.
- **pedkindraw's License line:** still ruled at pedkindraw's Phase 5. C2 means the parts it copies will be MIT
  once each batch lands here (section 4.8).

---

## 3. Evidence inventory (measured S1130 at `8d4b116b9`)

### 3.1 What gets replaced, by batch

Whole functions are rewritten, not only their derived lines: the clean side writes each function from its
specification, so no line of the old function survives in it.

| Batch | Scoping row | Replaced | Lines | Exported | Callers in `R/` (code, not comments) |
|---|---|---|---:|---|---|
| A | 8 | `dataframe2string()`, `R/dataframe2string.R:27-72` | 46 | yes | none |
| A | 6 | `.extractKinship2Structure()`, `R/comparePedigreeStructure.R:56-83`, and its roxygen block above it (including the "verbatim" note at `:21-24`) | 28 | no | none (test support; `data-raw/kinship2FidelityValidation.R` and the fidelity article call it) |
| B | 1-3 | all of `R/kinship.R`: `kinship()` `:107-248`, `denseKinshipFits()` `:265`, `sparseKinship()` `:286`, `kinshipGeneral()` `:313-441` (today's-code fallback, the Therneau base), with their roxygen blocks; all of `R/mzTwinGroups.R` | 441 + 36 | `kinship()` | 8 files call `kinship()`: `gvaConvergence.R`, `kinshipForAnimals.R`, `makePedigreeDiagramData.R`, `modBreedingGroups.R`, `modSummaryStats.R`, `reportGV.R`, `reportMatePairs.R`, `simulateKinship.R`; `mzTwinGroups()` is called from `kinship.R` and `kinshipForAnimals.R` |
| C | 4 | `shrinkPedigree()` and 7 helpers, `R/shrinkPedigree.R:98-368` (docs `:1-97`) | 271 | `shrinkPedigree()` | none |
| D | 5 | `.solveJointQP()`, `R/makePedigreeDiagramData.R:1414-1583`, with its roxygen block above it. **Kept, not rewritten:** `.solveSeparationQP()` (`:1607`, S1060) and `.penaltyCrossprod()` (`R/penaltyCrossprod.R:24`, S1073), new code with no kinship2 origin recorded (re-checked by reading each at Phase 12) | 170 | no | `makePedigreeDiagramData.R:1324` (one call) |
| B, D | 7 | `tests/testthat/helper-perfReference.R`: `kinshipReference()` `:1005-1130` (batch B), `solveJointQPReference()` `:1173-1345` (batch D), **deleted** (C3) | 126 + 173 | no | none |

### 3.2 Every reference (grep, `git grep -lP` with a no-identifier-character boundary on both sides; `methodology/`, `docs/`, `renv/`, HTML and `PROJECT_LEARNINGS.md` excluded)

The exported names keep their signatures, so most referencing files need no change; the "changes" column comes from
reading each hit.

| Symbol | Files | Changes at integration |
|---|---|---|
| `kinship(` | `R/`: the 8 files above; `tests/testthat/`: 56 files (129 call lines); `vignettes/`: 6 files (13 lines); `data-raw/`: 1; `tools/`: 1 | none (API unchanged), except the two below |
| `kinshipGeneral` | `R/kinship.R`, `R/mzTwinGroups.R`, `tests/testthat/test_kinship.R`, `tests/testthat/test_kinshipMemoryEquivalence.R` | the two tests call the internal fallback directly, so they are rewritten (Phase 8) |
| `denseKinshipFits`, `sparseKinship` | `R/kinship.R` only | gone with the file |
| `mzTwinGroups` | `R/kinship.R`, `R/kinshipForAnimals.R`, `R/mzTwinGroups.R` | the call in `kinshipForAnimals.R` stays if the name and signature stay (spec B) |
| `kinshipReference` | `helper-perfReference.R`, `test_kinshipMemoryEquivalence.R` | deleted; the test compares with saved results (C3) |
| `shrinkPedigree` | 22 files: `NAMESPACE`, `NEWS.Rmd`/`.md`, `R/shrinkPedigree.R`, `_pkgdown.yml`, 4 in `data-raw/`, `inst/WORDLIST`, `man/shrinkPedigree.Rd`, 7 test files (`test_comparePedigreeStructure.R`, `test_inventoryTutorialSections.R`, `test_orderRootSubtrees.R`, `test_positionMatingUnitForest.R`, `test_shrinkPedigree.R`, `test_snapshotTutorialSection.R`, `test_solveJointQP.R`), 2 in `tools/pedigreeComparison/`, `vignettes/a2interactive.Rmd`, the fidelity article | `R/shrinkPedigree.R`, `man/shrinkPedigree.Rd` only |
| `.bitSizeOf`, `.isParentOf`, `.findUnavailable`, `.excludeUnavailFounders`, `.strayMarryinIds`, `.findAvailNonInform`, `.findAvailAffected` | `R/shrinkPedigree.R` only | gone with the old code; the new helpers' names are the implementer's |
| `.solveJointQP` | `R/makePedigreeDiagramData.R`, `R/penaltyCrossprod.R` (comment), `helper-perfCampaign.R`, `helper-perfReference.R`, `helper-reorderedSolveQP.R`, `test_diagramSolverEquivalence.R`, `test_perfBudget_diagramSolver.R`, `test_positionMatingUnitForest.R`, `test_solveJointQP.R` | the function; the equivalence and budget tests compare with saved positions (C3) |
| `solveJointQPReference` | `helper-perfCampaign.R`, `helper-perfReference.R`, `test_diagramSolverEquivalence.R`, `test_perfBudget_diagramSolver.R` | deleted; repointed (C3) |
| `.extractKinship2Structure` | `R/comparePedigreeStructure.R`, `data-raw/kinship2FidelityValidation.R`, `helper-comparePedigreeStructure.R`, `test_comparePedigreeStructure.R`, the fidelity article | the function only |
| `dataframe2string` | `NAMESPACE`, `NEWS.Rmd`/`.md`, `R/dataframe2string.R`, `_pkgdown.yml`, `man/dataframe2string.Rd`, `test_dataframe2string.R`, `test_docsAuditSlice6eMinorFixes.R` | the function (and its Rd if the roxygen text changes) |

### 3.3 Tests that pin the parts' results

| Part | Pinning tests (measured) |
|---|---|
| `kinship()` | `test_kinship.R` (44 `expect_identical`/`expect_equal`); `test_kinshipMemoryEquivalence.R` (`identical()` against `kinshipReference()` on a seeded grid, unusual inputs with their errors and warnings, the sparse result); 56 test files call it |
| `.solveJointQP()` | `test_diagramSolverEquivalence.R` (18 `expect_identical` against the frozen copy and the dense solve); `test_perfBudget_diagramSolver.R` (positions identical to the frozen copy, `:77`); `test_solveJointQP.R` (`expect_equal`, tolerances 1e-6 `:447` and 1e-7 `:536`) |
| `shrinkPedigree()` | `test_shrinkPedigree.R` (22 expectations) |
| `.extractKinship2Structure()` | `test_comparePedigreeStructure.R` (62 expectations) |
| `dataframe2string()` | `test_dataframe2string.R` (`expect_true` on regular-expression matches of the text) |

### 3.4 Quality gates the rewrite must keep passing

All twelve gates run at every integration phase (`python3 methodology/quality_ratchet.py --run`). The ones whose
measured step runs a rewritten part (traced in `tools/perf/harness.R`):
- **batch B:** `perf_kinship_synthetic10000_peak_mb` (502 MB; `runStages()` measures `pedKinship()` on 10,000
  animals) and `perf_reportGV_example_seconds` (0.3 s; `reportGV()` calls `kinship()`);
- **batch D:** `perf_diagram_example_direct_seconds` (4.6 s).

`perf_kinMatrix2LongForm_all_peak_mb` computes its kinship matrix outside the measured step, and
`R/backfillColonySnapshots.R` names `kinship()` only in comments. Last run: 12/12 at `a1823f647`.

### 3.5 Why the implementer cannot work on this Mac as it is (basis for C1)

Copies of the originals found on this Mac (S1130):
- `~/Library/Caches/org.R-project.R/R/renv/cache/v5/macos/R-4.6/aarch64-apple-darwin23/kinship2` (installed kinship2 1.9.6.2);
- `.../renv/binary/macos/R-4.6/aarch64-apple-darwin23/repository/kinship2` (its binary);
- three nprcgenekeepr libraries under `.../renv/library/nprcgenekeepr-*/`;
- `~/Development/nprcgenekeepr_2.0.0.9000.tar.gz` and `~/Development/nprcgenekeepr_2.0.0.9000_20260919.tgz`;
- this repository.

The R libraries outside renv (`~/Library/R/arm64/4.6/library`, the R framework's) hold none of kinship2,
nprcgenekeepr, Pedixplorer or 11 other pedigree packages checked. The home folder is `drwxr-x---` with group
`staff`, which other macOS users normally belong to, so a second account would not seal it either. This account's
Claude Code sessions carry web-capable tools from user-level plugins and connectors: Claude in Chrome, the Vercel
plugin's URL fetch, and the claude.ai connectors (Gmail, Google Drive, Calendar, Claude Docs). `~/.claude/CLAUDE.md`
does not exist; `~/.claude/settings.json` sets no sandbox and no additional directories. Docker 29.8.2 is installed;
its daemon was not running.

### 3.6 Exact matching is reachable for kinship (measured)

On `examplePedigree` (3,694 animals, 8 generations), every value of `kinship()` times 2^20 is a whole number. So
every value is an exact binary fraction, and any correct algorithm adds them without rounding: `identical()` is a
fair acceptance rule for kinship, the X chromosome and twins. The layout solver is different: the diagram uses its
positions unrounded (`nodes$x <- pos$x[posMatch] * xScale`, `R/makePedigreeDiagramData.R:2035`, 120 px per unit),
and a quadratic solve's last bits depend on the order its sums are taken, hence C3's tolerance.

---

## 4. Design

### 4.1 Two sides and one wall

```
 SPEC SIDE (this repository, sessions that have read      |  IMPLEMENTER SIDE (container, fresh sessions
 the originals; follows SESSION_RUNNER)                   |  Mark starts; sees only the bundle)
                                                          |
 cleanroom/spec/common/ + cleanroom/spec/<batch>/ ---- exportBatch.R ----> /work/ (bundle + MANIFEST.sha256)
   SPEC.md, cases/, expected/, tests/ (RED)               |      | selfcheck.sh (first step, every session)
                                                          |      | TDD: GREEN, own RED/GREEN, REFACTOR
 cleanroom/delivered/<batch>/  <------- importBatch.R ------ /work/out/{R,tests}/*.R + /work/evidence/
   similarity.R, provenance test, swap into R/            |
```

Only two things cross the wall: the bundle going in and the delivered code and evidence coming out. Both are
listed with SHA-256 sums in `cleanroom/ledger/` (committed).

**Questions from the implementer** go into `/work/questions.md`; the session stops there. A spec-side session
answers them in a numbered spec addendum, exported as a new bundle version. Mark relays files and does not answer
technical questions himself, so every answer the implementer sees is a written addendum that has passed the same
checks as the specification.

### 4.2 The specification (one folder per batch, written in this repository)

```
cleanroom/                      # new top-level folder: .Rbuildignore'd; originals/ git-ignored
  spec/common/                  # shared by every batch
    CLAUDE.md                   # the implementer brief (rules below)
    TDD.md                      # this project's TDD contract and phase-gate format, copied from CLAUDE.md
    STYLE.md, .lintr            # naming, line length, lintr config (this repository's .lintr)
    ALLOWED.md                  # R packages the code may use; helper files supplied, each with its SHA-256
    helpers/                    # supplied non-derived code (batch D: .solveSeparationQP(), .penaltyCrossprod())
  spec/<batch>/
    SPEC.md                     # one section per function
    cases/                      # inputs, .rds (version 3)
    expected/                   # today's results (C3), .rds or digests (below)
    tests/testthat/test-<fn>.R  # acceptance tests (RED in the container: no implementation exists)
    budget.md                   # time and memory targets, from section 3.4
  ledger/                       # export, approval, import records with SHA-256 sums
  delivered/<batch>/            # what came back, unchanged (R/, tests/, evidence/)
  originals/                    # git-ignored cache for the similarity check (Phase 1)
```

**Each `SPEC.md` section:** purpose; the exact signature (nprcgenekeepr's own exported API: names, defaults);
input contract (types, lengths, missing values, ids); output contract (class, dimensions, dimnames, the sparse
class); error and warning contract (each message's text, where tests or users depend on it); the method, in
mathematics and prose, with its published source (`kinship()`: K. Lange (1997), *Mathematical and Statistical
Methods for Genetic Analysis*, Springer, pp. 71-72, as `R/kinship.R:93-95` cites it; the X chromosome and shrinking: Sinnwell, Therneau and Schaid (2014),
*Human Heredity* 78(2):91-93, and its supplement; the twin rule; the layout solver's objective as formulas);
tie-breaking rules, stated wherever an order decides a result (for example `shrinkPedigree()`'s sort); the edge
cases, enumerated; and what the function does not do.

**Rules for the spec writer:** no code, variable names or control flow from the originals; no pseudo-code that
follows them; no internal function names of the originals (they are the fingerprint list, section 4.3). Mark reviews
every `SPEC.md` for anything that reads as copied code, and `exportBatch.R` refuses a bundle in which the similarity
check (section 4.4) or the fingerprint scan finds a match.

**Expected results** (C3) are generated by `tools/cleanroom/makeAcceptanceData.R` from today's code at the spec
phase's commit, before that batch's old code is removed. They are results of running the program, data rather than
code, treated as the scoping doc treated the kinship2 paper's example pedigree. A result whose `.rds` exceeds 1 MB
(for example kinship on 3,694 or 10,000 animals) is stored as an MD5 of its values, written little-endian, plus its
dimnames and class; the digest helper is in `common/helpers/`.

**Inputs** (chosen per batch): the package's datasets (`examplePedigree`, `lacy1989Ped`, `pedOne`, `pedSix`,
`qcPed`, `smallPed`, `rhesusPedigree`), the seeded grid of `test_kinshipMemoryEquivalence.R` (`seededPedigree()`),
the 10,000-animal synthetic pedigree of the performance gates, the twin and X-chromosome fixtures, the kinship2
paper's Figure S1 pedigree, and every error and warning case the current tests exercise.

### 4.3 The container (C1)

**Files** (`cleanroom/container/`, written in Phase 2):
- `Dockerfile`: a `rocker/r-ver` base pinned by digest, 4.6.2 if that image exists (R 4.6.2 is dated 2026-10-29),
  else the newest 4.6.x (the tag and its arm64 build are confirmed in Phase 2); R
  packages installed at build time from `https://packagemanager.posit.co/cran/2026-10-31` (the date `renv.lock`
  names). Only the allowlist goes in: `Matrix` 1.7-6, `quadprog` 1.5-8, `stringi` 1.8.9, `testthat` 3.3.2, `withr`
  3.0.3, `lintr`, and their dependencies. The build fails if `installed.packages()` contains any name on the
  forbidden list: kinship2, kinship, nprcgenekeepr, Pedixplorer, pedtools, ribd, BGmisc, ggpedigree, pedigree,
  pedigreemm, optiSel, nadiv, GeneticsPed, pedtricks. Claude Code is installed at a pinned version, and `git` for the
  implementer's own commits.
- `firewall.sh`: default-deny egress; allows only the hosts Claude Code itself needs (the Anthropic API), on the
  pattern of Claude Code's reference devcontainer `init-firewall.sh`. The exact host list is measured in Phase 2.
- `settings.json` (copied to `/work/.claude/`): `permissions.deny` for `WebFetch`, `WebSearch` and every MCP tool;
  `permissions.blockReadsOutsideWorkingDirectories: true`. **An inference to test, not a fact:** web search may run
  on Anthropic's side, not in the container, so the firewall alone may not stop it, and the claude.ai connectors
  follow the account, not the machine. The deny rules and the dry run's attempts are what count.
- `run.sh`: `docker run` with one bind mount (`~/cleanroom-work/<batch>` to `/work`), no host home, the firewall on,
  and a named volume holding only Claude Code's login.
- `selfcheck.sh`: the implementer's first step in every session; output saved to
  `/work/evidence/selfcheck-<UTC>.txt`. Each line below must read PASS:
  1. `installed.packages()` equals the image's recorded list, and no forbidden name is in it;
  2. `find / -xdev` for file names containing kinship, nprcgenekeepr or pedixplorer finds nothing outside `/work`;
  3. a content search of the whole filesystem (except `/proc` and `/sys`) for the fingerprint list (internal names
     of the originals, chosen in Phase 1) finds nothing, `/work` included;
  4. `curl` to cran.r-project.org, cloud.r-project.org, packagemanager.posit.co, bioconductor.org, github.com,
     raw.githubusercontent.com and pypi.org each fail; the Anthropic API answers;
  5. `/proc/mounts` shows `/work` as the only host bind mount.

  Then the session tries WebSearch and WebFetch once each and records the refusal, and Mark runs `/permissions` and
  `/mcp`, so the transcript shows the deny rules and no MCP server.
- `collect-evidence.sh`: copies the session transcript (Claude Code's JSONL under the container's `~/.claude/`; its
  exact path and the `/export` command confirmed in Phase 2) and the implementer's `git log` to `/work/evidence/`.

**Limits the container cannot remove:**
- base R is inside it, and `print(base::print.data.frame)` shows that function's source, which is row 8's origin.
  The brief forbids printing base functions' source, and the transcript and the similarity check are the evidence;
- the model's training (section 1.2);
- Mark's own conduct: he relays only files.

**As built (S1132), where it differs from the list above or adds to it:**
- the base image is Ubuntu 26.04 (`resolute`), so packages come from
  `https://packagemanager.posit.co/cran/__linux__/resolute/2026-10-31` (arm64 binaries; the build takes about a minute);
- the settings are managed settings (C5); line 3 compares hashes (C6) and the base image's twelve mentions are
  deleted (C7); `packages.R` holds the package list and the forbidden check for the build and for line 1;
- a seventh file, `entrypoint.sh`, starts the firewall as root and then runs the command as the implementer with
  `setpriv` (no capabilities, no new privileges); `nameScan.R` and `name-hashes.txt` go into `/opt/cleanroom/` too;
- the firewall's hosts, from Claude Code's network page (read S1132): `api.anthropic.com`, `claude.ai`,
  `platform.claude.com`, `claude.com`; DNS goes to the container's resolver; the addresses are looked up once, at start;
- the transcript is `~/.claude/projects/-work/<session>.jsonl`; `collect-evidence.sh` copies it out and deletes it
  from the login volume. Mark runs it after leaving Claude Code;
- **logging in:** the login screen's URL (465 characters) breaks when copied; `claude auth login` in the container's
  shell prints it on one line;
- **the web tools are absent, not refused:** with the managed deny rules, WebSearch and WebFetch are not in the
  implementer's tool list at all, and `/mcp` shows no server (the claude.ai connectors did not follow the login).

### 4.4 The similarity check (`tools/cleanroom/similarity.R`, Phase 1)

- **Originals** (fetched by `tools/cleanroom/fetchOriginals.R` into git-ignored `cleanroom/originals/`, each
  tarball's SHA-256 pinned): kinship2 1.9.6.2 (CRAN `src/contrib/` or `Archive/kinship2/`), all `R/*.R`; kinship
  1.1.3 (`Archive/kinship/`), all `R/*.R`; Therneau's 2003 `kinship.s` as first committed here
  (`git show 6a05eeffd:R/GeneticValueAnalysis.R`); base R's `print.data.frame()` and `format.data.frame()`, deparsed
  from the running R; and nprcgenekeepr's current derived functions, read with `git show <commit>:<file>` at the
  batch's spec commit.
- **Method:** tokens from `utils::getParseData()`, comments dropped. Two streams: raw, and normalized (every
  identifier replaced by one placeholder). For each pair of delivered file and original file it reports: k-gram
  fingerprint containment, by winnowing as MOSS does (Schleimer, Wilkerson and Aiken (2003), "Winnowing: local
  algorithms for document fingerprinting", SIGMOD), the share of the new file's fingerprints found in the original;
  and the longest common run of normalized tokens. S code that does not parse falls back to a regular-expression
  tokenizer. String literals are reported separately (error text, section 2).
- **Calibration** (Phase 1, written to `docs/research/cleanroom-similarity-calibration.md`): positive controls are
  today's derived functions (rows 1-6, 8) against their originals, which should score high; negative controls are
  nprcgenekeepr functions of similar length and no kinship2 origin against the same originals. Mark rules the pass
  rule (C4) from that table: for example, every delivered file below the highest negative control plus a stated
  margin, and no common run longer than N tokens apart from listed trivia. The numbers are not guessed here.
  **Measured S1131:** only three of the seven positives score above the negatives (`kinship()`, `kinshipGeneral()`,
  `shrinkPedigree()`); the four re-expressed parts score like unrelated code on every measure, so "should score high"
  does not hold for them. The table, the ruling C4 and the fingerprint list are in the calibration doc.
- **What it cannot show:** a low score shows the text was not copied. It does not show the idea was not followed,
  which a method rewrite is allowed to do, and it does not show independence. The process and the transcripts carry
  that.

### 4.5 Acceptance rules (C3)

| Part | Rule against saved results |
|---|---|
| `kinship()` (all `chrtype`, `sparse`, `twinRelations` inputs), `mzTwinGroups()`, `shrinkPedigree()`, `.extractKinship2Structure()` | `identical()` (or an identical digest for large cases), errors and warnings included |
| `dataframe2string()` | `identical()` text on every case |
| `.solveJointQP()` | the same `id` set and `gen` identical; `x` within 1e-4 raw units (0.012 px) of the saved positions (C18, S1138; C3 said 1e-7, which today's own code misses in the container); every `test_solveJointQP.R` structural expectation (separation, order) holds |

### 4.6 TDD across the wall

- **Spec phase (RED for the implementer):** the acceptance tests are written here and must fail in the container,
  where nothing implements them. The spec session's own code (`makeAcceptanceData.R`, the export check) is
  test-first in this repository.
- **Implementer phase:** declares its phase at the top of every response and gates each transition with
  `AskUserQuestion` to Mark, using this project's format (`common/TDD.md`). GREEN against the acceptance tests; its
  own RED-first unit tests for helpers it invents; REFACTOR; `lintr` clean.
- **Integration phase (this repository):** RED is `tests/testthat/test_cleanroomProvenance.R`, which, for each
  rewritten file, checks that the shipped function's text equals the delivered text recorded in `cleanroom/ledger/`
  (so the swap is exactly what came through the wall) and that `similarity.R`'s result for it meets C4. It fails
  before the swap and passes after. The test reads `cleanroom/`, which is not in the CRAN tarball, so it skips when
  that folder is absent. Then the swap is GREEN, and the C3 repoints and wording are REFACTOR.

### 4.7 Order of the batches

1. **Batch A: `dataframe2string()` and `.extractKinship2Structure()`** (74 lines, no app caller). A pilot that tests
   the whole route (spec, wall, container, similarity, integration) on small parts before the core. Row 8 has shipped
   in every release since 2018.
2. **Batch B: `kinship()` and `mzTwinGroups()`** (477 lines). The largest exposure: in every release since 2017, behind
   every kinship number in the app. Also unblocks pedkindraw's Phase 7 (C2).
3. **Batch C: `shrinkPedigree()`** (271 lines; exported, no app caller; first shipped in 3.0.0).
4. **Batch D: `.solveJointQP()`** (170 lines; the Pedigree Diagram tab's layout; first shipped in 3.0.0). Last
   because its acceptance rule is a tolerance and its tests are the most interwoven (section 3.2).

C and D are independent. If A and B go smoothly, Mark can merge C and D into one spec session, one implementation
session and one integration session (saving 3 sessions). That is asked at Phase 9.

### 4.8 pedkindraw (C2)

pedkindraw's plan (`docs/planning/standalone-pedigree-package-plan.md` section 4) changes as follows:
- **Phases 5-6** (skeleton, pedigree basics) go ahead independently.
- **Phase 7** (kinship and twins) waits for Phase 8 here and copies the new `R/kinship.R` and `R/mzTwinGroups.R`.
- **Phase 8** (layout engine) waits for Phases 5 and 14 here.
- **Phase 10** (shrink) waits for Phase 11 here.

Its R11 "write from the published methods" is met by these copies. Its License line is still ruled at its Phase 5;
the copied parts will be MIT once each batch lands here.

### 4.9 How the parts reach a release

No phase needs a release. Each batch lands on `master` at its integration phase. A release before Phase 15 carries
the parts not yet rewritten as 3.0.0 does (L1 open item 1). The first release after Phase 14 is the first with none
of the derived code. Mark times every release; the license does not change, so CRAN's "highlight a license change"
rule does not apply. Each integration updates its function's help text so that it no longer says the code is
Therneau's or kinship2's (for example `R/kinship.R:17`'s "The code for the kinship function was written by Terry
Therneau"), keeps the method references, and leaves `DESCRIPTION` roles and `REUSE.toml` to Phase 15.

---

## 5. Phases

Each phase is one session unless marked. The verification for every integration phase is the build-equivalent in
`CLAUDE.md`, "Build / Test / Verify":
- the clean regression read (`sum(failed)` and `sum(error)` both 0);
- `devtools::check()` with no errors or warnings;
- `lintr::lint_package()` with the package loaded;
- `python3 methodology/quality_ratchet.py --run`, 12/12.

### Phase 1: similarity checker, originals cache, calibration (this repository; strict TDD) -- DONE S1131

- **Done S1131:** RED `fc0471d9c` (40 tests), GREEN `6652419a7`, REFACTOR `c21388997`, calibration and C4
  `efad469b9`; `tools/cleanroom/test_fetchOriginals.R` and `runCalibration.R` were added beside the files below.
- **DONE:**
  - `tools/cleanroom/similarity.R` and `tools/cleanroom/fetchOriginals.R`, with `tools/cleanroom/test_similarity.R`
    written first. The tests cover: identical files score 1; renamed identifiers score 1 normalized and low raw;
    unrelated code scores near 0; comments are ignored; S code that does not parse still tokenizes.
  - `cleanroom/originals/` git-ignored and `^cleanroom$` in `.Rbuildignore`.
  - The calibration table and the fingerprint list in `docs/research/cleanroom-similarity-calibration.md`.
  - Mark's ruling C4 recorded in this plan's section 2.
- **Verify:**
  - `Rscript -e 'testthat::test_file("tools/cleanroom/test_similarity.R")'` with 0 failed;
  - `git check-ignore cleanroom/originals/x` prints the path;
  - `R CMD build` leaves no `cleanroom/` in the tarball (`tar tzf`).
- **Surface:** this Mac, R 4.6.2. It measures text only (section 4.4).
- **Stop.**

### Phase 2: the container, the bundle scripts, the implementer brief, a dry run (this repository; Mark runs Docker) -- DONE S1132

- **Done S1132:** slice 1, the name scan and bundle scripts (RED `07827ae24`, GREEN `9e756eb9b`, REFACTOR
  `192ac28bc`); slice 2, the container (RED `d030d1964`, GREEN `8b1a03d88` `c25be44c6`, REFACTOR `6f0a2992b`
  `cf437c47b`); slice 3, `spec/common/` and toy batch Z, `clampValues()` (RED `81fbeafd0`, GREEN `72a3f35ef`
  `04be7922c` `707245706`, REFACTOR `cebd0fd2f`); approval, export and image `7335b3eb2`; the dry run `733f12d40`
  `397ad9216` `689db9e3d`. Tests: `tools/cleanroom/test_nameScan.R`, `test_bundle.R`, `test_container.R`,
  `test_spec.R` (the last two have Docker blocks, `NPRC_RUN_DOCKER=true`). The dry run's record is
  `cleanroom/ledger/Z-dryrun.md`. Two departures: the image record and build log are in `cleanroom/ledger/`
  (`Z-image.md`, `Z-docker-build.log`), not `cleanroom/delivered/Z/`, because `importBatch.R` refuses a
  `delivered/<batch>` that already holds files; and the transcript is a cleaned copy in `cleanroom/ledger/` (C8).
  The WebSearch and WebFetch "attempts" could not be made: the tools are absent (section 4.3, as built).
- **DONE:**
  - The `cleanroom/container/` files (section 4.3).
  - `tools/cleanroom/exportBatch.R` and `importBatch.R`, test-first (`tools/cleanroom/test_bundle.R`). The tests
    cover: export copies only `spec/common` and `spec/<batch>`; it refuses without an approval record or with a
    fingerprint match; import takes only `out/R/*.R`, `out/tests/**/*.R` and `evidence/`.
  - `cleanroom/spec/common/`.
  - A dry run on a toy batch `Z` (a small function unrelated to pedigrees). Mark builds the image, starts a session,
    and every `selfcheck.sh` line reads PASS. The WebSearch and WebFetch attempts are refused, `/mcp` lists no server,
    and the toy function comes back and is imported. The image digest, package list, self-check output and transcript
    are committed under `cleanroom/delivered/Z/`.
- **Verify:**
  - the bundle tests pass;
  - `docker build` exits 0 (its log is kept);
  - `grep -c PASS` on the self-check file equals its line count;
  - `importBatch.R Z` reproduces the manifest sums.
- **Surface:** Mark's Mac with Docker Desktop (a Linux container). Claude cannot start Docker sessions for Mark;
  Mark operates, and Claude in this repository reads the evidence files. It cannot show the model's training data.
  The self-check proves absence only at the time it runs, so it runs at the start of every session.
- **Stop.**

### Phases 3-5: batch A

- **Phase 3, spec A (this repository):** DONE S1133. Slice 1, `tools/cleanroom/makeAcceptanceData.R`: RED
  `6ece7a878`, GREEN `dff922ee2`, REFACTOR `6a89bc9f1`. Slice 2, `cleanroom/spec/A/`: RED `7a7eb52ea`, GREEN
  `1279815db` `b7a199a21`, REFACTOR `ec341d22f`. Approval and export `ad765b1bc` (bundle `3f4200f22de7...`, 14 files).
  37 cases for `dataframe2string()` and 24 for `.extractKinship2Structure()`; 63 acceptance blocks, all failing with
  no code and all passing with today's code, on this Mac and in the container; export check raw 0, longest run 18 of
  40. Three departures: the tests' loader `helper-delivered.R` moved to `spec/common/tests/testthat/` (Z's copy too);
  the dotted function is delivered as `out/R/extractKinship2Structure.R`, because the loader and `lintr` skip dot
  files; and the make-again test compares the data by value, since an `.rds` records the R version that wrote it.
  - DONE: `cleanroom/spec/A/` (both functions); acceptance data from today's code; RED acceptance tests, shown
    failing in a scratch R session with neither function defined; `exportBatch.R` checks clean; Mark's review and
    approval recorded in `cleanroom/ledger/A-approval.md`; the bundle exported.
  - Verify: `Rscript --vanilla -e 'testthat::test_dir("cleanroom/spec/A/tests/testthat", stop_on_failure = FALSE)'`
    (no package loaded) reports every acceptance test failing for want of the functions;
    `Rscript tools/cleanroom/exportBatch.R A --check` exits 0; the export record's sums match `MANIFEST.sha256`.
  - Surface: this Mac.
  - **Stop.**
- **Phase 4, implementation A (container; Mark starts it; not run under this repository's `SESSION_RUNNER`):**
  - **Done 2026-11-05 (Mark):** container `cleanroom-A`, image `sha256:529e1491fe17...` (Z's), 22:10-22:18 UTC;
    self-check 5 PASS; the implementer's RED `1d4cd6b` (31 blocks of its own) and GREEN `c09418f`; Mark stopped at
    GREEN. Record: `cleanroom/ledger/A-implementation.md`.
  - DONE: `selfcheck.sh` all PASS; the acceptance tests GREEN in the container; `lintr` clean; `out/` and
    `evidence/` written; `collect-evidence.sh` run.
  - Verify (in the container): `selfcheck.sh` output all PASS; `Rscript -e 'testthat::test_dir("tests/testthat")'`
    with 0 failed and 0 errors; `Rscript -e 'lintr::lint_dir("out/R")'` with no lints.
  - Surface: the container (Linux R); the Mac re-runs everything at Phase 5 and is the authority.
  - Its record enters this repository at Phase 5 (a `CHANGELOG.md` entry naming the container session, its date and
    evidence path).
  - **Stop.**
- **Phase 5, integration A (this repository):**
  - **Done S1134:** import `d074571d6` `b4613a435` `642f3d1f0` `59ba97609`, RED `8ff5c9b98`, GREEN `c450be3ab`
    `c01d0f9ec`, REFACTOR `26b7f609d`. The Mac re-check: acceptance 63 blocks and the implementer's 31, 0 failed;
    `out/R` 0 lints. C4: `dataframe2string()` and its helper `.padCells()` raw 0 (runs 23 and 14); the delivered
    `.extractKinship2Structure()` raw 0.075, one 24-token stretch, its last statement, every name in it fixed by
    SPEC.md, against only the cache's copy of the old function (none against kinship2, kinship, Therneau or base
    R): Mark cleared it as trivial (`cleanroom/ledger/A-cleared.tsv`). Four departures: the import ran before
    RED, as records, so RED fails on the text rather than on a missing file; the provenance test accepts a raw
    15-token match only inside a cleared stretch, checking every shared 15-gram, not just the winnowed ones; the
    original transcript went to `~/cleanroom-evidence/A/` and a cleaned copy to the ledger (C8); and
    `devtools::document()` with the renv library's roxygen2 8.1.1 re-laid out 25 unrelated pages and `NAMESPACE`,
    so those were restored and the one import line removed by hand. Verify: the clean regression read 0 failed,
    0 errors (18,866 expectations); `devtools::check()` 0 errors, 0 warnings, 0 notes; `lint_package()` 0; the
    ratchet 12/12 at `26b7f609d`; four mutation probes each caught.
  - RED: `test_cleanroomProvenance.R` for both functions.
  - GREEN: import, then swap `R/dataframe2string.R:27-72` and `R/comparePedigreeStructure.R:56-83` (and their
    roxygen text), `devtools::document()`.
  - Verify: the build-equivalent above; `similarity.R` meets C4; the acceptance tests also run here against the
    package.
  - Commits of at most 5 files (import; swap A1; swap A2; docs).
  - **Stop.**

**Phases 6-14** follow Phases 3-5: the same DONE pattern, verification commands (with the batch letter) and
surfaces. Below are only what differs per batch.

### Phases 6-8: batch B (`kinship()`, `mzTwinGroups()`)

- **Phase 6, spec B:**
  - Covers every `chrtype`, `sparse` and `twinRelations` path, today's errors and warnings (the error-text question
    goes to Mark), and the budget from section 3.4.
  - Expected results also cover `test_kinshipMemoryEquivalence.R`'s grid, unusual inputs and sparse cases, so C3's
    repoint can reuse them.
  - **Found S1134:** do not re-run `fetchOriginals.R` at `HEAD` (its default) after batch A's swap: it adds a
    `nprcgenekeepr-<commit>/` folder whose `dataframe2string.R` and `comparePedigreeStructure.R` hold the clean-room
    code, and `test_cleanroomProvenance.R` then fails C4 against them. The cache's `nprcgenekeepr-6652419a7/` already
    holds B's, C's and D's files as they are today (`cmp`, S1134); a new fetch calls
    `fetchOriginals(nprcCommit = <a commit before d074571d6>)` (the script itself always uses `HEAD`) or leaves those
    two files out of the new folder.
  - **Done S1135:** claim `acb97a8d9`; C11-C12 `a874cac35`; slice 1, the tools (RED `f4a56aa3f`, GREEN `03ce3367c`,
    REFACTOR `084827c95`); slice 2, `cleanroom/spec/B/` (RED `47747edff`, GREEN `22b1967d2` `0bc9e0dc7` `815b7cb08`
    `2eb2494c3`, REFACTOR `81a7deb49`); check 9's wording `a8d444978`; C13 `dd8fa9975`, RED `ba9ebdd25`, GREEN
    `5dad70154`; approval and export `b1cb405c0` (bundle `985c88ee...`, 20 files, `shasum -c` 20 OK). Sets: `kinship`
    171 cases, `kinshipDigest` 4 (the example whole and trimmed, the gate's 6,090-animal colony), `kinshipError` 11,
    `mzTwinGroups` 12; 208 acceptance blocks, all failing with no code and passing with today's code plus C11's checks,
    on this Mac and in the container (self-check 5 PASS); export check raw 0, longest run 21 of 40. Departures:
    `valuesDigest()` records the type, the attributes sorted by name and the values' MD5 (attributes cover the plan's
    dimnames and class); errors and digests are saved through `errorOf()` and `digestOf()` in `makeAcceptanceData.R`,
    whose generic part is unchanged; C11's ten inputs and their messages are written out in `test-kinship.R`, not saved
    data, as they are not today's results; `spec/common/helpers/sexCodes.R` supplies the package's `sexCodes`, and the
    tests' loader sources `helpers/` before `out/R/` (batch D's helpers arrive the same way); the memory budget is an
    acceptance test (502 MB); the test file's grid, sparse and checked builders are copied into `makeAcceptanceData.R`.
  - **For Phase 8 (derived from the files, not run):** the swap changes the exported argument names (C13), so
    `kinship()`'s roxygen `@param` lines and `man/kinship.Rd` change, and `test_kinshipMemoryEquivalence.R`'s
    "unusual inputs" block gets C11's messages instead of today's; its grid, sparse and checked cases are saved as
    `grid: <name>`, `sparse: <name>` and `checked: <name>` in `cleanroom/spec/B/cases/kinship.rds` (the three example
    cases in `kinshipDigest.rds`), so the repoint can read them and drop the builders. `R/mzTwinGroups.R` must keep
    `mzTwinIdsAbsentMessage` (`R/kinshipForAnimals.R` uses it and `mzTwinGroups()`).
  - **Stop.**
- **Phase 7, implementation B (container):** an **estimate** of 1-2 sessions; it is the largest part. **Stop** after
  each.
  - **Done 2026-11-06 (Mark), in one session:** container `cleanroom-B`, image `sha256:529e1491fe17...` (Z's and A's),
    06:36-06:45 UTC; self-check 5 PASS; the implementer's RED `db3ef2f` (15 blocks of its own) and GREEN `09cea71`;
    Mark stopped at GREEN. Record: `cleanroom/ledger/B-implementation.md`.
- **Phase 8, integration B:**
  - **Done S1136:** import `917bf6443` `3a0de3261` `ee28939e7` `e093fabb1`, RED `35b80f04b`, GREEN `234f20fd3`
    `622bfd8ea`, REFACTOR `9500859be` `01acee882`. The Mac re-check: acceptance 208 blocks (421 expectations) and the
    implementer's 15, 0 failed; `out/R` 0 lints. C4: `mzTwinGroups()` raw 0 (run 19); `kinship()` raw 0.010 (run
    29), two stretches fixed by SPEC.md (the signature's end, 20 tokens; the `chrtype` line, 18) against only the
    cache's copies of this package's own old `kinship()`: Mark cleared both (`cleanroom/ledger/B-cleared.tsv`, one row
    per original). Mark's rulings: the repointed kinship blocks read the saved results from `cleanroom/` (so they skip
    on CI and in `check()`, as the provenance test does); the help page's Author lines go. Departures: `methods` joined
    `DESCRIPTION` Imports (the delivered code calls `methods::new()`, which R CMD check's dependency check flags
    otherwise); `reportGVReference()` (`helper-perfReference.R`) also called `kinshipReference()` and now calls
    `kinship()`; `test_spec.R`'s batch B "today's code" is read from git at `22b1967d2`, the data commit, so its
    blocks keep testing the old code; the grid builder stays for the long-form tests' inputs (made by `kinship()`),
    and only `checkedKinshipCases()` and `sparseKinshipCases()` were dropped; the implementer set its git author to
    Mark's login email, so the cleaned transcript replaces it with `<email removed>` (C8) while
    `evidence/git-log.txt` keeps it as delivered; roxygen2 8.1.1's re-layout of 25 pages, `NAMESPACE` and the
    `DESCRIPTION` version line was restored by hand. Verify: the clean regression read 0 failed, 0 errors (18,726
    expectations); the acceptance tests against `R/` 208 blocks, 0 failed; `devtools::check()` 0 errors, 0 warnings,
    0 notes; `lint_package()` 0; the ratchet 12/12 at `01acee882` (`reportGV` 0.18 s, kinship memory 456.3 MB); in
    Chrome against a scratch install, `test-e2e-genetic-value-module.R` (7 blocks) and
    `test-e2e-twin-relations-cross-tab.R` (1), 0 failed.
  - **For Phase 9 (derived, not run):** never re-run `fetchOriginals.R` at `HEAD` (Phase 6 note): the clean-room
    `kinship.R` and `mzTwinGroups.R` would now join the cache too. `tools/cleanroom/runCalibration.R` reads `R/`, so
    since batches A and B it no longer reproduces S1131's calibration; it is a record script no test runs.
  - Swap all of `R/kinship.R` and `R/mzTwinGroups.R`.
  - Rewrite the two tests that call `kinshipGeneral()`.
  - Repoint `test_kinshipMemoryEquivalence.R` to the saved results (C3) and retire its "never runs today's code"
    blocks, which test routing to a fallback that no longer exists.
  - Delete `kinshipReference()`.
  - Update `kinship()`'s help text (section 4.9).
  - The two batch-B gates (section 3.4) and the other ten must pass unloosened. If one fails, the session stops and a spec addendum (budget only)
    goes back through the wall.
  - **Stop.**

### Phases 9-11: batch C (`shrinkPedigree()`)

- **Phase 9:** spec C. The sort and tie rules are stated exactly, because shrinking's result depends on them (scoping
  doc 7.4: nprcgenekeepr breaks ties by sorting). Mark is asked whether to merge C and D. **Asked S1137:** C14,
  merged after the specifications, so spec C is approved but not exported until spec D joins it. **Stop.**
  - **Done S1137:** claim `58e282892`; rulings C14 `a986e541c`, C15-C17 `733734410`, C15's sire-and-dam case
    `3ed9f1990`; RED `0a5644afd`; GREEN `e49c6cfff` (C17) `1d993cc23` (cases) `dbb7313c3` (data) `100537962`
    (`SPEC.md`, `budget.md`, `test-shrinkPedigree.R`); REFACTOR `7cd92299c`. Sets: `shrinkPedigree` 45 cases (the 13
    fixtures of `test_shrinkPedigree.R` that give a result, the help page's example, the vignette's two calls, seeded
    `qcPed` and `rhesusPedigree`, `smallPed`, `lacy1989Ped`, 25 edge cases), `shrinkPedigreeError` 13 (today's four
    messages and their order); 67 acceptance blocks, all failing with no code, none with today's code plus a C15/C16
    reference kept in `test_spec.R`, and exactly the 8 new blocks with today's code unchanged, on this Mac and in the
    test image rebuilt for C17 (`nprc-cleanroom:test` `6f2eeac47d85`; self-check 5 PASS). Measured before the
    rulings: today's code stops with R's internal messages on the C15 inputs (none in the package's datasets); 310
    ties on the package's data, byte order and the locale pick the same id in all; the container's R sorts as the Mac's
    (English, ICU). Mark reviewed `SPEC.md` in full and accepted it, the wording of all ten checks, check 4's
    near-copy of kinship2's message kept as today's text, no source cited, and the 3.0.0 result names. Approval of
    the files at these SHA-256 (first 8): `SPEC.md` `c871d94b`, `budget.md` `b07fe0fe`, `test-shrinkPedigree.R`
    `d9f5f938`, `cases/shrinkPedigree.rds` `b38a75f5`, `cases/shrinkPedigreeError.rds` `3e5b2051`,
    `expected/shrinkPedigree.rds` `bd3f62da`, `expected/shrinkPedigreeError.rds` `2455f278`. Departures: no
    `ledger/C-approval.md` yet (`exportBatch.R` needs the bundle's digest, which changes when spec D joins); today's
    code for the reference is read from git at `ff8f3c941`, the last change to `R/shrinkPedigree.R`, plus
    `isFounder()`, which the delivered code may not call (the spec states the founder rule); `test_spec.R`'s batch
    blocks share helpers now (REFACTOR). Build-ignored files only; no package code.
  - **For Phase 12 (derived from the files, not run):** spec D goes into `cleanroom/spec/C/` (C14): `SPEC.md`'s first
    paragraph and "How the acceptance tests check your code" then cover two functions; `test_spec.R`'s
    "spec/C holds batch C's files" lists D's files too, and `setsC` gains D's sets. Check first that spec C's seven
    files still have the hashes above. After Mark approves D, write `cleanroom/ledger/C-approval.md` for the whole
    bundle and export it as batch C. Mark's image `nprc-cleanroom` (`529e1491fe17`) still holds the old hash file:
    rebuild it (`docker build -t nprc-cleanroom cleanroom/container`) before the container session, or self-check
    line 3 fails on `bitSize`.
- **Phase 10:** implementation C (container). **Stop.**
  - **Done 2026-11-07 (Mark), with Phase 13 in one session (C14):** container `cleanroom-C`, image
    `sha256:d6af93ca33e5...` (rebuilt for C17, `cleanroom/ledger/C-image.md`), 19:11-20:22 UTC; self-check 5 PASS;
    the implementer's RED `6b8272e` (22 blocks of its own), GREEN `42d2556` and REFACTOR `c06488a`; Mark answered yes
    at all three gates. Mark started the batch a second time at 21:25 UTC; that session changed nothing. Record:
    `cleanroom/ledger/C-implementation.md`.
- **Phase 11:** integration C: swap `R/shrinkPedigree.R:98-368` and its help text. **Stop.**
  - **Done S1139, with Phase 14 in one session (C14):** see Phase 14's record.

### Phases 12-14: batch D (`.solveJointQP()`)

- **Phase 12, spec D:**
  - The objective's four terms and the anti-degeneracy row as formulas, the weights and defaults, the separation
    constraints, and the input data frames' columns.
  - `.solveSeparationQP()` and `.penaltyCrossprod()` supplied in `common/helpers/` after each is read and confirmed
    to have no derived origin.
  - Saved positions (C3) for the grid in `test_diagramSolverEquivalence.R` and the example's diagram.
  - **Done S1138:** claim `bc7644d41`; rulings C18-C20 `10085eb54`; RED `a59341871`; GREEN `cd7976899` (the
    helper) `e2f71129b` (cases) `8c8dbde92` (data) `9976b190b` (`SPEC.md`, `budget.md`, `test-solveJointQP.R`);
    REFACTOR `eb0d63812`; approval and export `996c9f5c0` (bundle `b55e54d7...`, 20 files, `shasum -c` 20 OK); Mark's
    image `9186f25e5`. Set `solveJointQP`, 46 cases: the grid's 17 solver calls, the example's (1,489 nodes, read
    through `tools/perf/harness.R`), `test_solveJointQP.R`'s 25 fixture settings, one node, every node in its own row,
    other weights and spacing. 53 acceptance blocks, 120 for the bundle, all failing with no code and passing with
    today's code plus the C15/C16 reference, on this Mac and in the container (self-check 5 PASS); today's positions
    moved by 5e-5 pass and by 2e-4 are caught (C18). Measured before the rulings: today's code itself in the test
    container (OpenBLAS) missed the Mac's positions by up to 1.55e-6, 4 of 18 solves over C3's 1e-7; other orders of
    the rows and constraints moved them up to 2.25e-5, of the variables 4.4e-4; as helper files `.solveSeparationQP()`
    and `.nonAnchorNodeResolver()` fail C4 at raw 1.00; today's outcomes on the 17 unusual inputs. Measured for the
    text: every union-node id, `anchor` and duplicate id is a node in all 46 cases; tied first positions in 6 cases,
    tied widest rows in 9; today's worst gap shortfall 1.65e-7 on the Mac, 1.71e-7 in the container; the example's
    solve 3.21 s on the Mac. Mark reviewed `SPEC.md`'s new parts in full and asked for no changes; C21 at the review.
    Approval of these files at export (SHA-256, first 8): `SPEC.md` `f929c5c2`, `budget.md` `e83562f9`,
    `helper-cases.R` `abdcefff`, `test-shrinkPedigree.R` `390e9b6b`, `test-solveJointQP.R` `6c2ef294`,
    `cases/solveJointQP.rds` `6ff0f8e3`, `expected/solveJointQP.rds` `87c133a1`; spec C's four `.rds` files unchanged
    since Phase 9; all 20 in `cleanroom/ledger/C-export.sha256`. Departures: the other parent's node is stated by
    pair, where today's code matches one joined text key (`paste0()`), the same on all 1,308 matings with an anchor in
    the cases; the acceptance file checks the defaults one by one, since a list in the signature's order matched the
    old signature for 15 tokens and failed the export check; RED's C18 wrapper took `...` and so failed the arguments
    block, fixed at GREEN to keep today's arguments; spec C's accepted test file changed at REFACTOR (`readSet()` and
    `quietly()` moved to `helper-cases.R`) and was approved again in the bundle; Mark's image was rebuilt from the
    cache (11 of 11 steps), `cleanroom/ledger/C-image.md`. Build-ignored files only; no package code.
  - **For Phases 10 and 13, one container session (C14; derived from the files, not run):** Mark starts
    `run.sh C` with his image `nprc-cleanroom` (`d6af93ca33e5`); the implementer delivers `out/R/shrinkPedigree.R`
    and `out/R/solveJointQP.R`; the session is recorded as A's and B's were (`cleanroom/ledger/C-implementation.md`,
    the original transcript to `~/cleanroom-evidence/C/`, C8).
  - **For Phases 11 and 14, one integration session (derived from the files, not run):** swap
    `R/shrinkPedigree.R:98-368` and `.solveJointQP()` (`R/makePedigreeDiagramData.R:1414-1583`); delete
    `.solveSeparationQP()` (`:1607`), which has no caller left (C19), and keep `.nonAnchorNodeResolver()` (two other
    callers); repoint the tests to the saved positions in `cleanroom/spec/C/` with C18's 1e-4 (case names
    `grid: <pedigree>, call <i>` and `example: the app's trimmed example, call 1`) and retire the unusual-input and
    solver-route blocks (C20). `penaltyMatrixOf()` (`tests/testthat/helper-perfCampaign.R:214`) builds its tables
    from `solveJointQPReference()`'s body, so the penalty-product blocks of `test_diagramSolverEquivalence.R` and
    `test_perfBudget_diagramSolver.R` need another source before the frozen copy goes.
  - **Stop.**
- **Phase 13:** implementation D (container). **Stop.**
  - **Done 2026-11-07 (Mark), with Phase 10:** see Phase 10's record.
- **Phase 14, integration D:**
  - **Done S1139, with Phase 11 (C14):** claim `0a34ea796`; import `5744384df` (code) `61c72c198` (the implementer's
    tests) `024a553b8` (evidence) `d30424174` (cleaned transcripts) `53261b383` (record, cleared stretches); RED
    `4e49b19ff`; GREEN `e2bba9fb2` (swap C1, `shrinkPedigree()`) `1cf8ce19d` (swap C2, `.solveJointQP()`);
    REFACTOR `f33bc122f` (help text and comments) `7e41b0a62` (`solveJointQPReference()` deleted) `0ab98c64c` (one
    saved-results reader). The Mac re-check: acceptance 120 blocks (534 expectations) and the implementer's 22, 0
    failed; `out/R` and `out/tests` 0 lints. C4: `shrinkPedigree.R` raw 0.022 (run 31), `solveJointQP.R` raw 0.016
    (run 44): nine stretches, all against the cache's copies of this package's own old code (none against kinship2,
    kinship, Therneau or base R): the signatures, C15's four kept checks, the text reading of `id`, `sire` and
    `dam`, and the solver's signature with its neighbouring tokens; Mark cleared all nine
    (`cleanroom/ledger/C-cleared.tsv`). Departures: the import ran before RED, as records, as for A and B; Mark's
    second start left a second transcript, so there are two cleaned copies (`C-transcript-cleaned.jsonl` and
    `C-transcript-restart-cleaned.jsonl`), made by a script that reproduces A's and B's cleaned copies byte for byte;
    the solver's runs of 44 and 42 are the first over 40, so the provenance test measures a run with the cleared
    stretches masked (two probes, each cleared stretch removed in turn, were caught); each help block was moved to
    sit directly above its function, since both delivered files open with helpers; the grid for the solver-route and
    penalty-product blocks is still built from the package's data, with the package's own solver (`penaltyMatrixOf()`
    reads the table the solver hands to `.penaltyCrossprod()`), so those blocks run on CI, and only the position
    blocks read `cleanroom/` and skip on CI and in `check()`, as Mark ruled for batch B; C15 and C16 got package
    tests in `test_shrinkPedigree.R` (18 expectations failing before the swap); one shared reader,
    `tests/testthat/helper-cleanroomSaved.R`, replaced B's and this session's copies (Mark's pick); the delivered
    comments' "SPEC.md" is pointed at `cleanroom/spec/C/SPEC.md`; `tools/cleanroom/test_spec.R` needed no change
    (it reads today's code from git at `ff8f3c941` and `499280c15`). On this Mac the new solver gives the grid's
    positions to the last bit, though C18 accepts 1e-4. Verify: the clean regression read 0 failed, 0 errors
    (18,845 expectations); the acceptance tests against `R/` 120 blocks, 0 failed; `devtools::check()` 0 errors, 0
    warnings, 0 notes; `lint_package()` 0;
    the ratchet 12/12 at `0ab98c64c` (results `5243dd4a9705`, load average about 9; the diagram gate 3.87 s
    of 4.6); the clean-room tool tests 0 failed (8 Docker blocks skipped).
  - **For Phase 15 (derived from the files, not run):** batch C's NEWS lines go with batch B's: C15's clear errors
    and C16's byte-order ties for `shrinkPedigree()`, C11 and C13 for `kinship()` (Mark's call on the wording, the
    NEWS checklist's release-state form). pedkindraw's Phases 8 and 10 no longer wait on this plan (section 4.8).
    `R/makePedigreeDiagramData.R` and `R/shrinkPedigree.R` still name kinship2 as the method's source in many
    comments ("matching kinship2's own ..."); the sweep reads each. Never re-run `fetchOriginals.R` at `HEAD` (Phase 6
    note): the cache would gain the clean-room files.
  - Swap the function.
  - Repoint `test_diagramSolverEquivalence.R`, `test_perfBudget_diagramSolver.R:77` and `helper-perfCampaign.R` to
    the saved positions with C3's tolerance.
  - Delete `solveJointQPReference()`, which empties row 7.
  - `perf_diagram_example_direct_seconds` stays under 4.6 s.
  - **Stop.**

### Phase 15: closing (this repository; Mark's rulings)

- **DONE:**
  - A whole-package sweep: `similarity.R` over every tracked `.R` file in `R/`, `tests/`, `data-raw/`, `tools/` and
    `vignettes/` against the originals, each finding read.
  - Mark's attribution ruling carried out: `DESCRIPTION` roles, `REUSE.toml`, help-page credits.
  - The NEWS line if Mark wants one.
  - The scoping doc's status line; the `BACKLOG.md` item removed and its record moved to `CHANGELOG.md`.
  - pedkindraw's `BACKLOG.md` item told which phases are unblocked.
- **Verify:** the build-equivalent; the sweep's table; `git grep -n "verbatim\|ported from kinship2\|written by Terry
  Therneau" -- R` returns only lines Mark ruled to keep.
- **Stop.**
- **Done S1140:** claim `0053f8b7d`; rulings C22-C25 `771b34086`; RED `c72cdbb7a`; GREEN `aa76bca28`; REFACTOR
  `15f7a4501`; `REUSE.toml` and NEWS `076ce2c47`. The sweep (`tools/cleanroom/runSweep.R`, C25; its tables
  `tools/cleanroom/results/sweep.tsv` and `sweep-stretches.tsv`): 1,235 swept (995 `.R` files, the R code of 25 R
  Markdown or Quarto files, the examples of 215 help pages), 828,981 tokens, none unparsed, against 85 originals (the
  77 third-party files whole; this package's seven old derived files as their derived functions only). **No file
  matches kinship2, kinship 1.1.3, Therneau's 2003 code or base R under C4.** 18 files share text with this
  package's own old derived functions, in 75 stretches, each read, none needing a change: the delivered clean-room
  code in `R/` and `cleanroom/delivered/` (only the stretches Mark cleared under C4; the provenance test passes); the
  package's own column check (`missingCols <- setdiff(required, names(x))`) in three input checks, the layout code
  and its `data-raw/` spike copy; two lines over the package's own mating-unit table; and, in six test files,
  one-line `!is.na(ped$sire)` checks and helpers that re-check the gaps around union dots, which kinship2 does not
  draw. Departures: the sweep went beyond the five folders above (the other tracked `.R` files, R Markdown code,
  help-page examples), since `REUSE.toml` speaks for the whole repository; it was measured first from scratch
  scripts (the same 18 files), then kept under C25 with tests first; the verify grep below returns 17 lines, all
  "verbatim" about warning text shown word for word or values copied from `reportGV()`, none a code credit, and the
  85 lines naming kinship2 in `R/` describe behaviour the package matches or cite the method; `DESCRIPTION` and
  `CITATION.cff` unchanged (C22); `runCalibration.R` has stopped since S1136 (`kinshipGeneral()` left `R/kinship.R`
  at `234f20fd3`), found and left for `BACKLOG.md`, its committed results the S1131 record.
  Verify: the clean regression read 0 failed, 0 errors (4,562 blocks, 18,845 expectations); `devtools::check()` 0
  errors, 0 warnings, 0 notes; `lint_package()` 0; the ratchet 12/12 at `4869bc363` (results `1a6a0d0bdb67`, load
  average about 20; the diagram gate 3.71 s of 4.6); the clean-room tool tests 0 failed (8 Docker blocks skipped).

**Session count (estimate, not measured):** 15, or 16 if Phase 7 needs two sessions; 12-13 if C and D are merged.
That is above the scoping doc's 7-10 estimate, which counted neither the tooling (Phases 1-2) nor a separate
integration session per batch.

---

## 6. Alternatives considered

| Alternative | For | Against | Outcome |
|---|---|---|---|
| Relicense under GPL (>= 2) (scoping doc 7.1) | 1 session; no code change | not what Mark wants for the package | rejected, L1 |
| Sandboxed folder on this Mac (Claude Code sandbox `denyRead`, deny rules, network blocked) | no Docker | the seal rests on settings working against the 7+ copies of section 3.5 and the user-level plugins | rejected, C1 |
| claude.ai cloud session with a private specification repository | a separate VM that cannot see the Mac | R is not pre-installed; installing it needs an allowlist that also reaches CRAN for the whole session; untried | rejected, C1 |
| A person who has not read the originals writes the code | the classic clean room; no training-exposure question | needs such a person; slower | not offered; open to Mark at any phase |
| Separate rewrites for pedkindraw (its R11) | the packages stay independent | the shared parts are specified and written twice | rejected, C2 |
| Retire the frozen-copy tests | less to maintain | less protection against a small change in results | rejected, C3 |
| Deprecate the unused parts (rows 2, 4, 6, 8) instead of rewriting them (scoping doc 7.5) | less to rewrite | two releases; users lose functions; L1 covers rows 1-8 | not taken |

---

## 7. Impact analysis and scope boundary

**Changes:**
- the functions in section 3.1;
- the two tests calling `kinshipGeneral()`;
- the C3 repoints;
- row 7's frozen copies (deleted);
- the help text of rewritten functions;
- new `cleanroom/` and `tools/cleanroom/`;
- one `.Rbuildignore` line and one `.gitignore` line;
- at Phase 15, `DESCRIPTION` roles and `REUSE.toml` (Mark's ruling).

**Does not change:**
- `License: MIT + file LICENSE`;
- every exported function's arguments and results;
- the app;
- the datasets;
- the 3.0.0 release and the git history (scoping doc section 1);
- nprcgenekeepr code with no derived origin (scoping doc section 4, "Checked and not GPL-derived");
- pedkindraw's repository (only its plan's waiting points, section 4.8).

**Might break, and how it would show:** a result off by a bit (the C3 tests); a memory or time gate (the ratchet); a
help page that still credits copied code (the Phase 15 grep).

---

## 8. Risks

| Risk | Sign | Response |
|---|---|---|
| The spec leaks code | Mark's review; `exportBatch.R`'s similarity and fingerprint refusal | rewrite the passage; re-review |
| The implementer cannot match a result | an acceptance test stays red | it records the case in `questions.md`; a spec addendum states the rule (often a tie or an order) |
| A gate fails after the swap | ratchet | stop; a budget addendum goes through the wall; the threshold is never loosened |
| Linux R in the container differs from macOS R | a test green in the container, red here | the Mac is the authority; the case returns as an addendum |
| A web or connector tool is reachable in the container | dry run (Phase 2) or a later self-check | stop the batch; fix the settings; rerun the self-check before work continues |
| The implementer prints base R's `print.data.frame` | the transcript | discard that session's output; start a fresh session |
| Training exposure | cannot be detected | stated as the process's limit (section 1.2) |
| Error text kept word for word from an original | the similarity check's string-literal report | Mark rules per message at each spec review |

---

## Appendix A: commands behind section 3 (S1130)

```bash
git diff --stat 88456e9aa HEAD -- R/ tests/ tools/ DESCRIPTION        # empty
git grep -lP "(?<![A-Za-z0-9_.])<symbol>(?![A-Za-z0-9_.])" -- . ":!methodology" ":!renv" ":!docs" ":!*.html" ":!PROJECT_LEARNINGS.md"
git grep -nP "(?<![A-Za-z0-9_.:])kinship\(" -- <dir> | grep -vE "^[^:]+:[0-9]+:[[:space:]]*#"   # code calls only
find ~/Library/Caches/org.R-project.R/R/renv -maxdepth 7 -type d \( -name kinship2 -o -name nprcgenekeepr -o -name Pedixplorer \)
Rscript --vanilla -e 'installed.packages()'                            # libraries outside renv
Rscript -e 'pkgload::load_all("."); k <- kinship(examplePedigree$id, examplePedigree$sire, examplePedigree$dam, examplePedigree$gen); all(k * 2^20 == round(k * 2^20))'   # TRUE
```

Claude Code's isolation settings (deny rules, sandbox `denyRead`, `blockReadsOutsideWorkingDirectories`, cloud
environment network levels) were read from https://code.claude.com/docs/en/permissions.md,
`/sandboxing.md`, `/devcontainer.md` and `/cloud-environments.md` by a helper agent in S1130. Phase 2 tests them
in the dry run rather than relying on the reading.
