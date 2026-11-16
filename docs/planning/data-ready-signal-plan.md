# Plan: one place for the tabs' "data ready" box and message

**Status:** APPROVED by Mark (S1173, 2026-11-15, ruling D2). COMPLETE: Phase 1 DONE S1174, Phase 2 DONE S1175,
Phase 3 DONE S1176, Phase 4 DONE S1177. All 12 tabs call the two functions; the `BACKLOG.md` item is removed and its
record is in `methodology/CHANGELOG.md`.
**Owner:** R. Mark Sharp (package maintainer). **Written by:** Claude, S1173, a planning session
(`methodology/SESSION_RUNNER.md` §Planning Sessions; `methodology/workstreams/ARCHITECTURE_WORKSTREAM.md`).
**BACKLOG item:** "One internal function for the tabs' 'data ready' signal" (Mark, S1170: "file it").
**Measured at:** commit `9530243d4` (the S1173 claim). Every count and line number below comes from a search
run in S1173; the commands are in §2.6 so the executor can re-run them before each phase.

**Rulings:**

| # | Session | Ruling |
|---|---|---|
| D1 | S1173 | Mark: the plan covers the message **and** the box ("Message and box"), not only the 15 message copies the BACKLOG item names. |
| D2 | S1173 | Mark approved the plan as written ("Approve as written"), including the names in §3.3 and the four phases in §6. |
| D3 | S1173 | Mark: the two things noticed in §4 (three tabs with no signal; the unused `setDataLoading` handler) are not filed ("Don't file"). |

---

## 1. Purpose

Each of 12 Shiny tabs tells the browser "my results are ready". It does this in two halves, both copied by hand
into every tab:

- **The box (UI half).** The tab's UI function wraps its whole page in
  ``div(id = ns("moduleContainer"), `data-ready` = "false", `data-module` = "<tab>", ...)``. There are 12 copies, one
  per tab.
- **The message (server half).** When the tab's result is ready, its server sends
  `session$sendCustomMessage("setDataReady", list(selector = paste0("#", session$ns("moduleContainer")), ready = TRUE))`.
  There are 15 copies of these four lines in the same 12 files.

The browser half (`inst/www/js/data-ready.js:9-28`) finds the box by that selector and sets its `data-ready`
attribute to `"true"`. The browser tests wait on that attribute (`tests/testthat/helper-shinytest2.R:118-135`).

The two halves only work while all 27 copies spell `moduleContainer` the same way. The goal is to keep both
halves in one file, as two internal functions, and have the 12 tabs call them. Nothing a user or a browser test
sees changes: the same HTML, the same message, sent at the same moments.

## 2. Current state (evidence)

### 2.1 The 12 tab files

| # | Tab (file) | Box (UI) lines | Message line(s) | What sends the message | Driver to reuse | Server test of the message today |
|---|---|---|---|---|---|---|
| 1 | Input (`R/modInput.R`) | 59-62 | 432, 459, 487, 584 | Get Data, `observeEvent(input$getData)` :379: focal-file error :432, database error :459, unreadable file :487, success :584 | `test_modInput_coverage.R:148-201` (the presses); database error: `test_modInput.R:776-800` (mocks `getLkDirectRelatives()` to return `NULL`) | :432, :487, :584 yes (S1171, `test_modInput_coverage.R:205-248`); **:459 no** |
| 2 | Genetic Value (`R/modGeneticValue.R`) | 29-32 | 386 | Run Analysis, `eventReactive(input$runAnalysis)` :271 | `test_modGeneticValue.R:364` (`gvDataReadyAfter()`) | yes (S1170, `test_modGeneticValue.R:391-418`) |
| 3 | Pedigree (`R/modPedigree.R`) | 32-35 | 922 | `observe()` :920, `req(pedigreeData())` | `test_modPedigree.R:80` | no |
| 4 | Pyramid (`R/modPyramid.R`) | 22-25 | 126 | `observe()` :124, `req(pedigreeData())` | `test_modPyramid.R:109` | no |
| 5 | Summary Statistics (`R/modSummaryStats.R`) | 43-46 | 808 | `observe()` :806, `req(geneticValues())` | `test_modSummaryStats.R:115` | no |
| 6 | Genetic Diversity (`R/modGeneticDiversity.R`) | 22-25 | 202 | `observe()` :200, `req(tryCatch(diversityPlot(), error = ...))` | `test_modGeneticDiversity.R:109` | no |
| 7 | Marker Genetics (`R/modMarkerGenetics.R`) | 186-189 | 1364 | `observe()` :1362, `req(comparisonOrNull())` | `test_modMarkerGenetics.R:83` | no |
| 8 | Breeding Groups (`R/modBreedingGroups.R`) | 30-33 | 848 | Form Groups, `eventReactive(input$formGroups)` :550, read at :900 inside the `breedingGroups` reactive, which the observers at :1105 and :1159 read (corrected S1176) | `test_modBreedingGroups.R:203` | no |
| 9 | Mate Pair (`R/modMatePair.R`) | 29-32 | 471 | Analyze, `observeEvent(input$analyze)` :400 | `test_modMatePair.R:123` | no |
| 10 | Cross-Center Identity (`R/modCrossCenterIdentity.R`) | 127-130 | 288 | Validate, `observeEvent(input$validate)` :253 | `test_modCrossCenterIdentity.R:112` | no |
| 11 | De-Identified Export (`R/modDeidentifiedExport.R`) | 87-90 | 229 | Preview, `observeEvent(input$preview)` :210 | `test_modDeidentifiedExport.R:106` | no |
| 12 | Snapshot Trends (`R/modSnapshotTrends.R`) | 36-39 | 213, inside the local `signalReady()` :212-217 | its three callers: history file read :224, Generate Snapshot :262, Build Earlier Snapshots :435 | `test_modSnapshotTrends.R:106` (history file), `:146` (Generate Snapshot), `:498` (Build Earlier Snapshots) | no |

Totals: **12 boxes, 15 message copies, 17 places that send** (Snapshot Trends' one copy has three callers). Four of
the 17 have a server test (Genetic Value's one, and three of Input's four). **The other 13 have none.**

All 15 copies are the same four lines, apart from indentation, and every copy sends `ready = TRUE`. All 12
boxes render the same opening tag, with the attributes in this order, as the first element of the tab's HTML
(rendered in S1173 with id `"t"`):

```html
<div id="t-moduleContainer" data-ready="false" data-module="<tab>">
```

The `data-module` values are `breedingGroups`, `crossCenterIdentity`, `deidentifiedExport`, `geneticDiversity`,
`geneticValue`, `input`, `markerGenetics`, `matePair`, `pedigree`, `pyramid`, `snapshotTrends` and `summaryStats`.
The Input tab's value `input` is not its id in the app, which is `dataInput` (`R/appUI.R:173`), so the value cannot
be derived from the id.

### 2.2 Tabs with no box and no message (not changed)

`R/modGvAndBgDesc.R`, `R/modORIPReporting.R` and `R/modPotentialParents.R` have neither half. Adding a signal there
would change behavior, so it is out of scope (§4).

### 2.3 The browser half and its unused handler (not changed)

`inst/www/js/data-ready.js` also defines a `setDataLoading` handler (:31-42). Nothing in `R/` sends it: `git grep -n
setDataLoading -- R/ inst/ tests/` finds only the handler and the check in `test-e2e-data-ready.R:87` that the file
contains it. This plan leaves the file alone.

### 2.4 Tests that depend on the two halves

- **Server tests of the message:** `tests/testthat/helper-dataReady.R` provides `recordingSession()`, a test session
  that keeps custom messages (Shiny's own drops them), plus `dataReadySignals()` and `dataReadyMessage()`.
  `dataReadyMessage()` builds the expected message by hand. **It must stay hand-built**: if it called the new
  function, the tests would compare the function with itself.
- **Tests of the box's HTML:** `test-e2e-data-ready.R:37-75` (6 tabs: `data-ready="false"` and `data-module`) and
  `test_modGeneticDiversity.R:91-94` (the id and `data-ready`). Despite the file name, these are plain R tests, not
  browser tests.
- **Tests that read a tab server's source text** (`deparse(mod*Server)`): `test_modErrorHandling.R`,
  `test_modFounderStats.R`, `test_modPlotDownload.R`, `test_modSummaryStats_popovers.R` and
  `test_muffleIncompleteFinalLine.R`. Every pattern they match (for example `tryCatch`, `req\\(`,
  `showNotification`, `downloadKinship`) was read in S1173. None of them appears in the four message lines, so
  replacing those lines breaks none of these tests (the S1064 kind of breakage, where a test checked for the word
  "tryCatch").
- **No test reads the R source for `sendCustomMessage("setDataReady"`:** in `tests/`, that text appears only in
  comments and in `helper-dataReady.R`'s recorder.
- **Tests that scan every file in `R/`:** `test_cleanroomProvenance.R` (pins only the six clean-room files),
  `test_dataSetReads.R`, `test_packageCallsDeclared.R`, `test_readWithFinalNewline.R`,
  `test_roxygenInheritParams.R` and `test_sexCodes.R`. A new `R/dataReady.R` written as in §3 satisfies all six: no
  bare data-set reads, no `pkg::` call outside DESCRIPTION, no file reads, no `@inheritParams`, and no bare sex
  codes.

### 2.5 Who waits on each box in a browser (the surface, §6)

The search covered `tests/` and `vignettes/` for the literal selector `#<id>-moduleContainer` and for
`is_module_ready()` / `wait_for_module_ready()` calls with the tab's id. A call shape that neither pattern matches
could be missed.

| Tab id | Browser tests (`tests/testthat/test-e2e-*.R`) | Only the guide's hand-run picture scripts |
|---|---|---|
| `dataInput` | `test-e2e-input-incomplete-final-line.R` | `vignettes/articles/colony-manager-guide-screenshots.R` |
| `geneticValue` | `test-e2e-genetic-value-tutorial.R`, `test-e2e-snapshot-trends-module.R` | `colony-manager-guide-screenshots.R` |
| `breedingGroups` | `test-e2e-breeding-groups-1000-trials.R`, `-ancestry.R`, `-detailed.R`, `-tutorial.R` | `colony-manager-guide-screenshots.R` |
| `matePair` | `test-e2e-mate-pair-analysis-module.R`, `test-e2e-mate-pair-analysis-module-ancestry.R` | `colony-manager-guide-screenshots.R` |
| `snapshotTrends` | `test-e2e-snapshot-trends-module.R` | none |
| `pedigree`, `pyramid`, `geneticDiversity` | none | `colony-manager-guide-screenshots.R` (pedigree also `pedigree-diagram-screenshots.R`) |
| `markerGenetics` | none | `marker-genetics-screenshots.R` |
| `summaryStats` | none (`test_captureHarness.R` checks a fake app only) | none |
| `crossCenterIdentity`, `deidentifiedExport` | none | none |

### 2.6 Re-run these before each phase

```sh
git grep -n 'sendCustomMessage("setDataReady"' -- 'R/*.R'          # 15 copies, 12 files at 9530243d4
git grep -n -B3 -A1 '`data-ready` = "false"' -- 'R/*.R'             # the 12 boxes
git grep -n 'signalReady' -- R/modSnapshotTrends.R                  # :212 definition, :224 :262 :435 calls
```

At `9530243d4`, a parse-token count with R's parser (exact token text, so `R/appUI.R`'s `"data-ready.js"` is not
counted) gives, per file, `"setDataReady"` / `"moduleContainer"` / `` `data-ready` ``: `modInput.R` 4 / 5 / 1, and
each of the other 11 tab files 1 / 2 / 1. The totals are 15 / 27 / 12, and no other file in `R/` has any of the
three tokens. The scan test in §5.2 makes this count.

## 3. Decision: two internal functions in one new file

New file **`R/dataReady.R`**. It holds two functions documented with `@noRd`, as `R/helpBoxStyle.R` is (S1070). They
are not exported, so `NAMESPACE`, `man/` and `_pkgdown.yml` do not change.

```r
## The box a tab's page sits in: the element the "data ready" message names.
dataReadyContainer <- function(ns, module, ...) {
  div(
    id = ns("moduleContainer"),
    `data-ready` = "false",
    `data-module` = module,
    ...
  )
}

## Tells the page this tab's results are ready: sets data-ready="true" on the
## tab's box (inst/www/js/data-ready.js).
signalDataReady <- function(session) {
  session$sendCustomMessage("setDataReady", list(
    selector = paste0("#", session$ns("moduleContainer")),
    ready = TRUE
  ))
  invisible(NULL)
}
```

(The comments are a sketch. The executor writes the real roxygen block with `@noRd`, and a copyright header like
every other file in `R/`.)

### 3.1 How the tabs change

- **UI:** ``div(id = ns("moduleContainer"), `data-ready` = "false", `data-module` = "pyramid", <content>)`` becomes
  `dataReadyContainer(ns, "pyramid", <content>)`. Every tab's UI function already has `ns` (it uses it for its
  inputs), so `ns` is passed in rather than rebuilt from the id.
- **Server:** each four-line message becomes `signalDataReady(session)`. In Snapshot Trends the local
  `signalReady()` (:212-217) is deleted, and its three callers call `signalDataReady(session)` instead. The
  comments above each copy ("Signal data-ready when ...") stay, because they explain *when* the tab sends.

### 3.2 Interface contracts

| Function | Input | Output | Errors |
|---|---|---|---|
| `dataReadyContainer(ns, module, ...)` | `ns`: a namespace function (`shiny::NS(id)`); `module`: one string; `...`: the tab's content, passed to `div()` in order | a `shiny.tag` whose opening tag is `<div id="<id>-moduleContainer" data-ready="false" data-module="<module>">` | R's own error when `module` is missing ("argument \"module\" is missing"); no checks are added (the 12 copies had none) |
| `signalDataReady(session)` | the tab's `session` inside `moduleServer()` | `invisible(NULL)`; sends exactly one custom message, `type = "setDataReady"`, `message = list(selector = "#<id>-moduleContainer", ready = TRUE)` | R's own error when `session` has no `ns` (for example `NULL`: "attempt to apply non-function"); no checks are added |

**Contract between the two:** the id `dataReadyContainer()` gives the box must equal the selector
`signalDataReady()` sends, minus its `#`, for the same namespace. A unit test holds them equal (§5.1).

### 3.3 Names

The proposed names are `dataReadyContainer()`, `signalDataReady()` and `R/dataReady.R`, with tests in
`tests/testthat/test_dataReady.R`. They are camelCase with no dots. "Signal" matches the wording the tests already
use (`dataReadySignals()`), and the file name matches `tests/testthat/helper-dataReady.R`. Mark can rename them
when approving the plan. The names are not used anywhere yet, so a rename costs nothing until Phase 1's RED.

## 4. What does not change (scope boundary)

- The HTML every tab renders, byte for byte, and the message every tab sends: its type, selector, `ready = TRUE`,
  and the moments it is sent (§2.1's "what sends" column).
- `inst/www/js/data-ready.js`, including the unused `setDataLoading` handler (§2.3).
- The tab ids in `R/appUI.R` / `R/appServer.R` and the browser helpers' selectors (`helper-shinytest2.R:118-135`,
  `helper-captureHarness.R:154`).
- `tests/testthat/helper-dataReady.R`'s three functions. `dataReadyMessage()` stays hand-built (§2.4); its header
  comment may name `signalDataReady()` (Phase 1 REFACTOR, only if Mark takes it at the gate).
- The three tabs with no signal (§2.2).
- `NEWS.Rmd` / `NEWS.md`: this is an internal change with nothing a user sees, so there is no entry (release-state
  rule, `docs/conventions/CLOSEOUT_CHECKLISTS.md`).

**Noticed, not in scope:** the three tabs with no signal (§2.2) and the unused `setDataLoading` handler (§2.3).
Neither is a BACKLOG item: Mark ruled not to file them (D3). This line is their record, for a later session to find
if a browser test ever needs those tabs.

## 5. Tests

### 5.1 `tests/testthat/test_dataReady.R` (new, Phase 1)

1. `dataReadyContainer(shiny::NS("tab"), "pyramid", shiny::h3("x"))` renders, as its first characters, exactly
   `<div id="tab-moduleContainer" data-ready="false" data-module="pyramid">`, and contains the `h3` inside.
2. Several content arguments keep their order inside the box.
3. A nested namespace (`NS("outer-tab")`) gives `id="outer-tab-moduleContainer"`.
4. A missing `module` stops with R's message (match the message: an `expect_error()` with no pattern would also
   pass while the function does not exist, a known gotcha).
5. `signalDataReady(session)`, inside `testServer()` on a dummy module server with `recordingSession()`, records
   exactly `list(dataReadyMessage(session))`.
6. It returns `NULL` invisibly (`withVisible()`).
7. Two module ids give two different selectors, each the module's own.
8. `signalDataReady(NULL)` stops ("attempt to apply non-function").
9. **The contract:** for one namespace, the box's id equals the message's selector without its `#`.
10. **UI guard, all 12 tabs:** each `mod<Tab>UI("t")` renders the §2.1 opening tag, with that tab's `data-module`, as
    its first characters. This passes before and after every phase. It is the permanent half of "the 12 boxes render
    exactly as now"; the other half is the whole-page comparison in each phase's verification (§6).

### 5.2 The scan: only `R/dataReady.R` builds the box and the message

Same shape as `test_sexCodes.R:97-126`. It skips unless `R/` holds source (`rSourceAvailable()`,
`tests/testthat/helper-rSource.R:8`). It reads every `R/*.R` file with `utils::getParseData()` and counts the
**exact** tokens `"setDataReady"` (string), `"moduleContainer"` (string) and `` `data-ready` `` (argument name), so
comments and `"data-ready.js"` are not counted.

- **Block A:** no file but `R/dataReady.R` holds a token, apart from an **allowlist** of the files still to convert,
  each with its §2.6 counts. On failure it names each file and token.
- **Block B:** every allowlisted file still holds exactly its allowlisted counts, so a converted file has to leave
  the list (the stale-entry check, as in `test_sexCodes.R:113`).

Each phase's RED takes that phase's files off the allowlist. Block A then fails, naming those files, until GREEN
converts them. Phase 4 empties the list, and its REFACTOR removes the allowlist code.

### 5.3 A server test for each place that sends (Phases 1-4)

Each test goes in the tab's own test file, next to the driver it reuses (§2.1). It follows the S1170/S1171 pattern:
a small driver function runs the tab on `recordingSession()` with `session = rec$session` and returns
`dataReadySignals(rec$sent)` and `dataReadyMessage(session)`.

- **"after" block, one per place that sends:** after the trigger, the signals are `identical()` to exactly one
  expected message (or *n* of them for *n* triggers).
- **"none before" block, one per tab:** before the trigger (no data, or no press), no signal. Each one shares a
  driver with an "after" block, so a session that silently drops messages would fail the "after" block instead of
  letting "none before" pass for the wrong reason.
- An `eventReactive()` sends only when something reads it. Genetic Value's driver calls `gvResults()`
  (`test_modGeneticValue.R:381`). Breeding Groups' `runFormation()` is read at `R/modBreedingGroups.R:900`, inside
  the `breedingGroups` reactive, which the observers at `:1105` and `:1159` read on a flush (corrected S1176: not "by
  the observer at :900"), and the driver must flush or read it; check that a mutant which deletes the call turns the
  "after" block red.

These tests pass **before** the conversion (they pin today's behavior) and must pass unchanged **after** it. That
is what shows the conversion changed nothing. In each phase's RED they are guards; the failing test is the scan's
Block A (§5.2).

**Test files that run on CRAN:** `test_modInput_coverage.R`, `test_modBreedingGroups.R`, `test_modMatePair.R` and
`test_modCrossCenterIdentity.R` are not in `tests/testthat/slowTestFiles.txt`. New blocks there run on CRAN, so
they use each file's smallest existing fixture. The other seven test files are already on the slow list. (Corrected
S1176: all four skip on CRAN at the top of the file, `test_modInput_coverage.R:15`, `test_modBreedingGroups.R:6`,
`test_modMatePair.R:19`, `test_modCrossCenterIdentity.R:17`, so no new block runs on CRAN.)

## 6. Phases

Each phase is **one session**, run with strict TDD (PRE-RED→RED, RED→GREEN, GREEN→REFACTOR gates, each an
`AskUserQuestion`). No commit touches more than five files. Each phase ends with every test passing and **stops**.

**Common to every phase:**

- **Verification commands:**
  - Before RED, save `as.character(mod<Tab>UI("t"))` for the phase's tabs to a scratch `.rds`. After GREEN, render
    again and compare with `identical()`: the whole page, not only the opening tag.
  - The single-file command and the clean regression read in `CLAUDE.md` "Build / Test / Verify" (sum `failed` and
    `error`, unfiltered).
  - `devtools::document()` followed by `git status` (it must change nothing: `@noRd`).
  - `devtools::check()`: 0 errors, 0 warnings, 0 notes.
  - `lintr::lint_package()` after `load_all()`: 0.
  - The §2.6 counts, which must fall as the phase table says.
- **Surfaces:**
  - **(a) The server tier**, local `testServer()` with `recordingSession()`, is where every DONE criterion is shown.
    It proves the HTML R renders and the message R sends. **It cannot show that the browser applies the message**:
    the mock session runs no JavaScript.
  - **(b) The browser tier**, local and opt-in (`NOT_CRAN=true NPRC_RUN_E2E=true`, a scratch install on `R_LIBS`,
    `RENV_CONFIG_AUTOLOADER_ENABLED=false`, the driver run from the scratchpad; recipe in the S1168 and S1171
    receipts in `methodology/HANDOFFS.md`), shows `data-ready` turning `"true"` in Chrome. It does so only for tabs a
    browser test waits on (§2.5).
  - For the other tabs, "the browser still works" is an **inference** from (a) the identical HTML, (b) the identical
    message and (c) an unchanged `data-ready.js`. The receipt says so and does not claim "verified in the browser".
  - CI's nightly `shinytest2` workflow runs only what has been pushed to `origin/master`, so it is not this plan's
    surface until a push.

| Phase | Tabs (places that send) | RED commit (files) | GREEN commit (files) | `setDataReady` copies left in `R/` after | Browser tier (b) to run |
|---|---|---|---|---|---|
| 1 | Genetic Value (1), Input (4) + the two functions | `test_dataReady.R` (new: §5.1, §5.2 with the other 10 tabs allowlisted), `test_modInput_coverage.R` (the database-error "after" block, driver from `test_modInput.R:776-800`) — **2** | `R/dataReady.R` (new), `R/modGeneticValue.R`, `R/modInput.R` — **3** | 10 | `test-e2e-input-incomplete-final-line.R`, `test-e2e-genetic-value-tutorial.R` |
| 2 | Pedigree (1), Pyramid (1), Summary Statistics (1), Genetic Diversity (1) | the four tabs' test files + `test_dataReady.R` (allowlist −4) — **5** | the four `R/mod*.R` files — **4** | 6 | none waits on these four (§2.5): say so; inference only |
| 3 | Marker Genetics (1), Breeding Groups (1), Mate Pair (1) | the three tabs' test files + `test_dataReady.R` (allowlist −3) — **4** | the three `R/mod*.R` files — **3** | 3 | the shortest Breeding Groups file (time them; `-1000-trials.R` is likely the longest) and `test-e2e-mate-pair-analysis-module.R`; Marker Genetics: inference only |
| 4 | Cross-Center Identity (1), De-Identified Export (1), Snapshot Trends (3; local `signalReady()` deleted) | the three tabs' test files + `test_dataReady.R` (allowlist emptied) — **4** | the three `R/mod*.R` files — **3** | 0 | `test-e2e-snapshot-trends-module.R`; Cross-Center and De-Identified Export: inference only |

### Phase 1: the two functions, Genetic Value and Input

- **RED:** §5.1 items 1-10 and §5.2 Blocks A and B in the new `test_dataReady.R`. Items 1-9 fail (the functions do
  not exist) and Block A fails (Genetic Value and Input are not allowlisted but still hold their tokens). Item 10 and
  Block B pass. In `test_modInput_coverage.R`, add the database-error "after" block. It passes; the "none before"
  case already exists ("no file chosen", `:234`). Expected: exactly items 1-9 and Block A fail.
- **GREEN:** `R/dataReady.R` as in §3. Genetic Value's box and message, and Input's box and four messages, now call
  it.
- **REFACTOR (offer at the gate, not a given):** `helper-dataReady.R`'s header comment names `signalDataReady()`.
- **DONE:** every §5.1/§5.2 test and S1170/S1171's nine blocks pass. The new database block passes, both before and
  after GREEN. The whole-page renders of both tabs are `identical()`. Copies in `R/`: 10. Suite, check, lint and
  `document()` are clean. The two browser files pass on a scratch install.
- **Session boundary:** this phase is one session. Close out when done.

### Phase 2: the four tabs that wait for data

- **RED:** an "after" and a "none before" block in each of `test_modPedigree.R`, `test_modPyramid.R`,
  `test_modSummaryStats.R` and `test_modGeneticDiversity.R` (they pass). Take the four files off the allowlist in
  `test_dataReady.R`. Expected: exactly Block A fails, naming the four files.
- **GREEN:** the four tabs' boxes and messages call the two functions.
- **DONE:** all blocks pass; renders `identical()`; copies left: 6; suite, check, lint and `document()` clean. The
  receipt states that no browser test covers these four tabs.
- **Session boundary:** one session. Close out when done.

### Phase 3: Marker Genetics, Breeding Groups, Mate Pair

- **RED:** as Phase 2, in `test_modMarkerGenetics.R`, `test_modBreedingGroups.R` and `test_modMatePair.R`. For
  Breeding Groups, check that the "after" block reads `runFormation()` (§5.3).
- **GREEN:** the three tabs call the two functions.
- **DONE:** as Phase 2, with 3 copies left; the two browser files pass.
- **Session boundary:** one session. Close out when done.

### Phase 4: Cross-Center Identity, De-Identified Export, Snapshot Trends

- **RED:** as Phase 2, in `test_modCrossCenterIdentity.R`, `test_modDeidentifiedExport.R` and
  `test_modSnapshotTrends.R`. Snapshot Trends gets three "after" blocks (history file, Generate Snapshot, Build
  Earlier Snapshots) and one "none before". The allowlist is now empty.
- **GREEN:** the three tabs call the two functions; Snapshot Trends' local `signalReady()` is deleted.
- **REFACTOR:** remove the allowlist code and Block B from `test_dataReady.R`, leaving "no file but `R/dataReady.R`
  holds a token".
- **DONE:** 0 copies; `git grep -n '"moduleContainer"' -- 'R/*.R'` lists only `R/dataReady.R`. All 17 places that
  send have a server test. Suite, check, lint and `document()` clean; `test-e2e-snapshot-trends-module.R` passes.
  The BACKLOG block is removed in the close-out commit, and its record goes to `methodology/CHANGELOG.md`.
- **Session boundary:** one session. Close out when done.
- **Observed S1177 (the browser surface):** `data-ready.js` never sets a box back to `"false"`, so once the history
  upload has made Snapshot Trends ready, `test-e2e-snapshot-trends-module.R`'s later waits (after Generate Snapshot,
  `:71`) return at once and cannot show that message arriving. The handler stamps `data-ready-timestamp` on every
  message, so a scratch browser check (not committed) read that stamp instead: three different stamps for the upload,
  Generate Snapshot and Build Earlier Snapshots, and Cross-Center Identity and De-Identified Export each turning ready
  after their button (not after the uploads alone). Those two tabs were therefore observed, not inferred.

## 7. Alternatives considered

| Alternative | For | Against | Outcome |
|---|---|---|---|
| Replace the message only, as the BACKLOG item reads | smaller; the item as filed | the box's id and the message's selector stay in separate files and could drift; each tab file would be edited a second time | rejected by Mark (D1) |
| Check each tab's call with a mock (`local_mocked_bindings(signalDataReady = ...)`) instead of the scan | names the call directly | ties 17 tests to the function name; the message tests (§5.3) already pin behavior and the scan (§5.2) pins structure | not taken; the scan also catches a 13th tab copying the old pattern |
| Export the two functions | a script could call them | nothing outside the app needs them; it would add help pages and `_pkgdown.yml` entries | not taken |
| A `ready` argument, or checks on `session` | flexible | no caller sends `FALSE`; nothing in R sends `setDataLoading`; the copies never checked | not taken (adds behavior the copies did not have) |
| One session for all 12 tabs | fewer sessions | 27 replacements in 13 files break the five-files-per-commit limit and make a mega-session (failure mode #26) | rejected |
| Test-only "pin" sessions, then plain refactors | simple | a phase with no failing test is not strict TDD; the shrinking allowlist gives every phase a real RED | rejected |

## 8. Risks

| Risk | Effect | Guard |
|---|---|---|
| A test runs on Shiny's own session, which drops custom messages | an "after" block fails, or a "none before" block passes for the wrong reason | every test passes `session = rec$session`; each "none before" shares a driver with an "after" block (§5.3) |
| An `eventReactive` is never read in a test | its message never fires | the driver reads it; a deletion mutant must turn the block red (§5.3) |
| A converted box differs from the old one (attribute order, a lost child) | browser tests time out; the guide's picture scripts hang | §5.1 item 10 plus the whole-page `identical()` check in every phase |
| `dataReadyMessage()` rewritten to call `signalDataReady()` | tests compare the function with itself | §2.4 and §4: it stays hand-built |
| The browser tier is skipped for tabs no browser test waits on | a browser-only break goes unseen | (§6) the receipt says "inference" for those tabs; the picture scripts are the next real use |
| A phase ends with Block A red | the suite is red between sessions | each phase's GREEN converts exactly the files its RED took off the allowlist |

## 9. Close-out duties per phase

`lintr::lint_package()` (changed `.R` files); a `methodology/CHANGELOG.md` entry (≤ 1,000 B); the `HANDOFFS.md`
receipt naming the surface used and what was inference; the BACKLOG block's progress line updated after Phases 1-3,
and the block removed at Phase 4. No `NEWS.Rmd` entry, no `_pkgdown.yml` change, and no `a2interactive.Rmd` pass
(nothing exported).
