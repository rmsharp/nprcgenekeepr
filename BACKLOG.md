# Backlog

*Open, actionable work only. Completed history → `CHANGELOG.md`; feature inventory &
future plans → `ROADMAP.md`. (Methodology file model — see `SESSION_RUNNER.md` Phase 0.)*

## Up Next

*N1-N3 are the nprcgenekeepr sessions of pedkindraw's plan
(`/Users/rmsharp/Development/pedkindraw/docs/planning/gaps-and-shared-code-plan.md` §3.4, §5.2; rulings R98-R101),
which Mark starts here; from S1189 they come first (Mark, 2026-11-18). N1 DONE S1189 (`CHANGELOG.md`).*

- [ ] **N2: named arguments for the four functions pedkindraw reordered; the drift-watch item reworded** (READY, N1 done
      S1189; Effort S; R98, R101) -- calls to `getProbandPedigree()`, `getDescendantPedigree()`, `trimPedigree()` and
      `hasBothParents()` outside the copied code get named arguments (pedkindraw S41 counted 4 in `R/`, 6 in
      `a2interactive.Rmd`, 2 in articles, plus tests and `tools/`); the drift-watch item below says R101 (changes to
      the 91 copied functions start in pedkindraw) and its S1159 line goes.

- [ ] **Show the standard error of the mean kinship for the simulations** (Mark, S1189; READY, Effort S-M; after
      N2, Mark's pick "After the call naming") -- the `simulatedKValues` vignette ("Simulated Kinships with Partial
      Parentage") and `summarizeKinshipValues()` give each pair's mean and standard deviation over the simulations,
      not how precise the mean is: SE = SD/sqrt(n). It would show how far a mean could still move with more
      simulations, explain the gaps in the vignette's 10-, 100- and 500-simulation comparison tables, and help a
      reader choose n. **First, the scope question for Mark:** SE in the vignette's tables only, or a new `se` column
      from `summarizeKinshipValues()` (and perhaps a matrix from `cumulateSimKinships()`), so scripts get it too.

- [ ] **N3: nprcgenekeepr imports pedkindraw** (BLOCKED -- on CRAN accepting pedkindraw; Effort M, 2 sessions, a
      guess; R98, R100) -- `Imports: pedkindraw`, the 22 shared exports re-exported, the 82 copied definitions and 43
      copied test files deleted (its 7 internals and `addIdRecords()` kept), NEWS for its users.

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
- [ ] **NPRC outreach & announcement plan** (DECISION NEEDED -- Mark's review of the Working Group
      email and the send timing; Effort N/A, not a coding task) -- plan with drafts:
      `docs/planning/nprc-outreach-announcement-plan.md` (S413; 3.0.0 text S1112; S1160 filled the
      CRAN date, 2026-11-01, checked the drafts against the published 3.0.0, and added a question
      asking each center whether it uses the package, which the papers need). **Sent:** Mark sent
      the first colony-manager email (A2) on 2026-11-12, to Texas Biomed (send log, end of the
      plan's §7). **Still before each send:** Mark's review of the Working Group email (A), the
      greeting and signature lines, and a re-check of the contact list, still as of 2026-07-28
      (owner's rulings S1112 and S1160). Two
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
