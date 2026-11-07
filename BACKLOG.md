# Backlog

*Open, actionable work only. Completed history → `CHANGELOG.md`; feature inventory &
future plans → `ROADMAP.md`. (Methodology file model — see `SESSION_RUNNER.md` Phase 0.)*

## Up Next

- [ ] **Clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, keep MIT** (Mark's ruling L1, S1129; BLOCKED --
      on Mark's container session for batch C, plan Phases 10 and 13 together (C14); then Phases 11 and 14, one
      integration session, READY for Claude, Effort M; then Phase 15; about 3 sessions left, an estimate) -- scoping DONE
      S1129 (`docs/planning/nprcgenekeepr-license-scoping.md`); plan DONE S1130: `docs/planning/cleanroom-rewrite-plan.md`,
      Mark's rulings C1-C21 in its section 2. Batches A and B DONE (Phases 1-8, S1131-S1136 and Mark's two container
      sessions): `dataframe2string()`, `.extractKinship2Structure()`, `kinship()` and `mzTwinGroups()` are the clean-room
      code, guard `tests/testthat/test_cleanroomProvenance.R`. Batch B changed `kinship()` for users: C11's clear errors
      for malformed input and C13's `fatherId`/`motherId` (help page done S1136; the NEWS line waits for Phase 15).
      Specs C (`shrinkPedigree()`, S1137) and D (`.solveJointQP()`, S1138) DONE, approved by Mark as one bundle and
      exported to `~/cleanroom-work/C` (bundle `b55e54d7...`, `cleanroom/ledger/C-approval.md`); Mark's image
      `nprc-cleanroom` rebuilt for C17 (`d6af93ca33e5`, `cleanroom/ledger/C-image.md`). C15 (clear errors for bad input)
      and C16 (ties in byte order) change `shrinkPedigree()` for users at integration, their NEWS line at Phase 15;
      C18-C20 change no result. **Next:** Mark runs `cleanroom/container/run.sh C` the way he ran A and B; then the
      integration session here (the plan's Phase 12 "For Phases 11 and 14" note). The check caught only 3 of today's
      7 derived parts, so a pass means "not copied as text", not "independent". Until batch C lands, releases still
      carry the derived code under MIT (timing is Mark's). That Claude's training saw the originals cannot be ruled
      out. Claude gives no legal opinion.

- [ ] **roxygen2 8.1.1 in the renv library re-lays out generated files** (found S1134; DECISION NEEDED -- adopt 8.1.1
      in a commit of its own, or keep 8.0.0's output; Effort S) -- `DESCRIPTION` records `Config/roxygen2/version: 8.0.0`,
      but the renv library holds 8.1.1, linked 2026-10-31 17:10, likely during S1111's renv work (roxygen2 is in no lock
      file since S721 moved it to `Config/Needs/dev`). `devtools::document()`
      with it groups `NAMESPACE`'s `importFrom()` lines, rewrites 25 other help pages (a data page's `\usage{data(pedOne)}`
      becomes `\usage{pedOne}`) and moves that version line. S1134 restored those and removed its one import line by hand;
      until this is settled, every `document()` run needs the same restore.

- [ ] **Read CRAN's check page for 3.0.0: the 5 flavors still on 2.0.0** (READY; Effort S;
      CRAN published 3.0.0 on 2026-11-01) --
      https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html. S1127 read the
      page of 2026-11-03 22:58 CET: 8 of 13 flavors on 3.0.0, all OK (both debian, both fedora,
      the four macOS); still on 2.0.0: the three windows, r-patched-linux, r-release-linux.
      No additional-issues section. The two debian flavors moved in the day between S1120's read
      and S1127's (earlier reads in `CHANGELOG.md`). The package page still offered 3.0.0
      binaries for macOS but 2.0.0 for all three Windows builds, so Windows users still install
      2.0.0 (a point for the outreach send date). The linux-arm64 job checked 3.0.0, `Status: OK`, and dropped
      the 2.0.0 flag (r-devel/linux-arm64-checks run 41396547710), but without the read fix's
      tests (next item). noSuggests (https://www.stats.ox.ac.uk/pub/bdr/noSuggests/) lists no
      problem for the package; whether it has checked 3.0.0 is unknown. A paper should not cite a
      release with an open check problem. Any problem found is Mark's call on a 3.0.1.

- [ ] **Let CRAN's linux-arm64 job run the read fix's tests, in the next release** (found S1119,
      Mark's pick; READY, Effort S; reaches CRAN only with a release, whose timing is Mark's call)
      -- `test_readWithFinalNewline.R` and `test_modInput_incomplete_final_line.R` are on
      `tests/testthat/slowTestFiles.txt` (since S1095), and that job sets no `NOT_CRAN`
      (`check.yml`), so its 3.0.0 run left them out and could not confirm the plan's Phase 1 fix,
      which `cran-comments.md` said CRAN's run would. Take both off the list (0.32 s and 0.57 s on
      this Mac in CRAN mode, S1119) and fix the list header's count of files CRAN runs (79).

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
      (DECISION NEEDED -- Phase 5 first needs Mark's License line, see below; Effort M for Phase 5;
      plan DONE S1121, 2026-11-02: `docs/planning/standalone-pedigree-package-plan.md`;
      Phase 1 DONE S1122-S1123: function table, input checks, agreement, and timing, memory and
      capacity in `docs/research/pedigree-package-comparison-2026-11.md`, scripts in
      `tools/pedigreeComparison/`; Phase 2 DONE S1124-S1125: drawing, timing, readability and the
      closing answer (doc sections 8-10; pictures git-ignored, remade by `runDrawing.R` and
      `runDrawingTiming.R`); Phase 3 DONE S1126: Mark's R7, data frames plus converters from
      kinship2 and Pedixplorer objects (doc section 11); Phase 4 DONE S1128: name **pedkindraw**, the
      contract `docs/planning/pedkindraw-api-contract.md`, R10-R13, https://github.com/rmsharp/pedkindraw
      created empty; next: Phase 5, the skeleton, the first session run from a clone of that repository,
      which starts with Mark's License line (DECISION NEEDED: R11 left the license open until the
      kinship2-derived parts are rewritten); Effort L overall, about 17 phases)
      -- purpose (Mark, S742): a standalone near-equivalent of kinship2 carrying this package's
      drawing, annotation and interactivity; nprcgenekeepr may use it later, not the primary goal.
      Rulings R1-R13 (S742, S1121, S1126, S1128) are in the plan's section 2: copy the code, except
      the kinship2-derived parts, which are rewritten (R11); nprcgenekeepr unchanged until Mark decides
      otherwise; `qcStudbook()` and `groupAddAssign()` stay here; input: data frames plus converters
      (R7); no file readers (R13). Phases 1-4 ran in this repository, Phase 5 on run in the new one. Pedixplorer (Bioconductor, kinship2's authors listed) was unknown before S1121.
      S1129-S1130: nprcgenekeepr's own derived code gets a clean-room rewrite (L1, top item); Mark's C2 (S1130): pedkindraw
      copies that rewrite instead of writing its own, so its Phases 7, 8 and 10 wait on that plan's batches B, A+D and C
      (`docs/planning/cleanroom-rewrite-plan.md` section 4.8); Phases 5-6 can go ahead, and batch B landed S1136.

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

- [ ] **Take the methodology files the S1032 sync held back (BLOCKED -- on a fix to `close_out_report.py` in the
      methodology repo, Effort S once it ships)** (found S1032, 2026-10-22) -- the sync copied 7 of 10 files and, at the
      owner's word, held back `SESSION_RUNNER.md`, `SAFEGUARDS.md` and the new `close_out_report.py`. The newest runner
      (commit `8f63492b`) makes section 3G print that script's output as the last message; v1.2.0 reads the example box in
      `HANDOFFS.md`'s front matter as the newest receipt and refuses, here and on the blank seed (the fork's copy still
      did on S1108's test). The runner's Oct 12 commit `95005e87` is held with it. Evidence, a tested 4-line fix and the
      draft upstream report, **not posted anywhere** (where to post it is the owner's call):
      `docs/audits/CLOSE_OUT_REPORT_EXAMPLE_BOX_2026-10-22.md`. **What is left:** when the script reads this ledger, sync
      again (`bin/sync --force`, then the trimmer patch per `docs/conventions/CLOSEOUT_CHECKLISTS.md`) and, before keeping
      the script, print a report from a ledger whose newest receipt is complete.

- [ ] **Draw the full colony beyond the Diagram tab's cap (issue #138, low priority; READY -- the
      pickup is a scoping session, not a build; Effort M for that session)** -- the tab draws at
      most 750 animals (400 with Rectilinear edges), about 1,500 drawn nodes
      (`R/modPedigree.R:453,465`; the issue's title still says "1,500-node cap"). Its source audit
      (`docs/audits/ISSUE_129_KINSHIP2_FEATURE_COMPARISON_2026-07-30.md`, Finding #7) advised no
      action; the issue says a real need warrants a design session (for example a colony summary
      view), not a higher cap.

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
