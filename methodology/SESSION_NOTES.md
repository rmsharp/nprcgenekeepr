# Session Notes

**Purpose:** Continuity between sessions. Each session reads this first and writes to it before closing out.

**Archive links:** the 23 archive files of older records, each with its proof script, are listed in
[`methodology/archive/SESSION_NOTES-index.md`](archive/SESSION_NOTES-index.md) (moved there S1157, Mark's ruling).

---

## ACTIVE TASK

### What Session 1199 Did
**Deliverable: the Working Group talk, 21 slides with speaker notes for 15, 30 and 45 minutes, DONE (picker 1).**
A private Claude artifact, not in the repo (slug `90d5fd56-4719-478f-9f01-afde50cd7eeb`); Eric's reply in the plan's
send log. Claim `8c4243fcf`; work `fabd127a4`; plan banner and `BACKLOG.md:95` in the close-out commit. Learning 1164.
**S1198: 8/10** (said 50 commits ahead; 1 after a fetch). **Self: 8/10** (handover hid where the notes were; Mark asked).
**Gotchas:** Mark fills the cover's bracketed date and his email on slide 21; trends figures are seed 1, 1,000 iterations.
**Next:** the group sets the date on 2026-12-18 (`BACKLOG.md:95`); N3 once CRAN lists pedkindraw (`:12`); sync READY.

### Sessions 947-1198 (condensed S950 to S1199; full record in `CHANGELOG.md` and `HANDOFFS.md`)
**Gotchas kept:** the outreach plan holds Jeffrey Rogers's address (S413 pushed; S1196's 3 unpushed); Mark told, no ruling.
S1189-S1198 (Learnings 1154-1163): pedkindraw's N1 (simulated generations, `smallPed`'s `gen`) and N2 (35 named
calls, guard `test_pedkindrawNamedCalls.R`) (S1189-S1190); `summarizeKinshipValues()`'s `se` column (S1191); outreach
drafts cite the 2015 recommendations, Mark asked Corinna Ross who to contact (S1192); pedkindraw's notes sorted by
whether N3 settles them (S1193); mockery tests skip where it is not installed, guard `test_mockerySkips.R` (S1194);
the version comparison records each run's launch as `started` (S1195; the other two runners keep end times, Mark);
Eric Vallender's Working Group invited Mark to talk, his acceptance sent (S1196, plan send log `:413`); the LabKey
letter plan, Mark picked three of seven ideas (S1197, `docs/planning/labkey-integration-letter-plan.md` §6); the
letter to Josh Eckels, sent by Mark 2026-12-15 (S1198, that plan's §8).
**Gotchas kept:** public repo: no addresses or phone numbers from Mark's pasted threads (1161); the plan's 31.5 GB is
arithmetic, unmeasured (1162); run a RED "list is
empty" check on empty input; hide a package via `.Library` (1159 (1), (3));
`kinship()` trusts `pdepth` (`R/kinship.R:147`); an input loop stops
with the "pdepth" message, unfiled (1154 (6)); read "only" in pedkindraw's copy headers;
`[[ ]]` for new data-frame columns (1156 (1)); vignette column names as code spans (1156 (4)); check
outward text at tag `v3.0.0` (1157 (3)); the 2015 PDF is public, though `.gitignore:57` and `.Rbuildignore:117` say
not; re-count a sibling repo's note here (1158 (2)); no `\s` in macOS `grep -E` (1158 (3)).
S1179-S1188 (Learnings 1144-1153; hashes in `CHANGELOG.md`): GV tab offspring counts (S1179), one `simulatedKValues.Rmd`
title (S1180), `getPotentialParents()` text, factor and date-time dates (S1181, S1185), `HANDOFFS.md` trim (S1182), tutorial
chunk seeded (S1183), Combined ranking in SDs (S1184), `convertDate()` in `checkParentAge()` and `getPyramidAgeDist()`
(S1186), guide pictures retaken (S1187-S1188; scratch install of HEAD on `R_LIBS` first, 1153 (3)).
**Gotchas kept:** `getPyramidAgeDist()` reads columns by position; not filed, for Mark: an all-blank `read.csv()` exit column
is logical and stops it with a class error, and both S1186 functions turn a POSIXct birth into a UTC date (read, not run); probe date comparisons under `load_all()` (lubridate, 1150 (1)); `c(NA, <Date>)` is day numbers (1150 (2));
swap-mutants replace the attached copy too and must differ (1149 (3)); drive the app from the scratchpad with renv's paths (1149 (4)); not filed, for Mark: `gvaConvergence()` checks the
Categorical order (`R/gvaConvergence.R:222`), the GV table prints raw values. Do not redefine
`convertBirthExitDates()` (call it before `as.data.table()`) or `indexEntry()` (`helper-pageText.R`, "" for a page with none); a
plain `HANDOFFS.md` trim passes only while the file is under 223,387 B, so price `--force` at Phase 0.
S1178 (what `livingOffspring` and "Live Offspring" count, Mark's D1-D4; Learning 1143; hashes in `CHANGELOG.md`). **Gotchas kept:**
`data-raw/updateLivingOffspringExamples.R` refuses a second run; `tools:::.check_Rd_xrefs(dir = ".")` finds links to `@noRd`
functions; look for PPID-1 orphans before a gate run.
S1174-S1177 (the data-ready plan, Phases 1-4, COMPLETE: `R/dataReady.R`; all 12 tabs converted; `dataReadyRun()`; Learnings
1139-1142; hashes in `CHANGELOG.md`). **Gotchas kept:** a box never goes back to "false" (`inst/www/js/data-ready.js:9`), so
`test-e2e-snapshot-trends-module.R:71` cannot see Generate Snapshot's message; count calls with `getParseData()`; a button
tab's "none before" mutant is `ignoreNULL = FALSE`; blank `data-tabsetid` and `tab-N-` before a page `identical()`; flush
before the data arrives in an observer test; `test_modInput.R:781` cites `getFocalAnimalPed.R:59-67`, really `:47-57`.
S1173 (the data-ready plan `docs/planning/data-ready-signal-plan.md`, APPROVED: D1 "Message and box", D2, D3 "Don't file";
Learning 1138; hashes in `CHANGELOG.md`). **Gotchas kept:** Breeding Groups' `runFormation()` sends only when read; 7 tabs have
no browser test (receipts say "inference"); `dataReadyMessage()` stays hand-built.
S1168-S1172 (Learnings 1133-1137; hashes in `CHANGELOG.md`): `get_html_safe()` waits for a table's rows (S1168), the tutorial's
Ranking Scheme check (S1169), "data ready" for Categorical runs and unreadable uploads (S1170-S1171), `rankCombined()`'s help
example (S1172). **Gotchas kept:** do not redefine `runExampleCode()` (`helper-pageText.R`) or `helper-dataReady.R`'s three
functions; an `AppDriver` started inside the repo `load_all()`s the working tree, so run controls from the scratchpad; compare
app notices at the same time after the click (they close after 10 s); `document.body.innerText` leaves out a hidden tab; a
chunk mutant also fails the nearby check; recipes in S1168's and S1169's receipts.
S1167 (`rankCombined()` exported, the tab's Combined order; Learning 1132; hashes in `CHANGELOG.md`). **Gotchas kept:** `qcPed`'s and
`pedWithGenotypeReport`'s `gu` are 0 (use the tutorial's focal animals); `rankCombined()`'s tutorial demonstration is owed (checklist).
S1166 (the tutorial's Genomic ROH and de-identification parts; A12 finished; Learning 1131; hashes in `CHANGELOG.md`).
**Gotchas kept:** a test holds the tutorial's `minSnp` equal to the guide caption's (`colony-manager-guide.qmd:1097`).
S1165 (the tutorial's breeding-group parts and Potential Parents; Learning 1130; hashes in `CHANGELOG.md`). **Gotchas kept:**
a place's earlier chunks run from `vignettes/` under `withTutorialSeed()`; `qcPedGvReport`'s `gu` is 0 for all 280 animals.
S1164 (the tutorial's Genetic Value parts: Ranking Scheme, Kinship Overrides, Skewness and Kurtosis, the `guIter` pointer;
Learning 1129; hashes in `CHANGELOG.md`). **Gotchas kept:** probe chunks under `pdf(NULL)`, never in `vignettes/`.
S1163 (the opt-in build test that the CRAN package leaves out the manual, `tests/testthat/test_cranTarball.R`; Learning 1128; hashes in
`CHANGELOG.md`). **Gotchas kept:** run it with `NPRC_RUN_BUILD=true`; it builds uncommitted edits too; check's 0/0/0 hides `freshInstalledR()` skips.
S1162 (the three CRAN vignettes checked against 3.0.0, 26 of 27 findings fixed; Learning 1127; hashes in `CHANGELOG.md`).
**Gotchas kept:** run vignette code in `new.env(parent = globalenv())` (data.table); the app's living animals are `isLivingAnimal()`
(332 in the example, not 1,704); `proseParagraphs()` keeps inline R.
S1161 (the 2020 manual out of the CRAN package, kept on the website, `.Rbuildignore:53-57`; Learning 1126; hashes in `CHANGELOG.md`).
**Gotchas kept:** `test_rbuildignore.R` reads patterns, `test_cranTarball.R` the tarball (S1163); `rbuildignoreExcludes()` and
`cranVignettes` are in `tests/testthat/helper-rbuildignore.R`; `pkgdown::init_site()` writes `pkgdown/favicon/` into the repo.
S1160 (the NPRC outreach drafts ready to send; Mark sent A2 to Texas Biomed on 2026-11-12, logged in the plan's §7; Learning 1125;
hashes in `CHANGELOG.md`). **Gotchas kept:** the Working Group email (A) is unreviewed; contacts as of 2026-07-28; Mark's own wording
stays out of the public plan; a Texas Biomed reply on LabKey could give the LabKey items their live server (Mark delayed them S1031).
S1159 (the Diagram legend fill: sex rows open white, every outline vis.js's blue, via `color.background` only; its gotchas are
Learning 1124 (2)-(3); hashes in `CHANGELOG.md`).
S1158 (the `a2interactive.Rmd` pass for the colony overview, `vignettes/a2interactive.Rmd:672-728`; Learning 1123; hashes in
`CHANGELOG.md`). **Gotchas kept:** run `pkgbuild::build()` from the project root (renv on), never from the scratchpad;
chromote's selector screenshot misses on a tall page (Learning 1123).
S1157 (`SESSION_NOTES.md` fits one read: archive links moved to `methodology/archive/SESSION_NOTES-index.md`, alarm
45,000 B; Learning 1122; hashes in `CHANGELOG.md`). **Gotchas kept:** keep this file under 45,000 B at rest (a stub adds
about 400 B); condense by hand, since a trim archives all the history; a later trim's link may move to the index; a gate's
`rm -rf "$X"` on a `mktemp` path is refused (use the scratchpad).
S1151-S1156 (#138 scoped, designed, slices 1-4 built, closed S1156: `makeColonyOverview()`, `drawColonyOverview()`,
`getMaternalLinePedigree()`, the Diagram tab's overview; Mark's D1-D4, D6, D7, D9, D10; Learnings 1116-1121; hashes in
`CHANGELOG.md`). **Gotchas kept:** capture scripts need `if (!wait_for_element(...))`; `open` refuses a `#anchor`
path (use `file://`); `pedigreeOfSize()` has no line of 10+; run `test_wordlist_coverage.R` after
`devtools::document()` (the package spells "gray"); `devtools::check()` builds first, edit only once `Rcmd check` runs;
all-NA expected columns need `NA_character_`; a repeatable click input needs `{priority: 'event'}`; drive the real app
from a scratch copy of `app.R` with renv on and the scratch library first (Learning 1120); a tall viewport, not
`scrollIntoView()`; set `clearFocalAnimals` in `testServer()`.
S1149-S1150 (pedkindraw rulings R14, MIT as nprcgenekeepr, and R15, the clone at `/Users/rmsharp/Development/pedkindraw`; Learnings
1114-1115; hashes in `CHANGELOG.md`). **Gotchas kept:** the methodology checkout is 1 commit ahead of its origin.
S1148 (`tools/cleanroom/runCalibration.R` retired, Mark's pick; Learning 1113; hashes in `CHANGELOG.md`). **Gotchas kept:**
the dashboard's MEDIUM risk is a git-ignored picture folder (deleting `timing/lib/` alone breaks six saved drawing pages).
S1147 (the methodology sync S1032 held back: six files, `close_out_report.py` 1.2.1, the gate line inside `runtime_smoke`;
Learning 1112; hashes in `CHANGELOG.md`). **Gotchas kept:** 3G ends with `close_out_report.py`, which refuses while the
receipt is pending; the ratchet's summary line goes inside `runtime_smoke`, never on a key line of its own.
S1146 (the clean-room speed gain in NEWS: `shrinkPedigree()` five to seven times faster; Learning 1111; hashes in
`CHANGELOG.md`). **Gotchas kept:** quote a short draft inside the question text; `rmarkdown::render()` of `NEWS.Rmd` can
leave `NEWS.html`, delete it.
S1144-S1145 (CRAN's check page for 3.0.0, all 13 flavors OK; linux-arm64 runs the read fix's tests; Learnings 1109-1110, the
skip-scan gotcha in 1110; hashes in `CHANGELOG.md`).
S1143 (roxygen2 8.1.1 adopted for the generated files, guard test `test_roxygenVersion.R`; Learning 1108; hashes in
`CHANGELOG.md`). **Gotchas kept:** `test_wordlist_coverage.R` reads `NEWS.md` and help through `spell_check_package()`,
so run it after the last text commit; a roxygen2 update fails `test_roxygenVersion.R` locally: adopt it in its own commit.
S1142 (`qcStudbook()` and four other exports work loaded but not attached: `nprcgenekeepr::speciesGestation` reads;
Learning 1107; hashes in `CHANGELOG.md`). **Gotchas kept:** a fresh-R block runs only from an install (`test_file(<f>,
package = "nprcgenekeepr", load_package = "installed")`); `tools/pedigreeComparison/versionTiming.R:67` attaches on purpose.
S1141 (3.0.0 against the clean-room code: output identical, `shrinkPedigree()` 5.6-6.7 times faster, kinship and layout the same;
report `docs/research/cleanroom-vs-3.0.0-comparison-2026-11.md`; Learning 1106; hashes in `CHANGELOG.md`). **Gotchas kept:** the
scratch libraries die with the scratchpad (report section 6); a 30,000-animal kinship result is 7 GB, keep it in `VALUES_DIR`.
S1140 (plan Phase 15: the whole-package sweep, 0 files matching a third-party original; Mark's C22-C25, Therneau stays an
author for 3.x.x; Learning 1105; hashes in `CHANGELOG.md`). **Gotchas kept:** `runSweep.R` sweeps `git ls-files`, so commit a
new `.R` file first; never re-run `fetchOriginals.R` at `HEAD`.
S1139 (plan Phases 11 and 14: batch C integrated, `shrinkPedigree()` and `.solveJointQP()` clean-room, Mark cleared nine C4
stretches; Learning 1104; hashes in `CHANGELOG.md`). **Gotchas kept:** a roxygen block sits directly above its function in the
delivered files; never start R inside a scratch copy of the repository (its `.Rprofile` bootstraps renv).
S1138 (plan Phase 12: spec D, `.solveJointQP()`, approved with spec C and exported as batch C; Mark's C18-C21; Learning 1103; hashes
in `CHANGELOG.md`; Mark's container session for C followed, imported S1139). **Gotchas kept:** start diagnostic R at the project
root (renv); the container (OpenBLAS) moves positions up to 1.55e-6 from the Mac's, so cross-machine position checks use C18's 1e-4.
S1137 (plan Phase 9: spec C, `shrinkPedigree()`, approved and exported with D under C14; Mark's C14-C17; Learning 1102; hashes in
`CHANGELOG.md`). **Gotchas kept:** `utils::modifyList()` merges lists recursively (a data frame replaced by a list is merged back).
S1136 (plan Phase 8: batch B integrated, Mark cleared two C4 stretches; Learning 1101; hashes in `CHANGELOG.md`). **Gotchas kept:** in
zsh never `while read ... path` (it is `PATH`); `kinship()`'s twinRelations help says it has no `sex` argument (it has one; not asked).
S1135 (plan Phase 6: spec B approved and exported, Mark's C11-C13; Learning 1100; hashes in `CHANGELOG.md`). **Gotchas kept:** the
`match.arg()` message has curly quotes in a UTF-8 session.
S1133-S1134 (plan Phases 3 and 5: batch A specified, Mark's C9-C10, then integrated; Learnings 1098-1099; hashes in `CHANGELOG.md`). **Gotchas kept:** deliver a
dotted function in a file without the dot; an `.rds` records its R version.
S1132 (plan Phase 2: container, bundle scripts, brief, dry run on Z; Mark's C5-C8; Learning 1097; hashes in `CHANGELOG.md`).
**Gotchas kept:** an inner `# nolint end` closes every range (use `# nolint next:`); lint `git ls-files 'cleanroom/*.R'`, not
`lint_dir("cleanroom")`.
S1131 (plan Phase 1: similarity check, originals fetch, calibration, Mark's C4; Learning 1096; hashes in `CHANGELOG.md`). **Gotchas kept:**
`test_file()` loads helpers only from the test's folder; `getParseText()` needs the whole parse table; never edit a running Rscript.
S1130 (clean-room rewrite plan, Mark's rulings C1-C3; Learning 1095; hashes in `CHANGELOG.md`). **Gotchas kept:** a function's range ends
at its own `}` (roxygen sits between); `git grep -E` ignores `\b` (use `-P`); macOS `grep` has no `-P`.
S1129 (license scoping, Mark's ruling L1 clean-room rewrite, keep MIT; Learning 1094; hashes in `CHANGELOG.md`). **Gotchas kept:** zsh expands
a word starting with `=`; quote it. CRAN tarballs: `src/contrib/kinship2_1.9.6.2.tar.gz` and `Archive/kinship/kinship_1.1.3.tar.gz`.
S1121-S1126, S1128 (the kinship2-like package pedkindraw: plan `docs/planning/standalone-pedigree-package-plan.md`, its Phases 1-4,
rulings R7 and R10-R13; Learnings 1086-1093; scripts in `tools/pedigreeComparison/`; hashes in `CHANGELOG.md`). **Gotchas kept:** time on
`top`'s idle share, not `uptime`; zsh does not split an unquoted `$list` (`bash -c`); a `formals()` entry with no default is an empty symbol;
kinship2 is GPL and nprcgenekeepr MIT (plan section 1.3).
S1118 (the SR3 block pinning open `BACKLOG.md` titles retired, with the tutorial pin item; Learning 1083; hashes in `CHANGELOG.md`). **Gotchas kept:**
SR3's other block (`test_docsAuditSixRulings.R:63`) still requires "the documentation audit is finished" in the papers item; offer retiring it when that item finishes.
S1117 (the browser and Quarto tests skip when the tool is missing; Learning 1082; hashes in `CHANGELOG.md`). **Gotchas kept:** use `skip_outcome()`,
not `expect_no_condition(class = "skip")`; run mutants each in a fresh process; a `pkg::fn()` call in a test file is an R CMD check dependency;
container: `git archive HEAD` into `/root/<dir>`, `docker cp`, `RENV_CONFIG_AUTOLOADER_ENABLED=false Rscript --vanilla`; no quarto, no Chrome.
S1116 (the two 2026-05-30 audits moved to `docs/audits/`; Learning 1081; hashes in `CHANGELOG.md`). **Gotchas kept:** `methodology/ROADMAP.md:38` points to a PED_GV
`BACKLOG.md` item that no longer exists; dated records keep the old root names.
S1115 (the 53 tests guarding only the finished 3.0.0 notes retired; Learning 1080; hashes in `CHANGELOG.md`). **Gotchas kept:** a test may name `NEWS.Rmd` or `NEWS.md` only in the three files of `notesFilesAllowed`;
`PROJECT_LEARNINGS.md` is 3.58 MB and 143 tracked files name it.
S1114 (CRAN plan Phase 10 DONE except the check page; Learning 1079; hashes in `CHANGELOG.md`). **Gotchas kept:** the contributor guide's guard skips on CI, so only a full local run reads it;
any release's tag build removes what came after the tag, so dispatch `pkgdown.yaml` from `master` after it; `README.md`'s date is UTC; `CITATION.cff` stays 3.0.0 on purpose.
S1113 (journal papers scoped; Learning 1078; hashes in `CHANGELOG.md`). **Gotchas kept:** four Wiley journals, *BMC Bioinformatics* and 2026 *JAALAS* rules are unread: a person has to look; read CRAN's page, not `crandb.r-pkg.org`;
use evidence is unknown, so give no submission date.
S1112 (NPRC outreach plan text moved to 3.0.0; Learning 1077; hashes in `CHANGELOG.md`). **Gotchas kept:** "fine for now" on the drafts is not the plan's Phase 2 sign-off;
contact list as of 2026-07-28.
S1111 (`renv::restore()` from an empty cache; Learning 1076; hashes in `CHANGELOG.md`). **Gotchas kept:** measured on this Mac only; `renv::upgrade()` writes an `activate.R` checksum a bootstrap rewrites, so run the real restore after any renv change;
moving the date is in `CLAUDE.md`; a new R minor will probably need a refresh (unmeasured); `openxlsx` 4.2.8.1 in the personal library is a fresh build, the original copies moved aside.
S1110 (the contributor guide; Learning 1075; hashes in `CHANGELOG.md`). **Gotchas kept:** CI does not run its guard until plan Phase 10 moves it; Mark's RStudio may rewrite `renv` files, so stage by name; one browser run gave 2 untraced errors, the rerun none.
S1109 (the `read.csv()` bug report, `docs/audits/READ_CSV_ARM64_R_BUG_REPORT_2026-10-31.md`; Learning 1074; hashes in `CHANGELOG.md`). **Gotchas kept:** Bugzilla `quicksearch` needs a leading `ALL`; an x86-64 emulated source build
needs `ubuntu:24.04`; `ubuntu` images need `tzdata` and `LC_ALL=C.UTF-8`.
S1108 (`BACKLOG.md` compression pass, 239 to 185 lines; Learning 1073; hashes in `CHANGELOG.md`). **Gotchas kept:** delayed items stay off the numbered picker though their text was cut.
S1107 (`CHANGELOG.md` entries limited to 1,000 B, gate `changelog_entries_over_limit`, `tools/changelog_entry_limit.py`; Learning 1072; hashes in `CHANGELOG.md`). **Gotchas kept:** fuller detail goes in the receipt; receipts cite 12 gates;
its 18 tests are in `tools/`, because `tests/` is frozen, so no CI runs them.
S1103-S1105 (CRAN plan Phases 7-8; Learnings 1068-1070; hashes in `CHANGELOG.md`). **Gotchas kept:** an upload gives no receipt;
`slowTestFiles.txt`'s header says 79 where a trace finds 80; V8 recipe: plan dragons 10-11 (container `ngk-arm64-s1093`, stopped).
S1102 (CRAN plan Phase 6 DONE; Learning 1067; hashes in `CHANGELOG.md`). **Gotchas kept:** `runGeneKeepR(port = <p>, launch.browser = FALSE)`, `options()` do nothing; `README.md:8` shows the install's UTC build date.
S1099-S1101 (CRAN plan Phase 5; Learnings 1065-1066; hashes in `CHANGELOG.md`). **Gotchas kept:** an audit stays on the named class; grep every NEWS
reader first; "Large files detected" is a false alarm (it reads a top-10 rank).
S1098 (CRAN plan Phase 4 DONE; Learning 1064; hashes in `CHANGELOG.md`): `shinyBS` in Imports, the app failed to start without it, in 2.0.0 too; a check with
Suggests absent reads `Status: OK`. **Gotchas kept:** R's own library holds 16 of the 17 Suggests, so hide it (plan Phase 4 DONE paragraph, dragon 9); testthat skips a
test on a missing package; `dplyr` stays in Suggests for `test_makeRelationsClasses.R:4`, `kableExtra` for the vignettes.
S1097 (CRAN plan Phase 3 DONE; D1 = A and the owner's other rulings; Learning 1063; hashes in `CHANGELOG.md`): the DOI, `cran/archive/`, two
examples that run, `test_cranHygiene.R`, `helper-rbuildignore.R`. **Gotchas kept:** run `run_examples()` after a check or delete its
`Rplots.pdf`; `manText()` holds a `\doi{}` twice; `test_perfHarness.R` still reads `.Rbuildignore` itself.
S1096 (CRAN plan Phase 2 DONE by owner ruling on 520 s; Learning 1062; hashes in `CHANGELOG.md`): Matrix and ggplot2 load on
first use, so R's `cleanEx()` no longer sweeps them before each example. **Gotchas kept:** fetch win-builder's `examples_and_tests/`
and compare CPU, not the total; `load_all()` loads every Imports package, so `test_packageLoadLight.R`'s fresh-R block runs only from
an install; R code reading a sparse Matrix names `Matrix::`; shell env vars go before `Rscript`.
S1094-S1095 (CRAN plan Phase 2; Learnings 1060-1061; hashes in `CHANGELOG.md`): examples and tests 652 to 564 s on win-builder.
**Gotchas kept:** trace exports with `loadNamespace()`, `trace()`, then `library()`; a new test file runs on CRAN until
`slowTestFiles.txt` names it; tell win-builder results apart by failing lines and test totals.
S1091-S1093 (the CRAN 3.0.0 plan, `docs/planning/cran-3.0.0-submission-plan.md`, and its Phases 1-2; Learnings 1057-1059; hashes in
`CHANGELOG.md`): package reads go through `readWithFinalNewline()` (R's `readtablehead()` misreads a quoted last value on
linux-arm64); a CRAN check skips the files `slowTestFiles.txt` names. **Gotchas kept:** time CRAN mode with `env_vars = c(NOT_CRAN =
"false")` and read `00check.log`'s `Status:`; a same-named win-builder upload is refused until the queued one is processed.
S1089-S1090 (Learnings 1055-1056; hashes in `CHANGELOG.md`): the red `test-coverage.yaml` run fixed in the tests
(`rSourceAvailable()`, `tests/testthat/helper-rSource.R`); `BACKLOG.md` 234 to 208 lines and a #138 item. **Gotchas kept:** covr's
layout: `R CMD INSTALL --no-docs --install-tests --library=<scratch> .`, then outside the repo `test_file(<f>, package =
"nprcgenekeepr", load_package = "installed")`.
S1048, S1088: `methodology/CHANGELOG.md` trims (Learnings 1014, 1054; S1088 `--force` after `SRF_RED` 1.0038). **Gotchas kept:**
`--cut <date>` (two shell words) keeps records dated after it; the DONE entry goes above the trimmer's own entry; `SRF_RED`
fires once the file regrows past 201,025 B, so put `--force` in the picker.
S1085-S1087 (Learnings 1051-1053; hashes and file lines in `CHANGELOG.md`): the tutorial's twin-kinship section and
`plotSnapshotTrends(ncol = 3L)`; Build Earlier Snapshots' messages for dates already built or failed. **Gotchas kept:** render the
tutorial with `knit_root_dir` in `vignettes/`; a `DT::renderDT()` output in `testServer()` holds no rows; a picture of uncommitted
code needs a scratch install.
S1081-S1084 (Learnings 1047-1050; hashes and file lines in `CHANGELOG.md`): ids read as text where five functions start
(`R/toCharacter.R`, `findOffspring()`); Realized Relatedness lists only parent-offspring and sibling pairs (13-18 s to 0.6 s); Mate Pair
builds only male-female pairs (9.5 s to 0.1 s). **Gotchas kept:** a pre-fix swap under `load_all()` replaces both `asNamespace()` and
`package:nprcgenekeepr`; a long-form subset keeps cell-position row names; give `saveRDS()`/`Rprofmem()` absolute paths.
S1077-S1080 (Learnings 1043-1046; condensed S1096, hashes and file lines in `CHANGELOG.md`): Summary Statistics builds the
relationship table inside each download (S1080); the `reportGV` gate times the middle of 5 runs (S1078); Rectilinear edge buttons stay
above the over-limit message (S1077). **Gotchas kept:** the tie order is pinned only by `groupAddAssignReference()`
(`helper-perfReference.R:672`); a probe before a timed call moves it.
S1072-S1076 (Learnings 1038-1042; condensed S1079 and S1096, hashes and file lines in `CHANGELOG.md`): pixel tests run twice,
default and CPU drawing (S1076); founder contributions, the first Diagram layout, the penalty table and harem set-ups built once
(S1072-S1075). **Gotchas kept:** `test_file(desc =)` cannot select a generated test; the harness peak cannot rank two designs (count
copies with `Rprofmem`); a scratch git worktree has no renv library; on OpenBLAS the block check fails and the whole product runs.
S1068-S1071 (evaluations 9/10, self 7-8/10; Learnings 1034-1037; condensed S1078, hashes in `CHANGELOG.md`): S1071, the shipped example
snapshot history holds values the package makes (`neGD` = `1 - 1/(2*fg)`, GU x100, kurtosis -3; `validatedSnapshotHistory()` in
`tests/testthat/helper-snapshotHistory.R`); S1070, one text on reading the Genetic-Health trend (`inst/extdata/ui_guidance/snapshot_trends.html`,
`R/modSnapshotTrends.R:95-109`, `helpBoxStyle`); S1069, the Build Earlier Snapshots box names `reconstructedLiving` and its `membershipRule`
column (`R/modSnapshotTrends.R:69-72`); S1068, two empty `@inheritParams` deleted, guard `test_roxygenInheritParams.R`. **Gotchas kept:**
never cut an inventory grep with a per-file `head`; the guide chunk reads the installed package (scratch install on `R_LIBS`); a panel
added to `trendDefaultMetrics` fails `test_snapshotTrendsGuidance.R` until the page explains it; a `.well` element picture: an id by `app$get_js()`, then
`app$get_screenshot(file, selector = "#<id>")`; roxygen2 is not on CI's test machines.
S1066: Phase 11 of the campaign, consolidation (no code; the campaign is complete): `docs/audits/PERF_CAMPAIGN_REPORT_2026-10-26.md`, 20
scenarios x 3 at `c4fb07453` against Phase 0 (the example's analysis 3.28 to 0.23 s, 1,000 trials 23.04 to 5.54 s, the app's upload + QC
696.6 to 516.0 MB); NEWS "Speed and Memory"; gates `reportGV` 0.3 s, relationships 0.1 s, backfill 1.3 s; `helper-perfReference.R` kept, D2
plain R; four leftovers filed (`BACKLOG.md:270`, `:280`, `:287`, `:294`). (Learning 1032) **Gotchas kept:** at load 8 to 22 the harness reads up to 10% slow; old code runs from `git worktree add --detach
<scratch>/pre <sha>` with today's `tools/perf/` copied in.
S1062-S1065 (the performance campaign's Phases 8-10; Learnings 1028-1031; hashes in `CHANGELOG.md`): the app's memory design; the tabs ask `kinshipFor(ids)`
(`R/kinshipForAnimals.R`) and `kinshipFromSources()`; Build Earlier Snapshots 9.42 to 1.08 s. **Gotchas kept:** a fresh-process time and a warm in-process time differ
by about 0.4 s; `testServer()` draws every output on a flush; grep for `deparse(<fn>)` checks before moving code; take app-session runs only while nothing edits `R/`; a
scratch `app.R` with `load_all()` and `trace(where = asNamespace("nprcgenekeepr"))` logs every `kinship()` call and its caller; Mate Pair's "All alive" is `is.na(exit)`
(1,704 example animals), not `isLivingAnimal()` (332).
S1056-S1061 (Learnings 1022-1027; hashes in `CHANGELOG.md`): the red `windows-latest` leg (S1061); the diagram's solver on `quadprog::solve.QP.compact()` (S1060);
kinship memory (S1059); founder statistics once per `reportGV()` (S1058); ruling D7 (S1057); groups filled from a candidates x groups table (S1056). **Gotchas kept:**
`test_file(env = e)` finds a stand-in put in `e` before base's; `gh api --allow-escape-sequences repos/rmsharp/nprcgenekeepr/actions/jobs/<id>/logs` serves a finished
job's log before the run ends; pin the RNG kinds in seeded test inputs; measure a budget with the test's own procedure (one unmeasured run, then the median of 3); run
nothing else while `quality_ratchet.py --run` times gates; probe each argument with NULL, a list, a data frame, numbers, text, logical, a factor and a Date before RED.
S1050-S1055 (the campaign's plan, rulings and Phases 0-3; Learnings 1016-1021; hashes in `CHANGELOG.md`): the plan
(`docs/planning/performance-memory-campaign-plan.md`); the harness (`Rscript tools/perf/run.R <scenario>` prints `SECONDS=` and `PEAK_MB=`); genome uniqueness, the gene
drop and the relationship table made fast. **Gotchas kept:** frozen copies live in `helper-perfReference.R` and shared inputs in `helper-perfCampaign.R`; budget tests
need `NPRC_RUN_PERF=true`; `lint_package()` never reads `tools/`; R 4.6's `gc()` has a "limit (Mb)" column (find "max used" by name); `test_file()` changes the working
directory; to find the tests an edit can reach, drop `#` lines from `git grep -n '<file>' -- tests/testthat` and open each hit.
S1049: the trend chart drops a blank metric value quietly (Learning 1015). **Gotchas kept:** wrap the whole `testServer()` call to
catch a warning raised while a plot renders; a "draws quietly" test must draw (`plotGrob()`).
S1040-S1045 (Learnings 1006-1011; hashes in `CHANGELOG.md`): #170 Slice 4 and closed, #36 closed, the tutorial's snapshot section and inventory, the trend chart's footnote and layout (`trendPlotLayout()`).
**Gotchas kept:** re-measure the layout constants (115, 150, 130, 80) for a longer title or another legend; `testServer()`'s
client data is a fixed 600-px box (real windows: `test-e2e-snapshot-trends-module.R:177`); run `devtools::document()` after any roxygen
edit and read `git status`; build `ggplotGrob()` on `pdf(NULL)`; grid has no `"px"` unit; a `\b` name search misses `__name__` markup;
render the tutorial without byproducts in `vignettes/`; the owner declined an age-pyramid guard test;
NEWS.md writes `\#170`.
S1036-S1039, the colony-snapshot backfill, #170, design and Slices 1-3 (Learnings 1002-1005; hashes in `CHANGELOG.md`; design `docs/planning/retrospective-snapshot-backfill-plan.md`; `R/backfillColonySnapshots.R`). **Gotchas kept:** the backfill needs
`processedPedigree`, never `analysisPedigree`; read the jmac file with `na.strings = c("", "NA")` and `qcStudbook(minSireAge = 0, minDamAge = 0)`; filter generated stand-ins with
`isGeneratedUnknownId(id, ped = ped)` before any data-quality share; record notices with `local_mocked_bindings(showNotification = ..., .package = "nprcgenekeepr", .env = parent.frame())`
(`testServer()` lets no observer error escape); `guIter`/`guThresh` follow `dates = NULL` with a `nolint` each (a test pins the signature); `AppDriver$get_screenshot()` refuses an existing
file; the cost line's 4 s per 1,000 iterations is unmeasured above 3,694 rows.
S1035: the three long guides moved to `rmarkdown::html_vignette` with `df_print: kable` (tarball -749,008 B; gate `test_vignetteLightTemplate.R`;
Learning 1001; hashes in `CHANGELOG.md`). **Gotchas kept:** the light template draws figures 3 x 3 in (set `fig_width`/`fig_height`); `df_print: paged`
draws nothing under it; pkgdown ignores a vignette's YAML format; `wc -c`, not `stat -f%z`.
S1033-S1034 (hashes in `CHANGELOG.md`; Learnings 999-1000): the ten red archive-proof scripts re-derived, none a loss, and the owner ruled "leave them"
(`docs/audits/SHARD_VERIFY_REVERIFY_2026-10-22.md`). **Gotchas kept:** a pick on a decision item is the item, not the ruling; zsh: `printf -- '---\n'`, never `echo "==="`.
S1032: methodology sync, 7 of 10 files (the other three synced S1147; Learning 998). **Gotchas kept:** restore a held-back file with `git checkout -- <file>` before the sync commit; the trimmer dry run needs two trimmable records.
S1031: `methodology/HANDOFFS.md` trimmed 207,726 to 28,615 B (`--force` after `SRF_RED`; Learning 997). **Gotchas kept:** the plain trim run is refused while the regrowth exceeds the last trim's drop; `--force` without `--write` is a
free preview; trim only with the claim in git and commit the trim alone; the trimmer adds a `## 2026-10` heading and its own entry at the top of `CHANGELOG.md`, so the DONE entry goes
above it; the ratchet gate builds from `git archive HEAD` and its results file is gitignored.
S1030 (`drawPedigreeDiagram()` exported, the app's render one call to it; Learning 996; condensed S1125, hashes in `CHANGELOG.md`). **Gotchas kept:** an
E2E-tier file calls exports as `nprcgenekeepr::f()`; `visExport()` keeps ".png" in `x$export$name`; a saved widget page is 960 px wide.
S1028-S1029 (strict TDD; Learnings 994-995; condensed S1108, hashes in `CHANGELOG.md`): S1029, the Diagram tab draws up to four affected conditions per animal (`R/affectedConditions.R`); S1028, a slash through
an animal whose `status` reads DECEASED and no other (`R/deceasedSlash.R:28`). **Gotchas kept:** QC rewrites a header first (`affected_2` is `affected2`) and turns sex `H`, `X` and `O` into `U`; a pixel test of a painted
shape needs a probe outside the outline and one on each boundary; a harness must print `ANCHOR PROBLEM` and stop; the app's own script paints sections and slash, so `visNetwork()` alone draws neither; a legend row takes
2 x size + 25 world units, and the legend is `HTMLWidgets.find(...).legend`; `getImageData` off the canvas is black.
S1026-S1027 (the last docs-audit rulings and loose ends; Learnings 992-993; condensed S1125, hashes in `CHANGELOG.md`). **Gotchas kept:** grep the tests for
a BACKLOG block's phrases before removing it; live comments still cite removed BACKLOG lines (`R/reportGV.R:298`), dated records by ruling.
S1020-S1025 (strict TDD; Learnings 986-991; hashes in `CHANGELOG.md`): help and example lines, NEWS grouping, archive-pointer links, Cross-Center merge columns, `NA` column names, Changed Columns tab. **Gotchas kept:** scan the whole class before scoping (the backlog's
counts were short); a dry-run trim is refused (`P1_UNDOCUMENTED`) while a commit is newer than the `CHANGELOG.md` frontier (use a scratch worktree after one throwaway commit), `--cut`
needs a date inside the file's records, and the `SESSION_NOTES.md` dry run says `SRF_UNDEFINED` although 23 shards exist (not investigated); a new `test-e2e-*.R` file needs a line in
`.github/workflows/shinytest2.yaml` `groups`; `test_dir(filter=)` matches the name without `test-` or `test_`; a hidden Shiny tab's download link has `href=""`; `rbind()` drops zero-row
pieces; `withCallingHandlers()` goes inside `tryCatch()`; re-knit NEWS with `Rscript -e 'rmarkdown::render("NEWS.Rmd", quiet = TRUE)'` and compare head and tail with HEAD;
`quality_ratchet.py --run` overwrites the results file, so compare the last receipt's hash first.
S1015-S1019 (hashes in `CHANGELOG.md`): Export Current Group, the `windows-latest` leg, the guide's groups sentence, 13 small wrong statements, `helper-inputTabUpload.R`.
**Gotchas kept:** the Read tool cuts this file at 25,000 tokens (about 45,350 B: S1156, S1157), so condense before adding; a workflow
"success" does not name its legs (`gh run view <id> --json jobs`); only a picture and `innerText` say what a page shows; a mutant run edits `R/` in place, so confirm with `git diff`; never quote a
misspelling in NEWS or help (`test_wordlist_coverage.R`); a backlog "same shape" claim is a guess until each copy's return and callers are read (Learning 981).
S1012-S1014, the config-file reader (strict TDD; self 8/10): `readConfigLines()` (`R/readConfigLines.R:16`) is the one reader, `getParamDef()` reads a setting in another case, and the owner took option A
(`docs/audits/CONFIG_FILE_FORMAT_DECISION_2026-10-18.md`), built as `scanConfigTerms()` (`R/getTokenList.R:64`). **Gotchas kept:** run `devtools::document()` after any data rebuild;
config tests put a file under `HOME` (`tests/testthat/test_getSiteInfo.R:98`); install candidate packages into a scratch library, never renv.
S989-S1011 (strict TDD where code changed; evaluations 8-9/10, self 7-8/10; condensed S1050, hashes and file lines in `CHANGELOG.md` and `HANDOFFS.md`): a male is placed only as a
known adult male under a sex ratio (S1008); the red `shinytest2` run, `req()` FALSE when every allele is `NA` (`R/modMarkerGenetics.R:849,855`, S1009-S1010); the Cross-Center check flags a
reused id (S1011); the `CHANGELOG.md` trim to 34,299 B (S1001); no "character(0)" pop-up titles (S1002); slice 6e rulings (S1003-S1004); Excel uploads of overrides and history (S1005); Mate
Pair pairs only males with females (S1006); `convertFromCenter()` reads whole values (S1007); plain sentences for groups holding animals outside the pedigree (S993, S995-S996); twin pairs
after a focal trim (S997); genotype-file notes (S998-S999); "Unused animals" (S1000); wording fixes (S989-S994). **Gotchas kept:** measure each named case of a ruled fix before RED; `req(x)`
stops for a length-0 value; pass `--cut <day before today>` to the trimmer when today's records stay live; `writeTestXlsx()` (`tests/testthat/helper-excelFixtures.R`) builds a workbook;
`R/*.R` may not hold a bare "M" or "F" (`test_sexCodes.R`); `kinship()` and the layout builder stop on a twin pair with an animal they do not hold; a
mutant of an observer's read destroys the `testServer` session; read the picture, not `textContent`; `test_moduleContract.R` pins each module's returned names; name an item `\code{}` in
help or the spelling test flags it; commit a phase's edit before a mutation run and restore from saved text, never `git checkout` (Learning 961), and a "revert to `HEAD`" mutant is a no-op
after GREEN; `.help-block` color is forced gray;
`withDiversityApp()` (`tests/testthat/test_appServer_server.R:761`) wraps the whole `testServer()` call.

S947-S988 (hashes, scores and file lines in `CHANGELOG.md` and `HANDOFFS.md`, condensed S1042; strict TDD where code changed, evaluations 8-9/10, self 7-8/10): drift gates for
the guide's export tables and Breeding Groups wording; the owner's origin and funding sentences everywhere (`test_originFundingWording.R`); 21 guide pictures retaken (S956);
the seven old-style `panel panel-*` boxes stay plain by ruling (S957); the Breeding Groups last box is "Unused animals" (S961-S962); no guide picture is taken with a pop-up on
screen (S963); `HANDOFFS.md` and `CHANGELOG.md` are under the context-budget check (`test_contextBudgetLedgers.R`, S965); docs-audit part 2 re-checks and rulings (S966-S968,
S976, S986); the Genetic Value tab lost two do-nothing check boxes (S969); the Breeding Groups Source box offers "My own list" (S970, S973); one-file pedigree genotypes
(S971-S974, the `a2interactive.Rmd` subsection "Using known genotypes"); founder genome equivalents from the pedigree alone (S975, `R/reportGV.R:294-318`); marker genetics
blanks, the F_ROH notice and locus metadata (S977-S979); the jmac example's two impossible sire cells blanked and an exit-before-birth warning (S980-S982); harem groups
(S983-S985); every invalid date listed by row and every rename counted (S987-S988).
**Gotchas kept (S947-S988):** the claim commit needs its own `CHANGELOG.md` entry before a trim `--write` (Learning 545); each `quality_ratchet.py --run` prints a new results
hash, so cite the last run only; the trimmer neither stages nor commits; a new receipt goes directly above the newest one; a real-app or E2E run loads the INSTALLED package and
the renv copy is stale: `R CMD INSTALL --no-docs --library=<scratch> .` with `R_LIBS=<scratch>:<renv libs>`, `RENV_CONFIG_AUTOLOADER_ENABLED=false`, `NOT_CRAN=true`; a mutation
of `R/` code needs `pkgload::load_all()` after it and must change what the tests read; `qcStudbook(reportErrors = TRUE)`
returns `NULL` when nothing is reported; under `testServer()` collect warnings with `withCallingHandlers()` and an unset input is `NULL`; `ped$exit` partial-matches `exitDate`
(read with `[[ ]]`); the wall-clock benchmark blocks (`test_markerKinship.R:177`, `test_markerParentageLikelihood.R:647`) fail under desktop load, so read `uptime` first; `sips
-c` does not crop, use Pillow (`python3 -I`); put R code with `\s` in a script file; start every Bash command with an absolute `cd`; sweep with `git grep`, never `grep -r` (it
walks `docs/archive/` and five `.claude/worktrees/` copies); never `git add -A` (the studbook stays untracked) and never `git stash` here.

### Sessions 911-946 (condensed S911 to S1030; full record in `CHANGELOG.md`, `HANDOFFS.md` and the lossless shards)
S911-S946 (decisions and small internal builds, strict TDD where code changed; evaluations 8-9/10, self 7-8/10; each
session's record and hashes in `CHANGELOG.md`, condensed further S1158). NEW-24's print method stays open on issue #123
(the owner closes it).
**Gotchas kept:** after writing a claim receipt run `test_handoffsReceiptPlacement.R`; take `wc -c` after the last edit; preview a fix by patching the loaded namespace (`unlockBinding` + `assign` on
`asNamespace(...)`); do not change `kinship()`'s `1L:max(pdepth)` loop to `seq_len()` (founders-only input runs at depth 0); probe with `qcPed` or `examplePedigree`, never `smallPed`; a
wrap-and-compare check can say "identical" when both runs failed the same way; the full suite and `devtools::check()` run one at a time; a legend row cannot just be appended (the legend rescales and
the Export button covers the last row); tests here match serialized JSON text, never jsonlite; `vignettes/a3manual.md` is a stale copy (edit the components); `expect_error(f(...))` with no message
passes while `f` does not exist; `mockery::stub()` replaces a function only in the scope of the test that calls it; the `test-e2e-*` files are opt-in; wrap a never-stops probe in `setTimeLimit(elapsed
= 5, transient = TRUE)`; `list_connected_browsers` before offering a browser option; one Chrome session at a time; `testServer()` closes on an observer error, not an output error, and an undefined
output errors; kill by PID (`pkill -f` takes a regex); read `ps`, `sample <pid> 3` and `app$get_logs()` before tuning waits; a scratch `app.R` outside the repo shows the app's real arguments; a window
picture needs `selector = "viewport"`; run the capture scripts as `NPRC_SHOT_DIR=<scratch> NOT_CRAN=true Rscript vignettes/articles/<script>.R` and restore the 900 px window after a taller shot; put
animal IDs in code backticks in `.qmd` text; the `status` column is optional (Learning 905); `isBreedingAgeFemale()` gives `NA`, not `FALSE`, for an uncounted female with no age;
`makeExamplePedigreeFile()` and `ExamplePedigree.csv` differ (column case).
**Carried:** `reportGV(smallPed)` unfiled (3 of 3 calls fail in `geneDrop()`); hover text on the dashed link (not built); the D2 dogleg observation from S910 (untested); the
seventh-label scan test (unfiled); `rhub` is in neither `renv.lock` nor `DESCRIPTION`.

### Sessions 873-910 (condensed S911 to S1051; full record in `CHANGELOG.md` and `HANDOFFS.md`)
S873-S910: `sexCodes`, `getPotentialParents()` helpers, PED_GV builds, the red-CI diagnosis (`docs/audits/`), `HANDOFFS.md`
trims, no push-only sessions (S905), `paths-ignore` (S899), Candidate C closed (S910). Evaluations 8-9/10, self 8/10.
**Gotchas kept:** push by SHA (`git push origin <sha>:master`) when a claim commit sits on top; `gh run list --commit` needs the full SHA, and a "no run" result needs a wait and a control query; date
ledger entries by local time (`date`); `gh issue view --comments` fails here (use `gh api repos/<repo>/issues/<n>/comments`); `gh run view --log-failed` omits test-coverage's testthat output (use
`--log`); macOS `sed -i` needs an extension argument (edit scratch files with Python); an `Edit` whose `old_string` ends mid-line leaves a ragged line; edit
`BACKLOG.md` by script with asserted anchors; re-run a stored count before a ruling; the trimmer writes its own ledger entry and never commits (stage the ledger, shard and `.verify.sh` together); to
run a test file on another fixture define `read.csv()` in the `env` given to `test_file()`; the QC'd rhesus copy has `sex` a factor, `birth` a `Date`, plus `recordStatus` and `placeholder`; a
delegation test needs a stub whose answer differs from the real rule; diagram rows are 150 apart in `y`; never regenerate `gpp_pinned_*.rds` from post-split code; `sexCodes["male"]` is named and
breaks `identical()`; `reportErrors` is the app's QC contract (never change one function's return alone); the context-budget hook is in `.git/hooks`.
