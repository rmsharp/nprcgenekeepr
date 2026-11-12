# Backlog

*Open, actionable work only. Completed history → `CHANGELOG.md`; feature inventory &
future plans → `ROADMAP.md`. (Methodology file model — see `SESSION_RUNNER.md` Phase 0.)*

## Up Next

- [ ] **The Diagram legend fills sex symbols that should be open** (READY, Effort M; found
      S1158 by Mark in the rendered tutorial; Mark: next session) -- the legend draws Female,
      Male, Hermaphrodite, Unknown and Other / Unrecorded filled light blue, while the diagram
      draws an unaffected animal as an outline on white; only affected animals are filled
      (`.affectedColor()`, `R/makePedigreeDiagramData.R:179`, explicit white since S552/S569
      because vis.js's own default fill does not read as open). Cause: `R/drawPedigreeDiagram.R:142`
      gives the five sex rows `color = NA`, so vis.js uses its default fill; 3.0.0 shipped it the
      same way, so a fix line under the Pedigree Diagram tab in `NEWS.Rmd` is owed.
      `tests/testthat/test_drawPedigreeDiagram.R:81`, `:110` and `:119` pin those `NA`s. Seen in
      the app's Diagram tab and every `drawPedigreeDiagram()` picture (the tutorial's three:
      `vignettes/a2interactive.Rmd:487`, `:551`, `:722`); the guide's screenshots under
      `vignettes/articles/shiny_app_use/` are not counted yet. Unverified: whether a single
      color string also sets the border in vis.js, so the rows may need background and border set apart.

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
      (RECURRING -- the drift watch only, Effort S; the package's own work is carried in `rmsharp/pedkindraw`
      from 2026-11-11, Mark's direction, and its open work goes to that repository's `methodology/BACKLOG.md`)
      -- purpose (Mark, S742): a standalone near-equivalent of kinship2 carrying this package's drawing,
      annotation and interactivity; nprcgenekeepr may use it later, not the primary goal. Phases 1-4 ran here
      (S1121-S1128); Phase 5 and Phase 6a ran in the clone at `/Users/rmsharp/Development/pedkindraw` (its
      S1-S3). The plan (`docs/planning/standalone-pedigree-package-plan.md`, rulings R1-R15 and C2), the contract
      and the comparison studies stay here, frozen; pedkindraw copies them and keeps its own copies up to date
      (its `docs/planning/planning-handover-plan.md`). **The one duty left here** (plan section 5): a fix to a
      function pedkindraw copied (its `tools/compareWithNprcgenekeepr.R` lists them) that is not yet mirrored
      there gets a line in this file naming it.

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
- [ ] **NPRC outreach & announcement plan** (DECISION NEEDED -- CRAN listed 3.0.0 on 2026-11-01;
      owner review/edit of drafts + send timing; Effort N/A, not a coding task) -- plan
      complete, with ready-to-edit drafts: `docs/planning/nprc-outreach-announcement-plan.md`
      (S413; text moved to 3.0.0 S1112, drafts at Appendices A and A2, "fine for now", not signed
      off). **At send time:** fill the CRAN date, check the drafts against the version CRAN
      published, and re-check the contact list, still as of 2026-07-28 (owner's ruling S1112). The emails could also ask whether
      each center uses the package, which the papers need (`docs/planning/journal-papers-scoping.md`
      section 5; plan not changed). Two
      items remain genuinely unresolved after dedicated research, not just undone: the
      Working Group's current (2026) chair could not be confirmed (recommended action:
      ask `support@nhprc.org` directly, see the plan's §3/§8); and a colony-manager
      contact could not be named at 3 of 7 centers (Southwest, Tulane, Washington --
      the role is undocumented by name on each center's own site). **Next steps are
      owner-executed, real-world actions** (review/edit the drafts, confirm exact
      recipients, send) per the plan's own §7 -- pick this up in a future session only
      if the owner wants help drafting a specific follow-up, not as a general "send the
      emails" coding task.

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
