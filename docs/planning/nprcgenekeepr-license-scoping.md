# nprcgenekeepr's license: MIT label, GPL (>= 2)-derived code (scoping)

**Date:** 2026-11-03 · **Session:** S1129 · **Type:** scoping session
(`methodology/workstreams/ARCHITECTURE_WORKSTREAM.md`, decision document). No package code was written or changed.
**Item:** `BACKLOG.md`, "nprcgenekeepr is MIT but ships code derived from GPL (>= 2) packages" (found S1128).
**Measured at:** `88456e9aa` (the S1129 claim; `R/` and `tests/` identical to `8c7805f63`, where S1128's
`docs/planning/pedkindraw-api-contract.md` section 3 took its line numbers). Source packages read from their CRAN
tarballs `kinship2_1.9.6.2.tar.gz` and `Archive/kinship/kinship_1.1.3.tar.gz`.
**Claude gives no legal opinion.** This document lists what the code and the records show, what CRAN's policy says
and what each remedy would change and cost. Whether any of it is a license problem, and which remedy, is Mark's call.
**Status:** scoping DONE; Mark's ruling L1 (section 9): a clean-room rewrite of the derived code, the license stays MIT.
The rewrite is DONE (S1140, plan Phase 15): no tracked file matches the GPL originals; open item 4 (attribution)
was ruled at Phase 15 (C22, C23).
The plan is `docs/planning/cleanroom-rewrite-plan.md` (S1130), with Mark's rulings C1-C3; open items 2 and 3 below are
settled there (C3, C2).

---

## 1. The question

Mark (S1128): "I am perplexed by the use of kinship2 code with the MIT license. I do not think that is
appropriate." nprcgenekeepr's `DESCRIPTION` says `License: MIT + file LICENSE`. Parts of its code are copied or
re-expressed from two packages whose `DESCRIPTION` files say `License: GPL (>= 2)`: Terry Therneau's `kinship`
(CRAN, archived; last version 1.1.3, 2012) and kinship2 (CRAN, 1.9.6.2, published 2025-09-04; maintainer Jason
Sinnwell). This session checked the whole package, not only the 37 files S1128 searched for pedkindraw, and costed
the remedies.

**Fixed facts for every remedy.** A change reaches CRAN users only with a release, whose timing is Mark's. The six
releases already on CRAN (1.0.3 of 2020-06-02 to 3.0.0 of 2026-11-01) stay in CRAN's archive as published, and the
public GitHub history stays as committed; no remedy changes either.

---

## 2. What the package says about its license today

| File | What it says |
|---|---|
| `DESCRIPTION` | `License: MIT + file LICENSE`; Therneau `aut`; Mark `aut, cre, cph`; no kinship2 author listed |
| `LICENSE` | `YEAR: 2017-2026`, `COPYRIGHT HOLDER: R. Mark Sharp` |
| `LICENSE.md`, `LICENSES/MIT.txt` | the MIT text, "Copyright(c) 2017-2026 R. Mark Sharp" |
| `REUSE.toml` | "Default: everything in this repository is original project content, MIT-licensed" (S607, 2026-08-18) |
| `R/kinship.R:77-80`, so `man/kinship.Rd:124-127` | Therneau's original S-Plus kinship code "was stated to be released under the GNU General Public License (version 2 or later)" |
| `README.Rmd:18`, `README.md` | "License: MIT" badge, and a REUSE badge |
| `CITATION.cff:9` | `license: MIT` |
| `docs/planning/nprc-outreach-announcement-plan.md:119, 452, 524, 537` | the unsent outreach drafts call the package MIT-licensed four times |

So the package's own help page for `kinship()` tells readers its base is GPL (>= 2), while `DESCRIPTION`,
`REUSE.toml` and the README say MIT.

---

## 3. History, from git

| When | What | Evidence |
|---|---|---|
| 2014-08-26 | Michael Raboin downloads Therneau's `kinship.s` from Therneau's Mayo Clinic software page and notes it "was stated to be released under the GNU General Public License (version 2 or later)" | his comment in the first commit, `6a05eeffd:R/GeneticValueAnalysis.R:160-200` |
| 2017-03-02 | First commit (package `nprcmanager`): `License: GPL-2`, with that kinship code inside | `git show 6a05eeffd:DESCRIPTION` |
| 2017-09-25 | Version 0.2.8: `License: GPL-2` becomes `MIT + file LICENSE`; message "changed license to one compatible with software being used and being very permissive for reuse" | `953144d1d` (Mark) |
| 2018-10-20 | `dataframe2string()` added, "Adapted from print.data.frame" | `4513f9efa` |
| 2019-11-30 | Therneau added as `aut`, "based on 20191125 CRAN feedback" (the CRAN email is not kept in the repository) | `287abd8be` |
| 2026-08-13 to 2026-10-25 | kinship2-derived parts added (section 4) | first commits in section 4 |
| 2026-11-01 | 3.0.0 on CRAN: the first release with any kinship2-derived code | `git tag --contains` |

Nothing in the repository records contact with Therneau or Sinnwell about the license (searched `PROJECT_LEARNINGS.md`,
`docs/planning/`, `NEWS.Rmd`, `cran/archive/`).

---

## 4. Inventory: derived code nprcgenekeepr ships

Searched every tracked file outside `methodology/`, `docs/` and `renv/` for port, copy, credit and license wording
and for the names kinship2, Therneau and 14 other pedigree packages; each hit was read. "Ships" means it is in the
CRAN source tarball (`.Rbuildignore` leaves `tests/` in). "Copied" and "re-expressed" are as in the contract,
section 3. Line counts are whole functions or blocks at `88456e9aa`.

| # | Where | From (license) | How | First commit, first release | Lines | Who uses it |
|---|---|---|---|---|---:|---|
| 1 | `kinship()` base: `R/kinship.R:107-248` (dense path), `:313-441` (`kinshipGeneral()`) | Therneau's `kinship.s` v1.5, 2003 (GPL (>= 2)) | Copied, then changed | `6a05eeffd` 2017-03-02; every release | about 270 (with rows 2-3) | every kinship number: Genetic Value, Summary Statistics, Breeding Groups, Pedigree tabs; 8 `R/` files call `kinship()` in code (26 name it), 74 test files name it |
| 2 | `kinship()` X chromosome: `R/kinship.R:127-140`, `:198-214`, `:327-342`, `:413-420` | kinship2 1.9.6.2 `kinship.default()` (GPL (>= 2)) | Copied, then changed | `7bbc62733` 2026-08-13; 3.0.0 | inside row 1 | only callers of exported `kinship(chrtype = "x")`; no `R/` caller; 6 test files |
| 3 | `kinship()` MZ twins: `R/kinship.R:155-179`, `:238-240`, `:367-401`, `:430-434`; `R/mzTwinGroups.R` | kinship2 `kinship.pedigree()` (GPL (>= 2)) | Copied | `4a9140370` 2026-08-13; 3.0.0 | inside row 1, plus 36 | twin files in the app (Genetic Value, Summary Statistics, Breeding Groups, Pedigree) |
| 4 | `shrinkPedigree()` and helpers: `R/shrinkPedigree.R:98-368` | kinship2 `pedigree.shrink()` and 6 helpers (GPL (>= 2)) | Re-expressed | `f68a24ffc` 2026-08-14; 3.0.0 | 271 | exported only; no `R/` caller; 7 test files |
| 5 | Layout solver `.solveJointQP()`, terms 1-2: `R/makePedigreeDiagramData.R:1414-1583` | kinship2 `alignped4()` (GPL (>= 2)) | Re-expressed | `2cd89eeee` 2026-09-03; 3.0.0 | 170 (whole solver; terms 3-4 are new) | the Pedigree Diagram tab's layout; 7 test files |
| 6 | `.extractKinship2Structure()` mate pairs: `R/comparePedigreeStructure.R:56-83` | kinship2 `align.pedigree()`'s unexported `spouselist` step (GPL (>= 2)) | Re-expressed, "verbatim" by its own comment (`:21`) | `d09a51e1a` 2026-08-25; 3.0.0 | 28 | internal, test support only |
| 7 | Frozen reference copies of rows 1-3 and 5: `tests/testthat/helper-perfReference.R:1005-1130` (`kinshipReference()`), `:1173-1345` (`solveJointQPReference()`) | as rows 1-3 and 5 | Copied from this package at `520bd5dc8` | `1a30d2b9a`, `d8ebdea15` 2026-10-25; 3.0.0 | 126 + 173 | the performance campaign's before-and-after tests (2 and 4 test files) |
| 8 | `dataframe2string()` empty-data branches and its formatting call: `R/dataframe2string.R:27-44` | base R's `print.data.frame()` (R's `COPYING` is the GNU GPL version 2) | Copied, then changed: same structure, the same two `ngettext()`/`gettext()` messages, the same `format.data.frame()` call | `4513f9efa` 2018-10-20; every release | about 18 | exported only; no `R/` caller; 2 test files |

Rows 1 to 8 are about 1,100 lines in all, about 300 of them the test helper's copies (row 7).
Row 8's padding code (`:45-70`) is new statements; its comment style reads like a forum answer, but one web search
found no source, so its origin is unconfirmed. CRAN's policy names R itself as a source whose copyright and license
statements must be preserved (section 5).

**Checked and not GPL-derived** (each read, listed so a later session need not repeat it):

| Where | What | Finding |
|---|---|---|
| `R/positionTreeApportion.R:18-24` | cross-checked against d3-hierarchy | ISC license; a check, not a copy (its own note) |
| `R/makePedigreeDiagramData.R:2530` `.curvedCwVia()` | "verbatim transcription" of vis-network's `_getViaCoordinates()` branch | the bundled `vis-network.min.js` header: "licensed under both Apache 2.0 License ... and MIT License" |
| `R/makePedigreeDiagramData.R:2093` | sorts a duplicate's pair by x, as kinship2's `arcconnect()` does | one idea, written as new statements (`ifelse()` on node positions) |
| `R/get_elapsed_time_str.R`, `R/is_valid_date_str.R` | "Taken from github.com/rmsharp/rmsutilityr" | Mark's own package, `License: MIT + file LICENSE` |
| `R/markerParentageLikelihood.R`, `R/mhcHaplotypeCarriers.R` | CERVUS, PMx | method references only |
| `R/checkTwinRelations.R`, `R/affectedConditions.R`, many "kinship2's own convention" comments | matches kinship2's behaviour (twin codes, four conditions, drawing conventions) | behaviour checked against kinship2, not its code |
| test fixtures from the kinship2 paper's Figure S1 (`tests/testthat/test_kinship.R`, copied in `data-raw/`) | a published example pedigree | data from a paper, not code; not evaluated further |
| `data-raw/`, `tools/`, `dev/`, `vignettes/articles/` | "verbatim" comments | copies of this package's own fixtures and helpers; public on GitHub, not shipped |

---

## 5. What CRAN's policy says

CRAN Repository Policy, Revision 6985, read 2026-11-03 (https://cran.r-project.org/web/packages/policies.html),
"Source packages", quoted:

- "The ownership of copyright and intellectual property rights of all components of the package must be clear and
  unambiguous (including from the authors specification in the DESCRIPTION file)."
- "Where code is copied (or derived) from the work of others (including from R itself), care must be taken that any
  copyright/license statements are preserved and authorship is not misrepresented."
- "Preferably, an 'Authors@R' field would be used with 'ctb' roles for the authors of such code."
- "Where copyrights are held by an entity other than the package authors, this should preferably be indicated via
  'cph' roles in the 'Authors@R' field, or using a 'Copyright' field (if necessary referring to an inst/COPYRIGHTS
  file)."
- "The maintainer warrants that (s)he is acting on behalf of all credited authors and has their agreement to use
  their material in the way it is included in the package (or if this is not possible, warrants that it is used in
  accordance with the license granted by the original author)."
- "Any change to a package's license must be highlighted when an update is submitted."

---

## 6. Facts for the decision

| Fact | Value | How measured |
|---|---|---|
| CRAN packages that depend on nprcgenekeepr (Depends, Imports, LinkingTo, Suggests) | 0 | `tools::package_dependencies(reverse = TRUE)`, CRAN database read 2026-11-03 17:51 CST |
| CRAN packages that depend on or import kinship2 | 15: 13 with GPL in `License`, 2 MIT (`pedtricks`, `skater`) | the same database; a count, not a reading of their terms |
| kinship2's authors | Sinnwell (`aut`, `cre`), Therneau (`aut`); Schaid, Atkinson, Mester (`ctb`); no `cph` | its `DESCRIPTION` |
| `kinship`'s authors | "Beth Atkinson ... for pedigree functions. Terry Therneau ... for all other functions"; `kinship()` is Therneau's | its `DESCRIPTION` |
| kinship2 already in nprcgenekeepr's `DESCRIPTION` | `Suggests` (tests and validation only) | `DESCRIPTION` |
| Files a relicense touches | `DESCRIPTION`, `LICENSE`, `LICENSE.md`, `LICENSES/`, `REUSE.toml`, `README.Rmd`/`README.md`, `CITATION.cff`, `NEWS.Rmd`/`NEWS.md`, the next `cran-comments.md`; the outreach drafts (4 lines) | grep for MIT and license wording, section 2 |

---

## 7. Remedies

Each is costed from measurements where they exist; an **estimate** is labelled. They can be combined (section 8).

### 7.1 Relicense nprcgenekeepr under GPL (>= 2)

- **What changes:** the files in section 6's last row; `REUSE.toml` default becomes GPL-2.0-or-later with
  `LICENSES/GPL-2.0-or-later.txt`; the README badge; the next submission's cover note highlights the change, as
  CRAN's policy asks. `GPL (>= 2)` is the sources' own wording; the package was `GPL-2` until 2017.
- **Code and results:** none change. One docs-and-metadata session (no TDD cycle; `R CMD check` and the tests that
  read those files), then the release Mark times.
- **Effect on users:** no CRAN package depends on nprcgenekeepr (section 6). Anyone redistributing a changed copy
  gets GPL terms instead of MIT ones; colony users running the app or the functions are not asked to do anything.
- **Not settled by it:** whether Raboin, Vinson, Schultz, Therneau, the two centers or their institutions must agree
  to a license change is a question for Mark (or counsel), not answered here. Attribution (section 7.6) still
  applies.
- **Reversible?** A later return to MIT would be another license change, highlighted to CRAN again, and would need
  the derived code gone first (7.2).

### 7.2 Rewrite the derived parts from the published methods, keep MIT

- **What changes:** rows 1-8 of section 4 rewritten: `kinship()` from K. Lange (1997), pp. 71-72; X-chromosome
  kinship and shrinking from Sinnwell, Therneau and Schaid (2014), *Human Heredity* 78(2):91-93, and its
  supplement; the twin rule (an MZ pair's kinship equals either twin's self-kinship); the layout solver's two terms
  and the mate-pair step from their description; `dataframe2string()`'s branches. Row 7's frozen copies would be
  deleted with the performance tests that use them, or re-frozen from the rewrite.
- **Cost (estimate, not measured):** 5 to 8 strict-TDD sessions for about 1,100 lines; `kinship()` alone is called from
  8 `R/` files and named in 74 test files, so its results must match to the last digit (the tests pin them). The
  performance gates would be re-measured.
- **One fact for the ruling (as for pedkindraw, R11):** Claude, which would write it, has read the kinship2 code,
  Therneau's code and nprcgenekeepr's in S1128 and this session, so the rewrite is not independent of them.
- **Shared route:** pedkindraw already rewrites rows 1-4 under R11 (plan Phases 7 and 10, the contract's estimate 2
  sessions for `kinship()`), and rows 5-6 if Mark extends R11 before its Phase 8. nprcgenekeepr could take that
  rewrite back, or depend on pedkindraw (R8 leaves that open). That removes most of the cost here but waits on
  pedkindraw's Phases 5-10; until then the label and the contents stay as they are.

### 7.3 Ask the authors

- **What changes:** Mark writes to Therneau (row 1; he is already an `aut` here) and to Sinnwell, kinship2's
  maintainer (rows 2-6), asking whether their code may be distributed in nprcgenekeepr under MIT. Claude can draft
  the email; Mark sends it. Row 8 (base R) has no single author to ask.
- **Cost:** one email each; the time to an answer and the answer are unknown. Whether Mayo Clinic, their employer,
  holds the copyright is not recorded in either `DESCRIPTION` (no `cph`).
- **Outcome:** a yes keeps MIT, with the permission recorded (for example in `inst/COPYRIGHTS`) and attribution
  added; a no or no answer leaves 7.1, 7.2 or 7.4. Meanwhile nothing changes.

### 7.4 Call kinship2 instead

- **What it covers:** rows 1-3 (`kinship2::kinship()`) and row 4 (`kinship2::pedigree.shrink()`); kinship2 moves from
  `Suggests` to `Imports`. It does **not** cover row 5 (`alignped4()` is internal to kinship2 and nprcgenekeepr's
  solver has two more terms), row 6, row 7 or row 8, which still need 7.1, 7.2 or 7.3.
- **Measured costs** (`docs/research/pedigree-package-comparison-2026-11.md` sections 4, 5.3 and 7, S1122-S1123):
  results agree (kinship, X and MZ on every test pedigree); time about the same (10,000 animals: 3.12 s against
  2.9 s); memory higher (30,000 animals: process peak 19.49 GiB against 12.96 GiB; 10,000: 2.36 against 1.71);
  shrinking slower (1,000 animals: 101 s against 21 s) and random (kinship2 kept 5 different sets over seeds 1-5 on
  `rhesus375`; nprcgenekeepr breaks ties by sorting, so its set is the same every run); kinship2's `pedigree()` refuses an animal with one known parent, a dam coded
  male, a sire of unknown sex and a parent with no row, and its twin correction needs that object, so studbooks
  nprcgenekeepr reads today would need a workaround before the twin step.
- **Whether importing a GPL package changes the question** is not answered here (section 6 gives only a count).

### 7.5 Remove the parts no app tab uses

Rows 2 (`chrtype = "x"`), 4 (`shrinkPedigree()`), 6 and 8 have no caller in `R/`; rows 2 and 4 first shipped in 3.0.0.
Removing them is a deprecation through `lifecycle` (exported functions and an argument). It leaves rows 1, 3, 5 and
7, so it is only a partial remedy, combined with another.

### 7.6 Applies to 7.1, 7.3 and 7.4, and to 7.2 until it is finished: attribution

CRAN's policy asks that authorship of copied code not be misrepresented and prefers `ctb` roles (section 5).
`DESCRIPTION` lists Therneau but none of kinship2's other authors, and `REUSE.toml` calls everything original project
content. Whichever remedy is chosen, the session that carries it out would ask Mark how to credit kinship2's authors
(`ctb` roles, `inst/COPYRIGHTS`, or both) and correct `REUSE.toml`.

---

## 8. Side by side

| Remedy | Label matches contents | Package code changes | Results change | Claude's sessions (estimate) | Mark's part | Reaches users |
|---|---|---|---|---|---|---|
| 7.1 Relicense GPL (>= 2) | at the next release | none | none | 1 | rules; settles who must agree; times the release | next release |
| 7.2 Rewrite here | when the last part ships | about 1,100 lines | must not (tests pin them) | 5-8 | rules R11's reach | a release per batch, or one at the end |
| 7.2 via pedkindraw | after pedkindraw's Phases 7-10, then a take-back | rows 1-6 replaced | must not | take-back 1-2, after pedkindraw's own | as above | after pedkindraw |
| 7.3 Ask the authors | on a yes, at once (attribution added) | none on a yes | none | 1 (draft) | sends the emails | next release |
| 7.4 Call kinship2 | only with 7.1 or 7.2 for rows 5-8 | rows 1-4 replaced, workarounds for one-parent animals | shrink sets random unless seeded | 3-5 | rules; accepts the costs | next release |
| 7.5 Remove unused parts | only with another remedy | rows 2, 4, 6, 8 deprecated | none for the app | 1-2 | rules on the deprecations | two releases (deprecate, then remove) |

---

## 9. Mark's ruling

**L1 (Mark, S1129, 2026-11-03): clean-room rewrite, keep MIT.** The derived parts (section 4, rows 1-8, about 1,100
lines) are rewritten through a clean-room process; `License: MIT + file LICENSE` stays; no relicense. Mark picked it
from four options (relicense under GPL (>= 2), Claude's practical recommendation; relicense now and clean-room
later; clean-room and keep MIT; ask the authors first). Before ruling he asked whether Claude can clean-room at all,
since 7.2 says this session's Claude has read the originals. Claude's answer, which the plan starts from:

- **Specification side.** A Claude session that has read the originals (as S1128 and S1129 did) writes a
  specification: inputs, outputs, errors, the published method (section 7.2's references) and expected results as
  data files; no code, variable names or control flow from the originals. Mark reviews it for anything that reads
  as copied code.
- **Implementation side.** Fresh Claude sessions that Mark starts in a separate folder write the code from the
  specification alone. A fresh session carries none of an earlier session's reading; Claude's project memory is
  kept per folder. The folder holds no copy of this repository; its R library has neither kinship2, nprcgenekeepr
  nor Pedixplorer (any of them prints its source, e.g. `print(kinship2::kinship)`; Pedixplorer lists kinship2's
  authors); web tools are off and reads outside the folder are denied in that folder's Claude Code permissions.
- **Evidence.** The specification, the implementer's instructions and its transcripts are kept; a mechanical
  text-similarity check compares the new code with the original files; results are checked on the specification
  side against nprcgenekeepr with `identical()`.
- **The limit, stated in the question Mark answered.** Claude cannot verify its training data. kinship2 and
  Therneau's `kinship` have been public on CRAN for over a decade, so that the models were trained on them is
  likely (an inference) and cannot be ruled out. The process records what the implementer was shown, not what it
  never saw. Claude gives no legal opinion on whether that is enough.
- **Estimate (not measured):** 7 to 10 sessions: specification, Mark's review, implementation, comparison.

**Left open by L1** (for the plan session, or Mark where marked):
1. Until the last part ships the package still carries the derived code under MIT; a release before then carries it
   as 3.0.0 does. Release timing is Mark's.
2. Row 7, the test helper's frozen copies: deleted with the performance tests that use them, or re-frozen from the
   rewrite.
3. Whether pedkindraw's R11 rewrite uses the same process (one specification, one implementation for both) is
   Mark's call before pedkindraw's Phase 7.
4. Attribution once the derived code is gone (section 7.6): what credit stays (Therneau is an `aut`), and
   `REUSE.toml`'s "original project content" wording.

---

## 10. What follows

A planning session writes the clean-room plan in `docs/planning/`: the order of the parts (section 4's rows), the
specification's format and where it lives, the sealed folder's setup and how an implementer session's first step
proves it cannot read the originals (no repository, the three packages absent, web tools refused), the acceptance
data, the similarity check and what result counts as a pass, row 7, and how the parts reach a release. Then the
specification sessions, Mark's review, and the implementation sessions Mark starts in the sealed folder. Any change
reaches CRAN users only with a release, whose timing is Mark's; the outreach drafts' four "MIT" lines (section 2)
stay correct under L1.
