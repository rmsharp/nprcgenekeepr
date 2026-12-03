# Backlog

*Open, actionable work only. Completed history → `CHANGELOG.md`; feature inventory &
future plans → `ROADMAP.md`. (Methodology file model — see `SESSION_RUNNER.md` Phase 0.)*

## Up Next

*N1-N3 are the nprcgenekeepr sessions of pedkindraw's plan
(`/Users/rmsharp/Development/pedkindraw/docs/planning/gaps-and-shared-code-plan.md` §3.4, §5.2; rulings R98-R101),
which Mark starts here; from S1189 they come first (Mark, 2026-11-18). N1 DONE S1189, N2 DONE S1190 (`CHANGELOG.md`).*

- [ ] **N3: nprcgenekeepr imports pedkindraw** (BLOCKED -- on CRAN accepting pedkindraw; Effort M, 2 sessions, a
      guess; R98, R100) -- `Imports: pedkindraw`, the 22 shared exports re-exported, the 82 copied definitions and 43
      copied test files deleted (its 7 internals and `addIdRecords()` kept), NEWS for its users. Also retire
      `tests/testthat/test_pedkindrawNamedCalls.R` (S1190's guard) and update `test_getParentsOffspringHelp.R:85-95`,
      which pins nprcgenekeepr's ids-first order. Decide whether `tests/testthat/helper-live-render-positions.R` goes
      too: pedkindraw copied it whole, its one test user here is the copied `test_positionMatingUnitForest.R`, and
      `test_helper_live_render_positions_noChrome.R`, `_teardown.R` and `_timeout.R` test the helper itself. If it
      stays, port pedkindraw's `.closeChrome()`: the close at `:126` can print "Unhandled promise error: Chromote:
      timed out waiting for response to command Browser.close" after the tests run in RStudio (pedkindraw S105,
      R177); `_teardown.R:75` requires today's `chromeParent$close()` call.

- [ ] **Tests that call mockery error where it is not installed** (READY, Effort S; pedkindraw S95, R167; counted
      here S1193) -- `tests/testthat/test_isAddedRecord.R`'s five tests that use mockery (`:113`, `:129`, `:143`,
      `:158`, `:175`) have no `skip_if_not_installed("mockery")`, so off CRAN without mockery they error instead of
      skipping (testthat 3.3.2 turns a missing package into a skip only on CRAN); pedkindraw's copy guards its three.
      N3 does not settle it: nprcgenekeepr keeps its own `isAddedRecord()` (R100), so this file stays. Same class,
      not read test by test: `test_getKinshipWithMaleStatus.R`, `test_isBreedingAgeFemale.R`, `test_notifyProgress.R`,
      `test_qcStudbook.R`, `test_simulateKinship.R` and `helper-walkPedigree.R` call `mockery::` with no such check.

- [ ] **The timing runners record each run's end as its `started` time** (READY, Effort S; pedkindraw S80-S81, R156;
      checked here S1193) -- `tools/pedigreeComparison/runTiming.R:79`, `runDrawingTiming.R:129` and
      `runVersionTiming.R:93` build a run's row after the run returns, so `started` in `results/timingRuns.csv`,
      `results/drawingTimingRuns.csv` and `results/version/versionRuns.csv` is each run's end, and the window that
      `summarizeTiming.R:86-87` and `summarizeDrawingTiming.R:110-111` print begins at the first run's end. The idle
      share is read before the launch, so it is right. pedkindraw's copy records the launch time (its
      `tools/timing/timingHarness.R`, `launched`). N3 does not touch these tools; it matters when a study is run again.

- [ ] **Earlier-snapshots follow-up after #170: build cost on a larger colony** (BLOCKED --
      needs a studbook above 3,694 rows from the owner, Effort S; #170 is closed and its other
      follow-ups shipped S1042, S1049, S1085 and S1086, see `CHANGELOG.md`) -- the cost line's
      quarter of a second a date per 1,000 iterations (`describeBackfillCost()`,
      `R/modSnapshotTrends.R`; S1065) is measured on the 2,590-animal jmac studbook (53 dates,
      12.6 s) and the 3,694-row example (49 dates, 9.4 s), so a bigger colony is unmeasured.
      Design: `docs/planning/retrospective-snapshot-backfill-plan.md` sections 5.3-5.4.

- [ ] **Act on the LabKey integration research recommendations** (BLOCKED -- remainder
      needs a live LabKey server to test/observe, Effort M) — research pass DONE
      (`docs/research/labkey-integration-options-2026-06-19.md`, S143); Recs #1-#5 all DONE,
      S144-S152 (S155 added richer file-read errors), see `CHANGELOG.md`. The live
      ONPRC/SNPRC server version (doc §8.1) is still unobserved. **Still deferred:** a
      non-LabKey other-EHR provider on the same seam; server-side filtering / `executeSql` /
      consuming the centers' `study.Pedigree`/`ehr.kinship` (the research doc defers this until
      pull size is measured and per-center query availability/permissions are confirmed; it needs
      a live LabKey server to test/observe, and a naive focal-id server filter is incompatible
      with the client-side connected-component walk).

- [ ] **Work with LabKey (Josh Eckels) to update the LabKey integration** (owner-requested
      2026-09-26; BLOCKED -- needs the owner to make contact, and the deferred technical work also
      needs a live LabKey server; Effort M, not a coding task until scoped) -- companion to
      "Act on the LabKey integration research recommendations" above, which records what is DONE
      (Recs #1-#5), what is unobserved (the live ONPRC/SNPRC server version) and what was
      deferred pending per-center confirmation (server-side filtering / `executeSql`, consuming
      the centers' `study.Pedigree` / `ehr.kinship` queries, a non-LabKey EHR provider). Nothing
      in this repository records any contact with LabKey yet. **Suggested first step (the
      owner's):** talk with Josh Eckels about the current LabKey API and `Rlabkey` direction and
      what he would change or add on the LabKey side, using the deferred questions from that item
      as the agenda; then decide which package changes follow and file each as its own item.
      Research base: `docs/research/labkey-integration-options-2026-06-19.md`.

- [ ] **Build a kinship2-similar standalone pedigree package from this repository's code**
      (RECURRING -- a standing rule until the switch, Effort S; the package's own work is carried in `rmsharp/pedkindraw`
      from 2026-11-11, Mark's direction, and its open work goes to that repository's `methodology/BACKLOG.md`)
      -- purpose (Mark, S742): a standalone near-equivalent of kinship2 carrying this package's drawing,
      annotation and interactivity; nprcgenekeepr may use it later, not the primary goal. Phases 1-4 ran here
      (S1121-S1128); Phase 5 and Phase 6a ran in the clone at `/Users/rmsharp/Development/pedkindraw` (its
      S1-S3). The plan (`docs/planning/standalone-pedigree-package-plan.md`, rulings R1-R15 and C2), the contract
      and the comparison studies stay here, frozen; pedkindraw copies them and keeps its own copies up to date
      (its `docs/planning/planning-handover-plan.md`). **The rule here until the switch** (R101, pedkindraw's
      `docs/planning/gaps-and-shared-code-plan.md` section 6): a change to any of the 91 functions pedkindraw
      copied (its `tools/compareWithNprcgenekeepr.R` lists them) starts in pedkindraw; nprcgenekeepr does not
      change its copies, except a fix its users need before the switch, ported from pedkindraw in a session
      Mark decides on. pedkindraw's Orient reports any commit here to a copied file. Calls outside the copies
      name the arguments whose order pedkindraw changed (R98; `tests/testthat/test_pedkindrawNamedCalls.R`).
      At the switch (N3 above) this item goes with the copies.

- [ ] **`BACKLOG.md`'s own ledger-size housekeeping -- editorial compression, not a
      `methodology_trim.py` config** (found S518, 2026-08-11, READY, Effort L; RECURRING --
      last pass S1108, 2026-10-31) -- its `##` sections are standing *topical* categories, not
      dated newest-on-top records, so `methodology_trim.py` cannot archive them; the file's own
      header states the remedy ("Open, actionable work only... for history see `CHANGELOG.md`").
      Items **regrow** as later sessions append progress narrative (Learning 626), so this is a
      recurring pass, never a one-time fix. Each pass's figures are in its own `CHANGELOG.md`
      entry, live or under `methodology/archive/`.
      **Method (every pass, all steps):** before compressing anything to a pointer, (1) verify
      `CHANGELOG.md` + `methodology/archive/CHANGELOG-*.md` (pre-S325:
      `docs/archive/CHANGELOG-legacy-pre-S325.md`) carry an entry heading for every session
      number cited AND that the load-bearing facts are inside those entries (a heading alone proves
      little); (2) confirm every cited Learning / doc path resolves and every issue state via
      `gh issue view`, not prose; (3) extract any buried open thread as its own item first; (4)
      replace whole line ranges mechanically (Learning 537: a partial `old_string` leaves later
      paragraphs duplicated beside the new bullet); (5) cut only finished-work narrative, and leave
      what is still open in an item as written; (6) re-read the compressed result end to end.

## Outreach
- [ ] **NPRC outreach & announcement plan** (BLOCKED -- the Working Group email waits on Dr.
      Corinna Ross's reply naming who to contact (Mark wrote to her 2026-12-03); then DECISION
      NEEDED -- Mark's open items below; Effort N/A, not a coding task) -- plan with drafts:
      `docs/planning/nprc-outreach-announcement-plan.md` (S413; 3.0.0 text S1112; S1160 filled the
      CRAN date, 2026-11-01, checked the drafts against the published 3.0.0, and added a question
      asking each center whether it uses the package, which the papers need; S1192 added to both
      drafts a paragraph citing the Working Group's 2015 recommendations and one offering Mark's
      help with direct LabKey EHR imports). **Sent:** A2 to Texas Biomed on 2026-11-12; a note to
      Dr. Ross, SNPRC's director, on 2026-12-03, asking who to contact about the Working Group,
      since Jeffrey Rogers's contact information is stale (send log at the end of the plan's §7;
      §8 item 1). **Open before the Working Group send:** the recipient and greeting (her answer),
      the send timing, the signature line, whether to ask to be listed on the Working Group's
      resources page, whether to keep "(MIT license)" (3.0.0 still holds the kinship2-derived
      code; A2 says it too), and A2's "Together, these" opening (Claude suggested "nprcgenekeepr
      calculates"). **Before each A2 send:** the greeting and signature lines and a re-check of
      the contact list, still as of 2026-07-28 (owner's rulings S1112 and S1160). A colony-manager
      contact could not be named at 3 of 7 centers (Southwest, Tulane, Washington -- the role is
      undocumented by name on each center's own site). **Next steps are owner-executed,
      real-world actions** (review/edit the drafts, confirm exact recipients, send) per the plan's
      own §7 -- pick this up in a future session only if the owner wants help drafting a specific
      follow-up, not as a general "send the emails" coding task.

- [ ] **Develop paper(s) for peer-reviewed journals** (owner-requested 2026-09-26; scoping DONE
      S1113; BLOCKED -- on Mark finding out whether any center uses the package; Effort L,
      multi-session) -- `docs/planning/journal-papers-scoping.md` holds the rulings, the journal
      rules as read and the next steps. Mark ruled: the software paper first, in *The R Journal*;
      Mark drafts, Claude helps; no co-author named so far, of the four other package authors. Open
      before any draft: evidence of use (its section 5), *The R Journal*'s AI and fee position, and
      a comparator scan (one Claude session, section 6). An applied colony paper and a retrospective
      are later and optional. The tiered journal names never arrived; section 7 lists inferences.
      Also, the documentation audit is finished (S1027, `CHANGELOG.md`), so the papers' figures match
      the software.
