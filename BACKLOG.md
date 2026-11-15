# Backlog

*Open, actionable work only. Completed history → `CHANGELOG.md`; feature inventory &
future plans → `ROADMAP.md`. (Methodology file model — see `SESSION_RUNNER.md` Phase 0.)*

## Up Next

- [ ] **What `livingOffspring` and "Live Offspring" count** (Mark, S1162, 2026-11-12: "file";
      DECISION NEEDED -- rename the labels or count only living offspring, Effort S) --
      `reportGV()`'s `livingOffspring` column counts each analyzed animal's offspring that are
      themselves in the analyzed population, alive or not (`offspringCounts(considerPop = TRUE)`,
      `R/offspringCounts.R:48-51`). That is a count of living offspring only when the population
      is the living animals, the app's default since 3.0.0 when no focal animals are entered. With
      focal animals entered it counts offspring among the focal animals, and a script that flags
      every animal (`setPopulation(ped, NULL)`, as `vignettes/a2interactive.Rmd` does) counts all
      offspring. Three names say "living": the column itself (shown as `livingOffspring` in the
      app's rankings table, `R/modGeneticValue.R:424-431`), `headerDisplayNames()`'s "Living
      Offspring" (`R/headerDisplayNames.R:38`, used by the tutorial's table) and `summary()`'s
      "Live Offspring" line (`R/summary.nprcgenekeeprErr.R:236`). That line sums the column, so an
      offspring with both parents analyzed counts twice: the tutorial's whole-pedigree run prints
      4,052 for 3,694 animals. S1162 explained the count in the tutorial
      (`vignettes/a2interactive.Rmd:810-820`), which must change with any rename. **First step:**
      Mark decides between renaming and counting only living offspring, and whether the summary
      line should count each offspring once; a column rename also touches
      `tests/testthat/test_reportGV.R:16,41` and `tests/testthat/test_idsAsText.R`.

- [ ] **`simulatedKValues.Rmd` has two different titles** (Mark, S1162, 2026-11-12: "file";
      DECISION NEEDED -- which title, Effort S) -- the page is titled "Quick Example of Simulated
      Kinships with Partial Parentage" (`vignettes/simulatedKValues.Rmd:2`), while its
      `\VignetteIndexEntry` is "Simulated Kinships with Partial Parentage" (`:11`). CRAN's package
      page lists the second (read 2026-11-12), and so does `vignette(package = "nprcgenekeepr")`.
      `rmarkdown::html_vignette` warns of the difference at every render; `devtools::check()` does
      not. The other two CRAN vignettes' titles match. Shipped in 3.0.0. **First step:** Mark
      picks the title both lines use; a test can hold the two equal for every vignette in
      `cranVignettes` (`tests/testthat/helper-rbuildignore.R`).

- [ ] **The scheduled `shinytest2` run failed one check on 2026-11-13** (found S1164 at Phase 0,
      reported and deferred here by the CI-break convention, not fixed; READY, Effort S) -- run
      43383618502 on `9d47c7ecb`, the first scheduled run after S1162's 355-commit push:
      `test-e2e-genetic-value-tutorial.R:129` expected "High Value" in the rankings table, and the
      saved page held the table still loading (no rows, its processing spinner on). The other 21
      files of its group and every other group passed; the earlier passing runs tested `ddf248c44`.
      Whether this was a one-off timing miss or something those commits made slower is unknown.
      **First step:** read the scheduled runs since (`gh run list --workflow shinytest2`); if the
      check fails again, find why the test reads the table before its rows arrive.

- [ ] **`getPotentialParents()` stops with R's own message when birth dates are text** (Mark,
      S1165, 2026-11-14: "file"; DECISION NEEDED -- a clear stop or a date conversion, Effort S) --
      given a pedigree read by `read.csv()` alone (the shipped `rhesusPedigree_fromCenter.csv`
      read that way), the function stops with "non-numeric argument to binary operator" at
      `R/getPotentialParents.R:145`, which does not say that `birth` must be a date. The
      tutorial's Potential Parents section runs `qcStudbook()` first and says why
      (`vignettes/a2interactive.Rmd:1849`). **First step:** Mark picks a stop that names the
      column and the type it needs, or converting text dates as `qcStudbook()` does; then strict
      TDD, and the tutorial's sentence changes with a conversion.

- [ ] **The tutorial's Ranking Scheme defaults check cannot see a changed cutoff** (Mark, S1165,
      2026-11-14: "file"; READY, Effort S, tests only) --
      `tests/testthat/test_inventoryTutorialSections.R:699-707` checks that the `guCutoff`,
      `zScoreCutoff` and `axisPriority` spelled out in the `ranking-scheme-colony` chunk are the
      defaults by comparing two `orderReport()` orders of `qcPedGvReport`, whose 280 animals all
      have genome uniqueness 0, so a `guCutoff` of 12 in place of 10 passes (S1165's mutant M2).
      The defaults are `NULL` in `reportGV()` and filled in by `orderReport()`
      (`R/orderReport.R:52`). **First step:** order a report whose `gu` spans each value (the
      place's own `rankGV`, 327 animals, gives 234 High Value at the defaults), and keep a mutant
      for each of the three values.

- [ ] **The tutorial's 50-iteration trimmed analysis can warn under another seed** (Mark, S1165,
      2026-11-14: "file"; DECISION NEEDED -- more iterations or a seed of its own, Effort S) --
      the `trimmed-genetic-value-analysis` chunk (`vignettes/a2interactive.Rmd:804`,
      `guIter = 50L`, no `set.seed()`) gave "Founder genome equivalents undefined" on 1 of 5
      seeds when S1165 ran it alone (seed 2). The built tutorial shows no warning only because the
      setup chunk's `set_seed(1L)` and the chunks before it fix its draws, so a random chunk added
      earlier could bring the warning onto the page. On the same focal animals S1164 measured 6 of
      30 seeds warning at 50 iterations and none at 200. **First step:** Mark picks raising
      `guIter` (the render takes longer) or seeding the chunk; the inventory test runs this chunk
      too (`breedingGroupPrereq`), under its own pinned seed.

- [ ] **The Combined ranking is in practice genome uniqueness first** (Mark, S1167, 2026-11-14:
      "file"; DECISION NEEDED -- change the score or say what it does, Effort S) -- `rankCombined()`
      (`R/rankCombined.R`), the Genetic Value tab's default order since S1167, ranks by
      `indivMeanKin - gu`, but `gu` is a percentage and `indivMeanKin` a coefficient: on the
      tutorial's 327 focal animals (200 iterations, seed 1) `gu` runs 0-88.5 and `indivMeanKin`
      0.003-0.032, and the Combined order is identical to "highest `gu` first, lowest mean kinship
      breaking ties" (measured S1167). Mean kinship separates only animals of equal uniqueness. The
      genetic-value guide says the score "balances both metrics"
      (`vignettes/articles/genetic-value-analysis.qmd:185-186`); the app's help pages
      (`inst/extdata/ui_guidance/genetic_value.html:7`, `gvAndBgDesc.html:66`), the manual component
      (`vignettes/manual_components/_genetic_value_analysis.Rmd:34`) and `rankCombined()`'s help
      describe it as kinship minus uniqueness. **First step:** Mark decides between changing the
      score (for example, both on one scale, which changes the app's default order and every tab
      that reads it) and rewording those texts to say what the order is; a score change runs strict
      TDD against `tests/testthat/test_rankCombined.R`'s hand-built orders.

- [ ] **The Genetic Value tab sends no "data ready" signal after a Categorical run** (Mark, S1167,
      2026-11-14: "file"; READY, Effort S) -- in `modGeneticValueServer()` the Categorical branch
      returns the report (`R/modGeneticValue.R:377-379`) before the `setDataReady` message that tells
      the page the results are ready (`:388-391`), so the module container's `data-ready` stays
      "false" after a Categorical run. Found by reading the code at S1167, not run; no browser test
      selects Categorical (`git grep -n categorical -- tests/testthat/test-e2e-*.R` finds none), so
      nothing waits on it today. **First step:** a failing test that a Categorical run sends the
      signal, then send it on both branches.

- [ ] **`rankCombined()`'s help example shows no genome uniqueness** (Mark, S1167, 2026-11-14:
      "file"; READY, Effort S) -- the example (`R/rankCombined.R:36-38`) ranks the shipped
      `pedWithGenotypeReport$report`, whose `gu` is 0 for all 280 animals (as is `qcPed`'s report),
      so it shows a plain mean-kinship order. The tutorial's 327 focal animals at 20 iterations
      have `gu` 0-77.5 and take 0.22 s (`tests/testthat/test_rankCombined.R` builds them in its
      varying-uniqueness block), time the CRAN examples would add (their budget: S1094-S1096,
      `CHANGELOG.md`). **First step:** pick a fixture whose `gu` varies and time the examples.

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
      **Not yet mirrored (S1159):** `drawPedigreeDiagram()`'s legend fill, GREEN `a85311021` and REFACTOR
      `4283e3502`: the five sex rows open white and every outline vis.js's blue, via `color.background`
      (pedkindraw's `R/drawPedigreeDiagram.R:162` still has `color = c(NA, NA, NA, NA, NA, ...)`; its
      Phase 9 item renders this function).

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
