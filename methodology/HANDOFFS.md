# Handoff Receipts — durable close-out proof

The cumulative, append-only record of **each session's close-out handoff**, distilled into a
machine-checkable block. It is the durable answer to *"was close-out actually performed, and what
did the session hand its successor?"* — the part of close-out that otherwise lives only in the
transient `SESSION_NOTES.md` (overwritten every session) or the spoken report (which leaves no file
at all).

One `handoff` block per **session** (not per commit), newest on top. The canonical-only
`bin/check-handoff` (copy it into your `bin/` if you want the structural check) asserts each block is
present and structurally complete; the next session's Phase 0 reconcile greps this file for a missing
or still-`pending` receipt and backfills it — that reconcile, not the checker, is the dependable
backstop, so the discipline needs no tooling. Together — a write-step at close-out **and** a
reconcile-on-read backstop — this makes a skipped handoff *detectable* rather than silent.

> **A green `bin/check-handoff` is not a good handoff.** The check verifies presence and structure,
> never semantic quality. Faithfulness is still scored 1–10 by the next session (Phase 3A). A
> well-formed but hollow receipt passes the check and is caught only by that human judgement.

## How to write a receipt

**At Phase 1B (claim the session)** — write the stub block below with `status: pending`, filling what
you can, and commit it with your session-claim commit. This committed `pending` block is the crash
breadcrumb: if the session ends before close-out, the next session's Phase 0 reconcile sees it.
**Put the new block directly above the newest receipt** — the first `handoff` block after the
"Size, and when to archive" section — and never inside the example box below (the code box that
opens at the four-backtick line). The trimmer counts everything inside that box as front matter, so
a receipt put there can never be archived (S917 found 104 receipts there and moved them out).

**At Phase 3D (close-out)** — overwrite that block in place to `status: complete` and fill every
field. The block must satisfy all six Minimum Handoff Requirements (`SESSION_RUNNER.md` §3D).

## Format — a fenced `handoff` block

````
```handoff
session: S<N>
date: YYYY-MM-DD
status: <pending | complete>
self_score: <1-10>
predecessor_score: <1-10>
active_task: <current state>
what_was_done: <what you did, including a commit sha — or the literal `pending`>
next_steps: <specific and actionable; never "pick next from backlog">
key_files: <each entry carries a path:line token, e.g. SessionManager.java:245>
gotchas: <traps the next session should watch for>
runtime_smoke: <a run result, or "n/a — docs-only", or "impossible: <reason>">
changelog_ref: <PR #N or a short-sha into CHANGELOG.md>
commit: <short-sha — or `pending` until the next session reconciles it>
```
<free-text prose: the durable proxy for the Phase 3G spoken report, plus the +/- self-score breakdown>

Write clean `key: value` lines — no inline `#` comments (a `#` is a literal value character,
as in `changelog_ref: PR #52`). The keys are the six Phase 3D Minimum Handoff Requirements (the sixth
*is* `self_score`) plus `predecessor_score` (the Phase 3A evaluation) and a little metadata. `status`
is `pending` at the Phase 1B claim and `complete` at
close-out; a third value, `reconciled`, is written *only* by a later session's Phase 0 reconcile
when it reconstructs a receipt a crashed session never completed — you never write it yourself.
````

`self_score` and `predecessor_score` are distinct keys so one can never stand in for the other; omit
`predecessor_score` on Session 1 (there is no predecessor to score). `commit: pending` and
`what_was_done: pending` are legal at write time (the receipt ships in the very commit whose sha it
would name); the next session reconciles them to real shas.

## Size, and when to archive

handoffs-format: 2 — keep this marker, and bring it across with this section; `bin/status` reads it.

This file gains a receipt every session and nothing removes one, so it grows without bound. The
protocol never asks a session to read it whole: Phase 0 reconciles it against `git log` and checks
the newest receipt, and a session reads that receipt at the top — past the harness's default-read
refusal, with an offset and a limit. Archive it when the trimmer's trigger fires. The tool states the
trigger, and this file names no size of its own.

**Run this rather than estimating it:**

```sh
python3 methodology_trim.py --file HANDOFFS.md --check
```

`--check` evaluates the trigger and never writes. `--write` performs the trim, refuses unless it
can prove the split lossless, and **neither commits nor stages** — it leaves this file modified and
the new shard *untracked*, and leaves the commit to you (`git add HANDOFFS.md docs/archive/`).

An archive is a **shard**: a new frozen file, same format, same newest-on-top order.

- **Path: `docs/archive/HANDOFFS-through-<CUT-KEY>.md`.** Both halves are load-bearing — the
  directory keeps the shard from shadowing this file, and the `HANDOFFS-` prefix is what the
  trigger's own glob looks for. A shard named otherwise is silently invisible to it.
- **This file keeps one short pointer** naming each shard, the span it covers and how many receipts
  it holds — with the command that recomputes those counts, never a hand-maintained number.
- **The shard back-links here and states only facts about itself.** It must not restate a
  forward-looking rule: a shard is frozen, so a rule copied into one cannot be corrected when the
  live rule moves.
- **After a split, anything that enumerates receipts must span both** — `HANDOFFS.md
  $(git ls-files 'docs/archive/HANDOFFS-*.md')` — or it silently counts a shrunken
  population. Enumerate the shards with `git ls-files`, never as a bare glob: zsh aborts a
  command whose glob matches nothing, so before the first split the bare form counts nothing
  at all — the same reason the ledger's audit is written that way.

The reasoning this file shares with `CHANGELOG.md` — how a ledger is read, why the tool is the only
statement of its trigger, and what a split must conserve — is in the *Reading and archiving*
subsection of [§The Action Ledger](docs/methodology/FRAMEWORK_APPARATUS.md#the-action-ledger).
That subsection makes archiving optional for `CHANGELOG.md`; this file keeps its own rule, above —
archive it when the trimmer's trigger fires. Everything needed to *act* is here.

What is specific to *this* file, and gets receipts wrong if assumed:

- **A record is a `handoff` block *plus the prose beneath it*, not the fence alone.** The self-score
  and predecessor-score paragraphs sit outside the fence and belong to the receipt above them. A
  fence-only cut severs every receipt from its own scoring.
- **Archive oldest-first by position, never by sorting on `session:`.** Two independent `S<N>`
  sequences can share one ledger — a fork and its upstream each running their own counter — and
  their numbers collide. The record's identity is **session + date**.
- **A trim leaves the newest-receipt check alone and moves what the older-receipt checks see.**
  Phase 0 reconcile is frontier-based and a structural checker applies the full schema to the newest
  receipt only, so neither is disturbed. Its other passes are not so confined — an answer-slot rule
  reads every receipt below the newest, and a locator-form rule reads every receipt in the file. So
  after a trim, **run the checker against each shard as well**, and recompute any "all N older
  receipts" count from the files rather than carrying it forward.
- **Never trim to zero receipts.** An empty receipt ledger is indistinguishable from a broken one.
- **A shard freezes, with one exception this file needs:** a `commit:` answer slot may still be
  reconciled inside an archived receipt, because that field was always going to be filled by a later
  session. Nothing else in a shard is rewritten.

**Archived 181 record(s), 2026-07-08 → 2026-08-10** into [`methodology/archive/HANDOFFS-through-2026-08-10.md`](archive/HANDOFFS-through-2026-08-10.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-08-10.md.verify.sh`](archive/HANDOFFS-through-2026-08-10.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.1.2.

**Archived 39 record(s), 2026-08-10 → 2026-08-12** into [`methodology/archive/HANDOFFS-through-2026-08-12.md`](archive/HANDOFFS-through-2026-08-12.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-08-12.md.verify.sh`](archive/HANDOFFS-through-2026-08-12.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.1.2.

**Archived 17 record(s), 2026-08-12 → 2026-08-13** into [`methodology/archive/HANDOFFS-through-2026-08-13.md`](archive/HANDOFFS-through-2026-08-13.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-08-13.md.verify.sh`](archive/HANDOFFS-through-2026-08-13.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.1.2.

**Archived 21 record(s), 2026-08-13 → 2026-08-14** into [`methodology/archive/HANDOFFS-through-2026-08-14.md`](archive/HANDOFFS-through-2026-08-14.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-08-14.md.verify.sh`](archive/HANDOFFS-through-2026-08-14.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.1.2.

This file currently holds **7** receipt(s). Computed by `methodology_trim.py` on every
`--check`/`--write` run, never hand-maintained.

**Archived 116 record(s), 2026-08-14 → 2026-09-17** into [`methodology/archive/HANDOFFS-through-2026-09-17.md`](archive/HANDOFFS-through-2026-09-17.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-17.md.verify.sh`](archive/HANDOFFS-through-2026-09-17.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.1.2.

**Archived 13 record(s), 2026-09-17 → 2026-09-18** into [`methodology/archive/HANDOFFS-through-2026-09-18.md`](archive/HANDOFFS-through-2026-09-18.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-18.md.verify.sh`](archive/HANDOFFS-through-2026-09-18.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.1.2.

**Archived 11 record(s), 2026-09-18 → 2026-09-19** into [`methodology/archive/HANDOFFS-through-2026-09-19.md`](archive/HANDOFFS-through-2026-09-19.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-19.md.verify.sh`](archive/HANDOFFS-through-2026-09-19.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 9 record(s), 2026-09-19 → 2026-09-19** into [`methodology/archive/HANDOFFS-through-2026-09-19-2.md`](archive/HANDOFFS-through-2026-09-19-2.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-19-2.md.verify.sh`](archive/HANDOFFS-through-2026-09-19-2.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 31 record(s), 2026-09-19 → 2026-09-21** into [`methodology/archive/HANDOFFS-through-2026-09-21.md`](archive/HANDOFFS-through-2026-09-21.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-21.md.verify.sh`](archive/HANDOFFS-through-2026-09-21.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 7 record(s), 2026-09-22 → 2026-09-23** into [`methodology/archive/HANDOFFS-through-2026-09-23.md`](archive/HANDOFFS-through-2026-09-23.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-23.md.verify.sh`](archive/HANDOFFS-through-2026-09-23.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 11 record(s), 2026-09-23 → 2026-09-24** into [`methodology/archive/HANDOFFS-through-2026-09-24.md`](archive/HANDOFFS-through-2026-09-24.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-24.md.verify.sh`](archive/HANDOFFS-through-2026-09-24.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 4 record(s), 2026-09-24 → 2026-09-26** into [`methodology/archive/HANDOFFS-through-2026-09-26.md`](archive/HANDOFFS-through-2026-09-26.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-26.md.verify.sh`](archive/HANDOFFS-through-2026-09-26.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 3 record(s), 2026-09-26 → 2026-09-26** into [`methodology/archive/HANDOFFS-through-2026-09-26-2.md`](archive/HANDOFFS-through-2026-09-26-2.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-26-2.md.verify.sh`](archive/HANDOFFS-through-2026-09-26-2.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 4 record(s), 2026-09-26 → 2026-09-26** into [`methodology/archive/HANDOFFS-through-2026-09-26-3.md`](archive/HANDOFFS-through-2026-09-26-3.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-26-3.md.verify.sh`](archive/HANDOFFS-through-2026-09-26-3.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 24 record(s), 2026-09-27 → 2026-09-30** into [`methodology/archive/HANDOFFS-through-2026-09-30.md`](archive/HANDOFFS-through-2026-09-30.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-09-30.md.verify.sh`](archive/HANDOFFS-through-2026-09-30.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 92 record(s), 2026-09-30 → 2026-10-04** into [`methodology/archive/HANDOFFS-through-2026-10-04.md`](archive/HANDOFFS-through-2026-10-04.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-10-04.md.verify.sh`](archive/HANDOFFS-through-2026-10-04.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 43 record(s), 2026-10-05 → 2026-10-08** into [`methodology/archive/HANDOFFS-through-2026-10-08.md`](archive/HANDOFFS-through-2026-10-08.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-10-08.md.verify.sh`](archive/HANDOFFS-through-2026-10-08.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.5.0.

**Archived 40 record(s), 2026-10-08 → 2026-10-14** into [`methodology/archive/HANDOFFS-through-2026-10-14.md`](archive/HANDOFFS-through-2026-10-14.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-10-14.md.verify.sh`](archive/HANDOFFS-through-2026-10-14.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.8.0.

**Archived 41 record(s), 2026-10-14 → 2026-10-21** into [`methodology/archive/HANDOFFS-through-2026-10-21.md`](archive/HANDOFFS-through-2026-10-21.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-10-21.md.verify.sh`](archive/HANDOFFS-through-2026-10-21.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.8.0.

**Archived 34 record(s), 2026-10-22 → 2026-10-25** into [`methodology/archive/HANDOFFS-through-2026-10-25.md`](archive/HANDOFFS-through-2026-10-25.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-10-25.md.verify.sh`](archive/HANDOFFS-through-2026-10-25.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.8.1.

**Archived 37 record(s), 2026-10-25 → 2026-10-30** into [`methodology/archive/HANDOFFS-through-2026-10-30.md`](archive/HANDOFFS-through-2026-10-30.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-10-30.md.verify.sh`](archive/HANDOFFS-through-2026-10-30.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.8.1.

```handoff
session: S1144
date: 2026-11-10
status: pending
active_task: Read CRAN's check page for 3.0.0 (5 flavors still on 2.0.0 at S1127's read of 2026-11-03: the three windows, r-patched-linux, r-release-linux) and record the result in the BACKLOG.md item (Mark's pick, picker option 1).
what_was_done: pending
commit: pending
```

```handoff
session: S1143
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 8
active_task: Settle the roxygen2 version that writes the generated files (renv library 8.1.1, DESCRIPTION 8.0.0; BACKLOG item found S1134, DECISION NEEDED; Mark's pick at the Phase 0 picker, option 1) and carry out Mark's ruling. Strict TDD. DONE; the BACKLOG item is removed.
what_was_done: Claim eb698b6af. Measured on git-archive copies of HEAD: roxygen2 8.1.1 changes 27 files (DESCRIPTION's version line; NAMESPACE's 139 one-line importFrom() grouped into 19, parseNamespaceFile() identical, 140 imports; the 25 data pages' usage data(x) to x, roxygen2 7.3.2's form before S113); 8.0.0 from a scratch library reproduces HEAD exactly; dated Posit snapshots served 8.1.0 by 2026-09-01 and 8.1.1 by 2026-10-31; no CI workflow runs roxygen2; none of five NAMESPACE text readers needs the one-line form. Mark: "Adopt 8.1.1 + guard test" (recommended), then the three TDD gates first try. RED fcf5327a5 (test_roxygenVersion.R fails on "8.0.0" vs "8.1.1"; skips with CI=true, in CRAN mode, with no DESCRIPTION). GREEN b85214194 (one document() run, byte-identical to the scratch run, plus contributing.qmd:61 roxygen2@8.1.1, which test_contributingGuide.R:172 ties to DESCRIPTION; 28 files in one commit, as S113's 30). The GREEN suite failed test_wordlist_coverage.R on speciesGestation from S1142's NEWS line (NEWS.Rmd:42), failing since 76351ce33; Mark: "Add it to WORDLIST", 6f9d049ab. REFACTOR 29c26a56f (recordedRoxygenVersion() in helper-packageCalls.R for the two reader copies, same return on three inputs; the S1110 comment reworded). Learning 1108.
next_steps: No follow-up owed. From BACKLOG.md: CRAN's check page for 3.0.0 (READY), the arm64 read-fix tests (READY; reaches CRAN only with a release), pedkindraw Phase 5 (Mark's License line first), runCalibration.R (repoint or retire), #138 scoping; a HANDOFFS.md trim is owed. Release and push timing are Mark's; 251 local commits are unpushed.
key_files: tests/testthat/test_roxygenVersion.R:15; tests/testthat/helper-packageCalls.R:72 recordedRoxygenVersion(); tests/testthat/test_contributingGuide.R:172; vignettes/articles/contributing.qmd:61; DESCRIPTION:92; NAMESPACE; inst/WORDLIST:587.
gotchas: test_wordlist_coverage.R reads NEWS.md, help and vignettes through spelling::spell_check_package() without naming them, so a grep for the tests that read a changed text file misses it: run it, or the suite, after the last text commit (Learning 1108). A roxygen2 update now fails test_roxygenVersion.R on a local run: measure document() on a git-archive copy, adopt it in a commit of its own, and change contributing.qmd:61 with it. devtools::check() printed no "Updating documentation" line, so run document() itself to see drift. HANDOFFS.md is 196,408 B against its 196,608 B warn line.
runtime_smoke: The runtime surface is the installed package's NAMESPACE and help. devtools::check() on the GREEN plus WORDLIST tree installed and loaded the package and ran examples and tests: Status OK, 0/0/0 (9 min). document() run again at HEAD changed nothing. Full suite under load_all after REFACTOR: 499 files, 4,567 blocks, 18,852 expectations, 0 failed, 0 errors, 226 skipped (7.8 min). lint_package() 0. The app was not started: no app code changed.
changelog_ref: 29c26a56f
commit: 29c26a56f
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results bc6a731f4763 · manifest d26a8cecc699 (run at 29c26a56f, the last work commit; load average 4.53 before and 5.80 after; perf_diagram_example_direct_seconds 3.7 s of 4.6)
```

```handoff
session: S1142
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 9
active_task: Fix qcStudbook() failing unless nprcgenekeepr is attached (speciesGestation read by its bare name in three functions; BACKLOG item found S1141; Mark's pick at the Phase 0 picker, option 1). Strict TDD. DONE; the BACKLOG item is removed.
what_was_done: Claim 036800c16. Measured first: the 25 data sets' 41 bare-symbol uses in R/ were 38 local variables and the three speciesGestation reads; the package's own convention is nprcgenekeepr::<name> (19 reads). On a scratch install of HEAD, qcStudbook(), checkParentAge(), getPotentialParents(), getSpeciesGestation(), getSpeciesMinBreedingAge() and the internal override merge all stopped unattached with "object 'speciesGestation' not found" and all ran after library(); a fresh-R run of all seven takes about 1 s. Mark: scope "Fix plus two tests" (recommended), the three TDD gates first try, "Let CRAN run it" for the new test file. RED c79c57b82 (tests/testthat/test_dataSetReads.R: bareDataReads() and two fixture blocks, a source scan over R/, a fresh-R block; failed 3 lines under load_all and 6 of 6 calls against the HEAD install). GREEN 205e3c2f6 (three reads now nprcgenekeepr::speciesGestation). REFACTOR 6b4b0ead9 (the three utils::globalVariables("speciesGestation") lines out; codetools::checkUsage() 0 notes) and 3665e1c48 (freshInstalledR() in tests/testthat/helper-freshR.R, shared with test_packageLoadLight.R; 26 lines out, 6 in; still fails 6 of 6 against the pre-fix install). NEWS 76351ce33 (General Fixes in the 3.0.0.9000 block). Mid-session Mark asked whether the new code is committed and pushed: committed, not pushed; origin/master is still ddf248c44 (S1114). Learning 1107.
next_steps: No follow-up owed by this fix. From BACKLOG.md: the roxygen2 8.1.1 decision (DECISION NEEDED), CRAN's check page for 3.0.0 (READY), the arm64 read-fix tests (READY; reaches CRAN only with a release), pedkindraw Phase 5 (Mark's License line first), runCalibration.R (repoint or retire), #138 scoping. Release and push timing are Mark's; nothing since S1114 is pushed (245 local commits after this close-out), so CI has not seen the clean-room code or this fix.
key_files: tests/testthat/test_dataSetReads.R:11 bareDataReads(), :44 and :78 fixture blocks, :87 source scan, :102 fresh-R block; tests/testthat/helper-freshR.R:6 freshInstalledR(); R/getSpeciesGestation.R:30, R/getSpeciesMinBreedingAge.R:41, R/loadSpeciesOverrides.R:133 (the fixed reads); tests/testthat/test_packageLoadLight.R (now calls the helper); NEWS.Rmd:40-48.
gotchas: The fresh-R blocks skip under devtools::test() and covr; they run in devtools::check(), R CMD check, CI and CRAN (test_dataSetReads.R is not on slowTestFiles.txt, by Mark's pick), so to see one locally install git archive HEAD into a scratch library and run test_file(<f>, package = "nprcgenekeepr", load_package = "installed") (Learning 1107). tools/pedigreeComparison/versionTiming.R:67 versionInput() still attaches the package: keep it while that harness runs 3.0.0, which has the bug. docs/research/cleanroom-vs-3.0.0-comparison-2026-11.md section 5 still calls the bug open (a dated record, left as written). tests/testthat/_problems/ holds older failure files that are not this session's. The NEWS line is not tagged "Script only": an app started with nprcgenekeepr::runGeneKeepR() without library() calls the same functions (read from the code, not run).
runtime_smoke: The package functions are the runtime surface. A fresh R on the GREEN install (scratch library, find.package() checked): all seven probe calls OK unattached and after library(). devtools::check() 0 errors, 0 warnings, 0 notes (10 min; its test log has no fresh-R skip, FAIL 0). Full suite under load_all 498 files, 4,566 blocks, 18,851 expectations, 0 failed, 0 errors, 226 skipped (8.4 min). lint_package() 0. NEWS readers (test_newsReleaseState.R, test_contributingGuide.R, test_workflowPathsIgnore.R) 0 failed. The app was not started: its code path calls the same functions, and library() users were never affected.
changelog_ref: 76351ce33
commit: 76351ce33
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 59a25b5db046 · manifest d26a8cecc699 (run at 76351ce33, the last work commit; load average 12.33 before and 12.15 after; perf_diagram_example_direct_seconds 3.93 s of 4.6)
```

```handoff
session: S1141
date: 2026-11-09
status: complete
self_score: 8
predecessor_score: 8
active_task: Compare nprcgenekeepr 3.0.0 with today's clean-room code (no kinship2-derived code): speed, memory footprint and numeric output (Mark's request at the Phase 0 picker, in place of the listed options). DONE.
what_was_done: Claim 69c35c22a. Scope (Mark, recommended options): also compare the timed runs' outputs; time the rewritten functions plus two app paths; Mark added "wait for a largely idle machine", set as CPU >= 80% idle and memory >= 50% free with no time limit. RED 568b41949 (test_versionTiming.R 35 blocks, 8 new harness blocks); GREEN ca01dc0b5 (timingHarness.R memory floor; versionTiming.R, timeVersion.R, runVersionTiming.R, summarizeVersionTiming.R); REFACTOR 267848906 (one scriptOption() for three identical option() copies, proved on 44 probes) and 24241c3c1 (packagesNamed(), projectRoot, npgLibReady() in helper-checks.R). Both versions installed from git archive into scratch libraries. Re-ran all 363 saved 3.0.0 results against today's code: identical. Timed runs 17:04-23:00 (157 runs, 30.7 min of process time): 20 of 20 output pairs identical; kinship, reportGV() and the layout same speed and memory; shrinkPedigree() 5.6-6.7x faster, a third of the memory, 3,000 animals 92 s vs 548 s (one 3.0.0 run without the limit). Report docs/research/cleanroom-vs-3.0.0-comparison-2026-11.md, results tools/pedigreeComparison/results/version/ (25ba45ecb). Found: qcStudbook() fails unless the package is attached (speciesGestation by bare name, 3.0.0 and today): BACKLOG item, 470a87b54. Learning 1106.
next_steps: No follow-up owed by this comparison. From BACKLOG.md: the new qcStudbook()-unattached bug (READY, Effort S; fix with TDD, then check other data sets read by bare name), the roxygen2 8.1.1 decision, CRAN's check page for 3.0.0, the arm64 read-fix tests, pedkindraw Phase 5, runCalibration.R (repoint or retire). Release timing is Mark's; nothing since S1114 is pushed.
key_files: tools/pedigreeComparison/versionTiming.R:24 versionCases(), :62 versionInput(), :84 versionRunPlan(), :106 keepValue(), :152 outputDifference(), :162 outputVerdict(), :189 versionComparisonTable(); tools/pedigreeComparison/timeVersion.R (child); tools/pedigreeComparison/runVersionTiming.R:45-48 (120 s, 32 GB, quiet rule); tools/pedigreeComparison/timingHarness.R:13 scriptOption(), :98 parseMemoryFree(), :117 waitForQuiet(); tools/pedigreeComparison/tests/helper-checks.R:28 packagesNamed(); docs/research/cleanroom-vs-3.0.0-comparison-2026-11.md; R/getSpeciesMinBreedingAge.R:41, R/getSpeciesGestation.R:30, R/loadSpeciesOverrides.R:133 (the bug).
gotchas: The scratch libraries die with the scratchpad; rebuild per the report's section 6. versionInput() attaches nprcgenekeepr before the example trim (the speciesGestation bug); remove that only after the bug is fixed and a run shows it unneeded. Kept results go to VALUES_DIR outside the repository (a 30,000-animal kinship matrix is 7 GB). The driver waits without limit for the quiet rule, so a busy machine looks like a hang: read versionRuns.csv's last 'started'. versionOutputs.csv says 'no result' for shrinking at 3,000; the 3.0.0 result is in the report, section 3.2. Sparse kinship's lower footprint has the same R heap peak; do not cite it as smaller results.
runtime_smoke: No package code changed (tools/, which is .Rbuildignore'd, docs, BACKLOG, ledgers). The driver ran end to end (157 runs, exit 0) and summarizeVersionTiming.R printed its table; tools/pedigreeComparison/tests all files 0 failed (versionTiming 35 with each library); lint_package() 0; the 8 suite files reading the changed files 0 failed (98 blocks).
changelog_ref: 25ba45ecb
commit: 25ba45ecb
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results fa1a27ae942c · manifest d26a8cecc699 (run at 25ba45ecb, the last work commit; load average 4.70 before and 5.30 after; perf_diagram_example_direct_seconds 3.48 s of 4.6)
```

```handoff
session: S1140
date: 2026-11-09
status: complete
self_score: 8
predecessor_score: 9
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phase 15, the closing session, DONE; the plan is complete (Mark's pick, picker option 1).
what_was_done: Claim 0053f8b7d. Measured first in scratch scripts: a whole-package sweep (no file matching a third-party original; 18 files sharing text with this package's own old derived functions), the 85 kinship2 lines and the verify grep's 17 lines in R/ read, citation() with Therneau as ctb (he drops out). Mark's rulings 771b34086: C22 Terry Therneau stays aut for 3.x.x (Mark clarified rather than picking: 'Since we released 3.0.0 with his code, he will stay as an author for 3.x.x. We will revisit authorship if we remove his code from a release version.'), C23 REUSE.toml history note, C24 the NEWS rewrite line with the C11, C13, C15 and C16 lines, C25 keep the sweep. RED c72cdbb7a (13 blocks in tools/cleanroom/test_similarity.R); GREEN aa76bca28 (sweepCode(), sharedStretches(), enclosingDefinition(), rmdCode(), rdExampleCode() in similarity.R; runSweep.R; results/sweep.tsv and sweep-stretches.tsv); REFACTOR 15f7a4501 (tokenRunHashes() shared with winnowFingerprints(), parserTokens(), readCode() moved; proved identical on 1,080 files); REUSE.toml and NEWS.Rmd/NEWS.md 076ce2c47; plan Phase 15 record, scoping doc status, BACKLOG (item removed, pedkindraw told, runCalibration.R item added) 4869bc363. Sweep: 1,235 swept (995 .R files, 25 R Markdown files' R code, 215 help pages' examples), 828,981 tokens, 0 third-party hits, 18 own-code files in 75 stretches, each read, none needing a change.
next_steps: The plan is complete; no clean-room phase is left. From BACKLOG.md: the roxygen2 8.1.1 decision (DECISION NEEDED), CRAN's check page for 3.0.0 (READY), the arm64 read-fix tests (READY), pedkindraw Phase 5 (its License line no longer waits on the rewrite), runCalibration.R (repoint at the cache's copies or retire). The first release after Phase 14 carries none of the derived code; its timing is Mark's, and nothing since S1114 is pushed, so CI has not seen batches A-C.
key_files: tools/cleanroom/similarity.R:311 sweepCode(), :378 sharedStretches(), :413 enclosingDefinition(), :440 rmdCode(), :464 rdExampleCode(), :61 parserTokens(), :285 tokenRunHashes(); tools/cleanroom/runSweep.R:28 (ownParts: the old derived functions of the cache's own copies); tools/cleanroom/test_similarity.R:339 (the 13 sweep blocks); tools/cleanroom/results/sweep.tsv and sweep-stretches.tsv; docs/planning/cleanroom-rewrite-plan.md section 2 C22-C25 and Phase 15's record (:712); NEWS.Rmd:16; REUSE.toml:6.
gotchas: runSweep.R sweeps git ls-files, so commit a new .R file before sweeping, and re-run it after editing tools/cleanroom/ (its own files are rows of sweep.tsv). runCalibration.R stops at 'kinshipGeneral is not defined' since 234f20fd3 (S1136); a byte-identical check of its output passes vacuously, so read its exit status. Never re-run fetchOriginals.R at HEAD (the cache would gain the clean-room files). Do not offer ctb for Therneau in a 3.x.x release (C22). NEWS wording gets no tests (S1115).
runtime_smoke: No package code changed this session (tools/, which is .Rbuildignore'd, docs, NEWS, REUSE.toml). runSweep.R ran end to end three times (tables byte-identical across GREEN's two runs); the full suite (4,562 blocks, 18,845 expectations, 0 failed, 0 errors), check() 0/0/0 and lint_package() 0 at 4869bc363.
changelog_ref: 4869bc363
commit: 4869bc363
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 1a6a0d0bdb67 · manifest d26a8cecc699 (run at 4869bc363, the last work commit; load average 20.76 before and 17.65 after; perf_diagram_example_direct_seconds 3.71 s of 4.6)
```
S1140 self-assessment (8/10): + measured before each question (the scratch sweep, citation() with ctb, fixture facts before RED), so C23-C25 and all three TDD gates went first try; a direct equivalence proof on 1,080 files for REFACTOR. - Mark had to clarify the Therneau question (my ctb recommendation went against his release-line view); the REFACTOR gate named a calibration byte-check that passed only because the script stopped first (caught in the log, replaced); GREEN's table missed runSweep.R itself; the RED gate said 26 old blocks (25).

```handoff
session: S1139
date: 2026-11-08
status: complete
self_score: 8
predecessor_score: 9
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phases 10, 11, 13 and 14 are DONE: Mark's container session for batch C (2026-11-07) and its integration here (S1139); shrinkPedigree() and .solveJointQP() are the clean-room code, with nine stretches Mark cleared under C4. Batches A, B and C are all in R/. Next: Phase 15, the closing session (READY, one session left, an estimate).
what_was_done: Claim 0a34ea796 (Mark's pick, picker option 1). Measured first: the delivered code re-run on this Mac from a copy of the work folder (acceptance 120 blocks, 534 expectations, and the implementer's 22 blocks, 0 failed; out/R and out/tests 0 lints); C4 against the 84 cached originals (shrinkPedigree.R raw 0.022, run 31; solveJointQP.R raw 0.016, run 44 and 42: nine stretches, all against this package's own old code); the swap on a scratch copy and its full suite (15 failures, all in the two blocks C20 retires; the grid's positions identical to the last bit); the diagram gate on the copy (3.51 s, today 3.69); the collation inside test_file() (English, so a C16 tie test fails today). Import: importBatch.R C, 11 files, shasum 11 OK and cmp identical; code 5744384df, the implementer's tests 61c72c198, evidence 024a553b8 (the two original transcripts moved to ~/cleanroom-evidence/C/, 2 OK), two cleaned transcripts d30424174 (a cleaner proved by reproducing A's and B's cleaned copies byte for byte), the session record and Mark's nine cleared stretches 53261b383 (Mark: clear all nine). RED 4e49b19ff (Mark: proceed): provenance with batch C's rows and a masked run, C15's six checks and C16's tie in test_shrinkPedigree.R, the solver repoint to the saved positions (1e-4) with C20's two blocks retired, penalty tables and grid from the package's solver; 31 expectations failing; a lazy-argument bug in penaltyMatrixOf() found by the run and fixed with force(). GREEN (Mark: proceed) e2bba9fb2 swap C1 shrinkPedigree(), 1cf8ce19d swap C2 .solveJointQP() with .solveSeparationQP() deleted; roxygen2 8.1.1's re-layout restored after checking the same exports, 140 import pairs and S3 methods. REFACTOR (Mark: full option) f33bc122f help text and comments, 7e41b0a62 solveJointQPReference() deleted, 0ab98c64c one shared saved-results reader (helper-cleanroomSaved.R). Plan and BACKLOG 1c538e4a4. Learning 1104.
next_steps: Plan Phase 15, the closing session (docs/planning/cleanroom-rewrite-plan.md Phase 15 and the Phase 14 'For Phase 15' note): similarity.R over every tracked .R file in R/, tests/, data-raw/, tools/ and vignettes/ against the originals, each finding read; Mark's attribution ruling (DESCRIPTION roles, REUSE.toml, help-page credits); the NEWS lines for kinship()'s C11 and C13 and shrinkPedigree()'s C15 and C16 (Mark's call on the wording, the NEWS checklist's release-state form); the scoping doc's status line; the BACKLOG item removed and its record moved to CHANGELOG.md; pedkindraw's item told Phases 8 and 10 are unblocked. Verify: the build-equivalent, the sweep's table, git grep -n 'verbatim\|ported from kinship2\|written by Terry Therneau' -- R. Picker alternatives: the roxygen2 decision (it still re-lays out 25 pages on every document()), CRAN's check page, the arm64 read-fix tests.
key_files: R/shrinkPedigree.R:4 (the specification comment) and the delivered helpers, then the help block, then shrinkPedigree(); R/makePedigreeDiagramData.R:1328 (the specification comment, five helpers, the help block, .solveJointQP()); tests/testthat/test_cleanroomProvenance.R (swaps table, stretchSpans(), unclearedRun()); tests/testthat/helper-perfCampaign.R:189 (diagramSolverCalls(), penaltyMatrixOf(), savedSolver(), expectSavedPositions()); tests/testthat/helper-cleanroomSaved.R; tests/testthat/test_shrinkPedigree.R (C15 and C16 blocks); cleanroom/ledger/C-implementation.md, C-cleared.tsv, C-import.sha256; docs/planning/cleanroom-rewrite-plan.md Phase 14 (Done S1139, For Phase 15).
gotchas: Both delivered files open with helpers, so a function's roxygen block must be moved to sit directly above it (roxygen attaches a block to the next function; shrinkPedigree()'s @export would otherwise go to .bitSize()). The provenance test compares only each function's own source (extractFunctionCode() takes the srcref), so comments above functions may change, bodies may not. The solver's position blocks read cleanroom/ and skip on CI and in check(); the route and penalty blocks run everywhere. A helper that mocks what its argument calls must force() the argument first. Never start R inside a scratch copy of the repository: delete its .Rprofile, start R at the project root and load_all() the copy. Never re-run fetchOriginals.R at HEAD.
runtime_smoke: The package's own code path ran: the full suite (4,562 blocks, 18,845 expectations, 0 failed, 0 errors, including the diagram tests through makePedigreeMatingLayout()); batch C's 120 acceptance blocks against the package namespace; the opt-in solver budget (NPRC_RUN_PERF=true) 3 blocks; the diagram gate on the example 3.87 s. The Shiny app was not opened: the Pedigree Diagram tab calls the same layout, whose positions are identical to the last bit on this Mac.
changelog_ref: 1c538e4a4
commit: 1c538e4a4
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 5243dd4a9705 · manifest d26a8cecc699 (run at 0ab98c64c, the last code commit; load average 9.00 before and 8.97 after; perf_diagram_example_direct_seconds 3.87 s of 4.6; perf_kinship_synthetic10000_peak_mb 456.2 of 502)
```
S1139 self-assessment (8/10): + measured before each question and gate (the scratch swap's full suite before RED, the gate timing, the nine stretches, the collation inside test_file()), so Mark's C4 ruling and all three TDD gates went first try; the transcript cleaner proved against A and B; two mutation probes of the masked-run rule. - my own RED helper's lazy argument counted two penalty tables (caught by the run before commit, fixed with force()); a first NAMESPACE comparison normalized the imports wrongly (redone pair by pair before trusting the restore); one probe wrote a stray file to /tmp outside the scratchpad (deleted).

```handoff
session: S1138
date: 2026-11-07
status: complete
self_score: 8
predecessor_score: 8
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phase 12 is DONE (S1138): spec D (.solveJointQP()) written into batch C's bundle under Mark's ruling C14, approved by Mark with spec C and exported as batch C to ~/cleanroom-work/C (bundle b55e54d7..., 20 files); Mark's image nprc-cleanroom rebuilt for C17. Next: Mark's container session for batch C (Phases 10 and 13 together), then the integration session (Phases 11 and 14, READY for Claude), then Phase 15.
what_was_done: Claim bc7644d41 (Mark's pick, picker option 1). Spec C's seven SHA-256 matched the plan's. Measured before the questions: today's .solveJointQP() byte for byte in a throwaway test container (OpenBLAS) against the Mac (R's own BLAS), up to 1.55e-6 raw units, 4 of 18 solves over C3's 1e-7; other orders: penalty rows 3.5e-6, constraints 4.1e-6, both 2.25e-5 (8 orderings, Mac and container), variables 4.4e-4; .solveSeparationQP() and .nonAnchorNodeResolver() as helper files fail C4 at raw 1.00 against the cache's copy of R/makePedigreeDiagramData.R, R/penaltyCrossprod.R passes (all three first written S1060, S673, S1073; no kinship2 origin); the 17 unusual inputs give 8 values, 6 quadprog errors naming an argument by position, 3 R internal errors, 1 warning; minSep is fixed at 1L and no export passes the weights. Mark's C18-C20 (10085eb54), each the recommended option, first try. RED a59341871 (test_spec.R: 8 of 42 blocks failing, exactly the new ones). GREEN cd7976899 (the helper, ALLOWED.md), e2f71129b (46 cases in makeAcceptanceData.R), 8c8dbde92 (the data at e2f71129b; spec C's four .rds written again byte for byte), 9976b190b (SPEC.md, budget.md, test-solveJointQP.R 53 blocks; RED's C18 wrapper fixed to keep the arguments). REFACTOR eb0d63812 (committedLines(), orphanUnitPedD(), helper-cases.R; Mark: all three). Review: SPEC.md's new parts shown in full; Mark asked for no changes and kept the helper's pmat (C21). Approval and export 996c9f5c0 (C-approval.md, C-export.sha256; shasum -c 20 OK). Mark's image rebuilt at his word, 9186f25e5 (d6af93ca33e5, 11 of 11 steps from the cache, packages identical to Z-image.md's, self-check 5 PASS on a copy of the export). Plan Phase 12 record and BACKLOG 2bffbbde3. Learning 1103.
next_steps: Mark runs cleanroom/container/run.sh C with his image nprc-cleanroom (d6af93ca33e5) as he ran A and B: one session for Phases 10 and 13 (the implementer delivers out/R/shrinkPedigree.R and out/R/solveJointQP.R), then collect-evidence.sh. Then the integration session here (Phases 11 and 14; the plan's Phase 12 'For Phases 11 and 14' note): import; test_cleanroomProvenance.R for C; swap R/shrinkPedigree.R:98-368 and .solveJointQP() (R/makePedigreeDiagramData.R:1414-1583); delete .solveSeparationQP() (:1607); repoint test_diagramSolverEquivalence.R, test_perfBudget_diagramSolver.R:77 and helper-perfCampaign.R to the saved positions with 1e-4; retire the unusual-input and solver-route blocks (C20); give the penalty-product blocks a source other than penaltyMatrixOf() before deleting solveJointQPReference(); the help text. Then Phase 15. Picker alternatives: the roxygen2 decision, CRAN's check page, the arm64 read-fix tests.
key_files: cleanroom/spec/C/SPEC.md (## .solveJointQP(): Terms, The separation rules, The objective, The solve); cleanroom/spec/C/tests/testthat/test-solveJointQP.R (neighbours(), shortfalls(), solversCalled(), withShuffledUnknowns()); cleanroom/spec/C/tests/testthat/helper-cases.R; cleanroom/spec/common/helpers/penaltyCrossprod.R, cleanroom/spec/common/ALLOWED.md; tools/cleanroom/makeAcceptanceData.R (spec D's section, solveJointQPCasesD()); tools/cleanroom/test_spec.R (committedLines(), todaysCodeC(), batchDCodeCommit 499280c15, movedPositions()); cleanroom/ledger/C-approval.md, C-export.sha256, C-image.md; docs/planning/cleanroom-rewrite-plan.md section 2 (C18-C21) and Phase 12 (Done S1138 and the two For notes).
gotchas: Start any diagnostic Rscript at the project root: from tools/cleanroom the renv library is not active (no quadprog), and an in-process test_dir() there reported a false '0 failing'. The container's OpenBLAS moves positions by up to 1.55e-6 from the Mac's, so position checks across machines use C18's 1e-4, never identical(). penaltyMatrixOf() (tests/testthat/helper-perfCampaign.R:214) truncates solveJointQPReference()'s body, so the integration needs another source for the penalty tables before the frozen copy goes. ~/cleanroom-work/C is Mark's until his session: self-check a copy (a run writes evidence/). An acceptance test listing defaults in the signature's order matches the old signature for 15 raw tokens and fails the export check. A function(...) test wrapper loses the formals.
runtime_smoke: n/a for the package (no R/ change; cleanroom/ and tools/ are build-ignored). The clean-room tools ran live: the acceptance tests in the test container (120 blocks: all failing with no code, none with today's code); the self-check 5 PASS with Mark's rebuilt image on a copy of the exported bundle.
changelog_ref: 2bffbbde3
commit: 2bffbbde3
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 23956ab544cf · manifest d26a8cecc699 (run at 2bffbbde3, load average 4.25 before and 3.57 after; perf_backfill_jmac_seconds 0.88 s of 1.3, so S1137's 11/12 was load; perf_diagram_example_direct_seconds 3.62 s of 4.6)
```
S1138 self-assessment (8/10): + measured before every question (today's code in the container against the Mac, the order effects, C4 on the planned helpers, the 17 unusual inputs, every input fact the text states, the timing), so four decisions, three gates and the approval went first try; the example's 'six rows' caught before Mark read it; the pmat lineage found and put to him. - a RED test wrapper with ... broke the arguments block (found at GREEN by a run); my own acceptance test's defaults list failed the export check; a diagnostic started in tools/cleanroom gave a false '0 failing'; SPEC.md edited during a Docker run (the two blocks that read it were rerun).

```handoff
session: S1137
date: 2026-11-06
status: complete
self_score: 7
predecessor_score: 8
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phase 9 is DONE (S1137): batch C's specification (cleanroom/spec/C/: SPEC.md for shrinkPedigree(), budget.md, test-shrinkPedigree.R, two case sets), approved by Mark, not exported: his ruling C14 merges batches C and D after their specifications, so spec D (Phase 12, next, READY for Claude) joins the same folder and one bundle goes out. Rulings C15 (clear errors for bad input), C16 (ties in byte order) and C17 (bitSize off the fingerprint list) were made this session. Phases 10-15 not started.
what_was_done: Claim 58e282892 (Mark's pick, picker option 1). Measured before each question: C and D's sizes and the A/B container times; today's shrinkPedigree() on bad input (R's internal messages; none in the package's datasets); 310 ties on the package's data, byte order and the locale agreeing on all; the container's R sorting as the Mac's (docker run of R in nprc-cleanroom:latest); bitSize's readers and kinship2's own use. Mark ruled C14 (a986e541c), C15-C17 (733734410) and the sire-and-dam case (3ed9f1990), each the recommended option, first try. RED 0a5644afd (test_nameScan.R C17 block; test_spec.R batch C, 9 blocks). GREEN e49c6cfff (fingerprints.txt, name-hashes.txt 77, runCalibration.R) 1d993cc23 (batchC() in makeAcceptanceData.R: 45 + 13 cases) dbb7313c3 (saved data) 100537962 (SPEC.md, budget.md, test-shrinkPedigree.R, 67 blocks). Test image nprc-cleanroom:test rebuilt (6f2eeac47d85). REFACTOR 7cd92299c (expectAllFail(), expectAllPass(), expectCaught(), expectSavedResults(), dataFilesOf(), expectInContainer(), prefixed()). Mark accepted SPEC.md, all ten checks' wording, check 4's kept text, no source cited. Plan and BACKLOG 6ec77f55c. Learning 1102.
next_steps: Plan Phase 12, spec D (docs/planning/cleanroom-rewrite-plan.md Phases 12-14 and the Phase 9 "For Phase 12" note): first confirm spec C's seven files still have the SHA-256 the plan records (SPEC.md c871d94b...); read .solveJointQP() (R/makePedigreeDiagramData.R:1414) and confirm .solveSeparationQP() (:1607) and .penaltyCrossprod() (R/penaltyCrossprod.R:24) have no derived origin before supplying them in spec/common/helpers/; state the objective, weights, constraints and the 1e-7 tolerance (C3); write D's SPEC sections, cases and tests into cleanroom/spec/C/ (extend setsC and the "spec/C holds batch C's files" block in tools/cleanroom/test_spec.R); after Mark approves, write cleanroom/ledger/C-approval.md for the whole bundle and export batch C. Before Mark's container session, rebuild his image: docker build -t nprc-cleanroom cleanroom/container. Or the roxygen2 8.1.1 decision (BACKLOG).
key_files: cleanroom/spec/C/SPEC.md:78 (checks 1-10), :157 (the removal pass), :183 (the three trims); cleanroom/spec/C/tests/testthat/test-shrinkPedigree.R:81 (withArgs, then the check blocks); tools/cleanroom/makeAcceptanceData.R:180 (prefixed), batchC(); tools/cleanroom/test_spec.R (referenceChecksC, todaysCodeC, batchCCodeCommit ff8f3c941, expectSavedResults); tools/cleanroom/results/fingerprints.txt:1; cleanroom/container/name-hashes.txt; docs/planning/cleanroom-rewrite-plan.md Phase 9 "Done S1137".
gotchas: Rerun python3 methodology/quality_ratchet.py --run on an idle machine before anything else: S1137's run was 11/12 under load (see quality_ratchet). Mark's image nprc-cleanroom (529e1491fe17) still holds the old name-hashes.txt: self-check line 3 would fail on bitSize until it is rebuilt. exportBatch.R needs ledger/C-approval.md naming the final bundle's digest, so it is written only when spec D is in. todaysCodeC() carries isFounder() from R/isFounder.R, which the delivered code may not call (the spec states the founder rule). utils::modifyList() merges lists recursively: replacing a data frame argument by a list merges it back, and a NULL value deletes the element. C15 and C16 change shrinkPedigree() for users at integration and owe a NEWS line at Phase 15. The 213 lints under cleanroom/delivered/ are the implementers' own tests, kept as delivered.
runtime_smoke: n/a for the package (no R/ change; cleanroom/ and tools/ are build-ignored). The clean-room tools ran live: the acceptance tests in the rebuilt container nprc-cleanroom:test, no code 67/67 failing and today's code plus the reference 0 failing; self-check 5 PASS with bitSize in SPEC.md.
changelog_ref: 6ec77f55c
commit: 6ec77f55c
quality_ratchet: 11/12 pass · 1 fail · 0 unmeasured · results 91ebbf042c04 · manifest d26a8cecc699 (run at 6ec77f55c; the fail is perf_backfill_jmac_seconds, 3.18 s of 1.3, measured at load average 136 to 154 while another project's vitest run took the CPUs; R/, DESCRIPTION and NAMESPACE are unchanged since S1136's 12/12 at 01acee882, so load is the likely cause, an inference: a 25-minute wait for load below 12 gave up at 48.7, so no idle rerun was made; no threshold changed)
```
S1137 self-assessment (7/10): + measured before every question and gate, so five rulings and three gates went first try, and the container's sort was run in the image rather than inferred. - a "76 s" timing from an instrumented probe told to Mark in prose (36.4 s plain), a commit message's "84 hashes" written before counting (77, amended), and a modifyList() test-helper bug and a cycle case breaking C15, both found by running rather than reading.


```handoff
session: S1136
date: 2026-11-06
status: complete
self_score: 8
predecessor_score: 8
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phases 7 and 8 are DONE: Mark's container session implemented batch B (2026-11-06, one session, stopped at GREEN) and S1136 integrated it, so kinship() (with Mark's C11 errors for malformed input and C13's fatherId/motherId) and mzTwinGroups() are now the clean-room code, guarded by tests/testthat/test_cleanroomProvenance.R. Next is Phase 9, spec C (shrinkPedigree()), READY for Claude; Phases 9-15 not started.
what_was_done: Claim 58e624882 (Mark's pick, picker option 1). Mark confirmed Phase 7 finished (container cleanroom-B, image sha256:529e1491fe17..., self-check 5 PASS, implementer RED db3ef2f and GREEN 09cea71, 06:36-06:45 UTC). Measured before asking: the Mac re-check (acceptance 208 blocks, 421 expectations, 0 failed; own tests 15 blocks 0 failed; out/R 0 lints); C4 (mzTwinGroups() raw 0, run 19; kinship() raw 0.010, run 29, two stretches fixed by SPEC.md against only the cache's copies of this package's own old kinship()); the two batch-B gates on a swapped copy; R CMD check's dependency check (methods:: undeclared); a full read on a swapped copy (17 failed, 4 errors, all in blocks RED then covered or GREEN kept). Mark ruled: clear both stretches; read the saved results from cleanroom/; delete the help page's Author lines. Import 917bf6443 3a0de3261 ee28939e7 e093fabb1 (C8: the implementer had set its git author to Mark's login email, so the cleaned transcript replaces it with "<email removed>"; the original is in ~/cleanroom-evidence/B/). RED 35b80f04b (provenance rows; C13 block; C11 block; grid/sparse/checked blocks against cleanroom/spec/B; three fallback blocks retired; test_spec.R's B code from git at 22b1967d2). GREEN 234f20fd3 (R/kinship.R, methods in Imports) 622bfd8ea (R/mzTwinGroups.R). REFACTOR 9500859be (help text per section 4.9 and C13; 25 pages, NAMESPACE and DESCRIPTION's roxygen2 line restored, NAMESPACE's 380 entries identical to 8.1.1's) 01acee882 (kinshipReference() deleted, reportGVReference() calls kinship()). Plan and BACKLOG ce90b2f64. Learning 1101.
next_steps: Plan Phase 9, spec C (docs/planning/cleanroom-rewrite-plan.md section 5, Phases 9-11), the way S1133 and S1135 wrote A and B: probe shrinkPedigree() (R/shrinkPedigree.R:98-368, unchanged since S1130) and its 7 helpers on edge cases before RED, state the sort and tie rules exactly (scoping doc 7.4), add batch C's cases to tools/cleanroom/makeAcceptanceData.R, write cleanroom/spec/C/, and ask Mark at the start whether to merge C and D (one spec, container and integration session instead of two each). Never re-run fetchOriginals.R at HEAD. Or the roxygen2 8.1.1 decision (BACKLOG).
key_files: cleanroom/ledger/B-implementation.md, cleanroom/ledger/B-cleared.tsv, cleanroom/ledger/B-import.sha256; R/kinship.R:79 (delivered code; kinship() at :83), R/mzTwinGroups.R; tests/testthat/test_kinshipMemoryEquivalence.R:163 (C11 cases), :203 (C11 block), :251 (saved-result blocks); tests/testthat/test_kinship.R:220 (sparse twins), :237 (C13); tests/testthat/test_cleanroomProvenance.R:26 (swaps); tools/cleanroom/test_spec.R (todaysCodeB, batchBDataCommit); tests/testthat/helper-perfReference.R:80 (reportGVReference); docs/planning/cleanroom-rewrite-plan.md Phase 8 "Done S1136".
gotchas: The repointed kinship blocks skip on CI and in check() (no cleanroom/), as the provenance test does; CI still runs test_kinship.R and 54 other files calling kinship(). C11 and C13 owe the Phase 15 NEWS line. kinship()'s twinRelations help still says the function has no sex argument (it has one since chrtype "x"); not fixed, not asked. tools/cleanroom/runCalibration.R reads R/, so it no longer reproduces S1131's calibration. In zsh, `while read -r sum path` clobbers PATH, and a word starting with = is an expansion. Linting a file outside the project uses lintr's defaults (copy .lintr beside it). document() still needs the roxygen2 8.1.1 restore.
runtime_smoke: The real app in Chrome against a scratch install of 01acee882 (its kinship() takes fatherId): test-e2e-genetic-value-module.R 7 blocks and test-e2e-twin-relations-cross-tab.R 1 block (a twin file uploaded, the Summary Statistics kinship export corrects the MZ pair), 0 failed, 0 skipped.
changelog_ref: ce90b2f64
commit: ce90b2f64
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 2bd3e6b566c3 · manifest d26a8cecc699 (run at 01acee882, load average 4.65 before and 3.56 after; reportGV 0.18 s of 0.3, kinship memory 456.3 MB of 502, tarball 3.48812e+06 B)
```
S1136 self-assessment (8/10): + measured before every question and gate (the Mac re-check, the C4 stretches traced to SPEC.md, the gates, the dependency check, a full read on a swapped copy that found the unplanned breaks), so three questions and three gates went first try; C8 applied to an email the implementer put in its own commands. - zsh slips (a `path` loop variable, `echo ===`) and one shasum check run from the wrong folder cost calls.

```handoff
session: S1135
date: 2026-11-05
status: complete
self_score: 7
predecessor_score: 8
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phase 6 is DONE (S1135): batch B's specification (cleanroom/spec/B/: SPEC.md for kinship() and mzTwinGroups(), budget.md, two acceptance test files, four case sets), approved by Mark and exported to ~/cleanroom-work/B, with his rulings C11-C13. Phase 7, the implementer session in the container, is Mark's; Phase 8, integration here, follows it. Nothing is in progress.
what_was_done: Claim acb97a8d9 (Mark's pick, picker option 1). Measured before asking: today's kinship() sends ten malformed inputs to its old fallback (6 give R's internal messages, 3 a wrong matrix, sparse = 0 the right one; no R/ caller passes them); "All id values must be unique" is in Therneau 2003, kinship 1.1.3 and kinship2, "invalid sex vector" in kinship2. Mark ruled C11 (clear new errors) and C12 (keep both), first try; recorded a874cac35. Strict TDD, slice 1, the tools: RED f4a56aa3f (11 tests), GREEN 03ce3367c (cleanroom/spec/common/helpers/valuesDigest.R; errorOf() and digestOf() in tools/cleanroom/makeAcceptanceData.R; the tests' loader sources helpers/; ALLOWED.md), REFACTOR 084827c95 (local names no longer shadow base functions). Slice 2, spec B: RED 47747edff (9 test_spec.R blocks), GREEN 22b1967d2 (helpers/sexCodes.R), 0bc9e0dc7 (batch B builders and cases), 815b7cb08 (expected), 2eb2494c3 (SPEC.md, budget.md, test-kinship.R, test-mzTwinGroups.R), REFACTOR 81a7deb49 (expectExportClean, expectMadeAgain, expectSelfCheck, unknownIds). Check 9's wording a8d444978. Mark reviewed SPEC.md in full and asked for camelCase argument names; asked where the dots came from (Therneau 2003, not kinship2's dadid/momid); ruled C13 (dd8fa9975); RED ba9ebdd25, GREEN 5dad70154, REFACTOR read with no edit. Approval and export b1cb405c0 (bundle 985c88ee..., 20 files, shasum -c 20 OK). Plan Phase 6 DONE and BACKLOG in the close-out commit. Learning 1100. No package code.
next_steps: Phase 7 is Mark's (docs/planning/cleanroom-rewrite-plan.md section 5): /Users/rmsharp/Development/nprcgenekeepr/cleanroom/container/run.sh B, claude, the self-check first, the implementer to GREEN and REFACTOR, then /opt/cleanroom/collect-evidence.sh after leaving Claude Code (cleanroom-A was still up at close; run.sh B names its container cleanroom-B). Then Phase 8 here: Rscript tools/cleanroom/importBatch.R B; RED test_cleanroomProvenance.R rows for B's files; GREEN swap all of R/kinship.R and R/mzTwinGroups.R (keep mzTwinIdsAbsentMessage); rewrite the two tests that call kinshipGeneral(); repoint test_kinshipMemoryEquivalence.R to cleanroom/spec/B/cases (names grid:, sparse:, checked:; the three example cases in kinshipDigest.rds) with C11's messages for its unusual-input block; delete kinshipReference(); kinship()'s help text for C13; the build-equivalent and the ratchet (the two batch-B gates). Or the roxygen2 8.1.1 decision.
key_files: cleanroom/spec/B/SPEC.md:96 (checks), cleanroom/spec/B/SPEC.md:143 (the method), cleanroom/spec/B/SPEC.md:244 (mzTwinGroups); cleanroom/spec/B/tests/testthat/test-kinship.R:102 (C11 checks), :168 (memory budget); cleanroom/spec/common/helpers/valuesDigest.R:8; tools/cleanroom/makeAcceptanceData.R:73 (errorOf), :722 (batchB); tools/cleanroom/test_spec.R:380 (referenceChecksB), :200 (expectExportClean); cleanroom/ledger/B-approval.md:3; docs/planning/cleanroom-rewrite-plan.md:496 (Done S1135), :509 (For Phase 8).
gotchas: C11 and C13 change kinship()'s user-visible interface at Phase 8 (new errors on malformed input; fatherId/motherId), so its help page changes there and the Phase 15 NEWS line names both; CRAN reverse dependencies were not checked (the dated repository has no package index). test_kinshipMemoryEquivalence.R's unusual-input block will fail after the swap until repointed. makeAcceptanceData.R B carries copies of that test's builders (drop the test's copies at Phase 8). The match.arg() message has curly quotes in a UTF-8 session. Docker blocks of another batch collide with a container of the same name: run docker ps, and use test_file(desc =) for one block. A probe with a length-1 NA parent vector takes kinship()'s length-mismatch path. SESSION_NOTES.md is 54.4 KB, near the Read tool's one-call limit.
runtime_smoke: n/a for R/ (no package code changed). The container ran for real: test_spec.R's two batch B Docker blocks with NPRC_RUN_DOCKER=true on the final bundle: self-check 5 PASS; 208 acceptance blocks all failing with no code and 0 failing with today's code plus C11's checks, memory test included.
changelog_ref: 338c03e38
commit: 338c03e38
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results c6d31f73b036 · manifest d26a8cecc699 (run at b1cb405c0 with the Mac at load average 18.6 before and 14.2 after; kinship memory 456 MB of 502, reportGV 0.25 s of 0.3; tarball 3.49221e+06 B)
```
S1135 self-assessment (7/10): + every scope question measured first (the ten malformed inputs, where each message and the dotted names come from, the callers, the result sizes) and answered first try; all nine TDD gates first try; the generic data tool left unchanged (two wrappers); the container run on the final bundle. - the spec kept father.id/mother.id behind a nolint line although STYLE.md says camelCase, which Mark corrected at the review (C13); one probe used length-1 NA parents and measured the wrong path; check 9's wording was fixed only while preparing the review. Predecessor S1134: 8/10 (clear order and the docker ps gotcha; it did not say that makeAcceptanceData.R could not save errors or results over 1 MB, which spec B needed).

```handoff
session: S1134
date: 2026-11-05
status: complete
self_score: 8
predecessor_score: 9
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phases 4 and 5 are DONE: Mark's container session implemented batch A (2026-11-05) and S1134 integrated it, so dataframe2string() (with its new helper .padCells()) and .extractKinship2Structure() are now the clean-room code, guarded by tests/testthat/test_cleanroomProvenance.R. Next is Phase 6, the specification of batch B (kinship(), mzTwinGroups()). Nothing is in progress.
what_was_done: Claim 1d13222ca (Mark's pick, picker option 1). Mark confirmed Phase 4 finished (container cleanroom-A, image sha256:529e1491fe17..., self-check 5 PASS, implementer RED 1d4cd6b and GREEN c09418f, Mark stopped at GREEN). Rscript tools/cleanroom/importBatch.R A: 10 files; code and import record d074571d6, the implementer's tests b4613a435, evidence and the cleaned transcript 642f3d1f0 (43 records, 8 signatures removed, no email or account ID; the original in ~/cleanroom-evidence/A/), the record cleanroom/ledger/A-implementation.md and A-cleared.tsv 59ba97609. Mac re-check: acceptance 63 blocks and own tests 31 blocks, 0 failed; out/R 0 lints (out/tests 128, as delivered). C4 measured before RED: dataframe2string() raw 0 run 23, .padCells() raw 0 run 14, .extractKinship2Structure() raw 0.075 run 24, one 24-token stretch (its last statement, every name fixed by SPEC.md) against only nprcgenekeepr-6652419a7/comparePedigreeStructure.R; Mark cleared it as trivial, first try. RED 8ff5c9b98: test_cleanroomProvenance.R (import hashes; each delivered function defined once in R/ with the delivered text; C4 against the cache apart from cleared stretches), 5 of 10 failing as intended; test_spec.R's todaysCodeA() reads every function of R/dataframe2string.R. GREEN c450be3ab (R/dataframe2string.R:27-72) and c01d0f9ec (R/comparePedigreeStructure.R:56-83), text byte for byte as delivered; 11 of 11 pass; four mutation probes each caught. REFACTOR 26b7f609d: help text no longer names print.data.frame or kinship2's spouselist logic; the stringi @importFrom lines go (NAMESPACE drops stri_pad_both); roxygen2 8.1.1's re-layout of 25 pages, NAMESPACE and DESCRIPTION restored (its message says 26 pages; it was 25). Plan and BACKLOG e0c131ef6 (Phase 6 note on the cache; new item on roxygen2 8.1.1). Learning 1099.
next_steps: Plan Phase 6, spec B (docs/planning/cleanroom-rewrite-plan.md section 5, Phases 6-8): the way S1133 did batch A. Probe today's kinship() (every chrtype, sparse and twinRelations path, its errors and warnings) and mzTwinGroups() on edge cases before RED; put the error-text question (plan section 2, "Still open") to Mark; add batch B's cases to tools/cleanroom/makeAcceptanceData.R test-first (tools/cleanroom/test_acceptanceData.R); write cleanroom/spec/B/ (SPEC.md, budget.md from plan section 3.4, acceptance tests, also covering test_kinshipMemoryEquivalence.R's grid for C3's repoint); show them failing with no code; Rscript tools/cleanroom/exportBatch.R B --check; Mark's approval; export. Do not re-run fetchOriginals.R at HEAD (plan Phase 6 note). Or decide the roxygen2 8.1.1 item first, or pedkindraw plan Phase 5 from its clone (License line first).
key_files: tests/testthat/test_cleanroomProvenance.R (swaps :26, functionsInOrder :56, unclearedMatches :65, blocks :84 :106 :132; a new batch adds rows to swaps); R/dataframe2string.R:26 (dataframe2string) and :58 (.padCells); R/comparePedigreeStructure.R:51-79 (.extractKinship2Structure); cleanroom/delivered/A/ (R, tests, evidence); cleanroom/ledger/A-import.sha256, A-cleared.tsv (file, original, tokens, clearedBy, session), A-implementation.md, A-transcript-cleaned.jsonl; tools/cleanroom/test_spec.R:237 (todaysCodeA); tools/cleanroom/similarity.R (tokenizeCode, compareCode, extractFunctionCode, assignedFunctionName); tools/cleanroom/fetchOriginals.R:171 (nprcCommit = "HEAD"); docs/planning/cleanroom-rewrite-plan.md (status line, Phases 4-6).
gotchas: Never re-run tools/cleanroom/fetchOriginals.R at HEAD now: it adds a nprcgenekeepr-<commit>/ folder holding the clean-room dataframe2string.R and comparePedigreeStructure.R, and test_cleanroomProvenance.R then fails C4 against them; the cache's nprcgenekeepr-6652419a7/ already holds B's, C's and D's files as they are today (cmp). devtools::document() runs the renv library's roxygen2 8.1.1 (DESCRIPTION says 8.0.0): after it, restore DESCRIPTION, the 25 data pages and NAMESPACE (git diff --name-only | xargs git restore --), then make the intended NAMESPACE edit by hand and compare parseNamespaceFile() directives. extractFunctionCode() stops when the function is absent; definedFunctionNames() de-duplicates. The provenance test's C4 block takes about 4 s (84 originals). The original A transcript is in ~/cleanroom-evidence/A/transcripts/-work/, off the repository. Mark's cleanroom-A container was still up at close (--rm; leaving the shell removes it); run docker ps before test_spec.R's Docker blocks. zsh does not split an unquoted $list (use xargs).
runtime_smoke: dataframe2string() and .extractKinship2Structure() have no app caller (git grep R/); devtools::check() ran dataframe2string()'s example (0 errors, 0 warnings, 0 notes); the swapped code ran in the full suite (18,866 expectations, 0 failed, 0 errors), in test_comparePedigreeStructure.R's kinship2 comparisons (132 expectations) and in test_spec.R's acceptance and make-again blocks on the package's code.
changelog_ref: e0c131ef6
commit: e0c131ef6
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 4f3503c3952d · manifest d26a8cecc699 (run at 26b7f609d with the Mac 60% idle before and 33% after; tarball 3.49229e+06 B)
```

```handoff
session: S1133
date: 2026-11-05
status: complete
self_score: 7
predecessor_score: 8
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phase 3 is DONE (S1133): batch A's specification (cleanroom/spec/A/: SPEC.md, budget.md, two acceptance test files, 37 + 24 cases with today's results), approved by Mark and exported to ~/cleanroom-work/A, with Mark's rulings C9-C10. Phase 4, the implementer session in the container, is Mark's; Phase 5, integration here, follows it. Nothing is in progress.
what_was_done: Claim 4575e3b44 (Mark's pick, picker option 1). Probed today's dataframe2string() and .extractKinship2Structure() on edge cases before RED; asked Mark two scope questions, both first try: C9 keep the one-column run-together line (data.frame(a = 1:3), row names left out, gives "a123"), C10 keep base R's two empty-table sentences. Strict TDD in two slices, all 8 gates via AskUserQuestion, first try. Slice 1, tools/cleanroom/makeAcceptanceData.R: RED 6ece7a878 (test_acceptanceData.R, 21 blocks), GREEN dff922ee2 (acceptanceResults, writeAcceptanceData, makeAcceptanceData, uncommittedCode, command line; also fixed a RED test defect from a scripted rename, a list key named scaleBy for scale), REFACTOR 6a89bc9f1 (allFiles() for two listed() copies; runScript() shared in helper-cleanroom.R). Slice 2, cleanroom/spec/A/: RED 7a7eb52ea (test_spec.R batch A section, 10 blocks; its message wrongly said all 10 Z blocks passed: Z's 2 Docker blocks failed on Mark's running cleanroom-Z container), GREEN 1279815db (batch A cases, 4 .rds from committed R/) and b7a199a21 (SPEC.md, budget.md, test-dataframe2string.R, test-extractKinship2Structure.R, helper-delivered.R), REFACTOR ec341d22f (batchWorkCopy() and inContainerFor() for Z too; helper-delivered.R moved to spec/common/tests/testthat/; the gate's predicted digest change did not happen). Mark reviewed SPEC.md in full and four points (format.data.frame() named, stringi's two measures named, C9-C10, kinship2 never named) and approved; approval record and export ad765b1bc (bundle 3f4200f22de7..., 14 files, shasum -c 14 OK). Plan section 2 C9-C10, Phase 3 DONE, BACKLOG BLOCKED on Phase 4: e88f30d5d. Learning 1098. No package code.
next_steps: Phase 4 is Mark's (docs/planning/cleanroom-rewrite-plan.md section 5): leave the S1132 cleanroom-Z shell (it has --rm), then /Users/rmsharp/Development/nprcgenekeepr/cleanroom/container/run.sh A, claude, the self-check first, the implementer to GREEN and REFACTOR, then /opt/cleanroom/collect-evidence.sh after leaving Claude Code. Then Phase 5 in this repository: Rscript tools/cleanroom/importBatch.R A; RED tests/testthat/test_cleanroomProvenance.R for both functions (delivered text recorded in cleanroom/ledger/, C4 met); GREEN swap R/dataframe2string.R:27-72 and R/comparePedigreeStructure.R:56-83 (the delivered out/R/extractKinship2Structure.R holds the dotted function) and their roxygen text, devtools::document(); the build-equivalent and the ratchet. Clean the transcript as C8 says before committing it. Or pedkindraw plan Phase 5 from its clone (License line first).
key_files: tools/cleanroom/makeAcceptanceData.R (caseResult, acceptanceResults, writeAcceptanceData, stagedRds, makeAcceptanceData, uncommittedCode; batch A: frameCasesA, parentPositions, pedigreeCasesA, batchA, acceptanceCases); tools/cleanroom/test_acceptanceData.R; tools/cleanroom/test_spec.R (batchWorkCopy, inContainerFor, setsA, todaysCodeA, the batch A section); tools/cleanroom/helper-cleanroom.R (runScript); cleanroom/spec/A/SPEC.md; cleanroom/spec/A/tests/testthat/; cleanroom/spec/common/tests/testthat/helper-delivered.R; cleanroom/ledger/A-approval.md, A-export.sha256; docs/planning/cleanroom-rewrite-plan.md (section 2 C9-C10; section 5 Phase 3 DONE paragraph).
gotchas: run.sh names every container cleanroom-<batch>, so test_spec.R's Z Docker blocks fail while Mark's S1132 cleanroom-Z shell is open, and a test of batch A would collide with Mark's Phase 4 session the same way: run docker ps first. Deliver a dotted function in a file without the dot: the loader's list.files() and lintr::lint_dir() skip dot files. makeAcceptanceData.R refuses while R/ has uncommitted changes, so test_spec.R's make-again block fails then. An .rds records the R version that wrote it; compare data by value. A scripted rename can change list keys too: read the diff. Still open from S1132: whether the brief's done criterion lints out/tests as well as out/R. SESSION_NOTES.md was cut to 54,348 B to stay inside the Read tool's one-call limit (about 55,000 B).
runtime_smoke: n/a for R/ (no package code changed). The container ran for real: test_spec.R with NPRC_RUN_DOCKER=true: A's self-check 5 PASS, A's acceptance tests 63 of 63 failing with no code and 0 failing with today's code inside the container; the bundle exported to ~/cleanroom-work/A and checked with shasum -c.
changelog_ref: e88f30d5d
commit: e88f30d5d
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 7d0d7e32474e · manifest d26a8cecc699 (run at e88f30d5d with the Mac 12.8% idle before and 3.2% after, from Spotlight indexing, a backup and another project's tests; tarball 3.49004e+06 B)
```

```handoff
session: S1132
date: 2026-11-05
status: complete
self_score: 8
predecessor_score: 8
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phase 2 is DONE (S1132): the container (cleanroom/container/), the export and import scripts (tools/cleanroom/exportBatch.R, importBatch.R), the shared name rule (cleanroom/container/nameScan.R), the implementer brief (cleanroom/spec/common/) and Mark's dry run on toy batch Z (clampValues()), with Mark's rulings C5-C8. Phase 3, the specification of batch A, is the READY pickup (BACKLOG.md top item); it needs no Docker.
what_was_done: Claim 2308762f4 (Mark's pick, picker option 1; scope: whole Phase 2). Docs check of Claude Code settings by a helper agent; Mark ruled C5 managed deny rules in /etc/claude-code, C6 SHA-256 of fingerprint names in the image. Strict TDD in three slices, all 9 gates via AskUserQuestion, first try. Slice 1: RED 07827ae24 (test_nameScan.R, test_bundle.R; 45 blocks), GREEN 9e756eb9b (nameScan.R, name-hashes.txt 78 hashes, exportBatch.R, importBatch.R), REFACTOR 192ac28bc (copyFiles, holdsFiles, manifestLines). Slice 2: RED d030d1964 (test_container.R, 22 blocks, Docker block NPRC_RUN_DOCKER=true), GREEN 8b1a03d88 c25be44c6 (Dockerfile on rocker/r-ver:4.6.2 by digest, Ubuntu 26.04 resolute; forbidden-packages.txt; managed-settings.json; entrypoint.sh; firewall.sh; run.sh; selfcheck.sh; collect-evidence.sh). Line 3 found autohint, coxme, bdsmatrix in 8 base-image files; Mark ruled C7 delete them; 4 more dpkg records surfaced, 12 deleted, told Mark after. REFACTOR 6f0a2992b cf437c47b (packages.R; runCommand()). Slice 3: RED 81fbeafd0 (test_spec.R, 12 blocks), GREEN 72a3f35ef 04be7922c 707245706 (brief CLAUDE.md, TDD.md, STYLE.md, .lintr, ALLOWED.md; spec/Z), REFACTOR cebd0fd2f. Mark approved Z (digest 0ee18109...); export and image nprc-cleanroom sha256:529e1491fe17 7335b3eb2. Dry run by Mark: login needed claude auth login (465-char URL broke on copy); self-check 5 PASS; WebSearch and WebFetch absent from the tool list; /mcp none; implementer RED 3c7e80a, GREEN 5ddaf5c, Mark stopped at GREEN. Import 7 files 733f12d40; Mac re-check acceptance 26, own 91, 0 failed, C4 raw 0 run 20. Mark ruled C8 cleaned transcript (45 records, signatures removed; original in ~/cleanroom-evidence/Z/), screenshots committed 397ad9216 689db9e3d. Plan and BACKLOG c583342b9. Learning 1097.
next_steps: Plan Phase 3 (docs/planning/cleanroom-rewrite-plan.md section 5, batch A): write tools/cleanroom/makeAcceptanceData.R test-first (saves today's results of dataframe2string() and .extractKinship2Structure() on chosen inputs as version-3 .rds, plan section 4.2); write cleanroom/spec/A/SPEC.md in prose with no code, names or control flow from the originals (dataframe2string() derives from base R's print.data.frame/format.data.frame; .extractKinship2Structure() from kinship2), plus cases/, expected/, tests/testthat/ with a helper-delivered.R like spec/Z's; show the acceptance tests failing in Rscript --vanilla with no implementation; Rscript tools/cleanroom/exportBatch.R A --check clean; ask Mark the error-text question per message (plan section 2 still-open list); Mark reviews and approves (ledger/A-approval.md). Or pedkindraw plan Phase 5 from its clone (License line first).
key_files: docs/planning/cleanroom-rewrite-plan.md (section 2 C5-C8 rows; 4.3 container and its S1132 as-built list; 5 Phase 2 DONE, Phase 3); cleanroom/container/Dockerfile:7 (base digest), :29-41 (the 12 deleted files), :46 (packages.R record); cleanroom/container/selfcheck.sh (lines 1-5; line 3 hash scan); cleanroom/container/nameScan.R (nameCore, wordVariants, scanText, writeNameHashes); tools/cleanroom/exportBatch.R (bundleFiles, checkBundle, requireApproval, exportBatch, copyFiles, holdsFiles); tools/cleanroom/importBatch.R (requireUnchangedBundle, refuseLinks, deliveredFiles); cleanroom/spec/common/CLAUDE.md:27-61 (the nine rules); cleanroom/spec/Z/ (the model for spec/A); cleanroom/ledger/Z-dryrun.md (the dry run record); tools/cleanroom/helper-cleanroom.R (runCommand, dockerReady, imageTag).
gotchas: An inner # nolint end closes every open nolint range, a file-level one too (hit twice): use # nolint next:. lintr::lint_dir('cleanroom') lints the git-ignored originals (10,967 lints): lint git ls-files 'cleanroom/*.R'. delivered/Z's own test keeps one lint (structure(), line 61), unchanged by rule; the brief's done criterion lints only out/R, so decide at Phase 3 whether out/tests is linted too. The base image is Ubuntu 26.04 resolute: repository URLs name resolute. Tests build nprc-cleanroom:test; Mark's runs use nprc-cleanroom; the login volume nprc-cleanroom-login keeps the login between sessions. In the container, log in with claude auth login in the shell, not the login screen. importBatch.R refuses a non-empty delivered/<batch>, so this side's records (image, build log, cleaned transcript, screenshots) go in cleanroom/ledger/. Give Mark full paths to paste (bare run.sh is not on PATH). The transcript holds the email address and account IDs in bookkeeping records: clean it as in C8 before any commit.
runtime_smoke: n/a for R/ (no package code changed). The container was built and run for real: test_container.R and test_spec.R with NPRC_RUN_DOCKER=true pass (5 PASS self-check lines, firewall cannot be opened); Mark's interactive dry run on Docker Desktop, evidence in cleanroom/ledger/Z-dryrun.md.
changelog_ref: c583342b9
commit: c583342b9
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results d5f6d17ccf38 · manifest d26a8cecc699 (run at c583342b9 with the Mac at 72% idle before and 59% after; the four timing gates S1131 saw fail at 0.0% idle pass: groupAddAssign_1000 4.81 s of 7.1, harem 3.95 of 5.9, diagram_example_direct 3.59 of 4.6, backfill_jmac 0.89 of 1.3; tarball 3,490,055 B)
```

```handoff
session: S1131
date: 2026-11-04
status: complete
self_score: 8
predecessor_score: 8
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): plan Phase 1 is DONE (S1131): the similarity check, the originals fetch, the calibration and Mark's ruling C4. Phase 2 (the container, the export and import scripts, spec/common and Mark's dry run on toy batch Z) is the READY pickup (BACKLOG.md top item); it needs Docker Desktop running on Mark's Mac. Nothing is in progress.
what_was_done: Claim 0d43c316b (Mark's pick, picker option 1). Strict TDD, every gate via AskUserQuestion, all first try. RED fc0471d9c: tools/cleanroom/test_similarity.R (25 tests) and test_fetchOriginals.R (15, local file:// tarballs only), helper-cleanroom.R; all 40 failed on missing functions or ignore rules; lint 0. GREEN 6652419a7: similarity.R (getParseData tokens, comments dropped, names to ID and quoted text to STR; a regex backup tokenizer equal to the parser on 12 snippets; MD5 15-gram winnowing, window 10; longest common run; compareCode(); extractFunctionCode(); definedFunctionNames(); fingerprintNames(); selectNegativeControls()) and fetchOriginals.R (SHA-256 pinned kinship2 1.9.6.2 and kinship 1.1.3, measured this session, kinship2's MD5 matched CRAN's PACKAGES; src/contrib then Archive; Therneau's 2003 kinship() cut from 6a05eeffd; base R's print/format.data.frame deparsed; 7 derived files by git show; MANIFEST.tsv); .gitignore cleanroom/originals/, .Rbuildignore ^cleanroom$. Verified: 40 tests 0 failed (142 expectations); the 5 package tests that read the ignore files 0 failed; a real fetch wrote 86 files in 5 s; git check-ignore; R CMD build --no-build-vignettes tarball of 1,286 files with none under cleanroom/ or tools/ (a first try under zsh never built: its glob error stopped the chain). REFACTOR c21388997 (Mark: full scope): parseOrNull(), gitShow(), fileSha256(), test gitLines(); the rebuilt cache's 86 SHA-256 values equal GREEN's. Calibration efad469b9: runCalibration.R (wiring only), 7 positives and 14 negatives against 77 originals at k 10, 15, 25 (4,851 rows, 162 s); a first run let dataframe2string() be its own negative (its file names neither kinship2 nor Therneau), fixed by leaving out derivedFiles. Found: only kinship(), kinshipGeneral() and shrinkPedigree() score above the negatives (raw 0.066, 0.085, 0.003; runs 83, 84, 28); mzTwinGroups(), .solveJointQP(), .extractKinship2Structure() and dataframe2string() score like unrelated code on every measure at every k; negatives raw 0 at every k, runs at most 30; normalized containment separates nothing. Mark's C4: fail on raw containment above 0 at k 15 or a normalized run over 40, against any file in the originals cache; Mark may clear listed trivia. Measured before recording: the 14 negatives against today's 7 derived functions, 98 pairs, 0 fail (run at most 25). Fingerprint list results/fingerprints.txt: 75 names from the GPL originals and 10 internal names of the derived parts, less 236 exports, 17,742 names from 64 held packages and the plain word pedigree. Plan and BACKLOG 7a149505c (C4 in section 2, Phase 1 DONE, 4.4 corrected; pickup Phase 2); test_docsAuditLooseEnds.R (53) and test_docsAuditSixRulings.R (15) 0 failed. lint_package() 0 and tools/cleanroom 0. Learning 1096. Not pushed.
next_steps: Plan Phase 2 (docs/planning/cleanroom-rewrite-plan.md section 5): write tools/cleanroom/test_bundle.R first (export copies only spec/common and spec/<batch>; refuses without an approval record, on a fingerprint-list match, or when a bundle file fails C4 against cleanroom/originals/ via compareCode(); import takes only out/R/*.R, out/tests/**/*.R and evidence/), then exportBatch.R and importBatch.R; the cleanroom/container/ files of section 4.3 (Dockerfile pinned by digest; confirm rocker/r-ver:4.6.2 exists with an arm64 build, else the newest 4.6.x; firewall.sh; settings.json; run.sh; selfcheck.sh whose line 3 searches whole names from tools/cleanroom/results/fingerprints.txt; collect-evidence.sh); cleanroom/spec/common/; then Mark runs the toy batch Z dry run with Docker Desktop on. Re-run python3 methodology/quality_ratchet.py --run when the Mac is quiet. Or pedkindraw plan Phase 5 from its clone (License line first).
key_files: docs/planning/cleanroom-rewrite-plan.md (section 2 C4 row, 4.3 container, 4.4 similarity with the S1131 note, 5 Phase 2); docs/research/cleanroom-similarity-calibration.md (sections 2-6: tables, k sensitivity, findings, C4, fingerprint list); tools/cleanroom/similarity.R (compareCode(), the C4 inputs; tokenizeRegex() for unparseable code); tools/cleanroom/fetchOriginals.R (originalTarballs, derivedFiles, fetchOriginals()); tools/cleanroom/runCalibration.R (controls, fingerprint exclusions incl. plainWords); tools/cleanroom/results/fingerprints.txt; tools/cleanroom/helper-cleanroom.R; .gitignore (last 7 lines); .Rbuildignore (^cleanroom$ after ^tools$).
gotchas: testthat::test_file() loads helpers only from the test's own folder, with that folder as working directory. getParseText() needs the whole getParseData() table (subsetting drops srcfile). Do not edit a script Rscript is running (it reads as it goes). In zsh, rm -f x_*.tar.gz with no match stops an && chain: use bash -c. kinship2 1.9.6.2 is in src/contrib; Archive/kinship2/ answers 404 until a newer kinship2 ships. C4 was calibrated on text by this package's authors; a container file containing a fingerprint name is only measured in Phase 2. The ratchet's four timing gates fail while another project's pytest runs load the Mac (0.0% idle).
runtime_smoke: n/a: no R/ change; tools/cleanroom scripts were run for real (fetch from CRAN 86 files; calibration 4,851 rows; R CMD build tarball inspected).
changelog_ref: efad469b9
commit: 7a149505c
quality_ratchet: 8/12 pass · 4 fail · 0 unmeasured · results 535d24eeb2c2 · manifest d26a8cecc699 (run at 7a149505c with the Mac at 0.0% idle before and after, another project's pytest and self-test processes; failed only timing gates: groupAddAssign_1000 9.54 s of 7.1, harem 6.76 of 5.9, diagram_example_direct 8.55 of 4.6, backfill_jmac 1.63 of 1.3; R/, tests/ and tools/perf/ unchanged since the 12/12 run at d9a56d68a; re-run when quiet)
```

```handoff
session: S1130
date: 2026-11-04
status: complete
self_score: 8
predecessor_score: 9
active_task: The clean-room rewrite of nprcgenekeepr's GPL (>= 2)-derived code, license kept MIT (L1): the plan is DONE (S1130, docs/planning/cleanroom-rewrite-plan.md, 15 phases) with Mark's rulings C1 (Docker container for the implementer), C2 (one rewrite here, pedkindraw copies it) and C3 (frozen-copy tests compare with saved results). Phase 1, the similarity checker, is the READY pickup (BACKLOG.md top item). Nothing is in progress.
what_was_done: Claim 8d4b116b9 (Mark's pick, picker option 1). Read the architecture workstream and the scoping doc in full. Confirmed R/, tests/, tools/ and DESCRIPTION unchanged since 88456e9aa. Measured: the functions to replace by batch with their line ranges (read to each closing brace); a git grep -P inventory of every symbol (kinship() called in code by 8 R/ files, 56 test files, 6 vignettes; kinshipGeneral() called by two tests); the pinning tests and their tolerances; the gates whose measured step runs a rewritten part, traced in tools/perf/harness.R (perf_kinship_synthetic10000_peak_mb, perf_reportGV_example_seconds, perf_diagram_example_direct_seconds); 8 copies of the originals on this Mac; this account's web-capable plugins and connectors; Docker 29.8.2 installed, daemon off; renv.lock's snapshot 2026-10-31 and package versions; kinship on examplePedigree exact in binary (x 2^20 whole). A helper agent read Claude Code's permissions, sandbox, devcontainer and cloud-environment docs (summaries, to be tested in Phase 2's dry run). Mark ruled C1-C3 in one box, all on the first try. Plan ba88caf46 (two line ranges and two gate claims corrected before commit). Rulings recorded in BACKLOG.md, the scoping doc and the pedkindraw plan d9a56d68a. test_docsAuditLooseEnds.R (53) and test_docsAuditSixRulings.R (15): 0 failed. Learning 1095. Not pushed.
next_steps: Plan Phase 1 (docs/planning/cleanroom-rewrite-plan.md section 5): write tools/cleanroom/test_similarity.R first (identical files score 1; renamed identifiers 1 normalized and low raw; unrelated near 0; comments ignored; S code that does not parse still tokenizes), then tools/cleanroom/similarity.R (getParseData tokens, winnowing k-gram containment, longest common normalized run, string literals reported apart) and tools/cleanroom/fetchOriginals.R (kinship2 1.9.6.2, kinship 1.1.3, sha256 pinned, into git-ignored cleanroom/originals/; base R's print.data.frame and format.data.frame deparsed; git show 6a05eeffd:R/GeneticValueAnalysis.R). Add ^cleanroom$ to .Rbuildignore and cleanroom/originals/ to .gitignore. Calibrate (positive controls: today's derived functions against their originals; negative: unrelated nprcgenekeepr functions of similar length) into docs/research/cleanroom-similarity-calibration.md with the fingerprint list, and ask Mark for C4. Or pedkindraw plan Phase 5 from its clone (License line first); its Phases 5-6 wait on nothing.
key_files: docs/planning/cleanroom-rewrite-plan.md (section 2 rulings, 3.1 parts and lines, 3.2 inventory, 4.2 spec format, 4.3 container, 4.4 similarity, 4.5 acceptance rules, 5 phases); docs/planning/nprcgenekeepr-license-scoping.md section 4 (rows 1-8); R/kinship.R:107-248 and :313-441; R/mzTwinGroups.R; R/shrinkPedigree.R:98-368; R/makePedigreeDiagramData.R:1414-1583 (.solveJointQP), :1607 (.solveSeparationQP, kept), :2035 (x unrounded); R/penaltyCrossprod.R:24 (kept); R/comparePedigreeStructure.R:56-83; R/dataframe2string.R:27-72; tests/testthat/helper-perfReference.R:1005-1130 and :1173-1345; tests/testthat/test_kinshipMemoryEquivalence.R; tests/testthat/test_diagramSolverEquivalence.R; tools/perf/harness.R:366-382; docs/planning/standalone-pedigree-package-plan.md section 2 (C2 row).
gotchas: A function's range ends at its own closing brace; the next definition's roxygen sits between. git grep -E ignores \b (use -P); macOS grep has no -P (filter comments with -E "^[^:]+:[0-9]+:[[:space:]]*#"). zsh expands a word starting with = (quote it). rocker/r-ver:4.6.2 may not be published yet (R 4.6.2 is dated 2026-10-29): Phase 2 confirms the tag and its arm64 build. WebSearch may run on Anthropic's side, so the container firewall alone may not block it (an inference): the deny rules and the dry run's attempt count. The helper agent's doc quotes were summaries; do not quote them verbatim without re-reading the pages. Line numbers in the plan are at 8d4b116b9 and move with any R/ change.
runtime_smoke: n/a: docs only (plan, BACKLOG.md, two planning docs, ledgers, PROJECT_LEARNINGS.md); no R/, tests/ or tools/ change.
changelog_ref: ba88caf46
commit: d9a56d68a
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results bb0570f020ce · manifest d26a8cecc699 (run at d9a56d68a, 54.2% idle before and 70.9% after; the three gates the rewrite touches: perf_reportGV_example_seconds 0.18 against 0.3, perf_diagram_example_direct_seconds 3.58 against 4.6, perf_kinship_synthetic10000_peak_mb 456.1 against 502)
```

```handoff
session: S1129
date: 2026-11-03
status: complete
self_score: 8
predecessor_score: 9
active_task: nprcgenekeepr's MIT label on GPL (>= 2)-derived code: scoping DONE (S1129) with Mark's ruling L1, a clean-room rewrite of the derived code with the license kept MIT. The top BACKLOG.md item is now that rewrite (READY; the pickup is a planning session). The pedkindraw campaign is unchanged: plan Phase 5 next, from a clone of rmsharp/pedkindraw, starting with Mark's License line. Nothing is in progress.
what_was_done: Claim 88456e9aa. Mark's pick, picker option 1. Read DESCRIPTION, LICENSE, LICENSE.md, REUSE.toml, README, CITATION.cff and their git history: the first commit (6a05eeffd, 2017-03-02) said License: GPL-2 and already held Therneau's 2003 kinship.s with Raboin's 2014 note that it was GPL (version 2 or later); 953144d1d (2017-09-25, version 0.2.8) switched to MIT; Therneau was added as aut on 2019-11-30 after CRAN feedback (the email is not kept). Searched every tracked file outside methodology/, docs/ and renv/ for port, copy, credit and license wording and 16 package names, and read each hit: 8 derived parts (doc section 4), two new since S1128 (tests/testthat/helper-perfReference.R:1005-1130 and :1173-1345 frozen copies; R/dataframe2string.R:27-44 from base R's print.data.frame), and a table of what is not GPL-derived (d3-hierarchy ISC, vis-network Apache-2.0/MIT, rmsutilityr MIT, method references). First commit and first release per part (git tag --contains; CRAN archive listing). Re-downloaded kinship2_1.9.6.2 and kinship_1.1.3: both GPL (>= 2), authors read. CRAN policy Revision 6985 quoted. CRAN database: 0 reverse dependencies; 15 packages import kinship2 (2 MIT). Costs for calling kinship2 from the comparison doc (sections 4, 5.3, 7). One web search for dataframe2string's padding code: no source found (origin unconfirmed). Scoping doc 24c09c66c. Mark asked whether Claude can clean-room; Claude answered (spec side, sealed implementer folder, evidence, the training-exposure limit, estimate 7-10 sessions) and re-posed the box; Mark ruled L1. Ruling, doc sections 9-10 and BACKLOG.md a1823f647 (top item replaced; pedkindraw item cross-linked). test_docsAuditLooseEnds.R (53) and test_docsAuditSixRulings.R (15): 0 failed. Learning 1094. Not pushed.
next_steps: Plan the clean-room rewrite (BACKLOG.md top item; docs/planning/nprcgenekeepr-license-scoping.md section 10 lists what the plan must cover): a planning session under methodology/workstreams/ARCHITECTURE_WORKSTREAM.md, deepest reasoning mode, writing the plan to docs/planning/: the order of section 4's rows, the specification format and location, the sealed folder (no copy of this repository; kinship2, nprcgenekeepr and Pedixplorer absent from its R library; web tools denied in that folder's Claude Code permissions) and the implementer's first-step proof of it, acceptance data, the similarity check and its pass rule, row 7's frozen copies, release sequencing; ask Mark whether pedkindraw's R11 rewrite shares it (L1 open item 3). Or pedkindraw plan Phase 5 from its clone (unchanged from S1128).
key_files: docs/planning/nprcgenekeepr-license-scoping.md (section 4 inventory, 7 remedies, 9 ruling L1 and open items, 10 next); BACKLOG.md:8 (the rewrite item); docs/planning/pedkindraw-api-contract.md section 3 (S1128's inventory, same line numbers); R/kinship.R:107-248 and :313-441; R/shrinkPedigree.R:98-368; R/makePedigreeDiagramData.R:1414-1583; R/comparePedigreeStructure.R:56-83; tests/testthat/helper-perfReference.R:1005 and :1173; R/dataframe2string.R:27-44; REUSE.toml:6-11 (the "original project content" line).
gotchas: zsh expands a word that starts with = (echo ====== fails "not found"); quote it or use bash -c. print(kinship2::kinship) prints its source, so the sealed folder's R library must lack kinship2, nprcgenekeepr and Pedixplorer. Count calls on non-comment lines: grep -l 'kinship(' R/ gives 26 files, 8 call it in code. The CRAN archive index for nprcgenekeepr lists 1.0.3 to 2.0.0; 3.0.0 is current. The doc's line numbers are at 88456e9aa and move with any R/ change. Releases before the rewrite finishes still ship the derived code under MIT; release timing is Mark's.
runtime_smoke: n/a: docs only (scoping doc, BACKLOG.md, ledgers, PROJECT_LEARNINGS.md); no R/, tests/ or tools/ change.
changelog_ref: 24c09c66c
commit: a1823f647
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6cf02bef60a0 · manifest d26a8cecc699 (run at a1823f647, 70.6% idle before and 73.2% after; S1128's two timing fails passed: perf_reportGV_example_seconds 0.21 against 0.3, perf_diagram_example_direct_seconds 4.45 against 4.6)
```

S1129 receipt prose: scoping of nprcgenekeepr's MIT label on GPL (>= 2)-derived code. The whole-package search and git history went past S1128's copy-set inventory: the package began GPL-2 with Therneau's code inside, switched to MIT in 2017, and ships two more copies (the performance helper's frozen kinship() and solver, and base R's print.data.frame branches). Six remedies were costed from measurements, with estimates labelled. Claude recommended relicensing under GPL (>= 2) on practical grounds; Mark asked whether a clean-room rewrite was possible, Claude described the method and its limit (training exposure cannot be ruled out), and Mark ruled L1: clean-room rewrite, keep MIT. Self 8: + whole-package search, history, CRAN policy quoted, every option figure measured or labelled; - the first box lacked the clean-room option, so Mark had to ask (the second session running in which Mark supplied the option he weighed), one count (26 files calling kinship()) was wrong in the draft until checked, one zsh slip. Predecessor S1128 9: next_steps, key_files and gotchas were exact; its inventory's scope (37 copy-set files) was stated but left this package's other copies unsearched.

```handoff
session: S1128
date: 2026-11-03
status: complete
self_score: 8
predecessor_score: 9
active_task: The standalone pedigree package, now named pedkindraw: plan Phase 4 is DONE (S1128). Phase 5, the skeleton, is next; it runs from a clone of https://github.com/rmsharp/pedkindraw with that repository's own ledgers and starts with Mark's License line (R11 left the license open until the kinship2-derived parts are rewritten). In this repository the new top BACKLOG.md item is open: nprcgenekeepr is MIT but ships GPL (>= 2)-derived code (DECISION NEEDED, a scoping session). Nothing is in progress.
what_was_done: Claim 8c7805f63. Mark's pick, picker option 1. Extracted the 25 copy-set exports' arguments, returns and errors from the loaded package and its Rd files. Checked 14 candidate names, then Mark's own pedkindraw, against CRAN (current and archived names, lowercased; 34,327), Bioconductor (release and devel, software and experiment data; 2,935) and GitHub (exact-name search; rmsharp). Mid-turn Mark asked why the package has kinship2 code: answered from the code's credits and git history (Therneau's original kinship(); the S562 plan of 2026-08-13 to reproduce the kinship2 paper's supplement). His license answer was "Need more investigation: what survives from kinship2 in our kinship()?": read R/kinship.R against CRAN's kinship2_1.9.6.2 and Archive/kinship/kinship_1.1.3 tarballs (base from Therneau's 2003 kinship.s; X and MZ blocks copied from kinship2); at his pick, shrinkPedigree() against kinship2's shrink files (re-expressed); a search of all 37 copy-set files found .solveJointQP() terms 1-2 (alignped4) and comparePedigreeStructure()'s mate pairs. Mark: kinship2 code under MIT is not appropriate; he asked whether to call kinship2 instead (answered with the comparison doc's costs) and ruled R11, rewrite from the published methods, fallback GPL (>= 2) or ask the authors. R10 pedkindraw; R12 public repository, which Claude created empty with gh repo create (verified isEmpty true); R13 no file readers (32 packages, not 47, measured). Contract 32c85f6c9 (four claims corrected against the code and kinship2's docs before commit). Plan and BACKLOG.md ddd8c929d. Learning 1093. Correction: 32c85f6c9's message says "11 new exports"; the contract has 9 new (6 in section 4.3, 2 in 4.4, 1 in 4.5) plus 2 S3 methods, 31 exports in all. Not pushed.
next_steps: Plan Phase 5 (docs/planning/standalone-pedigree-package-plan.md, Phase 5 section, its "First:" line): a session run from a clone of https://github.com/rmsharp/pedkindraw, with the methodology bootstrapped there and its own SESSION_NOTES, HANDOFFS and CHANGELOG; it starts with Mark's License line; contract section 9 lists what changed for Phases 5-17. Or, here, the new top BACKLOG.md item (nprcgenekeepr's license): a scoping session over relicensing, rewriting, asking the authors or calling kinship2; contract section 3 is the inventory with line numbers. Before Phase 8 Mark confirms whether R11 covers .solveJointQP() terms 1-2 and the mate-pair step (contract section 10, item 2).
key_files: docs/planning/pedkindraw-api-contract.md (section 2 rulings, 3 derived-code inventory, 4 catalogue, 9 plan changes, 10 open items); docs/planning/standalone-pedigree-package-plan.md:64-84 (rulings R1-R13); BACKLOG.md:8 (the new license item); R/kinship.R:91 and :186-190 (Therneau 2003 lines), :127-140 and :155-179 (kinship2's X and MZ blocks); R/shrinkPedigree.R:98-368; R/makePedigreeDiagramData.R:1414 (.solveJointQP); R/comparePedigreeStructure.R:21.
gotchas: zsh does not split an unquoted $list into words; run such loops in bash -c. A formals() entry with no default is an empty symbol: test deparse() == "", since assigning it to a variable errors "argument is missing". kinship2's printed functions lose their comments; read the tarball's R/ files. CRAN's Archive index lists every archived package name; compare names lowercased. gh search repos "<name> in:name" returns partial matches; keep exact names only. The contract's line numbers are at 8c7805f63 and move with any R/ change. The tests that read BACKLOG.md's text are test_docsAuditLooseEnds.R and test_docsAuditSixRulings.R (53 and 15 expectations; S1127's "10 and 4" counted test blocks). The ratchet's two timing fails at ddd8c929d came with the Mac loaded by another project: re-run quality_ratchet.py --run when top's second sample shows at least half the CPU idle (Learning 1088, S1123's method) and cite that run.
runtime_smoke: n/a: docs only (contract, plan, BACKLOG.md, ledgers); no R/, tests/ or tools/ change. One external action: the GitHub repository rmsharp/pedkindraw, created public and empty, checked with gh repo view.
changelog_ref: 32c85f6c9
commit: ddd8c929d
quality_ratchet: 10/12 pass · 2 fail · 0 unmeasured · results 1fe42fdd6782 · manifest d26a8cecc699 (run at ddd8c929d; fails: perf_reportGV_example_seconds 0.5 against 0.3, perf_diagram_example_direct_seconds 4.65 against 4.6; R/, tests/ and tools/ identical to b7fdfe40b's 12/12 run; measured after the run: 30.6% idle, load 25.7, another project's pytest runs and a Codex renderer busy, so load as the cause is an inference)
```

S1128 receipt prose: plan Phase 4 for the standalone pedigree package. Mark named it pedkindraw and Claude created the public, empty repository. The contract's section 3 is the first inventory of the kinship2- and Therneau-derived code checked against the source tarballs; it showed the plan's port list was short by the 2003 kinship() base and two re-expressed parts in the drawing code. Mark ruled those parts are rewritten from the published methods (R11), so the license stays open and Phase 5 starts with his License line; nprcgenekeepr's own MIT label on that code is a new top BACKLOG.md item. Self 8: + attributions read against two tarballs, contract claims checked and four corrected before commit, the name checked against archived names too; - the first license box relied on the plan's list and got "Need more investigation", "call kinship2 instead" was Mark's idea, not an offered option, and three calls went to script slips. Predecessor S1127 9: next_steps and gotchas were exact; nothing in its scope was wrong.

```handoff
session: S1127
date: 2026-11-03
status: complete
self_score: 9
predecessor_score: 9
active_task: Read CRAN's check page for nprcgenekeepr 3.0.0 (BACKLOG.md:8). DONE for this read: the item is updated and stays open, since 5 of 13 flavors had not checked 3.0.0 yet. The in-flight campaign is unchanged: the kinship2-like standalone pedigree package, plan Phase 4 next (S1126's next step). Nothing is in progress.
what_was_done: Claim 9374a649c. Mark's pick, picker option 1, a day before the item's READY date of about 2026-11-04. Fetched with curl -sL into the scratchpad at 23:22 CET: the check page, the package page and the noSuggests index. The check page was the one of 2026-11-03 22:58:08 CET, new since S1120 (2026-11-02 17:53:53 CET): 8 of 13 flavors on 3.0.0, all OK (r-devel debian clang and gcc, both fedora, the four macOS); still on 2.0.0, all OK: r-devel-windows, r-release-windows, r-oldrel-windows, r-patched-linux, r-release-linux. No additional-issues section (0 matches for 'additional'). Package page: Version 3.0.0, Published 2026-11-01; Windows binaries 2.0.0 for r-devel, r-release, r-oldrel; macOS binaries 3.0.0 for all four. noSuggests: no file for the package. BACKLOG.md b7fdfe40b: the item's title says 5 flavors, its body carries only this read (S1119 and S1120 figures stay in their CHANGELOG.md entries); the linux-arm64 and noSuggests sentences kept. test_docsAuditLooseEnds.R (10) and test_docsAuditSixRulings.R (4), the two tests that read BACKLOG.md's text, 0 failed. Learning 1092 (the pickup order three reads measured; an external page's READY date is an estimate).
next_steps: Plan Phase 4 of the standalone pedigree package (docs/planning/standalone-pedigree-package-plan.md:263), unchanged from S1126's receipt: the interface catalogue in R7's style (data frames plus converters; the converters' contract starts from docs/research/pedigree-package-comparison-2026-11.md section 11.2), the short checker and unrelated-set finder (R9), whether the file readers come along; Mark decides the name (Claude checks CRAN, Bioconductor and GitHub first), the license (kinship2-ported code is GPL, plan section 1.3) and who creates the repository. Or re-read the check page for the 5 flavors still on 2.0.0 (BACKLOG.md:8); compare the Last updated stamp with 2026-11-03 22:58:08 CET first. Any problem found is Mark's call on a 3.0.1.
key_files: BACKLOG.md:8-20 (the CRAN check-page item); https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html; https://cran.r-project.org/package=nprcgenekeepr; https://www.stats.ox.ac.uk/pub/bdr/noSuggests/; tests/testthat/test_docsAuditLooseEnds.R:41 and tests/testthat/test_docsAuditSixRulings.R:63 (the readers of BACKLOG.md's text); PROJECT_LEARNINGS.md Learning 1092.
gotchas: The package page answers 303 without curl -L. Its Version and Published values sit in the next <td>, so a line-by-line text dump shows them empty; match the cell after the label. The check page has no additional-issues heading when there are none, so 0 matches for 'additional' means none. Tests that mention BACKLOG.md: 11 files, but only test_docsAuditLooseEnds.R and test_docsAuditSixRulings.R read its text; the perfBudget files and helper-perfCampaign.R only skip if it is missing, test_workflowPathsIgnore.R matches the name as a glob. In zsh quote --include='*.R'. The ratchet's changelog_entries_over_limit gate reads methodology/CHANGELOG.md, so do not edit that file while quality_ratchet.py --run is going.
runtime_smoke: n/a: docs only (BACKLOG.md, ledgers, PROJECT_LEARNINGS.md); no R/, tests/ or tools/ change.
changelog_ref: b7fdfe40b
commit: b7fdfe40b
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 28a985a782ae · manifest d26a8cecc699 (run at b7fdfe40b, 67% idle)
```

```handoff
session: S1126
date: 2026-11-03
status: complete
self_score: 8
predecessor_score: 9
active_task: The kinship2-like standalone pedigree package: plan Phase 3 is DONE (S1126). R7 ruled: data frames as nprcgenekeepr takes them, plus converters from kinship2 pedigree and Pedixplorer Pedigree objects, both packages optional (Suggests). Phase 4 (API contract, name, license, repository; a design session) is next; BACKLOG.md and the plan point to it. Nothing is in progress.
what_was_done: Claim aee51f260. Mark's pick, picker option 1, taken as his decision to go on (plan section 6). Comparators reinstalled into a scratch CMP_LIB (installComparators.R, about 2 minutes). Probes of what kinship2's pedigree object and Pedixplorer's Pedigree object hold and what their constructors accept. Four throwaway prototypes in the scratchpad, not kept (the plan's rule): a shared core (findGeneration, makePedigreeMatingLayout, drawPedigreeDiagram, kinship), converters fromKinship2 (35 lines) and fromPedixplorer (28), a generic asPedFrame for (d), and one user script per style from the two CSV files to a drawing and a kinship matrix. Pedigrees: section 8's featurePedigree() plus P1 (sire only) and Q_1 (id with "_"), names for A, T1, H1 (18 animals); rhesus375 with its twins file. Each compared with (a): symbol, hover text, deceased mark, condition sections, position, twin lines, kinship. That comparison found two defects in my converters, both fixed (an unknown parent's index 0 dropped by id[index]; Pedixplorer's default all-NA affection column read as a condition). Pictures of the test pedigree through (a), (b), (c) opened for Mark. Mark ruled R7 (d), Claude's recommendation, first try. Doc section 11 and findings 30-35, plan status/R7/Phase 3/Phase 14, BACKLOG item: bf00e62b5. Tests reading BACKLOG.md pass (10 and 4). Not pushed.
next_steps: Plan Phase 4 (docs/planning/standalone-pedigree-package-plan.md:263), a design session in this repository: the interface catalogue (every export of the new package with arguments, return and errors, in R7's style: data frames plus converters, whose names and contract start from the comparison doc's section 11.2 table and its two test cases), the short checker and unrelated-set finder (R9) sized from Phase 1, and whether the file readers come along. Mark decides the name (Claude first checks it is free on CRAN, Bioconductor and GitHub), the license (plan section 1.3's facts: kinship2-ported code is GPL) and who creates the repository. DONE: docs/planning/<name>-api-contract.md and an empty repository. Or CRAN's check page from about 2026-11-04 (BACKLOG.md:8).
key_files: docs/research/pedigree-package-comparison-2026-11.md:784 (section 11: method; 11.1 results table :808; 11.2 what the converters read and two test cases :831; 11.3 ruling :848), findings 30-35 at :148; docs/planning/standalone-pedigree-package-plan.md:70 (R7), :251-261 (Phase 3), :263 (Phase 4), :311 (Phase 14); tools/pedigreeComparison/drawingTrace.R:250 (featurePedigree(), the test pedigree's base); tools/pedigreeComparison/installComparators.R (scratch library).
gotchas: Pedixplorer's Pedigree() renames columns by default (status to deceased, birth to dateofbirth, affected to affection) and refuses ids with "_" (id-contains-underscore), one-parent animals (one-parent-missing) and a twin pair whose parents are unknown (a raw "missing value where TRUE/FALSE needed"). Its fix_parents() data-frame method fails inside merge ("'by' must specify a uniquely valid column"); the vector form fix_parents(id, dadid, momid, sex) works but returns an all-NA famid column that makes Pedigree() put a family number before every id, so drop it. kinship2's fixParents() names a placeholder parent addin-1 and gives it parents "0", so pedigree() needs missid = "0"; its relation code is an integer when given text codes and a factor when given numbers; pedigree() keeps no extra column (names lost). In R, id[index] drops a 0 index, so ifelse(index > 0, id[index], NA) misaligns; use id[replace(index, index == 0, NA)]. The prototypes died with the scratchpad; doc section 11.2 holds what the real converters must read. Section 8 drew rhesus375 without its twins file, so Pedixplorer's founder-twin refusal was new here.
runtime_smoke: n/a: docs only (comparison doc, plan, BACKLOG.md); no R/, tests/ or tools/ change.
changelog_ref: bf00e62b5
commit: bf00e62b5
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9eb15c45feec · manifest d26a8cecc699 (run at bf00e62b5, 83% idle)
```

```handoff
session: S1125
date: 2026-11-03
status: complete
self_score: 7
predecessor_score: 9
active_task: The kinship2-like standalone pedigree package: plan Phase 2 is DONE (S1124-S1125); docs/research/pedigree-package-comparison-2026-11.md is complete (Parts A and B, sections 1-10, findings 1-29). Phase 3 (input-style prototypes and Mark's R7 pick, a decision session) is next; BACKLOG.md and the plan point to it. Nothing is in progress.
what_was_done: Claim fd7c3d8ce. Mark's pick, picker option 1. Probes (one run each at 300 and 1,000; a browser-hook check on smallPed; Pedixplorer's app call on rhesus375) before the scope question. Mark's rulings: sizes 300, 1,000, 2,000, 3,000 plus rhesus375; R and browser within 120 s together; plotly versions timed in Chrome. TDD: RED 9ea836f93 (23 tests), GREEN 17cf1f85f (drawingTimingCases.R, drawingTiming.R, drawOne.R, synthetic_2000 via savePedigrees.R; md5s of the other files unchanged), REFACTOR 5866d4ac4, 00fb27626, c8704fefa (input frames, reportTimedCall() and the idle wait in timingHarness.R, test helpers in helper-checks.R; runDrawing.R results identical). Runner fcb8f0371; run 10:21-10:43 (62 runs), results 3d203c982. Mark's readability rulings from sheets: only nprcgenekeepr, to 1,000 zoomed. Checking the doc's Pedixplorer sentence found it draws with align_parents = FALSE (its warning's advice); Mark's ruling: time it. Cycle 2: RED 4530a544f, GREEN 472c3982c (two cases, --append), run 13:08-13:19 (22 runs), results 5970b1ce5, REFACTOR 4d4ed82b4 (PNGs byte-identical); Mark: Pedixplorer readable at no size. Doc, plan, BACKLOG cf5a6bd7b. Found: no package draws 2,000 within 120 s; at 1,000 nprcgenekeepr 16.3 s, kinship2 12.9, ggpedigree 15.0, Pedixplorer picture with alignment off 16.0. Fresh-shell recheck 16.77 vs 16.30 s and 1.438 vs 1.494 s. Not pushed.
next_steps: Plan Phase 3 (docs/planning/standalone-pedigree-package-plan.md:250): throwaway prototypes in the scratchpad, not R/: (a) nprcgenekeepr data frames, (b) a kinship2 pedigree object, (c) a Pedixplorer Pedigree S4 object, (d) data frames plus one converter from (b) and (c); each draws the same pedigree and computes its kinship; measure lines of adapter code, extra dependencies (S4Vectors for c) and what each loses (partial parentage, sex H, the twins file); Mark rules R7 via AskUserQuestion with a per-option table of measured costs; record it in the doc and plan section 2. Before that, Mark may decide from doc section 10 whether to go on (plan section 6). Or CRAN's check page from about 2026-11-04 (BACKLOG.md:8).
key_files: docs/research/pedigree-package-comparison-2026-11.md:612 (section 9: method, seconds, capacity and memory, readability) and :741 (section 10, the closing answer), findings 25-29 at :125; tools/pedigreeComparison/drawingTimingCases.R:73 (drawingCases, eight cases; pedixplorerPicture :54, pedixplorerPage :65); tools/pedigreeComparison/drawingTiming.R:104 (timeBrowserDraw), :135 (zoomedVisScreenshot), :161 (combineDrawRun), :203 (summarizeDrawingRuns), :17 (the onRender hook); tools/pedigreeComparison/timingHarness.R:90 (waitForQuiet), :117 (reportTimedCall); tools/pedigreeComparison/runDrawingTiming.R:69 (--append); tools/pedigreeComparison/drawOne.R; summarizeDrawingTiming.R; results/drawingTiming.csv and drawingTimingRuns.csv; tests/test_drawingTiming.R (24), tests/helper-checks.R.
gotchas: The scratch libraries die with the scratchpad: rerun installComparators.R into a new CMP_LIB (about 2 minutes) and install nprcgenekeepr from git archive HEAD into NPG_LIB (R CMD INSTALL --no-docs --library=<nlib>, R_LIBS=<nlib>:<renv library>, RENV_CONFIG_AUTOLOADER_ENABLED=false). runDrawingTiming.R rewrites both results tables unless --append (which keeps the other cases' rows); all eight drawings take about 33 minutes. Do not edit any script the runner sources while it runs (each drawOne.R child sources them afresh). chromote's screenshot(selector = "html") resizes the window and visNetwork re-fits, so zoomed pictures use Page$captureScreenshot(). The JS heap is a reading at one moment (nprcgenekeepr at 1,000: 26.5-43.1 MiB). Pedixplorer's alignment-off drawings skip the label-size search (it would outlast drawOne.R's 300 s start limit at 2,000). Read top's idle share before quality_ratchet.py --run: a run at load 163, 9.7% idle failed 6 timing gates; rerun at 64.8% idle passed 12 of 12. The readability sheets were made by a scratch script (whole drawing 900 x 375, centre crop 900 x 600), not kept.
runtime_smoke: n/a for the package: no R/ or tests/testthat change (R/ identical to f87cd5055); tools/ and docs/ are build-ignored. The tools ran for real: runDrawingTiming.R over eight drawings and five pedigrees (84 runs, exit 0, twice), drawings opened in Chrome, one row of each table rerun from a fresh shell, runDrawing.R rerun twice with identical results. lint_package 0; 28 tools .R files 0; the 145 comparison tests pass; the package tests that read BACKLOG.md pass (perf budgets skip without NPRC_RUN_PERF).
changelog_ref: cf5a6bd7b
commit: cf5a6bd7b
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results d8e136c77636 · manifest d26a8cecc699 (run at cf5a6bd7b)
```

```handoff
session: S1124
date: 2026-11-02
status: complete
self_score: 7
predecessor_score: 9
active_task: The kinship2-like standalone pedigree package: plan Phase 2 is half done (S1124: pictures, feature table, line checks; docs/research/pedigree-package-comparison-2026-11.md section 8, findings 18-24). Phase 2's second session (drawing time, browser memory, drawing capacity, closing answer) is next; BACKLOG.md and the plan point to it.
what_was_done: Claim 19d8f431c. Mark's pick, picker option 1; probes (APIs, single draws at 375 to 10,000) sized the split and Mark took "pictures and checks first". TDD: RED 365babe11 (52 tests), GREEN 04fa14346 (drawnParentLinks reads lines as a reader does; compareDrawnLinks; featurePedigree; four captures from what each package drew), REFACTOR 382f2a957. Checking the first results against the pictures found three misreads; fix cycle 1 (5057baf23, 9eebf9771, 2120b8c36: unplaced NA animal, long line taken for a slash, 'plus others'); fix cycle 2 (8d9a3f067, 96e3954b4, 2ca4a4438, f87cd5055: a box cuts a line only near its centre). runDrawing.R and results d5084eb5c (pictures git-ignored, Mark's ruling); doc, plan, BACKLOG 924bf9f6d. Every kinship2 (19) and Pedixplorer (30) rhesus375 wrong row checked for the line-through-a-third-animal pattern; one row re-run from a fresh shell (232/19).
next_steps: Plan Phase 2 second session (docs/planning/standalone-pedigree-package-plan.md Phase 2): layout time in R (reuse timingHarness.R runLimited and the 50% idle gate), Chrome render time and JS heap via chromote, the largest pedigree each draws within 120 s (probe: three packages drew 1,000 and passed 120 s at 3,000; Pedixplorer errored at synthetic 1,000, "subscript out of bounds"), the largest still readable (Mark judges from pictures), drawPedigreeDiagram without the app's 750/400 cap (R/modPedigree.R:454,466), then the closing paragraph. Or CRAN's check page from about 2026-11-04 (BACKLOG.md:8).
key_files: docs/research/pedigree-package-comparison-2026-11.md (section 1 findings 18-24; section 8: method 8.1, feature table 8.2, line checks 8.3); tools/pedigreeComparison/drawingTrace.R (splitAtSymbols, joinPieces, drawnParentLinks, compareDrawnLinks, featurePedigree), drawingCapture.R (drawKinship2, pedixplorerPlotData, drawPedixplorer, drawGgpedigree, drawNprcgenekeepr), runDrawing.R, results/drawingSummary.csv and drawingLinks.csv; tests/test_drawingTrace.R (37), test_drawingCapture.R (25).
gotchas: The scratch libraries are gone with this scratchpad: rerun installComparators.R into a new CMP_LIB (about 5 minutes); the pictures are git-ignored, remake them with runDrawing.R (about a minute). drawPedixplorer maps "_" to "." (Pedigree() refuses "_"), retries force = TRUE only on its kindepth refusal and smaller labels only on "reduce cex"; famid is NA for CSV pedigrees, so it draws whole pedigrees. ggpedigree codes unknown sex as NA and draws no symbol for it. Point symbols (ggpedigree, nprcgenekeepr) count a line as through an animal only at its centre. ggpedigree's 177-line fan from NPYENA is undiagnosed. nprcgenekeepr's legend is clipped at the right edge of a 1,200-pixel screenshot. nprcgenekeepr's fitted rhesus375 picture shows no ids: vis.js does not draw a label under 5 pixels on screen (scaling.label.drawThreshold), and the 3,600-pixel fit is zoom 0.171, so 14-pixel labels would be 2.4 pixels (smallPed 0.884, 12.4 pixels, shown); for the readability judgement photograph it zoomed as well (doc section 8.1; added after close-out at Mark's request).
runtime_smoke: n/a for the package: no R/ or tests/testthat change; tools/ and docs/ are build-ignored. The tools ran for real: runDrawing.R over five pedigrees x four packages (exit 0, four runs), the capture tests drew with all four packages in Chrome and R, and one row re-run from a fresh shell. lint_package 0; 21 tools .R files 0; tests that read the changed files (test_cranHygiene, test_docsAuditLooseEnds, test_docsAuditSixRulings) 20 of 20.
changelog_ref: 924bf9f6d
commit: 924bf9f6d
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results ceacbf20cc9d · manifest d26a8cecc699 (run at 924bf9f6d)
```
Mark picked the drawing comparison and, after probes, split it: pictures, features and line checks now, timing next. The first line counts looked plausible, but opening the pictures showed three misreads in the reader; two short fix cycles corrected them, and every remaining wrong reading was checked against one named pattern. Mark ruled no pictures in git.

```handoff
session: S1123
date: 2026-11-02
status: complete
self_score: 7
predecessor_score: 9
active_task: The kinship2-like standalone pedigree package: plan Phase 1 is DONE (S1122-S1123); docs/research/pedigree-package-comparison-2026-11.md Part A is complete (sections 1-7, findings 1-17). Phase 2, the drawing comparison, is next; BACKLOG.md:61 points there. Nothing is in progress.
what_was_done: Claim 70e0492eb. Mark's pick, picker option 1. Probe (scratch, single runs of 29 calls at 1,000 and 10,000) sized the session. Mark's rulings: sizes 300 and 3,000 added (shrinking already passed 120 s at 1,000 for kinship2 and Pedixplorer); Mark quiets the machine, then each run gated on at least half the CPU idle (a load-under-4 gate could not be met: macOS daemons and Docker held the load at 3-35 with 55-89% idle). TDD: RED 0ec14148f (23 tests), RED reopened for one test with Mark's approval f0e311b7a (fixture lacy1989Ped broke only Pedixplorer's shrink), GREEN b608d614a (timingHarness.R, timingCases.R, timeOne.R), REFACTOR 7c3163834 (toBGmiscNumeric() in comparisonFormats.R, 2 copies; identical on 9 pedigrees; runAgreement.R rerun, agreement.csv identical apart from seconds) and 54a380094 (withSeed() from tools/perf/harness.R, useTimingLibraries(); timingInputs identical on 9 pedigrees). Runner f8ac834f2 (runTiming.R; savePedigrees.R sizes 300 and 3,000). Full run 16:44-18:01, 587 runs; results 2a1431f30 (timingRuns.csv, timing.csv; summarizeTiming.R prints the doc's tables; timingMachine.txt git-ignored because it names desktop apps). Doc ad5128dee: section 7 and findings 11-17; BACKLOG.md item and the plan's status point to Phase 2. Found: nprcgenekeepr dense kinship 29.2 s / 12.96 GiB at 30,000 vs kinship2 30.5 s / 19.49 GiB, BGmisc 19.0 s / 17.36 GiB, Pedixplorer stops at 10,000; none reaches 100,000 (74.5 GiB per matrix); kinship(sparse = TRUE) and kinship2's makekinship() stop at 10,000 (sparse=TRUE fills dense first: 5.77 vs 1.71 GiB at 10,000); BGmisc ped2add() crashes R at 100,000, dense and sparse (Matrix 1.7.6 R_sparse_matmult); shrink capacity kinship2 1,000, nprcgenekeepr 1,000 (21.0 vs 101 s), Pedixplorer 300 (89.4 s); findPedigreeNumber() near-quadratic, 12.9 s at 100,000 vs 0.30-0.66 s; Pedixplorer shrink() refuses when an available animal has unknown sex (6 variants). Not pushed.
next_steps: Plan Phase 2 (docs/planning/standalone-pedigree-package-plan.md:214-236): the same pedigrees drawn by kinship2 plot.pedigree, Pedixplorer (static, plotly, its Shiny app), ggpedigree (ggplot2, plotly) and nprcgenekeepr (makePedigreeMatingLayout() + drawPedigreeDiagram()); a feature matrix; side-by-side images opened for Mark with open; edges checked against the 17- and 375-animal pedigrees programmatically; layout time in R (reuse timingHarness.R's runLimited() and the idle gate), Chrome render time and JS heap via chromote, largest drawable within 120 s; drawPedigreeDiagram() without the app's 750/400 cap (R/modPedigree.R:454,466). 1-2 sessions (the plan's estimate). Or CRAN's check page from about 2026-11-04 (BACKLOG.md:8).
key_files: docs/research/pedigree-package-comparison-2026-11.md (section 1 findings 11-17, section 4 the Pedixplorer refusal, section 6 implications, section 7 tables); tools/pedigreeComparison/timingHarness.R (runLimited() at its end), timingCases.R, timeOne.R, runTiming.R, summarizeTiming.R, tests/test_timingHarness.R; results/timing.csv, results/timingRuns.csv; docs/planning/standalone-pedigree-package-plan.md:5 and Phase 1's Done line; R/kinship.R:286 (sparseKinship()); BACKLOG.md:61-72; PROJECT_LEARNINGS.md Learning 1088.
gotchas: The scratch libraries are gone with this session's scratchpad: rerun installComparators.R into a new CMP_LIB, and install nprcgenekeepr into NPG_LIB from a git archive HEAD copy with R CMD INSTALL --no-docs (with RENV_CONFIG_AUTOLOADER_ENABLED=false and R_LIBS=<nlib>:<renv library>). Before any timing: ps for runaway processes (36 orphaned busy loops from another session held the load above 300 for 90 minutes), then top's idle share, not uptime. Rscript reads a script as it runs: do not edit a script a background run is executing. In zsh, R code with backslashes goes in a script file (an Rscript -e '\1' became a control character). The RED-correction commit f0e311b7a's message says Pedixplorer refuses 'animals of unknown sex'; the measured rule is only an available one (corrected in the test comment, 2a1431f30). timingMachine.txt is git-ignored on purpose.
runtime_smoke: n/a for the package: no R/ or tests/testthat change; tools/ is build-ignored. The tools ran for real: the full timing run (587 runs, exit 0), a short end-to-end check, and one row of each table re-run from a fresh shell (nprcgenekeepr dense kinship at 10,000: 3.06 s vs 2.90 s, process peak 1.78 vs 1.71 GiB, heap 1.11 both; the 100,000 refusal identical). Tests: test_timingHarness.R 23 of 23, test_comparisonFormats.R 18 of 18, test_generateColonyPedigree.R 18 of 18, 0 skipped; test_docsAuditLooseEnds.R 53 checks and test_docsAuditSixRulings.R 15, 0 failed (the two that read BACKLOG.md). Lint: lintr::lint_package() 0 (package loaded), all 16 tools/pedigreeComparison .R files 0.
changelog_ref: ad5128dee
commit: ad5128dee
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 4c2fd9a4a069 · manifest d26a8cecc699 (run at ad5128dee)
```
Mark picked the timing session. Before any design question Claude probed all 29 calls once at 1,000 and 10,000 animals, which showed shrinking was the slow computation and gave the sizes question measured figures; Mark took the recommended sizes. The machine's load (9 rising to 17, later 314-347) came from 36 busy loops another Claude session's stress test had left running; Claude reported them and did not touch them, and they were stopped outside this session. With the loops gone the load still sat at 7-11 from macOS's own work, so Claude stopped its own short check rather than let it wait 10 minutes per run, and Mark ruled an idle-CPU gate. Self-score 7: + measured before each option, proofs for both refactor commits, three of Claude's own over-claims caught before they reached the doc (the Pedixplorer sex rule, "kinship2 and nprcgenekeepr shrink all of them", which limit stopped which case), a fresh-shell recheck; - the RED fixture had not been run through every case, so RED was reopened for one test, and its commit message over-states the Pedixplorer rule; the first runner gate (load under 4) could not work on this Mac; the agreement rerun was estimated at about 10 minutes and took 37.


```handoff
session: S1122
date: 2026-11-02
status: complete
self_score: 7
predecessor_score: 8
active_task: The kinship2-like standalone pedigree package: plan Phase 1 is half done. Its first session (this one) wrote Part A of docs/research/pedigree-package-comparison-2026-11.md (function table, input checks, agreement); Phase 1 steps 4-5 (timing, memory, capacity) are next. BACKLOG.md:61 points there. Nothing is in progress.
what_was_done: Claim 8ea447dfd. Mark's pick, picker option 1. Installed kinship2 1.9.6.2, Pedixplorer 1.8.0 (Bioconductor 3.23), ggpedigree 1.2.0 and BGmisc 1.6.0.1 into a scratch library with a guard (installComparators.R); personal library unchanged, R's library untouched. Probe 4aa84e16c: 13 input cases x 14 entry points (results/probeInputs.csv). Mark's rulings: tests beside the scripts in tools/pedigreeComparison/tests/, not the package suite; only the five real-pedigree CSVs in git, synthetic ones rebuilt from seed 1 and git-ignored. TDD: RED 913d1b74c (36 tests), GREEN dda7dd89b (generateColonyPedigree.R, comparisonFormats.R), REFACTOR 62212c5f5 (one BGmisc converter, isSingleNumber(), tests/helper-sourceScript.R), each gate approved. CSVs 27db08d5d, 10243a94d (results/pedigreeFiles.csv, md5). runAgreement.R e4041e95b (amended pre-push: its first message said Lint 0 while lintr had errored). Doc 00f91ffaa. Findings: kinship2, Pedixplorer and nprcgenekeepr agree exactly on autosomal and X kinship (incl. unknown cells), generation depth and families on all ten pedigrees and a hand case; BGmisc ped2add() K(X,X) 0.53125 for 0.5 (hand case), up to 0.0977 off on colony pedigrees, wrong numbers without error for cycles, rowless parents, "0" and "" codes; BGmisc ped2gen() agrees after minus 1; Pedixplorer keeps 203 and 211 on sample.ped family 2 (11 kept vs 9), refuses a UZ founder pair, silently re-sexes a mis-sexed parent; kinship2 and Pedixplorer refuse one-parent animals for X kinship only; nprcgenekeepr's computation functions give raw errors on bad input, qcStudbook() names them. Not pushed.
next_steps: Plan Phase 1 steps 4-5 (plan section 4; doc section 7): rerun tools/pedigreeComparison/installComparators.R into a new scratch library (CMP_LIB), then savePedigrees.R and compare synthetic md5 with doc section 2.1; write a timing script (fresh Rscript per measurement, one warm-up, median of 3; elapsed, R heap peak as tools/perf/harness.R:45-49, process peak via /usr/bin/time -l; uptime first) and a capacity script (largest synthetic size within 120 s and 32 GB, how the next size failed) for each computation row in doc section 3; add a timing/memory/capacity table to the doc. One session (estimate). Or CRAN's check page from about 2026-11-04 (BACKLOG.md:8).
key_files: docs/research/pedigree-package-comparison-2026-11.md (sections 1 findings, 3 function table, 4 input checks, 5 agreement, 7 what is left); tools/pedigreeComparison/ (installComparators.R, setupComparison.R, comparisonFormats.R, generateColonyPedigree.R, probeInputs.R, savePedigrees.R, runAgreement.R, tests/, data/, results/); docs/planning/standalone-pedigree-package-plan.md section 4 Phase 1; tools/perf/harness.R:45-49; .gitignore (synthetic_*.csv); BACKLOG.md:61-73; PROJECT_LEARNINGS.md Learning 1087.
gotchas: Run the scripts from the project root with CMP_LIB set; under renv, setupComparison.R appends the scratch library and R.home("library") after renv's (the comparators' other dependencies live in R's own library). testthat::test_file() sources setup*.R in a test's folder, hence tests/. ped2add() is sparse by default (pass sparse = FALSE) and returns twice kinship; BGmisc ped2fam() wants numeric ids. Pedixplorer shrink() took 62.6 s on rhesus375 and findPedigreeNumber() 12.8 s on 100,000 (single runs under load 4-9). Dense kinship at 30,000 animals is 7.2 GB per matrix, 100,000 is 80 GB. kinship2's shrink is random: set.seed per run.
runtime_smoke: n/a, no R/ or tests/testthat change; tools/ is build-ignored. Verified: the two tools test files 36 of 36, 0 skipped; lint 0 on all 10 tools/pedigreeComparison .R files and lintr::lint_package() 0 (package loaded first; it does not read tools/); one row of each doc table re-run from fresh processes (synthetic_1000 md5 cc654ad1, the 10,000 colony figures, BGmisc hand case 0.53125, rhesus375 kinship2 = nprcgenekeepr, 271 families, probeInputs.csv byte-identical); runAgreement.R reran three times with every row unchanged apart from seconds.
changelog_ref: 00f91ffaa
commit: 00f91ffaa
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results fcd8f063c5ca · manifest d26a8cecc699 (run at 00f91ffaa)
```

```handoff
session: S1121
date: 2026-11-02
status: complete
self_score: 7
predecessor_score: 8
active_task: The kinship2-like standalone pedigree package has a plan (docs/planning/standalone-pedigree-package-plan.md); its BACKLOG.md item (BACKLOG.md:61) is READY for plan Phase 1, the computation comparison. Nothing is in progress.
what_was_done: Claim 03591fa1d, plan 0c5de175c. Planning session, no package code, no TDD phase (Mark's pick, picker option 1). Mark's rulings this session (plan section 2): R4 start with an in-depth comparison building on S435/S741; R5 compare with kinship2, Pedixplorer and ggpedigree; R6 include timing, memory footprint and capacity (both R4 and R6 came as mid-turn messages); R7 the input style is picked at the end of the comparison with a prototype of each; R8 copy the code, nprcgenekeepr unchanged until Mark decides to have it use the new package (drift rule, plan section 5); R9 qcStudbook() and groupAddAssign() stay here, the new package gets small new versions. Measured with a codetools closure over the loaded package (plan Appendix A): 18 seeds reach 94 functions, 25 exported, 4,162 body lines in 37 files, outside packages data.table, Matrix, quadprog, readxl, stats, stringi, utils, visNetwork; qcStudbook() would add 40 functions and 34 files, groupAddAssign() 48 and 29. Tests: 43 files (15,292 lines) move, 4 Diagram-tab app tests (1,991 lines) stay; the moving tests call qcStudbook() 8 times in 2 files. Engine churn 29 commits in 60 days, 7 in 30, last 2026-10-27. Found: Pedixplorer 1.8.0 (Bioconductor since 3.19, kinship2's description and authors, Shiny + plotly) was unknown to the S667 scoping doc and the S741 gap analysis; drawPedigreeDiagram() (S1030) already is the renderer S742 asked to build; ported kinship2 code (GPL) sits in MIT nprcgenekeepr (plan 1.3, Mark decides the new package's license at Phase 4). Plan: 17 phases, 1-4 here (comparison A and B, prototype pick, API contract with name, license and repository), 5 on in a new repository. BACKLOG.md:61-71 rewritten to point at the plan. Not pushed.
next_steps: Plan Phase 1 (docs/planning/standalone-pedigree-package-plan.md section 4): install kinship2 1.9.6.2, Pedixplorer 1.8.0 and ggpedigree 1.2.0 into a scratch library, extend the function table to four packages, same-input runs, then timing (fresh process, warm-up, median of 3), memory (gc max used and /usr/bin/time -l) and capacity (120 s, 32 GB) on saved CSV pedigrees; estimate 1-2 sessions. Or read CRAN's check page from about 2026-11-04 (BACKLOG.md:8).
key_files: docs/planning/standalone-pedigree-package-plan.md (sections 2 rulings, 3 inventory, 4 phases, Appendix A script); BACKLOG.md:61-71; docs/research/kinship2-feature-gap-analysis-2026-09-20.md and docs/research/pedigree-diagram-package-split-scoping-2026-09-02.md (dated inputs); tools/perf/harness.R:45-49 (time and heap peak method); R/drawPedigreeDiagram.R:46; R/modPedigree.R:454,466 (Diagram caps); PROJECT_LEARNINGS.md (Learning 1086).
gotchas: Install comparators into a scratch library only (R_LIBS), stop if anything lands in renv or the personal library (S1111); Pedixplorer needs BiocManager and R >= 4.4. The harness's heap peak cannot rank designs; the plan uses process peak RSS across packages. BACKLOG.md:113's #138 item cites R/modPedigree.R:453,465 for the caps; the lines are 454,466. In zsh a variable holding two paths is one word: pass paths literally. Count over the file set a sentence names, defined first (123 calling files vs 43 moving ones gave 33 vs 8 qcStudbook() calls). SESSION_NOTES.md was over the Read tool's cutoff at Phase 0 (56,166 B); S1121 brought it to 54,388 B.
runtime_smoke: n/a, docs-only (a plan, BACKLOG.md and ledgers); no R/ or tests/ change. Verified: test_docsAuditLooseEnds.R 10 blocks / 53 checks and test_docsAuditSixRulings.R 4 / 15, 0 failed; test_handoffsReceiptPlacement.R at claim, 0 failed; tools/changelog_entry_limit.py 0 over. No .R file, so no lint.
changelog_ref: 0c5de175c
commit: 0c5de175c
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 5884350874b0 · manifest d26a8cecc699 (run at 0c5de175c)
```

```handoff
session: S1120
date: 2026-11-02
status: complete
self_score: 8
predecessor_score: 8
active_task: CRAN's check page for 3.0.0 is re-read and reported; it had not changed since S1119. Its BACKLOG.md item stays open for the 7 flavors still on 2.0.0 and now also names the Windows binaries. Nothing is in progress.
what_was_done: Claim 0adfe27e8, report 15e899435. Read and report, no code, no TDD phase (Mark's pick, picker option 1, two days before the item's READY date; the option text said a same-day re-read would probably show the same). Read at 17:31 UTC (18:31 CET), the check page still said "Last updated on 2026-11-02 17:53:53 CET", the stamp S1119 recorded: 6 of 13 flavors on 3.0.0, all OK (both fedora, the four macOS), 7 on 2.0.0 (both debian, three windows, r-patched-linux, r-release-linux), no additional-issues section. noSuggests (stats.ox.ac.uk/pub/bdr/noSuggests/) has no entry for the package. New: the package page (3.0.0, published 2026-11-01) offers nprcgenekeepr_3.0.0.tgz for r-release and r-oldrel on arm64 and x86_64 macOS, but nprcgenekeepr_2.0.0.zip for Windows r-devel, r-release and r-oldrel. BACKLOG.md:8 records both and names the binaries as a point for the outreach send date. Phase 0 also found: no ledger gap, S1119's ratchet citation matches the results file, upstream starter-kit/close_out_report.py unchanged since 2026-10-07 (the held-back sync stays BLOCKED), last 10 master CI runs success. Not pushed.
next_steps: Read https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html and the package page again from about 2026-11-04 for the 7 flavors and the Windows binaries (BACKLOG.md:8); compare the page's "Last updated" stamp with 2026-11-02 17:53:53 CET first. Until then the kinship2-like package's planning session (BACKLOG.md:61) or the #138 scoping session (BACKLOG.md:113). The slow-list item (BACKLOG.md:21) changes tests/ only and reaches CRAN with the next release, Mark's call. Mark asks centers about use and reviews the outreach drafts; Windows users still installed 2.0.0 on 2026-11-02.
key_files: BACKLOG.md:8-19 (CRAN item, re-read and binaries added); PROJECT_LEARNINGS.md (Learning 1085); methodology/SESSION_NOTES.md (S1120 record).
gotchas: the check page's "Last updated" stamp tells at once whether a re-read can show anything new. https://cran.r-project.org/package=nprcgenekeepr answers 303 without curl -L. Binary rows on the package page lag separately from the check flavors. Of the test files naming BACKLOG.md outside comments, only test_docsAuditLooseEnds.R and test_docsAuditSixRulings.R read its text; the perfBudget, helper-perfCampaign, r_cmd_check_clean_baseline and workflowPathsIgnore hits check existence or paths.
runtime_smoke: n/a, docs-only (BACKLOG.md and ledgers). Verified: test_docsAuditLooseEnds.R 10 blocks / 53 checks and test_docsAuditSixRulings.R 4 / 15, 0 failed; tools/changelog_entry_limit.py 0 over. No .R file changed, so no lint.
changelog_ref: 15e899435
commit: 15e899435
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 5c8f36c013ca · manifest d26a8cecc699 (run at 15e899435)
```

```handoff
session: S1119
date: 2026-11-02
status: complete
self_score: 8
predecessor_score: 8
active_task: CRAN's check page for 3.0.0 is read and reported; its BACKLOG.md item stays open for the 7 flavors still on 2.0.0, and a new item records that CRAN's linux-arm64 job has not run the read fix's tests. Nothing is in progress.
what_was_done: Claim 723fd4da3, report 0bba877f1. Read and report, no code, no TDD phase (Mark's pick, picker option 1, two days before the item's READY date). The page (updated 2026-11-02 17:53:53 CET) matched S1118's read: 6 of 13 flavors on 3.0.0, all OK (both fedora, the four macOS), 7 on 2.0.0 (both debian, three windows, r-patched-linux, r-release-linux), no additional-issues section. noSuggests (stats.ox.ac.uk/pub/bdr/noSuggests/) has no nprcgenekeepr.out. The linux-arm64 job, r-devel/linux-arm64-checks run 41396547710 (R 4.6.2, 06:06-06:26 UTC), gave 3.0.0 Status OK on arm64 and amd64, and commit 80903912d deleted the package's folder and index.csv line. Its check.yml sets only _R_CHECK_FORCE_SUGGESTS_, no NOT_CRAN, so cranTestFilter() left out the 384 slow-listed files of v3.0.0, among them test_readWithFinalNewline.R and test_modInput_incomplete_final_line.R (listed since S1095, 3478dfc81). Evidence: arm64 tests took about 17 s against the 2.0.0 run's 83 s (run 41270480638, which ran the file and failed it, FAIL 4). In CRAN mode locally both files run whole: 0.32 s and 0.57 s, load 3.6. Mark took "Add a backlog item" over "Note it in the CRAN item only". Not pushed.
next_steps: Read https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html again from about 2026-11-04 for the 7 flavors still on 2.0.0 (BACKLOG.md:8). Until then the kinship2-like package's planning session (BACKLOG.md:59) or the #138 scoping session (BACKLOG.md:111). The slow-list item (BACKLOG.md:19) changes tests/ only and reaches CRAN with the next release, whose timing is Mark's call. Mark asks centers about use and reviews the outreach drafts.
key_files: BACKLOG.md:8 (CRAN item, narrowed); BACKLOG.md:19 (new slow-list item); tests/testthat/slowTestFiles.txt:246 and :317 (the two files to unlist; header :1-13 states the 79-file count); tests/testthat/helper-slowTestFiles.R:19 (cranTestFilter()); tests/testthat.R:9 (test_check filter); docs/planning/cran-3.0.0-submission-plan.md:639 (Phase 1 surface: CRAN confirms the fix after release); cran-comments.md:28 (the same claim, sent to CRAN).
gotchas: linux-arm64-checks keeps only packages flagged on arm64 and not on amd64, so a missing folder means OK, not "not yet run"; find the run with gh run list -R r-devel/linux-arm64-checks --created <dates> ("Check package nprcgenekeepr") and read its log with gh run view --log. A passing R CMD check prints no test counts, so test time is the only sign of what ran. test_slowTestFiles.R pins no count, only the list's format and the filter. S1118's "16:53 CET" may be UTC; the page said 17:53:53 CET with the same results.
runtime_smoke: n/a, docs-only (BACKLOG.md and ledgers). Verified: test_docsAuditLooseEnds.R 10 blocks / 53 checks and test_docsAuditSixRulings.R 4 / 15, 0 failed, the only tests reading BACKLOG.md's text. No .R file changed, so no lint.
changelog_ref: 0bba877f1
commit: 0bba877f1
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6f2114fd3538 · manifest d26a8cecc699 (run at 0bba877f1)
```

```handoff
session: S1118
date: 2026-11-02
status: complete
self_score: 8
predecessor_score: 9
active_task: The finished contributor tutorial's pin is out: the SR3 block that required open BACKLOG.md titles is retired from test_docsAuditSixRulings.R, and the pin item is off BACKLOG.md. Nothing is in progress.
what_was_done: Claim 5d252ad58, GREEN 2903825d1. Strict TDD, Mark's pick at each gate. Scope question: Mark took "Retire the block" (recommended) over "Pin it as gone" (move the title to the block's gone list, a real failing test first) and "Just drop the phrase". The block "SR3 (green at HEAD): the other open items stay" (S1027; edited at S1029, S1042 and S1102 as pinned items finished) required 4 open BACKLOG.md titles and pinned 3 finished ones as gone; the item "Take the finished tutorial's pin out of test_docsAuditSixRulings.R" existed only to keep it green. RED wrote no test (a deletion; Mark approved RED as a baseline run). REFACTOR made no change: the block's helpers (plainSource, expectWording, sourceLines, plainText) each keep 8-18 other calling files. Not pushed.
next_steps: Read https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html from about 2026-11-04 (BACKLOG.md:8); at 2026-11-02 16:53 CET 6 of 13 flavors had 3.0.0, all OK, and there was no additional-issues section. Until then the kinship2-like package's planning session (BACKLOG.md:47; docs/research/kinship2-feature-gap-analysis-2026-09-20.md) or the #138 scoping session (BACKLOG.md:99). Mark asks centers about use and reviews the outreach drafts.
key_files: tests/testthat/test_docsAuditSixRulings.R:63 (the SR3 block that stays; the retired block was :76-94); tests/testthat/test_docsAuditLooseEnds.R:41 (LE1, the only other test reading BACKLOG.md's text); tests/testthat/helper-pageText.R:92 (expectWording); BACKLOG.md (pin item removed, was :107-111).
gotchas: SR3's remaining block still requires "the documentation audit is finished" once in BACKLOG.md, inside the papers item; when that item finishes, offer retiring that pin instead of keeping a bookkeeping item. docs/planning/cran-3.0.0-submission-plan.md cites test_docsAuditSixRulings.R:80 four times; it is a finished, dated plan, left as written. The perf tests only check that BACKLOG.md exists.
runtime_smoke: Tests and BACKLOG.md only, so the app was not launched. test_docsAuditSixRulings.R: baseline 5 blocks / 22 checks, after 4 / 15, 0 failed, 0 errors (predicted at RED); test_docsAuditLooseEnds.R 10 blocks / 53 checks, 0 failed, before and after. lint_package() 0. No full suite or devtools::check(): Mark's RED-to-GREEN gate pick.
changelog_ref: 2903825d1
commit: 2903825d1
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 95654f0eca28 · manifest d26a8cecc699 (run at 2903825d1)
```

```handoff
session: S1117
date: 2026-11-02
status: complete
self_score: 7
predecessor_score: 8
active_task: The browser tests and the pkgdown config tests skip instead of erroring when Chrome, the quarto package or the Quarto program is missing; the BACKLOG.md item is off. Nothing is in progress.
what_was_done: Claim 7f815f765, RED 4d32afba8, GREEN 728f737de ccf14b215 bb49e4864, REFACTOR 11250f29f; kinship2 decision c7b178c4a. Tests only, strict TDD, Mark's pick at each gate. skip_if_no_chrome() runs first in getLiveRenderedPositions(); skip_if_no_quarto() runs first in getPkgdownConfig() and looks where the quarto package looks (QUARTO_PATH, then PATH), since a quarto::quarto_path() call drew R CMD check's unstated-dependency WARNING and DESCRIPTION was not to change. 7 new tests in test_helper_live_render_positions_noChrome.R (listed in slowTestFiles.txt) and test_pkgdown_reference_config.R; skip_outcome() replaced 4 copies. Mid-session Mark said "remove delay on kinship2 like package": its BACKLOG.md item reads READY, a planning session first, and the picker memory gives it a numbered option. Not pushed.
next_steps: Read https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html from about 2026-11-04 (BACKLOG.md:8). Until then the tutorial pin (BACKLOG.md:107; the phrase is at test_docsAuditSixRulings.R:80, not :92 as the item says) or the kinship2-like package's planning session (BACKLOG.md:47, scoping doc docs/research/kinship2-feature-gap-analysis-2026-09-20.md). Mark asks centers about use and reviews the outreach drafts.
key_files: tests/testthat/helper-live-render-positions.R:82 (the call) and :183 (skip_if_no_chrome); tests/testthat/test_pkgdown_reference_config.R:23 (skip_if_no_quarto) and :31; tests/testthat/test_helper_live_render_positions_noChrome.R:9; tests/testthat/helper-skipOutcome.R:12; tests/testthat/slowTestFiles.txt:197.
gotchas: expect_no_condition(class = "skip") let an always-skip mutant pass (cause not confirmed; a direct probe errored for another reason), so a "does not skip" test reads skip_outcome(). A pkg:: call in a test file needs pkg in Suggests, even inside a skip; only devtools::check() catches it. The quarto-package test hides quarto with withr::with_libpaths() and skips once quarto is loaded, so run its mutants in a fresh process. The container ngk-arm64-s1093 has neither quarto nor Chrome; git archive HEAD into /root/<dir>, docker cp the changed files, RENV_CONFIG_AUTOLOADER_ENABLED=false Rscript --vanilla. Claude read the kinship2 item's "engine churn calms" condition as lifted with the delay; Mark did not say so in words.
runtime_smoke: Tests only, so the app was not launched. CRAN's arm64 container, the two files: 7 errors before, 0 after (pkgdown file 9 blocks, 7 skipped; forest file 58 blocks, 3 skipped). Mac: forest browser blocks still run (1.8-4.2 s each); full suite at ccf14b215 496 files, 4,554 blocks, 0 failed, 0 errors, 225 skipped; at 11250f29f devtools::check() 0 errors, 0 warnings, 0 notes, lint_package() 0; all 10 mutants of the final checks fail a test; BACKLOG.md readers 0 failed.
changelog_ref: 11250f29f
commit: 11250f29f
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results f6ca62e0d559 · manifest d26a8cecc699 (run at 11250f29f with the BACKLOG.md removal in the tree, load about 6)
```

```handoff
session: S1116
date: 2026-11-02
status: complete
self_score: 8
predecessor_score: 8
active_task: TECH_DEBT_AUDIT_2026-05-30.md and PED_GV_AUDIT_2026-05-30.md moved from the repo root to docs/audits/ (Mark's word, given in place of a picker answer; the destination was Claude's call). Nothing is in progress.
what_was_done: Claim 360d06a23, move c318d23a3. Two renames (history follows with git log --follow); the two .Rbuildignore lines that matched nothing after the move removed, since ^docs$ covers both; methodology/ROADMAP.md:36 takes the new path. The names appear on 684 lines of 31 tracked files; no code reads them, and the rest are dated records or bare names that still find the file, left as written. No code, so no TDD phases or gates.
next_steps: Read https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html from about 2026-11-04 (BACKLOG.md:8); on 2026-11-02 five of 13 flavors had tested 3.0.0, all OK, linux-arm64 and noSuggests not yet. Until then the READY items: the Chrome/Quarto test skips, then the tutorial pin. Mark asks centers about use and reviews the outreach drafts.
key_files: docs/audits/TECH_DEBT_AUDIT_2026-05-30.md; docs/audits/PED_GV_AUDIT_2026-05-30.md; .Rbuildignore:15 (^docs$); methodology/ROADMAP.md:36-38.
gotchas: methodology/ROADMAP.md:38 still points to a "PED_GV item of BACKLOG.md", which no longer exists; not fixed, out of scope. docs/audits/DOCS_STALENESS_AUDIT_SLICE8_2026-10-02.md:193 says the tech-debt audit is at the root; a dated record, left. PROJECT_LEARNINGS.md stays at the root: Mark named two files. Open issues may cite the old bare names; GitHub was not searched or edited.
runtime_smoke: R/ and tests/ unchanged, so the app was not launched and the full suite and devtools::check() were not run. A tarball built from the staged tree holds 0 audit files. test_rbuildignore, test_cranHygiene, test_perfHarness, test_workflowPathsIgnore and test_docsAuditLooseEnds: 0 failed, 0 errors.
changelog_ref: c318d23a3
commit: c318d23a3
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 0c55088ad54b · manifest d26a8cecc699 (run at c318d23a3 with the close-out edits in the tree, load about 5)
```

```handoff
session: S1115
date: 2026-11-01
status: complete
self_score: 8
predecessor_score: 7
active_task: The tests that only guarded the finished 3.0.0 notes are retired; the BACKLOG.md item is off. Nothing is in progress.
what_was_done: Claim e5adf1279, RED afa2480cc, GREEN c2a9bd41a 727ef679a 0d3d58571 1b86ec2fb 5bcd4a80c 6f90a75aa, REFACTOR ff1bd81a6. 53 tests, not about 30: 31 read the 3.0.0 block by name, 22 search the whole file. 48 removed, 5 narrowed to their other pages, 17 self-tests of helpers only they used removed, test_newsGeneralFixesGrouped.R deleted, sectionOf() removed. Mark's picks: all 53; his rulings written in CLOSEOUT_CHECKLISTS.md; a check that refuses new tests of the notes; all three gates. A correct new note under every section failed 8 tests before and 0 after (scratch copy, 163 tests in 22 files). Two code checks moved: no straight residual on the 375-animal example, no orderBySex argument. Mark also asked why two audits and PROJECT_LEARNINGS.md sit at the root: answered, nothing moved. S1114's statement that only the no-milestone rule reads a new entry was false. Not pushed.
next_steps: Read https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html from about 2026-11-04 (BACKLOG.md:8); on 2026-11-01 only r-release-macos-x86_64 had tested 3.0.0, OK. Until then the READY items: the Chrome/Quarto test skips, then the tutorial pin in test_docsAuditSixRulings.R. Mark asks centers about use and reviews the outreach drafts.
key_files: tests/testthat/test_newsReleaseState.R (filesNamingNews, notesFilesAllowed, the no-milestone rule); tests/testthat/helper-newsBlocks.R (newsTopBlock, newsEntries); docs/conventions/CLOSEOUT_CHECKLISTS.md:15 (the rulings); tests/testthat/test_resolveEdgeNodeCollisions.R (straight-residual); tests/testthat/test_makePedigreeMatingLayout.R (orderBySex).
gotchas: A test may name NEWS.Rmd or NEWS.md only in the three files of notesFilesAllowed, so a session adding a NEWS entry writes no test of its wording. No test checks the format rulings; the next release's notes get read by a person. BACKLOG.md's tutorial-pin item cites test_docsAuditSixRulings.R:92, the phrase is at :80. PROJECT_LEARNINGS.md is 3.58 MB and 143 tracked files name it: recorded here, not a BACKLOG item, because Mark asked a question and gave no direction. SESSION_NOTES.md was over the Read tool's cap at Phase 0 (25,546 tokens); it is 53,975 B now, about 55,100 B is the cap.
runtime_smoke: R/ unchanged, tests and docs only, so the app was not launched. Full suite 4,548 test blocks, 0 failed, 0 errors, 225 skipped; lint_package() 0; devtools::check() 0/0/0, all at ff1bd81a6.
changelog_ref: ff1bd81a6
commit: ff1bd81a6
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 366123b65e72 · manifest d26a8cecc699 (run at ff1bd81a6 with the close-out edits in the tree, load about 4)
```

```handoff
session: S1114
date: 2026-11-01
status: complete
self_score: 7
predecessor_score: 8
active_task: CRAN plan Phase 10 DONE except reading CRAN's check page, a BACKLOG.md item READY from about 2026-11-04. v3.0.0 is published at fa1f2849e; the package reads 3.0.0.9000.
what_was_done: Claim b2f3b4217, RED 76637a93e, GREEN 795be8aab 4d7cc56b2 e40e68a64 ddf248c44, REFACTOR 8facdcf57, plan and BACKLOG b15247ba4. Pushed 62 commits to ddf248c44; published release v3.0.0 with use_github_release(); dispatched pkgdown.yaml from master so the contributor article returned. 30 tests in 6 files now read 3.0.0's NEWS block by name (Mark's pick). test_contributingGuide.R moved to tests/testthat/. BACKLOG.md: CRAN item off; check page and retiring the notes tests added; two follow-ups READY.
next_steps: Read https://cran.r-project.org/web/checks/check_results_nprcgenekeepr.html from about 2026-11-04 (BACKLOG.md:8): 13 flavors, linux-arm64 and noSuggests especially; any problem is Mark's call on a 3.0.1. Then the READY items: the Chrome/Quarto test skips, the tutorial pin in test_docsAuditSixRulings.R, retiring the 3.0.0 notes tests. Mark asks centers about use, reviews the outreach drafts and asks The R Journal about AI and fees (docs/planning/journal-papers-scoping.md:143).
key_files: tests/testthat/helper-newsBlocks.R:13 (newsTopBlock, newsFromVersion, news300Lines); tests/testthat/test_contributingGuide.R:18 (root and skip); docs/planning/cran-3.0.0-submission-plan.md:958 (Phase 10 and its DONE paragraph); .github/workflows/pkgdown.yaml:32 (runs on a release); BACKLOG.md:8 (check page).
gotchas: The moved guard skips on CI's R CMD check and coverage jobs, so only a full local run reads the guide. A release's site build runs from the tag with clean: true and removes anything newer: dispatch pkgdown.yaml from master after it. A new NEWS entry goes under the 3.0.0.9000 heading; only the no-milestone-phrases rule reads it. A 3.0.0 notes test that compares with current code, such as the duplicate-node count, could fail after a code change. CITATION.cff stays 3.0.0 on purpose, as at 2.0.0.9000. inst/WORDLIST was left alone. Three local commits ride with the next real push; 8facdcf57 and b15247ba4 will start CI then.
runtime_smoke: R/ unchanged and the app not launched. test_appUI_version.R and getVersion tests pass at 3.0.0.9000; the README renders the version; the published site shows the 3.0.0.9000 and 3.0.0 NEWS blocks and articles/contributing.html returns 200. CI on ddf248c44 all success.
changelog_ref: ddf248c44
commit: ddf248c44
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results c275781fe1f0 · manifest d26a8cecc699 (run at b15247ba4, load about 6.5)
```

```handoff
session: S1113
date: 2026-11-01
status: complete
self_score: 7
predecessor_score: 9
active_task: Journal papers scoped; the BACKLOG.md item stays open, BLOCKED on Mark finding out whether any center uses the package. CRAN accepted 3.0.0 mid-session (page shows published 2026-11-01); plan Phase 10 is READY and not started.
what_was_done: docs/planning/journal-papers-scoping.md (1f97bb6ee), claim 84075a987. Rulings at Mark's four answers: software paper first in The R Journal; Mark drafts, Claude helps; use by centers "Not sure yet"; co-authors "None of the above" of Vinson, Raboin, Schultz, Therneau. Read JOSS, The R Journal, JSS, Bioinformatics and AALAS pages; measured use (13,838 RStudio-mirror downloads, 4 forks, 1 outside issue author) and AI trailers (4,189 of 5,631 non-merge commits, first 2026-04-02). BACKLOG.md tags updated for CRAN's acceptance. No paper text; nothing pushed, tagged or sent.
next_steps: CRAN plan Phase 10 (docs/planning/cran-3.0.0-submission-plan.md:958), first asking Mark's word to push the local commits. Read CRAN's check page a few days after 2026-11-01. Then Mark asks centers about use and reviews the outreach drafts; Mark asks The R Journal's editors about AI and fees; comparator scan, one Claude session (scoping document section 8).
key_files: docs/planning/journal-papers-scoping.md (sections 1 rulings, 3 R Journal rules, 5 use evidence, 7 inferred journal names, 8 order); BACKLOG.md:8 (CRAN), the Outreach section; tests/testthat/test_docsAuditSixRulings.R:65 pins "the documentation audit is finished" in BACKLOG.md.
gotchas: Journal names in section 7 are Claude's inferences; the names never arrived. Four Wiley journals, BMC Bioinformatics and 2026 JAALAS rules are unread: Wiley refused automated access and a browser user-agent was denied, so a person reads them. The Comparative Medicine merger is unconfirmed. crandb.r-pkg.org lagged CRAN's page. The paper's use evidence is unknown, so no submission date. Gate perf_convertRelationships_300 measured 0.14 s against 0.1 s once, at load about 24 to 32, R/ unchanged since fa1f2849e, then passed in the full rerun; load is the likely cause, not proven.
runtime_smoke: Not applicable: a build-ignored document and ledgers changed, no runtime behavior. Tests that read BACKLOG.md: test_docsAuditSixRulings 22, test_docsAuditLooseEnds 53, all pass.
changelog_ref: 1f97bb6ee
commit: 1f97bb6ee
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results a70893fb1051 · manifest d26a8cecc699 (rerun at 1f97bb6ee with the close-out edits in the tree, load falling to about 7; the first run at the same tree, load about 24 to 32, read 11/12, results de8889081325, perf_convertRelationships_300 0.14 s)
```

```handoff
session: S1112
date: 2026-10-31
status: complete
self_score: 7
predecessor_score: 8
active_task: The NPRC outreach plan's text pitches 3.0.0, assuming CRAN accepts it. The BACKLOG.md item stays open, now BLOCKED on CRAN listing 3.0.0, then Mark's review and the contact re-check. Nothing was sent. CRAN 3.0.0 stays BLOCKED on CRAN's answer (in incoming/inspect/ at 19:01 CDT). Frozen CRAN paths untouched. Not pushed.
what_was_done: Mark declined the picker and said "assuming CRAN eventually accepts version 3.0.0, work on NPRC outreach & announcement plan"; pick "Text now, contacts later"; on the drafts, "fine for now", which is not the plan's Phase 2 sign-off. docs/planning/nprc-outreach-announcement-plan.md rewritten for 3.0.0 in 22 edits: do-not-send banner, sections 1, 2, 4, 5, timeline Phase 0, risk 6, checklist, Appendices A, A2, B, C. Potential Parents no longer called new. Links now the guide, the release notes and the kinship2 comparison in place of the 2.0.0 engineering article. Claim 475f61536, plan 5d54af58f. No package code, no TDD phase: tests/ is frozen and the plan is build-ignored.
next_steps: Mark, after close-out: "next session look at possible paper preparation", the BACKLOG.md item "Develop paper(s) for peer-reviewed journals", its scoping session. Also waiting on CRAN's email (BACKLOG.md:8): accepted, push the local commits, then one session runs plan Phase 10. After that, the outreach item: Mark reviews Appendices A and A2, then the contact list is re-checked just before sending, and every send is Mark's own. Rejected: RED first, then check the outreach text against what changed. READY otherwise: the #138 scoping session (low priority); the BACKLOG.md compression pass is not owed (167 lines against 185 after S1108).
key_files: docs/planning/nprc-outreach-announcement-plan.md:3 (banner), :436 (Working Group draft), :497 (colony manager draft), section 6 (contact list, unchanged, section checksum matched HEAD before the edit); tests/testthat/test_originFundingWording.R:166 (reads three sentences of the plan); tests/testthat/test_docsAuditSixRulings.R:82 (needs the item's phrase in BACKLOG.md); BACKLOG.md outreach item under "## Outreach".
gotchas: The contact list is still as of 2026-07-28, three months old, with known open points: Working Group chair unconfirmed, a transposed Hennebold email, colony manager unnamed at 3 of 7 centers. articles/contributing returns 404 until the local commits are pushed, so the drafts do not link it. The demo outline's Trends and Marker Genetics steps were not rehearsed on an example file for this session; rehearse before a demo. Speech: say "draft texts in the plan's appendices", not "emails"; Mark did not know they existed (Learning 1077).
runtime_smoke: Not applicable: only a build-ignored plan and ledgers changed, no runtime behavior. Tests that read the changed files, run at this close-out: test_originFundingWording 38, test_docsAuditSixRulings 22, test_docsAuditLooseEnds 53, test_workflowPathsIgnore 240, test_r_cmd_check_clean_baseline 2, test_archivePointersResolve 23, test_contextBudgetLedgers 26; 0 failed, 0 errors, 0 skipped. Full suite not run (owner's rule: only tests that read the changed file). The three draft links returned 200 on 2026-10-31.
changelog_ref: 5d54af58f
commit: 5d54af58f
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results ac0f67671a91 · manifest d26a8cecc699 (run at 5d54af58f with the close-out edits in the tree, load about 6)
```

```handoff
session: S1111
date: 2026-10-31
status: complete
self_score: 6
predecessor_score: 9
active_task: renv::restore() from an empty cache is DONE and off BACKLOG.md. CRAN 3.0.0 stays BLOCKED on CRAN's final answer (in incoming/inspect/ at 18:58 CDT); the CRAN tarball's files are unchanged. Not pushed.
what_was_done: Owner picks "Fix renv restore", "Dated repository", "Guide uses restore", then proceed at each gate and the REFACTOR option. renv.lock refreshed from the project library (19 versions, R 4.6.2, 136 packages) on repository cran/2026-10-31; renv 1.3.1; guide setup is restore, dev tools with quarto, install, restart R. Claim c7af2b702, RED 69ef4c7b7, GREEN 7e9690504 6cf068b44 caf6edadf 7b1b1f7e9, REFACTOR 2ed1968ef. Cause: Matrix pinned older than R's copy, plus a renv 1.2.3 bug that read the project's DESCRIPTION for a stale, uninstalled curl. Six-week-old lock: fails on latest, works on a dated repository. Non-commit action: a scratch restore wrote 9 packages to Mark's personal R library; undone at Mark's word (CHANGELOG entry).
next_steps: No item is named for the next session. Waiting on CRAN's email (BACKLOG.md:8): accepted, push the local commits, then one session runs plan Phase 10; rejected, RED first. READY items left are the BACKLOG.md compression pass (last done S1108) and the #138 scoping session (low priority).
key_files: renv.lock:7 (dated repository); renv/activate.R:5-6 (version, checksum); tools/test_renvRestore.R (guard; NPRC_RUN_RESTORE=true adds the real restore); tools/helper-repoRoot.R:4 (findRepoRoot); tools/test_contributingGuide.R (requires the code-block command, quarto, restart); vignettes/articles/contributing.qmd:59 (setup commands); CLAUDE.md:125 (moving the date); docs/planning/cran-3.0.0-submission-plan.md:969 (Phase 10 note).
gotchas: Measured on this Mac only, not Windows or Linux. Inside the project renv::install() now gets versions as of the lock's date. renv::upgrade() writes an activate.R checksum that a bootstrap rewrites (f0bf... against b232...), so run the real restore after any renv change. A failed bootstrap makes renv::restore() run in a plain session and write to the personal library; any scratch run needs the guard in tools/test_renvRestore.R. A new R minor version will probably need a refresh (unmeasured). Mark's personal openxlsx 4.2.8.1 is a fresh build; the moved-aside copies are in this session's scratch folder, which is temporary. The CLAUDE.md snapshot paragraph still lists roxygen2, devtools and quarto as dropped dev-profile tools, while snapshot(dev = TRUE) does not record them either; left as written.
runtime_smoke: From an empty cache at caf6edadf, following the guide's commands: runGeneKeepR(port = 6111L, launch.browser = FALSE) under load_all() answered HTTP 200 with the app's title and tabs; full suite 19,384 checks, 0 failed, 0 errors, 225 skipped. After 7b1b1f7e9 the guide's commands left 0 changed files. No package code changed.
changelog_ref: 2ed1968ef
commit: 2ed1968ef
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 979109225492 · manifest d26a8cecc699 (run at 2ed1968ef, load about 3.4 to 5.5)
```

```handoff
session: S1110
date: 2026-10-31
status: complete
self_score: 7
predecessor_score: 9
active_task: The tutorial for prospective contributors is DONE and off BACKLOG.md. CRAN 3.0.0 stays BLOCKED on CRAN's final answer (in incoming/inspect/ at 17:34 CDT, CRAN page still 2.0.0); the tree stays as submitted. Not pushed, so the guide's site link 404s until a push and site build.
what_was_done: Owner pick "Contributor tutorial"; rulings: short file plus article; tests required, internal protocol not described; written for R developers, with an Issues section first (Mark's addition, by question). Claim 099cff8e0, RED 8d847443f (11 of 11 failed), GREEN 3627c43d6 and 107ecbcbe (.github/CONTRIBUTING.md, vignettes/articles/contributing.qmd, _pkgdown.yml), REFACTOR 06d2e0a29 (guideLines()). Guard tools/test_contributingGuide.R 12 of 12, 67 expectations, 16 of 16 deliberate breakages caught. Commands run from a fresh clone at 3627c43d6 with an empty cache: setup about 80 s, lint 0, document and NEWS change no file, devtools::test() 19,384 checks 1 failed (the guide's words, fixed in 107ecbcbe, spelling test and guard re-run, full suite not re-run), devtools::check() 0/0/0. Site pages built on a clone; sidebar shows Contributing guide. Tarball holds none of the guide. Also, at Mark's word, restored uncommitted edits to inst/WORDLIST, renv.lock and renv/activate.R that this session did not make.
next_steps: No item is named for the next session. Mark posted the read.csv report after close-out, so that item is off BACKLOG.md. Waiting on CRAN's email (BACKLOG.md:8): accepted, push the local commits, then one session runs plan Phase 10, which now also moves the guard to tests/testthat/; rejected, read the reason and start a RED-first session, then Phases 7-8 again. READY and not frozen: renv::restore() fails from an empty cache (BACKLOG.md:18). After acceptance: the new BLOCKED item takes the tutorial phrase out of test_docsAuditSixRulings.R SR3.
key_files: .github/CONTRIBUTING.md:1 (short file); vignettes/articles/contributing.qmd:41 (setup section); tools/test_contributingGuide.R:34 (guard, Rscript -e 'testthat::test_file("tools/test_contributingGuide.R")'); _pkgdown.yml:64 (menu line); BACKLOG.md:18 (renv item); docs/planning/cran-3.0.0-submission-plan.md:969 (guard move).
gotchas: The guide's Mac setup was measured here only, not on Windows or Linux, and the Rtools mention is unmeasured. CI does not run the guard until it moves. The project library holds renv 1.3.1 while renv/activate.R asks for 1.2.3, and 17 of the lock's 136 packages differ in the library, left by whatever made the restored edit; R prints a notice at each start, and the seven ledger-reading tests pass under it. test_docsAuditSixRulings.R SR3 pins open-item phrases, so grep tests for a block's phrases before removing it. Mark's RStudio may write those files again, so read git status before staging, and stage by name. Browser tests read the installed package, so devtools::install(upgrade = FALSE) comes first; one run of test-e2e-pedigree-module.R under load gave 2 errors in the saved-page blocks and the rerun gave none, cause not traced. The guide states no contribution-license line; that is Mark's call if wanted. The restored edits' patch sat in this session's scratchpad, so it goes when the scratchpad does.
runtime_smoke: runGeneKeepR(port = 6019L, launch.browser = FALSE) under load_all() on a fresh clone answered HTTP 200 with the app's title and tabs. No package code changed.
changelog_ref: 06d2e0a29
commit: 06d2e0a29
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 7415420b26d6 · manifest d26a8cecc699 (run at 06d2e0a29, load about 4 to 8)
```

```handoff
session: S1109
date: 2026-10-31
status: complete
self_score: 7
predecessor_score: 9
active_task: The read.csv() bug report for R's developers; deliverable done, Mark posts it. CRAN 3.0.0 stays BLOCKED on CRAN's final answer; the tree stays frozen. Not pushed; no frozen path changed.
what_was_done: Owner picks "Report the read.csv bug" and "Claude tests the fix, drafts". Claim ee9b12355, report 7ed790411 (docs/audits/READ_CSV_ARM64_R_BUG_REPORT_2026-10-31.md), Phase 0 backfill 67514f5bc. Reproduced under --vanilla on Linux ARM64 in r-base:4.6.2 (Debian) and rocker/r-ver:4.6.2 (Ubuntu); x86-64 and macOS read x. New: only files of up to 5 lines are affected (4 data rows plus header gives 78 ff, 5 gives 78); a quoted number stops the read in a UTF-8 locale; read.delim and read.csv2 are affected, read.table's default sep is not; signed-char machines lose a real 0xFF after a closing quote. Source builds of R 4.6.2, each run unchanged then with int c2 at io.c:910 and only utils rebuilt: Ubuntu 26.04 ARM64 and Ubuntu 24.04 x86-64 under emulation; after the change both give the same bytes in every case and make check passes on both. Not run on R-devel; io.c is identical in the R-4-6-2 tag and trunk. Bugzilla searched across all statuses, titles read, none match. Nothing posted.
next_steps: Next session, by Mark's word mid-S1109: the contributor tutorial (BACKLOG.md:26), which needs three decisions from Mark first: form and home, how much internal discipline outsiders are asked for, and audience. Give it a numbered picker option. Mark's own action: post the report (BACKLOG.md:18); R's Bugzilla takes members only, and a new member emails bug-report-request@r-project.org. Still waiting on CRAN's final email (BACKLOG.md:8); at 15:40 CDT src/contrib read 2.0.0 and no incoming top-level folder listed 3.0.0, which shows no rejection and not where it is. Accepted: push the local commits, then one session runs plan Phase 10. Rejected: read the reason; a fix goes through its own RED-first session and repeats Phases 7 and 8.
key_files: docs/audits/READ_CSV_ARM64_R_BUG_REPORT_2026-10-31.md (the report and its results table); BACKLOG.md:18 (post it), :26 (tutorial), :8 (CRAN); R's src/library/utils/src/io.c:910 (the line); R/readWithFinalNewline.R (the package's workaround, unchanged).
gotchas: Bugzilla quicksearch skips closed reports unless the query starts with ALL. zsh does not split a variable holding arguments (S1108 noted it, and my first run still hit it), so write docker arguments out. r-base follows Debian unstable and had a libcurl conflict, so build on ubuntu with tzdata and LC_ALL=C.UTF-8. An emulated x86-64 source build works on ubuntu:24.04; on 26.04 tar fails with "Function not implemented", probably openat2, unproven, no report found for Docker Desktop on Apple Silicon. The whole run, with make check, took about 3.5 minutes on ARM64 and 12 emulated. The build scripts stayed in the session scratchpad; the report's Testing section gives the recipe. Four images stay local: r-base:4.6.2, rocker/r-ver:4.6.2, ubuntu:26.04, ubuntu:24.04.
runtime_smoke: n/a -- no package code changed. The R source builds above were the runtime test of the patch, on R and not on this package. Stand-in for this repo: the two tests that read BACKLOG.md text pass (15 blocks, 0 failed, 0 error) and the full ratchet below.
changelog_ref: ee9b12355 (claim); the close-out commit (DONE entry)
commit: 7ed790411
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 8b48a5990497 · manifest d26a8cecc699 (run at 7ed790411, load about 5.5)
```

```handoff
session: S1108
date: 2026-10-31
status: complete
self_score: 8
predecessor_score: 9
active_task: One BACKLOG.md compression pass; deliverable done. CRAN 3.0.0 stays BLOCKED on CRAN's final answer; the tree stays frozen. Not pushed; no frozen path changed.
what_was_done: Owner picks "Compress BACKLOG.md" and "Cut it too". Claim 7ddb9c237, pass 713451757: 239 to 185 lines, 20,569 to 15,425 B. CRAN item 42 to 10 lines, its phase narrative already in the plan and ledger (each fact counted across 22 ledger files and the receipts first). Extracted the buried open decision as its own item: report R's read.csv ARM64 bug. Housekeeping item 28 to 18 lines; method step 5 changed from "leave open items byte-untouched" to "cut only finished-work narrative, and leave what is still open as written", since every pass already edits inside open items. Held-back sync item 14 to 11 lines, adding that the fork's copy still refuses. Delayed items LabKey research 15 to 11, kinship2 package 34 to 28, outreach 19 to 13 (they stay delayed); test_newsReleaseState.R line cite corrected to :198,212. Close-out also condensed S1028-S1029 in SESSION_NOTES.md (Read hit its cap at 25,007 tokens).
next_steps: Wait for CRAN's final email; at 15:24 CDT src/contrib/ read 2.0.0 and 3.0.0 was in no incoming top-level folder read, which shows no rejection and not where it is. Accepted: push the local commits, then one session runs plan Phase 10. Rejected: read the reason; a fix goes through its own RED-first session and repeats Phase 7 and Phase 8. Next session, by Mark's word mid-S1108: the R-bug report (BACKLOG.md:18). Mark updated local R to 4.6.2 and asked if the error remains. io.c is byte-identical in the 4.6.2 tag and trunk on the wch/r-source mirror (last changed 2025-03-05), and line 910 still casts scanchar() to char, so it very likely remains; not yet run on Linux ARM64 under 4.6.2. Local macOS arm64 reads x correctly, which proves nothing, because char is signed there. Ready otherwise: issue #138 scoping (BACKLOG.md:131).
key_files: BACKLOG.md:8 (CRAN item), :18 (R-bug item), :102 (compression item and method); docs/planning/cran-3.0.0-submission-plan.md (the phase records); tests/testthat/test_docsAuditSixRulings.R:63-93 and test_docsAuditLooseEnds.R:41 (the only tests that read BACKLOG.md text).
gotchas: zsh does not split a variable holding several paths, and the cat errors show up as counts of 0; count across ledgers in Python. The commit message of 713451757 says 15,414 B, measured before two wording edits; the file is 15,425 B. Delayed items stay off the numbered picker though their text was cut, and S1089's "leave alone" was for that pass, so ask again at the next one. 95005e87 is recorded only in BACKLOG.md's held-back item; keep it there. Run the fork's close_out_report.py on a copy of HANDOFFS.md, from a scratch folder.
runtime_smoke: n/a -- only BACKLOG.md and notes changed; no package code. Stand-in: the two tests that read BACKLOG.md text pass (15 expectations blocks, 0 failed, 0 error) and the full ratchet below.
changelog_ref: 7ddb9c237 (claim); the close-out commit (DONE entry)
commit: 713451757
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 7738ef266c55 · manifest d26a8cecc699 (run at 713451757, load about 3.5)
```

```handoff
session: S1107
date: 2026-10-31
status: complete
self_score: 8
predecessor_score: 9
active_task: New CHANGELOG.md entries limited to 1,000 B and held by a gate; deliverable done. CRAN 3.0.0 stays BLOCKED on CRAN's final answer; the tree stays frozen. Not pushed; no frozen path changed.
what_was_done: Owner picks "CHANGELOG entry length" and "Limit plus check". Claim 98d6f59a1, RED f273ace07 (18 failing tests), GREEN c16cafbdb (script, gate, rule, CLAUDE.md line), REFACTOR 22a025135 (two helpers). Measured first: median bytes per session 4,754 (S1060-S1080) to 837 (S1099-S1106); 0 of the 22 entries of S1099-S1106 over 1,000 B, the largest 835 B. Gate seen pass, fail and unmeasured through measure_gate() on a scratch tree. test_perfHarness.R (24), test_workflowPathsIgnore.R (11) and test_originFundingWording.R (17) read the changed files: 0 failed, 0 errors. Also read Mark's pasted CRAN auto-check email: pretest 1 NOTE on Windows and Debian, the known one; recheck follows for the arm64 issue on 2.0.0; Claude advised no reply because S1103 read Status: OK in that image on the same files. Learning 1072.
next_steps: Wait for CRAN's final email; at 15:21 CDT src/contrib/ still reads 2.0.0. Accepted: push the local commits, then one session runs plan Phase 10. Rejected: read the reason; a fix goes through its own RED-first session and repeats Phase 7 and Phase 8.
key_files: tools/changelog_entry_limit.py:12 (limit), tools/test_changelog_entry_limit.py:1; methodology/.quality-gates.json:117 (gate); docs/conventions/CLOSEOUT_CHECKLISTS.md:33 (rule); CLAUDE.md:255 (pointer); BACKLOG.md:8 (CRAN item).
gotchas: Write every new CHANGELOG entry at or under 1,000 B; fuller detail goes in the receipt. The gate covers entries from the S1107 claim up, and every entry once a trim archives that claim. Receipts cite 12 gates now, not 11. The tests live in tools/ because tests/ is frozen, so no CI runs them; run python3 tools/test_changelog_entry_limit.py after changing the script. Tool-written Ledger trim entries measured 807-826 B, so a much longer archive path could approach the limit (estimate, not seen). An Edit deleting a line can join two lines: read the diff (Learning 1072).
runtime_smoke: n/a -- no package code changed; tools/ is in .Rbuildignore (line 57) and no frozen path moved. Stand-in: the gate read pass, fail, unmeasured, unmeasured on four scratch ledgers, and the full ratchet run below.
changelog_ref: 98d6f59a1 (claim); the close-out commit (DONE and CRAN email entries)
commit: 22a025135
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 5f077ee76a9a · manifest d26a8cecc699 (run at 22a025135, load about 4)
```

```handoff
session: S1106
date: 2026-10-31
status: complete
self_score: 8
predecessor_score: 9
active_task: methodology/HANDOFFS.md trimmed, 197,992 to 32,259 B; deliverable done. CRAN 3.0.0 stays BLOCKED on CRAN's answer; the tree stays frozen. Not pushed; no shipped path changed.
what_was_done: Owner pick "Trim HANDOFFS.md". Phase 0 backfill of 37f0d1f73 in b3433354e; claim be549811b; trim ed1e53f3b (37 of 44 receipts to methodology/archive/HANDOFFS-through-2026-10-30.md; L1, L2, L3 OK). The shard's .verify.sh reads OK. test_archivePointersResolve.R, test_contextBudgetLedgers.R and test_handoffsReceiptPlacement.R: 23 tests, 0 failed, 0 errors. Learning 1071.
next_steps: Read Mark's email for CRAN's answer first: at 14:56 CDT the tarball, listed in incoming/pretest/ at 13:15, was in none of the 17 incoming/ folders and not in src/contrib/ (PACKAGES still reads 2.0.0), so CRAN has moved it and the outcome is not known here. Accepted: push the local commits, then one session runs plan Phase 10. Rejected: read the reason; a fix goes through its own RED-first session and repeats Phase 7 and Phase 8.
key_files: methodology/HANDOFFS.md:210 (new pointer), :214 (this receipt); methodology/archive/HANDOFFS-through-2026-10-30.md:1; PROJECT_LEARNINGS.md:3105 (Learning 1071); BACKLOG.md:8 (CRAN item); docs/planning/cran-3.0.0-submission-plan.md:951 (Phase 9).
gotchas: The next plain HANDOFFS.md trim is refused once the file passes 197,992 B, only 1,384 B above the 196,608 B warn line and less than one 4,507 B receipt (derived: SRF is regrowth over the last drop; it reproduced the printed 0.9922, not yet seen firing at this size). Dry-run before offering it and expect --force. Keep claim, trim and finalize in separate commits ([FRONTIER_PENDING_STUB]). zsh does not split an unquoted variable in a for loop, so a folder loop silently checks nothing: pipe to while read. The context budget's growth run stayed at 13/10 after the trim, and SESSION_RUNNER.md and SAFEGUARDS.md still differ from canonical (BACKLOG item, BLOCKED upstream).
runtime_smoke: n/a -- ledger files only; methodology/ is in .Rbuildignore (line 167) and no shipped path changed. Stand-ins: the shard's verify script and the three reader tests above.
changelog_ref: b3433354e (backfill); be549811b (claim); ed1e53f3b (tool's trim entry); the close-out commit (DONE entry)
commit: ed1e53f3b
quality_ratchet: 11/11 pass · 0 fail · 0 unmeasured · results 7a6291e7c383 · manifest 7e3e82ab3ae0 (run at ed1e53f3b, load about 4)
```

```handoff
session: S1105
date: 2026-10-31
status: complete
self_score: 7
predecessor_score: 9
active_task: CRAN 3.0.0 plan Phase 8 DONE; the cover note is final. BLOCKED on the owner's Phase 9 submission. Not pushed; no shipped path changed.
what_was_done: Owner picks "Fold in CRAN results", "Claude starts them" (D5 option B once), "Keep trying, then omit", "Page loads, wording fine". Claim d687cbc10, uploads record 124876a88, note and record 0cf20c8e9. win-builder R-devel Pkd6d075Q0To 284 s, R-release 7est97zX9ROI 303 s, R-oldrelease a97pG6c8qDzY 599 s, each 1 NOTE ("de", thoughtco 402). R-hub maritime-wuerhosaurus, run 41177345139: Status: OK on linux, windows, macos. macOS builder down 01:37 to 12:41 CDT (502), no upload, its line dropped by owner ruling. Marker grep 0.
next_steps: Addendum: the owner submitted 3.0.0 on 2026-10-31 from fa1f2849e, and it reached CRAN's pretest queue. Wait for CRAN's answer; the tree stays frozen until then. On rejection, read the reason; a fix goes through its own RED-first session and repeats Phase 7 and Phase 8. On acceptance, push the local commits, then one session runs plan Phase 10. Separately, HANDOFFS.md is past its 196,608 B warn line, so a trim is owed: python3 methodology/methodology_trim.py --file methodology/HANDOFFS.md --budget-bytes 65536 --check, then --write.
key_files: cran-comments.md:38 (check time), :50 (NOTE), :61 (environments); docs/planning/cran-3.0.0-submission-plan.md:923 (Phase 8 record), :952 (Phase 9); BACKLOG.md:8; PROJECT_LEARNINGS.md Learning 1070.
gotchas: The tree stays frozen until CRAN accepts: a change to R/, tests/, man/, vignettes/, inst/, data/ or DESCRIPTION repeats Phase 7 and these runs. use_github_release() tags the CRAN-SUBMISSION SHA and local notes commits sit ahead of origin/master, so push before Phase 10 (derived from the plan's text, not run). R-devel's time spread is 284 to 617 s, so CRAN's own reading may differ a lot; R-oldrelease read 599 s today. win-builder's result folders go after about 72 hours; the numbers are in the plan. A browser User-Agent on curl is refused as bot-check circumvention here; thoughtco stays a human check, done today.
runtime_smoke: n/a -- docs only; no shipped path changed, and S1102 ran the real app on these frozen paths. Windows, R-devel, R-oldrelease and x86_64 macOS are now verified on outside services. Not verified: CRAN's macOS builder (service down) and CRAN's linux-arm64 job, which runs only after release.
changelog_ref: d687cbc10 (claim); 124876a88 (uploads); the close-out commit (DONE entry)
commit: 0cf20c8e9
quality_ratchet: 11/11 pass · 0 fail · 0 unmeasured · results 9adc6bb2d813 · manifest 7e3e82ab3ae0
```

```handoff
session: S1104
date: 2026-10-31
status: complete
self_score: 8
predecessor_score: 9
active_task: CRAN 3.0.0 plan Phase 8, first half DONE: the cover note and the runbook are written. BLOCKED on the owner's five checks; then a session folds in the results. Not pushed; no shipped path changed.
what_was_done: Owner pick "CRAN Phase 8". Claim 839d75eac, note and runbook 01e6613c8, record fce171a03. cran/archive/20260717_cran-comments.md holds the 2.0.0 note; cran-comments.md is a 3.0.0 update with the Phase 7 results and seven "to be run before submission" lines; docs/planning/cran-3.0.0-phase8-runbook.md is new and the 2.0.0 runbook points to it. Tried: rhub 2.0.1 in a scratch library, rhub_doctor() passed. Measured: arm64 case 78 ff in CRAN's image, 78 on macOS; every read.csv()/read.table() through readWithFinalNewline(); about 80 CRAN-run test files call 236 of 236 exports; 54 exports added, none removed; no reverse dependencies.
next_steps: The owner runs docs/planning/cran-3.0.0-phase8-runbook.md (win-builder x3, R-hub, macOS builder). Then one session, "fold in the CRAN Phase 8 results": replace the seven marked lines in cran-comments.md, correct the NOTE list to win-builder's, grep the marker to 0, record it in the plan and BACKLOG.md:8. HARD STOP: Phase 9's upload is the owner's. An estimate: one session to fold in, one after acceptance.
key_files: cran-comments.md:1; docs/planning/cran-3.0.0-phase8-runbook.md:1; docs/planning/cran-3.0.0-submission-plan.md:895 (Phase 8 and its first-half paragraph); BACKLOG.md:8; PROJECT_LEARNINGS.md Learning 1069; tests/testthat/slowTestFiles.txt:5.
gotchas: The tree stays frozen: a change to R/, tests/, man/, vignettes/, inst/, data/ or DESCRIPTION repeats Phase 7. A win-builder upload returns no receipt, and a same-named file waiting blocks a second copy. A reading over 540 s is uploaded again before anything is cut. The macOS builder prints a link and sends no email. slowTestFiles.txt's header says 79 where this run found 80 files. HANDOFFS.md is about one receipt from its 196,608 B warn line; CHANGELOG.md's trim is owed at the same WARN, not at 65,536 B. rhub went into a scratch library here; the owner's copy goes to ~/R/nprcgenekeepr-rhub. The owner has not yet read the note's wording; changes go in at fold-in.
runtime_smoke: n/a -- docs only; no shipped path changed, and S1102 ran the real app on these frozen paths. The cover note's outside results are not run yet: win-builder, R-hub and the macOS builder are the owner's (D5 = A), so Windows, R-devel and the 10-minute limit stay unverified for this tree until then.
changelog_ref: 839d75eac (claim); the close-out commit (DONE entry)
commit: 01e6613c8
quality_ratchet: 11/11 pass · 0 fail · 0 unmeasured · results 4a788c9c967e · manifest 7e3e82ab3ae0
```

```handoff
session: S1103
date: 2026-10-31
status: complete
self_score: 8
predecessor_score: 9
active_task: CRAN 3.0.0 plan Phase 7 DONE; the tree is frozen. Phase 8, the cover note and the runbook for the owner's cross-platform runs, is next. Not pushed: notes only.
what_was_done: Owner pick "CRAN Phase 7"; verification only, no code. Claim 0a3b12a1b, record c0cf01bd7. At 0a3b12a1b (frozen paths equal 74715d95b, CI green): the section 3.1 check plus manual = TRUE read Status: 1 NOTE (V8 unavailable, formulas skipped) and Status: OK with V8 in a scratch library, [ FAIL 0 | WARN 0 | SKIP 54 | PASS 1923 ]; clean read 495 files, 4,592 blocks, 0 failed, 0 errors, 225 skipped; lint_package() 0; url_check() 20 URLs correct; spell_check_package() nothing; tarball 3,507,687 B, 12 top-level entries. CRAN's arm64 image: R CMD check of that tarball Status: OK, same counts; whole suite 0 failed, 7 errors, each message read, all missing tools (quarto 4, Chrome 3), filed BACKLOG.md:195 for after acceptance.
next_steps: Plan Phase 8, docs/planning/cran-3.0.0-submission-plan.md:895: save the 2.0.0 note as cran/archive/20260717_cran-comments.md, rewrite cran-comments.md as an update with the Phase 7 results and the linux-arm64 fix, adapt docs/planning/cran-2.0.0-phase5-runbook.md, install rhub. The owner runs the cross-platform checks (D5 = A). HARD STOP before the upload. An estimate: one session for the note and runbook, one to fold in the results. Pushing is the owner's word.
key_files: docs/planning/cran-3.0.0-submission-plan.md:855 (Phase 7 and its DONE paragraph), :895 (Phase 8), section 8 dragons 10-11; BACKLOG.md:8, :195; PROJECT_LEARNINGS.md Learning 1068; tests/testthat/slowTestFiles.txt:296,301.
gotchas: A change to R/, tests/, man/, vignettes/, inst/, data/ or DESCRIPTION repeats Phase 7; cran-comments.md, docs/, methodology/ and BACKLOG.md do not ship. V8 is in neither DESCRIPTION nor renv.lock (recipe: dragon 10). Container ngk-arm64-s1093 is stopped, holds 163 packages and /root/s1103, and needs RENV_CONFIG_AUTOLOADER_ENABLED=false (dragon 11). win-builder's incoming NOTE may flag "de" and thoughtco.com (402) though url_check() passed here. HANDOFFS.md nears its 196,608 B warn line and CHANGELOG.md its 65,536 B trim budget.
runtime_smoke: n/a -- no code changed; S1102 ran the real app on these same frozen paths. R CMD check ran on macOS and Linux ARM64. Not on CI: nothing pushed. These surfaces cannot enforce Windows, R-devel or the 10-minute limit; that is Phase 8.
changelog_ref: 0a3b12a1b (claim); the close-out commit (DONE entry)
commit: c0cf01bd7
quality_ratchet: 11/11 pass · 0 fail · 0 unmeasured · results 22d33a355f47 · manifest 7e3e82ab3ae0
```

```handoff
session: S1102
date: 2026-10-30
status: complete
self_score: 7
predecessor_score: 9
active_task: CRAN 3.0.0 plan Phase 6 DONE and pushed, CI green. Phase 7, the full local gate, is next.
what_was_done: Owner picks "CRAN Phase 6: bump", "No new test", every gate "Yes", "Yes, push now". Claim a0df353ef, RED 87cdedde3, GREEN 7e0b96305 and 74715d95b (two commits for the 5-file cap, though the gate said one), REFACTOR found nothing. DESCRIPTION, NEWS heading "3.0.0 (20261030)", CITATION.cff, README.md and ROADMAP read 3.0.0; the version item left BACKLOG.md. Pushed 1778d738f..74715d95b, 19 commits.
next_steps: Plan Phase 7, docs/planning/cran-3.0.0-submission-plan.md section "Phase 7": the section 3.1 check plus manual = TRUE, clean read, lint_package(), urlchecker::url_check(), spelling::spell_check_package(), the tarball listing and the ARM64 container run. An estimate: one session. A defect found goes back to RED in its own session.
key_files: DESCRIPTION:4; NEWS.Rmd:14; CITATION.cff:11; README.md:4,8; methodology/ROADMAP.md:11-13; BACKLOG.md:8 (CRAN item); tests/testthat/test_docsAuditSixRulings.R:91-93; docs/planning/cran-3.0.0-submission-plan.md:855 (Phase 7)
gotchas: After Phase 7 any change to R/, tests/, man/, vignettes/, inst/, data/ or DESCRIPTION repeats it. runGeneKeepR() sets port 6013 and opens a browser unless passed port = and launch.browser = FALSE; options() do nothing. README.md's version date is the install's UTC build date, so it reads 2026-10-31 beside 2026-10-30. v2.0.0's NEWS heading date moved after its tag (20260708 to 20260721), so 3.0.0's may too; the owner's call. Container ngk-arm64-s1093 is stopped (exited 137), not removed. urlchecker and spelling load here.
runtime_smoke: Real app from a scratch install of this tree on port 7791: title bar "Version 3.0.0 (2026-10-31)", About tab "Version 3.0.0", no 2.0.0 in the page, no error in the log. My first launch used options(), which runGeneKeepR() ignores; it probably opened a tab in the owner's browser. Verified: clean read 495 files 4,592 blocks 0 failed 0 errors, lint_package() 0, devtools::check() 0/0/0, CI all green on 74715d95b.
changelog_ref: a0df353ef (claim); the close-out commit (DONE and push entries)
commit: 74715d95b
quality_ratchet: 11/11 pass · 0 fail · 0 unmeasured · results bf3f107bc455 · manifest 7e3e82ab3ae0
```

```handoff
session: S1101
date: 2026-10-30
status: complete
self_score: 7
predecessor_score: 4
active_task: CRAN 3.0.0 plan Phase 5 DONE. Phase 6, the version bump, is next. Not pushed.
what_was_done: Owner ruling: "If the items are about new features, we only need to generally describe the features and not provide help-page detail." Owner picks "CRAN Phase 5: finish NEWS" and every gate "Yes". Eight NEWS sections fell, the block 574 to 391 lines; every function it named stays named and makePedigreeDiagramData() is named for the first time. Reconcile cd2046589, claim 897ad786d, RED 5b548621c, GREEN e7bb0bd89, REFACTOR 26001d3e7.
next_steps: Plan Phase 6, docs/planning/cran-3.0.0-submission-plan.md section "Phase 6", BACKLOG.md:8: DESCRIPTION to 3.0.0, the NEWS heading, re-knit, reinstall, re-render README, ROADMAP cites. An estimate: one session. Pushing is the owner's word.
key_files: NEWS.Rmd:14-404 (the block); tests/testthat/test_newsReleaseState.R:182 (newestNewsBlock); test_newsReleaseState.R newFeatureDetail (the rule, above the #168 test); docs/planning/cran-3.0.0-submission-plan.md:788 (Phase 5, S1101 paragraph); BACKLOG.md:8 (the bump)
gotchas: A new feature's detail goes to help pages and the guide, never NEWS; detail about changes to things 2.0.0 had stays. 2 of 22 facts leaving NEWS: the "113 individuals" count is nowhere else, and the trend box's words were not found in the guide by search. "Speed and Memory" figures were not checked against v2.0.0 except loading (about 1.0 s against 0.4 s; NEWS says 0.9). git grep -E with a word boundary found nothing here; use plain grep. S1100's stale entry stays in git worktree list, harmless. The owner did not ask for a harem-specific relatives option; none is recorded.
runtime_smoke: n/a -- release notes and test code only; no R/ change. Verified: clean read 495 files 4,592 blocks 0 failed 0 errors, lint_package() 0, devtools::check() 0/0/0, 8 of 8 wrong sentences caught. Not on CI: nothing pushed this session.
changelog_ref: 897ad786d (claim); cd2046589 (S1100 backfill); the close-out commit (DONE entry)
commit: 26001d3e7
quality_ratchet: 11/11 pass · 0 fail · 0 unmeasured · results 0a07a5025a1c · manifest 7e3e82ab3ae0
```

```handoff
session: S1100 (reconciled by S1101's Phase 0)
date: 2026-10-30
status: reconciled
self_score: n/a -- reconstructed, not self-scored
predecessor_score: n/a -- S1100 wrote no evaluation of S1099
active_task: CRAN 3.0.0 plan Phase 5, second half: not landed. NEWS.Rmd is unchanged; a draft of both sections awaited the owner's reading and no reply came.
what_was_done: Claim 3a8080491 only. From its transcript: a v2.0.0 install in scratch, probes of the "Fixed:" claims, and a draft of Pedigree Diagram (74 to 63 lines) and Breeding Group Formation (92 to 78 lines), tried in a throwaway worktree (23 NEWS-reading test files, 323 blocks, the one failure is the pinned harem sentence, in NEWS.Rmd and NEWS.md). No TDD gate was reached.
next_steps: The owner reads the draft or asks for changes; then RED for the pinned sentence in test_haremSexRatioStopWording.R, GREEN for the text in NEWS.Rmd. The picker decides.
key_files: docs/planning/cran-3.0.0-submission-plan.md:801 (Phase 5's S1099 paragraph); NEWS.Rmd:221 (Breeding Group Formation), NEWS.Rmd:73 (Pedigree Diagram); tests/testthat/test_haremSexRatioStopWording.R:28
gotchas: The draft existed only in a scratch folder that is gone; its text survives in the local transcript 9ec2e412-5d9e-4c6d-88f9-654ec62e4371.jsonl (the Bash calls at 22:28:25Z and 22:29:32Z). The throwaway worktree left a prunable entry in `git worktree list`.
runtime_smoke: n/a -- nothing landed.
changelog_ref: 3a8080491 (claim); the backfill entry in S1101's reconcile commit
commit: 3a8080491
```

