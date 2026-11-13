# The three CRAN vignettes checked against 3.0.0 (S1162, 2026-11-12)

**Scope.** The three vignettes CRAN's 3.0.0 page lists besides the 2020 manual (which S1161 took out of
the package): `vignettes/a2interactive.Rmd` ("Interactive Use of nprcgenekeepr", 2,317 lines),
`vignettes/gvaConvergence.Rmd` ("Gene-Drop Iteration Convergence", 203 lines) and
`vignettes/simulatedKValues.Rmd` ("Quick Example of Simulated Kinships with Partial Parentage", 302
lines). Source read line by line at `99de65f97`; output read in the HTML CRAN itself built, from
`nprcgenekeepr_3.0.0.tar.gz` (`inst/doc/*.html`, downloaded 2026-11-12). The only source change since
the `v3.0.0` tag is S1158's "Colonies Too Large to Draw" section (`a2interactive.Rmd:672-728`), which
CRAN's page does not have yet.

**Criteria.** (1) Does every sentence still hold for 3.0.0? (2) Does every printed result show what the
text says it shows? (3) Does the page render all of its text? (4) What does 3.0.0 offer, on the vignette's
own subject, that the vignette does not show? Criterion 4 is the one the S824 audit lacked (Learning 1126).

**Count.** 27 findings: 8 wrong on the page (a reader sees missing words, wrong output or a false
statement about the output; S1-S3, G2, A1, A5, A6, A10), 10 wrong or out-of-date statements (S4, S5, G1,
G3, A2-A4, A7-A9), 4 places where 3.0.0 coverage is missing (S6, S7, A11, A12) and 5 minor (S8, S9, G4,
A13, A14). G3 was first recorded as minor; a re-measurement on the app's default population moved it.
Findings marked "measured" were run against the current code (`pkgload::load_all()` at `99de65f97`).

## `simulatedKValues.Rmd` (dated "8/29/2021")

| # | Kind | Where | What is wrong | Evidence |
|---|---|---|---|---|
| S1 | Wrong on the page | `:135-137`, printed at `:162,185,210` | `extractKValue()` prints the column names `"sim_1"` ... `"sim_10"`, not kinship values, three times | `kinshipMatricesToKValues()` returns a `data.table` (measured), so `kValue[rows, cols]` returns the names |
| S2 | Wrong on the page | `:164-166, 187-189, 212-214` | `counts$kinshipIds`, `$kinshipValues`, `$kinshipCounts` print `NULL` nine times | `countKinshipValues()` returns `kIds`, `kValues`, `kCounts` (measured; `?summarizeKinshipValues` says so) |
| S3 | Wrong on the page | `:64-76` | Every `\code{}` name vanishes in HTML: "the known parent is included in the . See for ID ." and "Animals , , and" | CRAN's HTML; pandoc drops raw LaTeX in HTML output |
| S4 | Wrong statement | `:18-22` | "One simulation uses 100 iterations and the other ... 500"; the page runs three: 10, 100 and 500 | chunks `:159, :182, :207` |
| S5 | Out of date | `:38-50` | "does not present methods for identifying potential parents. Planned capabilities will provide ..." | `getPotentialParents()` (and the app's Potential Parents tab) returns the very list form `createSimKinships()` takes (`id`, `sires`, `dams`; `R/getPotentialParents.R:46-58`). Only the location-data method (issue #28) is still planned |
| S6 | Missing | `:60-77, 154` | The pedigree "given below" is never shown; the `simParent_n` lists are never explained (a `TODO` comment and the fragment "Animals E, J, and N"); `?extractKValue` asks for help on a function the page itself defines (no help page); `extractKinship()` is defined and never used | source |
| S7 | Missing (3.0.0) | whole page | `cumulateSimKinships()` (mean, sd, min and max without keeping every matrix) and the `twinRelations` argument (3.0.0) are not mentioned | NEWS 3.0.0 "Kinship & Pedigree Calculations" |
| S8 | Minor | `:171-301` | Every pair with sd > 0 is printed for all three runs (84, 94 and 94 rows) plus two comparison tables; the page is about 12,900 lines of text | CRAN's HTML |
| S9 | Minor | `:5, 31, 35, 57, 255, 292` | Date "8/29/2021"; "coeficient" twice (in `inst/WORDLIST:292`); "not know"; "Comparision" in both captions; the footnote's "While it is possible ..." is half a sentence | source |

## `gvaConvergence.Rmd` (dated 2026-06-25)

| # | Kind | Where | What is wrong | Evidence |
|---|---|---|---|---|
| G1 | Wrong statement | `:201-203` | "the *Colony Manager Tutorial* vignette": no such vignette exists | `vignettes/_ColonyManagerTutorial.Rmd` is the retired stub; the guide is website-only |
| G2 | Wrong on the page | `:148-150` | "both measures climb as N grows ... settled by the higher counts and stays settled there" | CRAN's table: overlap 0.80, 0.80, 1.00, 0.95, 1.00, 1.00; agreement 0.790, 0.766, 0.945, 0.901, 0.925, 0.952. Neither climbs steadily; only N = 800 meets both, so nothing above it shows "stays settled" |
| G3 | Wrong statement | `:72-74` | "the shipped pedigrees have no `gu` signal left to rank on": wrong for the example colony, though the conclusion holds | measured with the app's default population (status ALIVE): in `examplePedigree` 195 of 332 animals have `gu > 0` (200 iterations), in `rhesusPedigree` 0 of 375; the order settles at 25 in both (`recommendedIter` 25), as for `qcPed` (0 of 156 ranked) |
| G4 | Minor | whole page | It does not say the check is script-only (the Genetic Value tab does not offer it) or that it takes `kinshipOverrides` and `twinRelations` like `reportGV()` | `R/gvaConvergence.R:128-133` |

## `a2interactive.Rmd` (undated)

| # | Kind | Where | What is wrong | Evidence |
|---|---|---|---|---|
| A1 | Wrong on the page | `:1243, 1611, 1626, 1644` | `\code{TRUE}` and `\code{FALSE}` vanish: "setting harem to .", "reportChanges and reportErrors to .", "reportErrors is set to ." | CRAN's HTML |
| A2 | Wrong statement | `:132-135` | `qcStudbook()` "can take five arguments" | it takes six (`minParentAge`), measured |
| A3 | Wrong statement | `:457` | `makePedigreeMatingLayout()` "returns a list of four elements" | CRAN's own output on the same page prints six: `conditions` and `conditionsNotDrawn` were added in 3.0.0 |
| A4 | Wrong statement | `:367-370` | "twin/zygosity connectors, none of which this scripted walkthrough demonstrates" | the page demonstrates them at `:561-606` |
| A5 | Wrong on the page | `:374-375, 447-450, 506` | "Track 2, docs/planning/pedigree-diagram-kinship2-fidelity-remediation-plan.md": a planning file that is not in the CRAN package, and a name readers cannot know | `.Rbuildignore` drops `docs/` |
| A6 | Wrong on the page | `:367, 1742` | "the _pedigree-diagram_ article", "the _colony-manager-guide_ article": website-only pages named without a link | the guide is at https://rmsharp.github.io/nprcgenekeepr/articles/colony-manager-guide.html |
| A7 | Out of date | `:1135-1148` | The Breeding Groups options list uses the old app's names ("high-value", "all", "candidates ... entered below", "ignore females at or above the minimum parent age") | the tab now has Source (Top ranked, All available, My own list), Include animals by (Top N ranked, Genetic-value floor), Max kinship threshold, Ancestry Guardrails, Candidates to retain, Exhaustive enumeration mode, and forms groups from living animals only (`R/modBreedingGroups.R:36-150`) |
| A8 | Out of date | `:1159-1213` | The `groupAddAssign()` parameter list "extracted from the documentation near the time this tutorial was prepared" has drifted: `minAge` "of this age or younger will be ignored" | `?groupAddAssign` now: younger than `minAge` is ignored, exactly that age is not; `sexRatio` counts non-males per male and leaves out males under `minAge` (3.0.0) |
| A9 | Wrong statement | `:1162-1163` | "`ancestryRules`, which is used in the Ancestry Rules section below" | that section never passes `ancestryRules` to `groupAddAssign()`; it uses `reportMatePairs()` and `reportAncestryViolations()` |
| A10 | Wrong on the page (unexplained) | `:783, 797` printed | `summary(trimmedGeneticValue)` prints "Individuals in Pedigree: 327" for the 704-animal trimmed pedigree, "Total Founders: 20" beside "Founder Equivalents: 109.67"; the full run prints "Live Offspring: 4052" for a 3,694-animal pedigree. A reader sees impossible numbers | each follows from definitions: the line counts the analyzed animals (`R/summary.nprcgenekeeprErr.R:211`); founders are known founders only, while `fe` counts every animal with both parents unknown (`?reportGV`); Live Offspring sums each analyzed animal's offspring that are also in the analyzed population, alive or not (`livingOffspring`, `R/offspringCounts.R:48-51`), so an offspring with both parents analyzed counts twice (`:236`). The labels come from the package's `summary()` method, a separate question |
| A11 | Missing (3.0.0 major) | `:731-749` | The analysis takes every animal (`setPopulation(breederPed, NULL)`); since 3.0.0 the app's default population is the living animals, and the page does not say so | NEWS 3.0.0 "Genetic Value Analysis", Major |
| A12 | Missing (3.0.0) | -- | 3.0.0 features with script functions and no demonstration: the Ranking Scheme (`guCutoff`, `zScoreCutoff`, `axisPriority`; listed at `:755`, not shown); kinship overrides (`readKinshipOverrides()`); Skewness and Kurtosis (`calcSkewness()`, `calcKurtosis()`); Genomic ROH (`checkSequenceGenotypeFile()`, `computeGenomicROH()`, `obfuscateGenomicROH()`); `obfuscateGenotypeMatrix()`; `groupAddAssign()`'s `candidates`, `exhaustive` and `ancestryRules`; `getPotentialParents()` (named at `:1886`, not shown); no pointer to the convergence vignette for choosing `guIter` | NEWS 3.0.0 "Script users" lines against the three vignettes (script match) |
| A13 | Minor | `:347` | The pyramid chunk prints stray output, "## 45 45" and "## [1] 5.1 4.1 4.1 2.1" | CRAN's HTML; `getPyramidPlot()` returns `par("mar")` |
| A14 | Minor | various | "# needs more work for display purposes." (`:876`); "genetic uniqueness" where the package says "genome uniqueness" (`:897-918`); the random `fromCenter` values (`:105-115`) are never explained; "We will discuss each of these ... in a moment" is never followed up (`:1621`); "Compare the edges table above to" one not shown (`:601-606`); the 3.0.0 QC warnings (no birth date, exit before birth) are not in Pedigree Errors; typos "A pedigrees", "is pulled", "you can created", "You decisions" (`:72-75, 164, 1150`); the temp-file note said twice (`:82-90`) | source |

## Checked and correct

Measured or read against CRAN's output, these hold: the low-age footnote (`:143-149`; `minDamAge` 3.5
stops the run, `minSireAge` 3.5 does not); the error table lines up with `getEmptyErrorLst()`'s 11 names;
`qcStudbook()` still sets a female sire to M and a male dam to F when `reportErrors = FALSE` (`:1641-1644`);
the Diagram caps 750 and 400 (`R/modPedigree.R:455,467`); the twin kinship values; X-chromosome kinship;
the snapshot, backfill, delta and trend sections; `shrinkPedigree()`; harem and sex-ratio counts; mate
pairs (six pairs, one female not in the matrix); ancestry rules (three flagged, five blocked); marker
kinship 0.2, Ho 1/3, three exclusions, LOD 0.47 against `-Inf`, Fst L2 above L1, r² 1/3; relatedness
variance (full sibs exactly twice half sibs); MHC (26 of 33 rare, smallest frequency 0.017 above the
threshold); `gvaConvergence()`'s defaults (`k` 20, `oMin` 0.90, `rhoMin` 0.95) and `reportGV()`'s 1,000.

## Pattern

Two of the eight page-level defects (S3, A1; ten places in two files) are one cause: R-help markup
(`\code{}`) written into Markdown, where pandoc drops it. A check that vignette prose holds no `\code{`, `\emph{` or `\link{` would
stop it coming back. The others are drift: text written against an earlier version (S1, S2, S5, A3, A7,
A8), or pointing at files and pages a CRAN reader does not have (G1, A5, A6).

Fixes reach CRAN's page only with the next CRAN release.
