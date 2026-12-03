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

## Citing the gate run

A `status: complete` receipt cites the session's own gate run (`methodology/.quality-gates.json`
declares the gates): paste the summary line `quality_ratchet.py --run` prints (`quality_ratchet: N/M
pass · F fail · U unmeasured · results <sha12> · manifest <sha12>`) into `runtime_smoke`, after the
run result. `close_out_report.py` reads it only there; receipts S981-S1146 put it on a key line of its
own, which the report prints as "gate run: not cited" (S1147). A run with `U` above 0 is not a clean
one: repair the gate and run again, or name each unmeasured gate in the same field as `unmeasured:
<gate>, <gate> — by hand: <result>`.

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

This file currently holds **4** receipt(s). Computed by `methodology_trim.py` on every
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

**Archived 42 record(s), 2026-10-30 → 2026-11-09** into [`methodology/archive/HANDOFFS-through-2026-11-09.md`](archive/HANDOFFS-through-2026-11-09.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-11-09.md.verify.sh`](archive/HANDOFFS-through-2026-11-09.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.8.1.

**Archived 37 record(s), 2026-11-10 → 2026-11-16** into [`methodology/archive/HANDOFFS-through-2026-11-16.md`](archive/HANDOFFS-through-2026-11-16.md) — same format, same order, frozen.
Losslessness is proved by [`methodology/archive/HANDOFFS-through-2026-11-16.md.verify.sh`](archive/HANDOFFS-through-2026-11-16.md.verify.sh), which re-derives L1/L2/L3 from git; run it rather
than trusting this sentence. Written by `methodology_trim.py` v1.8.1.

```handoff
session: S1192
date: 2026-12-03
status: pending
active_task: IN PROGRESS -- NPRC outreach: Mark's review of the Working Group email (A) and the send timing (BACKLOG Outreach, DECISION NEEDED; Mark's pick, picker option 4 "NPRC outreach review"). Not a code task.
what_was_done: pending
next_steps: pending
key_files: docs/planning/nprc-outreach-announcement-plan.md (Appendix A, section 7 send log), BACKLOG.md:85-102
gotchas: pending
runtime_smoke: pending
changelog_ref: CHANGELOG.md 2026-12-03 S1192 claim entry
commit: pending
```

```handoff
session: S1191
date: 2026-11-18
status: complete
self_score: 8
predecessor_score: 9
active_task: DONE -- the standard error of each pair's mean simulated kinship: summarizeKinshipValues() returns se = sd / sqrt(number of simulations) as its last column, and the simulatedKValues vignette's comparison tables show both runs' standard errors and count the pairs whose means are more than twice their combined standard error apart (BACKLOG Up Next, READY, Effort S-M; Mark's pick, picker option 1). BACKLOG item removed; Up Next now holds no READY code item.
what_was_done: Claim b9156f1b2. Measured before the scope question (scratch measureSE.R, the vignette's seed-1 runs): largest SE 0.050 / 0.014 / 0.006 at 10 / 100 / 500 simulations; 29 of 113 pairs' 10-simulation means more than 2 combined SE from the 500-simulation means, 3 of 113 at 100. R101 checked first: pedkindraw copied no simulation function (its tools/compareWithNprcgenekeepr.R reads copy headers; its R/ has no simulation file). Mark's scope pick "Function column + vignette (Recommended)". RED b43f81c55: test_summarizeKinshipValues.R (10 columns, se last and a double; hand counts 0,0,0,0.25 give se 0.0625; each pair its own count, 1/18; se 0 when all agree; NA not NaN for one simulation; seeded (A, J) se 0.01909407); new test_simulatedKValuesStandardError.R (each comparison chunk run on made-up summaries in different pair orders gives seKin_short/seKin_long for the same pair and one digits entry per column; the text names the standard error). The first draft read stats$se, which partial-matched secondQuartile and passed; all reads became [["se"]]. GREEN f70f07298 (R/summarizeKinshipValues.R, man/ regenerated; 3 mutants each fail 3 of 9 blocks), e071410ea (vignette: the 3 texts Mark approved inside the RED->GREEN question, SE columns, the printed counts 29 and 3; column names moved from italics to code spans for the spell check, words unchanged), 071b0f568 (NEWS.Rmd/NEWS.md, Kinship & Pedigree Calculations). REFACTOR d14c2753e (Mark's pick): pairSd computed once; countedFor() builds the test file's 6 hand-made inputs (each identical() to its literal).
next_steps: No READY code item is left in BACKLOG Up Next. The Phase 0 picker has: NPRC outreach (DECISION NEEDED, Mark's review of the Working Group email and send timing), journal papers (BLOCKED on Mark finding out whether any center uses the package), N3 (BLOCKED until CRAN accepts pedkindraw; pedkindraw was at its S45, gap phase G4, on 2026-11-18). Lower: earlier-snapshots cost on a bigger colony (needs a studbook), LabKey (delayed by Mark). Not filed (Mark saw it in the REFACTOR question and did not pick it): the vignette's two comparison chunks are 43-line copies differing in 3 lines. 193 local commits unpushed with this close-out.
key_files: R/summarizeKinshipValues.R:25-30 (help text for se), R/summarizeKinshipValues.R:109-120 (pairSd, sd, se), vignettes/simulatedKValues.Rmd:141-143 (the se sentence), :252-266 and :296-310 (comparison chunks: SE columns, the count, digits), :324-330 (reading and choosing n), tests/testthat/test_summarizeKinshipValues.R:60-73, :95-138, tests/testthat/test_simulatedKValuesStandardError.R:37-77, NEWS.Rmd:71-74
gotchas: A data frame's $ partial-matches a column that does not exist (stats$se returned secondQuartile), so read a new column with [["name"]] in its tests (Learning 1156 (1)). The spell check flags column names written in vignette italics; use code spans (1156 (4)). devtools::run_examples() from the scratchpad fails without renv; run one page's example from the project root via tools::Rd2ex() and sys.source() (1156 (5)). The 29-of-113 count is one seed; the pairs share draws, so other seeds may differ widely (inference). A pedkindraw session was running its own suite and CRAN check during this session's runs (CPU about 66% idle); the functional suite was unaffected.
runtime_smoke: No Shiny module calls the simulation functions (only the vignette and tests call summarizeKinshipValues()), so the surface is scripts and the simulatedKValues vignette: rendered from a scratchpad copy against the working tree (load_all, knit_root_dir in the scratchpad) and opened for Mark; it prints 29 and 3 above the comparison tables and the se column last in each simulation table. The help example runs from the project root (153 rows, 10 columns). Suite at 071b0f568: 513 files, 4,850 blocks, 0 failed, 0 error, 228 skipped (8 warnings, the same two files as S1189-S1190); again at d14c2753e: the same; lint_package() 0; devtools::check() 0/0/0 at 071b0f568 (REFACTOR left help and vignette unchanged). Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: no tools/perf scenario reaches summarizeKinshipValues(), which only the vignette and tests call); re-measured by hand with the gate's own command (export in the scratchpad, build from the project root): tarball_size_clean_export 3,550,434 B at d14c2753e (<= 5,000,000), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-18 S1191 DONE entry
commit: d14c2753e
```
Self 8/10. Plus: measured the SE on the vignette's own runs before the scope question, so the options carried real numbers; checked R101 before proposing a change to an exported function; three mutants and an identical() proof for the REFACTOR; the rendered page opened before the long runs; every pick first try. Minus: the first RED draft read `$se`, which passed on secondQuartile (caught on the first run); a run_examples() attempt from the scratchpad failed on renv; a stray file written under /tmp/claude-501 (removed); the italics-to-code-span change to approved text was markup only but made after approval. Predecessor S1190 9/10: accurate in every checked claim (BACKLOG.md:12-18, the scope question's two options, 186 unpushed commits); nothing missing that it could have known.

```handoff
session: S1190
date: 2026-11-18
status: complete
self_score: 7
predecessor_score: 8
active_task: DONE -- N2 of pedkindraw's plan (gaps-and-shared-code-plan.md section 5.2, rulings R98 and R101): every call outside the copied code to getProbandPedigree(), getDescendantPedigree(), trimPedigree() and hasBothParents() names its arguments, so it runs with nprcgenekeepr's ids-first order and pedkindraw's pedigree-first one; the drift-watch BACKLOG item states R101. Next in Up Next: the standard-error item (scope question first).
what_was_done: Claim bc4035aa9. Inventory by parse (scratch inventory.R): 34 positional calls outside the copied code, then a 35th found at GREEN. Mark's scope picks "Name them too (Recommended)" (help examples) and "Reading check + run tests (Recommended)". RED f09a028f5: tests/testthat/test_pedkindrawNamedCalls.R (a reading test of every git-tracked R, Rd example, Rmd/qmd chunk, test, tools/ and data-raw/ file; a lock on pedkindraw's renamed argument names pedSourceDf, uPed, fatherId, motherId; a lock that each skipped copied file is still tracked and makes its call; 3 run tests with pedigree-first stand-ins for kinshipForAnimals(), trimToAnalysisPopulation() and the Pedigree tab's focal trim). GREEN 0bedeb598 (R/kinshipForAnimals.R:44, R/modPedigree.R:399-402, R/trimToAnalysisPopulation.R:24), c368c2da3, e6425fe31, 927345aee (9 help-example calls in 6 R files, man/ regenerated, examples run), 1aed7d5d0 (tutorial 6, articles 2), c41a0d07f (7 calls in 5 test files), d75f07f6b (tools/ 5, data-raw/ 1), 1cdae181c (drift-watch item reworded to R101, S1159 lines removed). GREEN check with pedkindraw's 8 changed functions swapped in found helper-perfCampaign.R:107 (exampleGroupInput(), own code in a partly copied helper); Mark's pick "Yes, RED then GREEN": RED 2 ffdd8b819 (helper off the skip list), GREEN 2 f85444b7e (call named). REFACTOR 1bc2fcddb (Mark's pick): exampleLinesOf(keepDontrun) and chunkCodeLines() shared in helper-pageText.R; the minParentAge scanner and the new file read through them; the file's reader renamed rCodeOfFile() so it no longer shadows the helper's codeLinesOf().
next_steps: The standard-error item (BACKLOG.md:12-18): ask Mark the scope question first (SE in the simulatedKValues vignette's tables only, or a new se column from summarizeKinshipValues(), perhaps a matrix from cumulateSimKinships()), then strict TDD. N3 waits on CRAN accepting pedkindraw; at N3 retire test_pedkindrawNamedCalls.R and update test_getParentsOffspringHelp.R:85-95 (BACKLOG.md:20-24). For Mark in pedkindraw: N2's DONE criteria are met here (its methodology/BACKLOG.md N2 item is his to tick there); no copied function or copied line changed here.
key_files: tests/testthat/test_pedkindrawNamedCalls.R:30-56, tests/testthat/test_pedkindrawNamedCalls.R:103-175, tests/testthat/helper-pageText.R:144-154, tests/testthat/helper-pageText.R:231-250, tests/testthat/helper-perfCampaign.R:107, R/kinshipForAnimals.R:44, R/modPedigree.R:399, R/trimToAnalysisPopulation.R:24, BACKLOG.md:58-72
gotchas: pedkindraw copies some files only in part ("its lines 132-150 only" in the copy's header): read each header before treating a file as copied (Learning 1155 (1)); the guard reads git-tracked files only, so ignored build leftovers such as vignettes/a2interactive.R never count, and it skips off a git checkout (R CMD check, covr, CRAN); a top-level function in a test file shadows a same-named helper in that file; zsh splits neither $FILES nor set -- $pair; the 5 copied help pages (trimPedigree, hasBothParents, addBackSecondParents, getIdsWithOneParent, removeUninformativeFounders) keep positional examples by R101.
runtime_smoke: No visible runtime change (arguments named only). The three run tests drive kinshipForAnimals(), trimToAnalysisPopulation() and modPedigreeServer's focal trim (testServer) with pedigree-first stand-ins: they stopped at RED and pass now. pedkindraw check (plan section 5.2 DONE): pedkindraw 1286b77 from git archive installed in a scratch library (R CMD INSTALL --no-docs from the scratchpad, R_LIBS = renv's library), its 8 changed functions assigned into both nprcgenekeepr's namespace and package env under load_all() with a stopifnot() that the swap took, whole suite: before the helper fix 4 failed and 10 errors in 6 files; after it, the 6 files rerun: only test_getParentsOffspringHelp.R (nprcgenekeepr's own ids-first order checks) and 2 copied files fail. Each article's code through its changed line ran (704 of 3,694 animals kept). Suite at 1bc2fcddb: 512 files, 4,844 blocks, 0 failed, 0 error, 228 skipped (8 warnings, as S1189); lint_package() 0; devtools::check() 0/0/0 at f85444b7e (REFACTOR test-only, suite rerun after it). Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited by Mark's pick "Cite the last run (Recommended)": the measured code changed only by named arguments, tools/perf/harness.R:130 and :301; the machine was busy, an R process at 99% CPU and memory 31% free); re-measured by hand with the gate's own command in the scratchpad: tarball_size_clean_export 3,544,386 B at 1bc2fcddb (<= 5,000,000), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-18 S1190 DONE entry
commit: pending
```
Self 7/10. Plus: the inventory was parsed, not grepped, before the scope question, so Mark's options carried measured counts; the plan's own check (pedkindraw's functions swapped in, a whole-suite run) was built and run rather than assumed, and it found the 35th call; the REFACTOR was shown to change nothing (both readers' outputs identical before and after on every tracked file). Minus: the RED skip list took helper-perfCampaign.R whole although pedkindraw copied only parts of it, so the option text said 34 calls; a lock meant to pass at RED failed (test_kinship.R, a copied file, was missing), so Mark was told 10 skipped files and it became 11; a zsh word-split slip despite S1189's gotcha (nothing committed); the new file's codeLinesOf() shadowed the helper of that name until REFACTOR. Predecessor S1189 8/10: accurate, and its method line ("inventory by parse first") and the swap-both-copies gotcha were exactly what this session used; it could not have known pedkindraw's partial copies.


```handoff
session: S1189
date: 2026-11-18
status: complete
self_score: 7
predecessor_score: 7
active_task: DONE -- N1 of pedkindraw's plan (/Users/rmsharp/Development/pedkindraw/docs/planning/gaps-and-shared-code-plan.md sections 3.4 and 5.2, ruling R99): createSimKinships() and cumulateSimKinships() compute each simulated pedigree's generations after the draw and stop plainly when a draw makes an animal its own ancestor; smallPed's gen corrected (8 of 17); NEWS. Mark declined the first picker (outreach, papers, BACKLOG compression) and said the next items coordinate with pedkindraw, which is closing gaps with kinship2 and Pedixplorer; he picked N1 from the second. BACKLOG: N1-N3 added at the claim, N1 removed at close-out.
what_was_done: Claim 0a7a78714 (BACKLOG gains N1-N3). Measured before RED: smallPed$gen differs from findGeneration() in 8 of 17 (B, E, J, K, N, O, L, M), which makes kinship() give M-N 0 (0.25) and N-P 0 (0.125); 200 seeded draws of the simulatedKValues vignette's lists differ from kinship2 in 200 of 200 (up to 0.375), 0 with generations recomputed; probes of each fix alone (both copies swapped) found 11 pinned expectations in 5 files move with the simulation fix and none with the data fix, and the data fix alone makes draws for gen-0 animals ignored. Mark's pre-RED pick "Plain stop (Recommended)". RED 77f60f454 (test_simulateKinship.R: recomputed one-draw test, 200-draw kinship2 test, wrong/no gen column, no-row parent guard, loop stop naming "A (dam I)", not N below it, a sire and a self-draw, through both exports; 11 values re-pinned in test_createSimKinships.R, test_cumulateSimKinships.R, test_countKinshipValues.R, test_summarizeKinshipValues.R); RED c31a16310 (new test_smallPedGenerations.R). GREEN 55bfd3f6d (R/simulateKinship.R: simulatedGenerations(), drawnLoopStop(), ancestorsOf(); 3 mutants red); GREEN 0e2bc137e (data-raw/correctSmallPedGen.R, data/smallPed.RData, R/data.R, man/smallPed.Rd); GREEN 74a168f8c (NEWS.Rmd/NEWS.md two lines, Mark's "Use both"). REFACTOR 2c76a9572 (test helper parentsWithRows()). Mark also asked for a standard-error item: added to BACKLOG after N2 (his pick "After the call naming").
next_steps: The picker's first numbered item: N2 (BACKLOG Up Next, READY, Effort S; R98, R101): name the arguments in calls to getProbandPedigree(), getDescendantPedigree(), trimPedigree() and hasBothParents() outside the copied code (inventory by parse first, as pedkindraw's plan section 5.2 says), and reword the drift-watch item to R101, dropping its S1159 line. Then the standard-error item (scope question first: vignette only or a new summarizeKinshipValues() column). N3 stays BLOCKED on CRAN accepting pedkindraw. For Mark, in pedkindraw: its BLOCKED item "Correct pedkindraw's smallPed fixture after nprcgenekeepr corrects its dataset" is unblocked by 0e2bc137e (gen 1 0 2 2 0 3 3 2 2 0 0 3 2 0 0 3 0); not changed from here (R8). Outreach (DECISION NEEDED) and papers (BLOCKED) keep their options. Not filed, for Mark: an input pedigree that already has a loop now stops in kinship() with "pdepth must not be missing for any animal" and no warning (Learning 1154 (6)).
key_files: R/simulateKinship.R:28-36 (.simulateKinship), :50-61 (simulatedGenerations), :76-96 (drawnLoopStop), :110-120 (ancestorsOf); R/kinship.R:147 (generation loop: never computes gen 0, a generation in row order); tests/testthat/test_simulateKinship.R:38-53 (parentsWithRows, drawnGenerations), :206 (200-draw kinship2 test), :261 (loop stop); tests/testthat/test_smallPedGenerations.R; data-raw/correctSmallPedGen.R; R/data.R:348 (smallPed's gen in its structure() text); NEWS.Rmd:63-70; BACKLOG.md:8-35 (N2, the SE item, N3)
gotchas: Under load_all() an in-memory swap of an internal must replace both asNamespace("nprcgenekeepr") and as.environment("package:nprcgenekeepr"), or tests that call it directly run the original (Learning 1149 (3), recurred). In zsh an unquoted $FILES is one argument: pipe file lists through xargs. kinship() trusts pdepth: compute it with findGeneration() on the exact pedigree passed, a no-row parent as NA. Fix order mattered: smallPed's data fix alone breaks the simulation. Name the work, not a plan id, in option text ("N2" bounced). The full suite took 8.2 min; devtools::check() 7.9 min.
runtime_smoke: No Shiny module calls the simulation (grep of R/mod*.R), so the surface is scripts and the simulatedKValues vignette: rendered from a scratchpad copy against the working tree (load_all) and opened for Mark; before/after numbers computed from the old function and the old smallPed: pairs whose kinship varies over 10 simulations 78 -> 113, over 500 94 -> 113; at 500 simulations 112 of 153 pair means moved by more than 0.01, the largest M-N (son and dam) 0.041 -> 0.323. test_cranVignettesChecked.R's S5 case (rhesusPedigree with getPotentialParents() lists) runs without the loop stop. Suite at 74a168f8c: 511 files, 4,838 blocks, 0 failed, 0 error, 228 skipped (8 warnings in test_makePedigreeMatingLayout.R and test_modGeneticValue_snapshotSource.R, neither touched nor reading smallPed or the simulation); lint_package() 0; devtools::check() 0/0/0. REFACTOR 2c76a9572 (test-only): the 6 simulation and smallPed test files 0 failed; lint 0; suite and check not rerun. Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: this session changed R/simulateKinship.R, R/data.R and data/smallPed.RData, and no tools/perf script names smallPed, createSimKinships, cumulateSimKinships, .simulateKinship or makeSimPed); re-measured by hand with the gate's own command in the scratchpad: tarball_size_clean_export 3,540,142 B at 2c76a9572 (<= 5,000,000), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-18 S1189 DONE entry (claim 0a7a78714; RED 77f60f454, c31a16310; GREEN 55bfd3f6d, 0e2bc137e, 74a168f8c; REFACTOR 2c76a9572).
commit: 2c76a9572
```

Self 7/10. Plus: re-measured pedkindraw's figures here before quoting them (smallPed 8 of 17; 200 of 200 against kinship2); probed each fix alone and together before RED, which found the 11 moving expectations and the fix order; the kinship2 oracle test and three mutants vouch for the re-pinned values; showed Mark the rendered vignette and before/after numbers. Minus: the first picker missed N1-N3 from pedkindraw's backlog and Mark declined it; the standard-error question bounced on the plan id "N2"; the first probe swapped only the namespace copy (Learning 1149 (3) again) and a zsh word-splitting slip cost a rerun. Predecessor S1188: 7/10 (accurate and complete; its quality_ratchet citation matched; its next steps could not include pedkindraw's N1-N3, which pedkindraw S41 defined while S1188 ran, so the picker built from it missed Mark's direction).

```handoff
session: S1188
date: 2026-11-18
status: complete
self_score: 8
predecessor_score: 7
active_task: DONE -- the colony-manager guide's 9 out-of-date pictures retaken, and its words say the shipped example gives one QC warning (BACKLOG Up Next, READY, Effort M; Mark's pick, picker option 1, S1187's leftover; scope "The 9 out of date"). BACKLOG item removed; record in CHANGELOG.md.
what_was_done: Claim eafd54851. Run 1 of vignettes/articles/colony-manager-guide-screenshots.R from the project root (103/103 steps, about 1.5 min): Pillow compared all 35 with the committed copies, the same 22 as S1187's item plus 8 of S1187's 9 differing again (unseeded); old-beside-new crops of every differing box were read: read_and_check_pedigree.png's Warnings box went 2 to 1, and the Warnings picture lost the "Column name case changed" row and the Changed Columns tab, traced to S1020 (test_runQcStudbook.R:267, :277); the Home date was renv's 2.0.0.9000 build (2026-10-29). A side-by-side review page opened for Mark. Mark's picks: scope "The 9 out of date", Home date "Retake with today's date", wording "Use all five" (drafts quoted in the question). Scratch install of HEAD; run 2 with it first on R_LIBS (Home "3.0.0.9000 (2026-11-18)"; 7 of the 9 identical to run 1). RED ee05e020c: test_captureHarness.R pins the one-warning words (3 blocks red, 9 expectations, all old wording). GREEN 146739fdc (guide :242, :246-247, :256, :259, :262; script comments :197, :215; the QC Summary and Warnings pictures), 2e006500a (Home and four Input pictures), 5619cca30 (Potential Parents and Summary Statistics first view). REFACTOR 4fccbdc87: figAltOf() replaces four copies of the alt-text sub() in test_captureHarness.R.
next_steps: The picker's numbered items: outreach (DECISION NEEDED, Mark's review of the Working Group email, greetings, signatures and contact list) and papers (BLOCKED on Mark finding out whether any center uses the package). Lower: the BACKLOG compression pass (READY, L; 103 lines now), the pedkindraw drift watch, the larger-colony snapshot cost (BLOCKED on a studbook). Not filed, for Mark: the capture script sets neither NPRC_GVA_SEED nor NPRC_BG_SEED, so every retake moves the gene-drop and group pictures (8 of S1187's 9 moved again in S1188's run); a QC fix that changes what the app shows for the shipped example needs a grep of the guide (S1020 left the guide's two-warnings paragraph wrong for a month). S1186's not-filed items stand.
key_files: vignettes/articles/colony-manager-guide.qmd:242 (the notice sentence's N), :246-247 (Warnings: 1, the one warning), :256 (QC Summary alt), :259 (between-pictures sentence), :262 (Warnings alt); vignettes/articles/colony-manager-guide-screenshots.R:197, :215 (comments); tests/testthat/test_captureHarness.R:552-556 (figAltOf), :823, :847, :864 (the three wording blocks); R/getVersion.R:15-24 (version from the loaded package, date from sessioninfo::package_info()); R/processQcStudbookResult.R:192-214 (changed-column warnings)
gotchas: getVersion()'s date comes from the installed copy sessioninfo finds, so a capture run with only renv's 2.0.0.9000 shows the working tree's version beside 2026-10-29; retake with a scratch install of HEAD first: R CMD INSTALL --no-docs --library=<scratch> . and then the script with RENV_CONFIG_AUTOLOADER_ENABLED=false R_LIBS=<scratch>:<renv lib> set before Rscript; the guide render needs the same install. Read every differing box of a retaken picture, not only the large ones (Learning 1153 (1)). A file filter grepl("/test", path) keeps helper files; use startsWith(basename(path), "test"). R strings with backslashes go in a script file, never Rscript -e in zsh.
runtime_smoke: Real app: two full runs of the guide capture script (103/103 steps each; run 2 with the scratch install, Home reads "Version 3.0.0.9000 (2026-11-18)"); each of the 9 copied pictures read against its caption (QC Summary: Records 3694, Errors 0, Warnings 1; Warnings: one row, "QC found 1 warning(s)"; Potential Parents: 1587; Input: both minimum ages 2). Guide rendered with quarto 1.7.33 from a scratchpad copy against the scratch install: 45 images, none missing, the new words present, "Column name case changed" absent; opened for Mark. Guide readers: 17 files, 245 blocks, 0 failed. Suite at 5619cca30: 510 files, 4,828 blocks, 0 failed, 0 error, 228 skipped; lint_package() 0; devtools::check() 0/0/0. REFACTOR 4fccbdc87 (test-only): guide readers 17 files, 245 blocks, 0 failed; lint 0; suite and check not rerun. Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: git diff d211606b6..HEAD touches nothing under R, tools/perf, inst, data or DESCRIPTION); re-measured by hand with the gate's own command in the scratchpad: tarball_size_clean_export 3,533,634 B at 4fccbdc87 (<= 5,000,000), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-18 S1188 DONE entry (claim eafd54851; RED ee05e020c; GREEN 146739fdc, 2e006500a, 5619cca30; REFACTOR 4fccbdc87).
commit: 4fccbdc87
```

Self 8/10. Plus: read an old-beside-new crop of every differing box instead of trusting the item's "1 px or a file name" sort, which found the Warnings count change; traced it to S1020 and the Home date to renv's 2.0.0.9000 build before asking, so each option text carried measured facts; showed Mark every changed picture and the rendered section; Mark's seven picks each first try. Minus: one guide-reader run stopped because my file filter kept a helper file; one Rscript -e probe failed on backslash escapes, a gotcha already in the notes; opened the rendered guide in Safari by name rather than the default browser. Predecessor S1187: 7/10 (helped: caption numbers to check, "run from the project root", the 11 named pictures; missing: the other 11 by name; wrong: read_and_check_pedigree.png's Warnings 2 to 1 sorted as "1 px or a file name").

```handoff
session: S1187
date: 2026-11-18
status: complete
self_score: 7
predecessor_score: 8
active_task: DONE -- the colony-manager guide's three Genetic Value pictures show the z-score Combined order S1184 made the default (and its help wording), and its six Breeding Groups and heat-map pictures come from the same top 20 (BACKLOG Up Next, READY, Effort M; Mark's pick, picker option 1; scope "Ranking + group"). BACKLOG item removed; record in CHANGELOG.md; the 22 other changed pictures are a new BACKLOG item.
what_was_done: Claim 61c43477d. Probe (scratchpad probeWhichCopy.R): the capture script's app, started from the project root, load_all()s the working tree (app log "Loading nprcgenekeepr"); renv's copy is 2.0.0.9000 with no rankCombined(), so no scratch install for capture. One full run of vignettes/articles/colony-manager-guide-screenshots.R with NPRC_SHOT_DIR in the scratchpad, 103/103 steps, 35 pictures; Pillow compared each with its committed copy: 4 identical, 31 different; each of the 9 in scope read against its caption; a side-by-side review page opened for Mark. Scope pick "Ranking + group" (first try). RED 74917bce9: test_guideBreedingGroupsWording.R expects "the two animals that fit no group" (2 of 13 red). GREEN 069f5d4d9 (guide :684 and :686 "seven" -> "two"; gva_calculating, gva_first_high_value, gva_high_and_low_value, breeding_group_sex_ratio_specification), 77152a1fc (breeding_group_1, _6_infants_with_dam, _first_group_no_kinship_seeds_indicated, _6_seed_grps_grp_6_kinship, genetic_diversity_heatmap), e0b529487 (BACKLOG item for the other 22). REFACTOR ae3491dff: the count left test_defaultPopulationWording.R's comment.
next_steps: The picker's numbered items: the new READY item "22 more colony-manager guide pictures differ from the app as it is now" (BACKLOG.md:8, Effort M: run the script from the project root, check each caption's numbers, e.g. the pyramid's 123 male and 209 female and Potential Parents' 1,587, and show Mark the changed pictures before copying), then outreach (DECISION NEEDED, Mark's review) and papers (BLOCKED on use evidence). Not filed, for Mark: the capture script sets neither NPRC_GVA_SEED nor NPRC_BG_SEED, so each retake changes the sex-ratio count and the guide's words (six, four, six, seven, two); a seed would make retakes repeatable (not measured). S1186's not-filed items stand.
key_files: vignettes/articles/colony-manager-guide.qmd:684, :686 (the two-animal sentence and alt text), :477, :491 (the GV pictures); vignettes/articles/colony-manager-guide-screenshots.R:102 (app_dir from system.file(), so load_all()); tests/testthat/test_guideBreedingGroupsWording.R:368, :379 (the count pins); tests/testthat/test_defaultPopulationWording.R:21; BACKLOG.md:8 (the 22-picture item).
gotchas: renv's installed nprcgenekeepr is 2.0.0.9000 (2026-10-29): anything that library()s the package outside shinytest2's load_all() gets old code, so render the guide against a scratch install (R CMD INSTALL --no-docs --library=<scratch> . with R_LIBS=<scratch>:<renv libs>), from a copy in the scratchpad. In zsh, ls with two globs stops at the first with no match; unquoted $files is one argument; R inline strings with \. fail, so use a script (scratchpad runReaders.R takes a regex and runs every test file whose code names it). An env var written after Rscript -e '...' is an argument, so a Sys.getenv() guard there checks nothing.
runtime_smoke: Real app: the guide capture script's app at the working tree (log-confirmed), 103/103 steps; each picture copied in read against its caption (GV: "Showing 1 to 10 of 332 entries", pager to 34; sex ratio: 6 groups, Unused animals (2); heat map 6 x 4). The guide rendered with quarto 1.7.33 from a scratchpad copy against a scratch install of e0b529487: 45 images, none missing, "the two animals" present, "seven" absent; opened for Mark. Guide readers: 17 files, 244 blocks, 0 failed. Suite at e0b529487: 510 files, 4,827 blocks, 0 failed, 0 error, 228 skipped; lint_package() 0; devtools::check() 0/0/0. REFACTOR ae3491dff (comment only): test_defaultPopulationWording.R 10 blocks, 0 failed, lint 0; suite and check not rerun. Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: git diff 61c43477d..HEAD touches nothing under R, tools/perf, inst, data or DESCRIPTION); re-measured by hand with the gate's own command in the scratchpad: tarball_size_clean_export 3,533,229 B at ae3491dff (<= 5,000,000), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-18 S1187 DONE entry (claim 61c43477d; RED 74917bce9; GREEN 069f5d4d9, 77152a1fc, e0b529487; REFACTOR ae3491dff).
commit: ae3491dff
```

Self 7/10. Plus: checked which package copy the app runs before following the item's scratch-install step, and found the step wrong for capture; compared all 35 pictures by pixels and sorted the 31 differences, so the scope question gave Mark 9, 3 or 31 pictures with consequences; read every copied picture against its caption; Mark's five picks each first try; rendered the guide to confirm. Minus: the Phase 0 report told Mark the gate results file was absent (a zsh glob stop), corrected at the claim; three reader runs failed on shell and R quoting before a script file worked; the render's path guard checked nothing (the printed path was the evidence). Predecessor S1186 8/10: its Next put this item first with its effort and "show Mark the changed pictures before copying"; its receipt's gate hashes matched exactly. Missing (fairly, it did not work here): that gva_calculating.png carries S1184's help text too, and that a test pins the sex-ratio count. Wrong: "scratch install first", relayed from S1184's item; capture runs the working tree.

```handoff
session: S1186
date: 2026-11-17
status: complete
self_score: 8
predecessor_score: 8
active_task: DONE -- checkParentAge() and getPyramidAgeDist() read text dates with convertDate(), as qcStudbook() and getPotentialParents() do, and stop on one they cannot read, naming its row; getPyramidAgeDist() counts an animal with a blank exit cell as still present (BACKLOG Up Next, DECISION NEEDED, Effort S; Mark's pick, picker option 1; rulings D1 "Same rule as QC", D2 "Yes, include it"). BACKLOG item removed; record in CHANGELOG.md.
what_was_done: Claim 16cde7c05. Measured under load_all() before asking, against the same qcPed with real Dates: one sire birth "13/45/1990" (V8VU31, row 206) gave 60 of 64 flagged rows at a 10-year floor, identical to that birth missing; day-first text gave 16 of 64 (132 of 233 births unreadable, 87 read as another date); US-style text (03-15-2001, 3/15/2001) gave the right answer and convertDate() refuses it (test_checkParentAge.R relied on it); getPyramidAgeDist(): a living animal's unreadable birth made it DECEASED, a dead animal's unreadable exit aged it to today (63.85 against 22.95 years), and blank exit cells made all 46 living animals DECEASED (a second fault, put to Mark as D2); app: an upload with a bad date in every row reaches checkParentAge() with text births and shows "replacement has 0 rows, data has 1", "Invalid date values 1, 2, 3, 4, 4" with convertDate() (in-memory mutant through runQcStudbook()). Rulings d52847c2d. RED e64371b93: 9 blocks, each failing for its reason; the old 03-15-2001 half of an existing block replaced by the stop. GREEN 85021fb03 (code), cc8e04d22 (help), 3b8bf9374 (NEWS: Input and Age-Sex Pyramid sections, three bullets; Mark's "Use these drafts"). REFACTOR 7a404df37: internal convertDateColumn() at the three call sites (Mark's pick). Learning 1151.
next_steps: The picker's numbered items: the READY item (retake the colony-manager guide's two Genetic Value pictures, gva_first_high_value.png and gva_high_and_low_value.png, Effort M; scratch install first, show Mark the changed pictures before copying any in), then outreach (DECISION NEEDED, Mark's review of the Working Group email) and papers (BLOCKED on use evidence). Not filed, for Mark: getPyramidAgeDist() stops with a class error on an all-blank exit column, which read.csv() reads as logical (rhesusPedigree_fromCenter.csv, measured); checkParentAge() and getPyramidAgeDist() turn a POSIXct birth into a date in UTC with as.Date() (read, not run; the zone issue S1185 fixed in getPotentialParents()); qcStudbook()'s garbled message for a date-time column (R/convertDate.R:150-154, from S1185).
key_files: R/checkParentAge.R:105-113 (text birth via convertDateColumn(), NULL under reportErrors); R/getPyramidAgeDist.R:60-81 (text birth and exit, unknownExit for 9999999999, status after the exit is read); R/convertDate.R:193-213 (convertDateColumn(), @noRd); tests/testthat/test_checkParentAge.R:41-94 (textBirthPed() and 4 new blocks); tests/testthat/test_getPyramidAgeDist.R:83-151 (textDatePed() and 5 new blocks); NEWS.Rmd:16 (Input), :64 (Age-Sex Pyramid).
gotchas: getPyramidAgeDist() reads its first six columns by position, so a probe must subset to id, sire, dam, sex, birth, exit first. qcStudbook(reportErrors = TRUE) passes text dates on when every original record has an invalid date (R/getDateErrorsAndConvertDatesInPed.R:45). A mutant that moves code earlier must also remove the later copy (scratchpad mutant.R takes from/to pairs); a mutant that breaks a test file's top-level code reads "1 red of 4: NA". Dated records keep the old wording.
runtime_smoke: A script's real path: qcPed's six columns written to a CSV with blank cells and read back with read.csv() (89 blank exits): getPyramidAgeDist() gives 46 of 280 ALIVE (0 before) with Date birth; checkParentAge() on the text births gives 64 rows, identical to Date input; V8VU31's birth "13/45/1990" stops with "Column 'birth' has invalid dates on row(s) 206." (load_all() of 7a404df37). The app is unchanged on valid uploads (qcStudbook() converts dates first; a trace shows Date births reach checkParentAge() for examplePedigree, rhesusPedigree and the jmac studbook). Suite at 3b8bf9374 and 7a404df37: 510 files, 4,827 blocks, 0 failed, 0 error, 228 skipped; lint_package() 0 at both; devtools::check() 0/0/0 at both; 8 mutants red. Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: no tools/perf/ scenario calls getPyramidAgeDist(), and every scenario's qcStudbook() call hands checkParentAge() Date births, so the changed text branch is never timed (traced)); re-measured by hand with the gate's own command in the scratchpad: tarball_size_clean_export 3,533,182 B at 7a404df37 (<= 5,000,000; the close-out commit touches only build-ignored files), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-17 S1186 DONE entry (claim 16cde7c05; rulings d52847c2d; RED e64371b93; GREEN 85021fb03, cc8e04d22, 3b8bf9374; REFACTOR 7a404df37).
commit: 7a404df37
```

Self 8/10. Plus: both readers measured for what they got right (US-style, named months) as well as wrong before the options were written, so D1's cost was in its own text; probing every column found the blank-exit fault, which Mark took as D2; all gates and the wording first try; 8 mutants red, one of the new helper. Minus: the old-order status mutant first read 0 red because the later status lines overwrote it, and was rebuilt with two substitutions; an app-path probe crashed reading res$ of a string and was rerun; the helper mutant reds through the file's top-level code, not its own block. Predecessor S1185 8/10: its Next named this item and its lines were exact, but the item's "the app never meets it" is not quite true (Learning 1151 (3)) and it did not mention the test relying on US-style dates.

```handoff
session: S1185
date: 2026-11-17
status: complete
self_score: 7
predecessor_score: 9
active_task: DONE -- getPotentialParents() converts date-time (POSIXct or POSIXlt) birth and exit columns to dates, each the day it is in the column's own time zone, the session's when the column sets none (BACKLOG Up Next, DECISION NEEDED, Effort S; Mark's pick, picker option 1; ruling "convert"). BACKLOG item removed; record in CHANGELOG.md.
what_was_done: Claim d5a927624. Measured before asking (scratch scripts under load_all(), the shipped rhesusPedigree_fromCenter.csv, 375 animals): date-time birth gave 50 animals, 1,033 sires, 1,877 dams and 40 'every eligible female' lists against 50, 729, 190 and 0 with real dates, in UTC, America/Chicago and Asia/Tokyo; converted by the column's own zone, identical to real dates; R's default as.Date() is UTC (Tokyo midnights a day early, 23:50 Chicago a day late); readxl::read_excel() reads an Excel date column as UTC date-times; qcStudbook() refuses date-times with a garbled message, so the app never meets this. Ruling 8659b02ce ("convert", first try, recommended). RED ae826ccb5: 7 blocks, 5 failing as intended, 2 passing guards (a date-time exit and a no-zone Tokyo birth already list the right animals because lubridate, an import, compares a date-time with a date by its own zone; each fails under a UTC reading). A probe had built exit as c(NA, <Date>), day numbers, and Claude told Mark before the ruling that a date-time exit listed animals that had left; RED showed it wrong and the RED commit records the correction (the ruling rested on the birth figures). GREEN 68a10d8ec: convertTextDates() also converts POSIXt columns with as.Date(x, tz = <tzone>, "" when absent). Mutants (in memory): UTC reading red; exit left as is and UTC for a missing tzone stayed green; Mark took "Add two tests": RED addendum 110709b65 (no-tzone birth; POSIXlt exit), each shown red by its mutant. GREEN 2 83c50c611: @param ped help, man page, NEWS bullet (Mark's "Use both drafts"). REFACTOR ba8e56f32: convertTextDates() renamed convertBirthExitDates() (Mark's pick). Learning 1150.
next_steps: The picker's numbered items: the DECISION item left in BACKLOG.md 'Up Next' (checkParentAge()/getPyramidAgeDist() read text dates with anytime() inside suppressWarnings(), so an unreadable date becomes NA silently; Mark picks convertDate() or their own reading), then the READY item (retake the colony-manager guide's two Genetic Value pictures, Effort M, scratch install first), then outreach (Mark's review) and papers (BLOCKED on use evidence). Not filed, for Mark: qcStudbook()'s message for a date-time column is garbled ("class(dates) is not 'character', 'factor', 'integer', or 'Date' it is == POSIXct..." printed twice, R/convertDate.R:150-154).
key_files: R/getPotentialParentsHelpers.R:33-70 (convertBirthExitDates()); R/getPotentialParents.R:8-18 (help for ped), :101-103 (the call); man/getPotentialParents.Rd; NEWS.Rmd and NEWS.md Potential Parents section; tests/testthat/test_getPotentialParents.R, the S1185 blocks after S1181's (dateTimes(), departureBoundaryPed(), boundaryCandidates(), realBoundary).
gotchas: Probe date comparisons under pkgload::load_all(): with lubridate loaded, POSIXct >= Date compares by the date-time's zone with no warning; in a bare session it warns and compares seconds with days (Learning 1150 (1)). c(NA, <Date>) is plain numbers; build dates as base + c(NA, ...) and print class() first (1150 (2)). Shifting the whole birth column changes nothing, so a zone test needs date-time birth with Date exit at a boundary (1150 (3)). tzone "" and no tzone are different paths; a POSIXlt column survives ped$x <- ... and breaks as.data.table() (1150 (4)). The helper is now convertBirthExitDates(); dated records keep the old name.
runtime_smoke: A script's real path: the shipped rhesusPedigree_fromCenter.csv written to an Excel file with openxlsx and read back with readxl::read_excel() (birth: POSIXct, tz UTC), then getPotentialParents(): 50 animals, 729 sires, 190 dams, identical to real dates (load_all() of ba8e56f32's code). The app never reaches this path (qcStudbook() refuses date-times). Suite at 83c50c611 and ba8e56f32: 510 files, 4,818 blocks, 0 failed, 0 error, 228 skipped; lint_package() 0 at 83c50c611 and ba8e56f32; devtools::check() 0/0/0 at 83c50c611 and ba8e56f32; mutants red (UTC reading 4 blocks, exit left as is 1, UTC for no tzone 1, no-tzone branch removed 1). Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: no tools/perf/ scenario runs getPotentialParents() (git grep), and git diff a04196e8c..HEAD over R, tools/perf, inst, data and DESCRIPTION lists only S1181's and this session's R/getPotentialParents*.R and S1184's rankCombined files); re-measured by hand with the gate's own command in the scratchpad: tarball_size_clean_export 3,530,790 B at ba8e56f32 (<= 5,000,000; the close-out commit touches only build-ignored files), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-17 S1185 DONE entry (claim d5a927624; ruling 8659b02ce; RED ae826ccb5, 110709b65; GREEN 68a10d8ec, 83c50c611; REFACTOR ba8e56f32).
commit: ba8e56f32
```

```handoff
session: S1184
date: 2026-11-17
status: complete
self_score: 8
predecessor_score: 8
active_task: DONE -- rankCombined(), the Genetic Value tab's default Combined order, scores mean kinship minus genome uniqueness, each in standard deviations from the average of every animal in the report (Undetermined included, as reportGV()'s zScores column); a column with no spread counts 0 (BACKLOG Up Next, DECISION NEEDED, Effort S; Mark's pick, picker option 1; ruling "z-scores"). BACKLOG item removed; the guide-pictures item filed.
what_was_done: Claim 773f1c55a. Measured before asking (scratch scripts, 1,000 iterations, seed 1, Rejection sample kind; the tutorial's 327 focal animals, the example's 332 and jmac's 339 living animals): the old order was identical to order(-gu, indivMeanKin) on all three; z-scores keep 16, 16, 15 of the default top 20 (top 20 average kinship -14 to -17%, uniqueness -5 to -9%); rank sum keeps 5, 8, 5; gu/100 changes nothing; Categorical shares 19, 19, 20; git log -S traced the formula to the module scaffold placeholder 6457a3a37. Ruling be288947f. RED 7b42ca02f (test_rankCombined.R: zScoreOrZero() spec; blocks 1 and 3 expect B,D,E,A,C; new blocks: unit invariance K1,K4,K2,K3; Undetermined counted in the averages A,C,B,U; equal uniqueness gives kinship order; the 327-animal real report is not uniqueness-first; expectCombinedOrder() on z-scores; 6 of 23 failing as intended). GREEN c8f789748 (R/rankCombined.R: rank(standardScore(indivMeanKin) - standardScore(gu)), internal standardScore()); docs 7bccb4d37 (roxygen, man, genetic_value.html, gvAndBgDesc.html) and 8ebd33d39 (a2interactive.Rmd, genetic-value-analysis.qmd, _genetic_value_analysis.Rmd, NEWS.Rmd/NEWS.md: the rankCombined() entry and a new line for the changed default), Mark's wording pick "Drafts with the reason". REFACTOR 2eb3920b0 (the tab's comment at R/modGeneticValue.R:377-381). Learning 1149.
next_steps: The picker's numbered items: the two DECISION items left in BACKLOG.md 'Up Next' (getPotentialParents() on a POSIXct birth column; checkParentAge()/getPyramidAgeDist() reading text dates with anytime()), then the new READY item (retake the guide's Genetic Value pictures, Effort M), then outreach (Mark's review) and papers (BLOCKED on use evidence). Two observations not filed, for Mark: gvaConvergence() checks the Categorical order (R/gvaConvergence.R:222), not the tab's default Combined order (true before S1184 too); the Genetic Value table prints raw values (78.10000000000001, 18-digit kinships). 134 local commits unpushed, this close-out included (no push-only picker option).
key_files: R/rankCombined.R:50-86 (rankCombined()), :88-103 (standardScore()); tests/testthat/test_rankCombined.R:23-33 (zScoreOrZero()), the S1184 blocks after the missing-value block, :240-300 (expectCombinedOrder(), varyingGuReport()); R/modGeneticValue.R:377-385 (the tab's call); inst/extdata/ui_guidance/genetic_value.html:7-9; inst/extdata/ui_guidance/gvAndBgDesc.html:66-70; vignettes/articles/genetic-value-analysis.qmd:184-188; vignettes/manual_components/_genetic_value_analysis.Rmd:34-36; vignettes/a2interactive.Rmd:966-969; NEWS.Rmd:58-66; PROJECT_LEARNINGS.md Learning 1149.
gotchas: A namespace-swap mutant under load_all() must also replace the package:nprcgenekeepr copy the tests call, and deparse() breaks "a - b" with a trailing space, so assert the swapped body really differs (Learning 1149 (3): two mutants first "passed" unchanged). Drive the real app from the scratchpad with Rscript --vanilla and renv's library paths set explicitly; from the project root shinytest2 load_all()s the working tree (Learning 1149 (4)). The help example's printed rows changed (KZM9RB first at 200 iterations); its two blocks still pass. test_valueLabels.R:166's comment says "lowest mean kinship minus uniqueness"; its gu is 0 for all, so it still holds.
runtime_smoke: The real app (scratch install of c8f789748, driver from the scratchpad, find.package() guard): Upload the example, Read and Check, Genetic Value Analysis at 1,000 iterations with the default Combined scheme; the first ten rows run KZM9RB, 01QRQ4, G2GYST, CLSVU6 (gu 100, kinship 0.0094, 4th; first under the old score) ...; picture opened for Mark. Suite at c8f789748 and 2eb3920b0: 510 files, 4,809 blocks, 0 failed, 0 error, 228 skipped; lint_package() 0 at 8ebd33d39 and 2eb3920b0; devtools::check() 0/0/0 at 8ebd33d39 and 2eb3920b0; mutants red (no-spread rule 3 blocks, ranked-only averages 1, kinship only 8). Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: git diff a04196e8c..HEAD over R, tools/perf, inst, data and DESCRIPTION lists S1181's R/getPotentialParents*.R, R/rankCombined.R, R/modGeneticValue.R (comment only) and two help pages; no tools/perf/ scenario runs rankCombined(), harness.R names the module in a comment only); re-measured by hand with the gate's own command in the scratchpad: tarball_size_clean_export 3,528,874 B at 2eb3920b0 (<= 5,000,000; the close-out commit touches only build-ignored files), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-17 S1184 DONE entry (claim 773f1c55a; ruling be288947f; RED 7b42ca02f; GREEN c8f789748, 7bccb4d37, 8ebd33d39; REFACTOR 2eb3920b0).
commit: 2eb3920b0
```

```handoff
session: S1183
date: 2026-11-17
status: complete
self_score: 8
predecessor_score: 8
active_task: DONE -- the tutorial's trimmed analysis chunk (vignettes/a2interactive.Rmd trimmed-genetic-value-analysis, :808) sets set.seed(1L) and runs 200 iterations, so "Founder genome equivalents undefined" cannot reach the page whatever the chunks before it draw (BACKLOG Up Next, DECISION NEEDED, Effort S; Mark's pick, picker option 1; ruling "200 runs and a seed"). BACKLOG item removed.
what_was_done: Claim 51234c34c. Measured before asking (scratch scripts, seed set just before reportGV() on the 704-row trimmedPed): at 50 iterations 31 of 100 seeds warn under the render's "Rounding" sample kind (setup chunk's set_seed()) and 18 of 100 under the tests' "Rejection" kind (withTutorialSeed()); 8 and 3 of 100 at 100; 2 of 1,000 at 200 in each kind (Rounding 162, 549; Rejection 237, 810); seed 1 warns at 50 under Rejection, clean at 200 under both; median 0.039 s at 50, 0.056-0.062 s at 200. full-geneticValue (3,694 rows, 50 iterations) warned on 0 of 50 seeds (2.13 s; 2.37 s at 200), out of scope. Ruling f3767090d (BACKLOG item, Mark's first try). RED 616217b77: test_inventoryTutorialSections.R, (a) the chunk calls set.seed(1L) before reportGV() and passes guIter = 200L; (b) run after the chunks that make trimmedPed (trimmedPrereqEnv()), from seeds 4 and 162 under Rounding and 4 and 237 under Rejection, it gives no warning (trimmedChunkWarnings()); 2 blocks failed as intended, 32 passed. GREEN 0b7afae51: the two-line chunk change; 34 blocks pass; rendered page diff before/after (scratchpad): only trimmedGeneticValue's summary (FGE 47.49 +/- 0.32 to 48.05 +/- 0.15; High Value 233 to 237; Low 94 to 90), its report table and the mate-pair sireGu/damGu change. Mutants: 200 without the seed, 2 blocks red; the seed with 50, 3 red (the existing places block too). REFACTOR b41dec756: runEarlierChunks() shared by runPlace() and trimmedPrereqEnv() (2 copies to 1), force(lines) before with_dir(); the stale S1165 comment rewritten; 727 expectations, as GREEN's. Learning 1148.
next_steps: The picker's numbered items: the three DECISION items left in BACKLOG.md 'Up Next' (the Combined ranking; getPotentialParents() on a POSIXct birth column; checkParentAge()/getPyramidAgeDist() reading text dates with anytime()), then outreach (Mark's review) and papers (BLOCKED on use evidence). HANDOFFS.md is far below its warn line (trimmed S1182); at about 27.7 KB a day of regrowth the warn returns about 2026-11-23 (an estimate). 126 local commits unpushed, this close-out included (no push-only picker option).
key_files: vignettes/a2interactive.Rmd:808-816 (the chunk); tests/testthat/test_inventoryTutorialSections.R:143-152 (comment), :367-381 (runEarlierChunks()), end of file (trimmedChunk, trimmedPrereqEnv(), trimmedChunkWarnings(), the two S1183 blocks); R/checkFgDegeneracy.R (the warning); R/set_seed.R (Rounding); R/geneDrop.R:145 (sample()); PROJECT_LEARNINGS.md Learning 1148.
gotchas: The render runs with sample.kind "Rounding" (set_seed() in its setup chunk) and the tests with "Rejection" (withTutorialSeed()); the gene drop draws with sample(), so check a seed under both (Learning 1148 (1)). A helper that changes folder must force() an argument that reads a file relative to the working directory, or a block skips instead of failing: read the skip count (Learning 1148 (2)). md_document() refuses the tutorial's widgets; render HTML to the scratchpad and diff the text (Learning 1148 (3)). The test comment at the end names the removed BACKLOG item by title (a dated record).
runtime_smoke: The tutorial rendered before and after with rmarkdown::render() to the scratchpad (9.09 s and 9.19 s; no files written to the repo); the trimmed chunk prints no warning and only its own outputs change. Suite at 0b7afae51 and b41dec756: 510 files, 4,805 blocks, 0 failed, 0 error, 228 skipped; lint_package() 0 at both; devtools::check() 0/0/0 at both (it builds the tutorial). Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: this session changed only vignettes/a2interactive.Rmd, tests/testthat/test_inventoryTutorialSections.R and build-ignored files; git diff a04196e8c..HEAD over R, tools/perf, inst, data and DESCRIPTION lists only S1181's R/getPotentialParents*.R, which no tools/perf/ scenario runs); re-measured by hand with the gate's own command in the scratchpad: tarball_size_clean_export 3,526,916 B at b41dec756 (<= 5,000,000; the close-out commit touches only build-ignored files), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-17 S1183 DONE entry (claim 51234c34c; ruling f3767090d; RED 616217b77; GREEN 0b7afae51; REFACTOR b41dec756).
commit: b41dec756
```

```handoff
session: S1182
date: 2026-11-17
status: complete
self_score: 8
predecessor_score: 8
active_task: DONE -- methodology/HANDOFFS.md trimmed below its 196,608 B warn line (housekeeping, READY, Effort S; Mark's pick, picker option 1). No package code.
what_was_done: Claim c89a21882 (stub, pending receipt, claim CHANGELOG entry so P1_UNDOCUMENTED passes, Learning 545). Dry runs priced three choices: plain refused (SRF_RED 1.1372: 193,591 B regrown since S1144's trim b8434bd, which removed 170,228 B); --force 38 of 41 to 29,620 B but split today's receipts (CUT_STRADDLES_DAY); --force --cut 2026-11-16 37 of 41 to 35,383 B on a day seam. Mark's pick, first try: "Force, clean day seam". Trim 917eb8b90 (methodology_trim.py v1.8.1 --budget-bytes 65536 --force --cut 2026-11-16 --write): methodology/archive/HANDOFFS-through-2026-11-16.md and its .verify.sh, 223,387 B to 35,383 B, L1/L2/L3 OK, the trimmer's own CHANGELOG entry; S1179-S1182 stay live. Learning 1147.
next_steps: The picker's numbered items: BACKLOG.md 'Up Next' DECISION items (the tutorial's 50-iteration seed; the Combined ranking; getPotentialParents() on a POSIXct birth column; checkParentAge()/getPyramidAgeDist() reading text dates with anytime()), then outreach (Mark's review) and papers (BLOCKED on use evidence). The next HANDOFFS.md trim passes plain (no --force) until the file reaches 223,387 B, its size just before this trim: pick it within about 5 receipts of the 196,608 B warn line (Learning 1147 (1)). 120 local commits unpushed, this close-out included (no push-only picker option).
key_files: methodology/HANDOFFS.md (35,383 B after the trim); methodology/archive/HANDOFFS-through-2026-11-16.md (+ .verify.sh, run it to re-prove); methodology/methodology_trim.py (--check prints SRF, not the refusal); PROJECT_LEARNINGS.md Learning 1147.
gotchas: An SRF above 1.0 in --check means the plain --write is refused; price plain, --force and --force --cut <yesterday> with dry runs at Phase 0 and put the choice into the picker (Learnings 1054, 1147). The default cut can split a day; --cut <yesterday> keeps all of today's receipts. Commit the claim (with its CHANGELOG entry) before --write and the trim alone; the DONE entry goes above the trimmer's entry. Regrowth is about 27.7 KB a day (38 receipts of about 5,000 B in 7 days), so the warn returns about 2026-11-23 (an extrapolation).
runtime_smoke: No runtime change (ledger files only). The shard's verify.sh: OK before the commit (HEAD vs the working tree) and from the trim commit ("41 before = 4 retained + 37 archived; added by the trim commit: 0"). Ledger readers test_archivePointersResolve.R, test_contextBudgetLedgers.R, test_handoffsReceiptPlacement.R, test_workflowPathsIgnore.R: 36 blocks, 0 failed, 0 errors. Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited: this session changed only methodology/ and PROJECT_LEARNINGS.md; git diff a04196e8c..HEAD over the perf inputs lists only S1181's R/getPotentialParents*.R, which no tools/perf/ scenario runs); tarball_size_clean_export 3,528,627 B (S1181 at c6b4d37fc; only build-ignored files changed since); changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-17 S1182 DONE entry (claim c89a21882; trim 917eb8b90), above the trimmer's own entry.
commit: 917eb8b90
```

```handoff
session: S1181
date: 2026-11-17
status: complete
self_score: 8
predecessor_score: 8
active_task: getPotentialParents() stops with R's own message when birth dates are text (BACKLOG item, DECISION NEEDED, Effort S; Mark's pick, picker option 1). DONE; the item is removed from BACKLOG.md and two new DECISION items are filed (Mark: "File both").
what_was_done: Claim 634d394ba (SESSION_NOTES.md condensed first: S1159's gotchas to a pointer to Learning 1124 (2)-(3), S1144-S1145's to Learning 1110). Measured before asking, on the shipped rhesusPedigree_fromCenter.csv read by read.csv() alone: text birth stops at R/getPotentialParents.R:145 (then) with "non-numeric argument to binary operator"; text exit with blank cells runs with no error and lists 11 of 50 animals and 18 possible sires against 50 and 690; factor birth returns NULL with 50+ warnings; POSIXct birth 1,033 sires against 729; numeric days identical to Dates; the app's tab always gets a qcStudbook() pedigree. Mark ruled "Convert dates", first try (f47499a6e). RED 89dc3d159: 8 blocks, 7 failing for the stated reasons, the day-numbers guard passing. GREEN 4ab822cfe: convertDate() on text or factor birth and exit before any row is removed, on a data.frame copy; help for ped in Mark's words. GREEN 7806ae72e: the tutorial sentence and a NEWS Potential Parents bullet in Mark's words, a stale test comment. REFACTOR c6b4d37fc: convertTextDates() moved to R/getPotentialParentsHelpers.R; the departed pedigree built once in the tests. Mutants: no factor, no exit, conversion after the missing-birth filter: 3 of 3 red, restored from saved text. Learning 1146.
next_steps: The picker's numbered items: the DECISION items in BACKLOG.md 'Up Next' (the tutorial's 50-iteration seed, the Combined ranking, and S1181's two: getPotentialParents() on a POSIXct birth column, checkParentAge()/getPyramidAgeDist() reading text dates with anytime()), then outreach (Mark's review) and papers (BLOCKED on use evidence). Housekeeping owed: methodology/HANDOFFS.md is past its 196,608 B warn line, so a trim session is READY (methodology_trim.py --file methodology/HANDOFFS.md --budget-bytes 65536 --check, then --write; its --check reported SRF 1.1038 at S1181's start, so it probably needs --force, as S1031 and S1088 did). 117 local commits unpushed, this close-out included (Mark's ruling: no push-only picker option).
key_files: R/getPotentialParentsHelpers.R:33-56 (convertTextDates()); R/getPotentialParents.R:97-99 (the call) and :8-14 (help for ped); tests/testthat/test_getPotentialParents.R:613-723 (S1181 section, 8 blocks); vignettes/a2interactive.Rmd:1866-1867 (tutorial sentence); NEWS.Rmd:76-81 (Potential Parents section); tests/testthat/test_inventoryTutorialSections.R:137-141 (comment).
gotchas: convertTextDates() returns a data.frame when it converts, so it must run before as.data.table() and before any row is removed (row numbers in convertDate()'s message are the caller's); do not redefine it. realDateCandidates, departedPed and departedCandidates are computed at file level of test_getPotentialParents.R (about 0.2 s a call). A perf input changing does not by itself owe an idle-machine run: check tools/perf/ and one level of callers first (Learning 1146 (3)). The backlog's line pointers drift: S1165's tutorial pointer :1849 was the section heading.
runtime_smoke: Script path: getPotentialParents(read.csv(<shipped file>)) gives the same 50 entries as the same pedigree with real dates (test block, and probe before RED); the app's Potential Parents tab is unchanged (it receives a qcStudbook() pedigree; test_modPotentialParents.R 44 blocks pass). Suite at 7806ae72e and c6b4d37fc: 510 files, 4,803 blocks, 0 failed, 0 error, 228 skipped; lint_package() 0 at both; devtools::check() 0/0/0 at both (it builds the tutorial with the new sentence). Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited because git diff a04196e8c..c6b4d37fc over the perf inputs lists only R/getPotentialParents.R and R/getPotentialParentsHelpers.R, which no tools/perf/ scenario runs, directly or through modPotentialParentsServer() or markerParentageLikelihood()); re-measured by hand with each gate's own command: tarball_size_clean_export 3,528,627 B at c6b4d37fc (<= 5,000,000; the close-out commit touches only build-ignored files), changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-17 S1181 DONE entry (claim 634d394ba through REFACTOR c6b4d37fc).
commit: c6b4d37fc
```
Self 8/10. Plus: every date column and five classes probed before the ruling question, which turned up the silent wrong answer for text exit and let both options cover it; each RED test's precondition (that the blanked birth and the departures change the result) measured before writing; mutants chosen to hit each claim, including the row-numbering one; perf gates cited with call-graph evidence instead of asking Mark to idle the machine. Minus: the backlog item's `:1849` pointer was not corrected when the ruling was recorded. Predecessor S1180 8/10: Next named this item first; the 314 B headroom note made the claim's condensation a plan, not a surprise; the gate-citation rule held with one extension (Learning 1146 (3)).

```handoff
session: S1180
date: 2026-11-17
status: complete
self_score: 8
predecessor_score: 8
active_task: simulatedKValues.Rmd has two different titles (BACKLOG item, DECISION NEEDED, Effort S; Mark's pick, picker option 1). DONE; the item is removed from BACKLOG.md.
what_was_done: Claim 2eb307f6b (SESSION_NOTES.md condensed first: S1119-S1120/S1127's CRAN check-page gotchas, held by Learnings 1084, 1085, 1092; "values sit in the next <td>" kept). Measured before asking: rmarkdown 2.32's vignette_pre_processor warns when !identical(metadata[["title"]], tools::vignetteInfo(input)[["title"]]) at every render outside R CMD check; pkgdown 2.2.1 shows the YAML title (article_metadata); vignette() and CRAN's list the index entry. Mark ruled the short title, first try (e7159ce96, recorded in the BACKLOG item). RED 64264be75: test_vignetteLightTemplate.R gains indexEntry(lines) (R's own reader), a block checking it on two hand-built headers, and a block requiring each cranVignettes page's YAML title to equal its index entry: 32 passed, 1 failed, simulatedKValues only, for the stated reason. GREEN ea485e0c4: vignettes/simulatedKValues.Rmd:2 only; no NEWS line (Mark's pick; S1162's 26 vignette fixes added none). REFACTOR 366899961: indexEntry() moved to tests/testthat/helper-pageText.R; test_inventoryTutorialSections.R's two regex copies (gvaConvergence guIter entry, Potential Parents pointer) call it, their expect_length(title, 1L) now expect_true(nzchar(title)) (3 copies to 1; both readers gave the same title on all five vignettes before the swap). Mutants after REFACTOR: the old page title fails the title block; another index entry fails it and the Potential Parents block (2 of 2 red, restored from saved text). Learning 1145.
next_steps: The picker's numbered items: the three DECISION items left in BACKLOG.md 'Up Next' (getPotentialParents() on text birth dates, the tutorial's 50-iteration seed, the Combined ranking), then outreach (Mark's review) and papers (BLOCKED on use evidence). Housekeeping owed: methodology/HANDOFFS.md is past its 196,608 B warn line, so a trim session is READY (methodology_trim.py --file methodology/HANDOFFS.md --budget-bytes 65536 --check, then --write). 110 local commits unpushed, this close-out included (Mark's ruling: no push-only picker option).
key_files: vignettes/simulatedKValues.Rmd:2 (title) and :11 (index entry, unchanged); tests/testthat/test_vignetteLightTemplate.R:126-151 (S1180 comment, reader check, title-equals-entry block); tests/testthat/helper-pageText.R:22-24 (header names indexEntry's users) and :35-43 (indexEntry()); tests/testthat/test_inventoryTutorialSections.R:860-861 and :1168-1169 (the two callers); tests/testthat/helper-rbuildignore.R:31 (cranVignettes).
gotchas: quality_ratchet.py has no single-gate mode; tarball_size_clean_export builds git archive HEAD and tests/ and vignettes/ ship, so any test or vignette edit changes its input: run its command by hand and cite the last idle run for the perf gates only when git diff <run sha>..HEAD over R/, tools/perf/, inst/, data/, DESCRIPTION and NAMESPACE is empty. helper-pageText.R loads for every test file: do not redefine indexEntry(). indexEntry() gives "" for a page with no entry, never character(0). \{ inside Rscript -e does not parse (script file). SESSION_NOTES.md is 44,686 B at rest, 314 B under its 45,000 B ceiling, room for one claim stub (close-out condensed S1179 to a pointer to Learning 1144 and dropped S1112's stale "articles/contributing returns 404": it returns 200).
runtime_smoke: Render check from the scratchpad under load_all(): the before copy (old page title) gave 1 rmarkdown title warning, the after copy 0, no other R warnings; the new page's <title> and <h1> read "Simulated Kinships with Partial Parentage"; about 3 s each; nothing written into vignettes/. Suite at ea485e0c4 and 366899961: 510 files, 4,795 blocks, 0 failed, 0 error, 228 skipped; lint_package() 0 at both; devtools::check() 0/0/0 at both. Gates: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (S1179's idle run at a04196e8c, cited because git diff a04196e8c..366899961 over R/, tools/perf/, inst/, data/, DESCRIPTION and NAMESPACE is empty); re-measured by hand with each gate's own command: tarball_size_clean_export 3,526,754 B at 366899961 (<= 5,000,000; the close-out commit touches only build-ignored files), changelog_entries_over_limit 0 (170 covered) after the DONE entry.
changelog_ref: CHANGELOG.md 2026-11-17 S1180 DONE entry (claim 2eb307f6b through REFACTOR 366899961).
commit: 366899961
```

```handoff
session: S1179
date: 2026-11-17
status: complete
self_score: 8
predecessor_score: 8
active_task: The Genetic Value tab counts offspring only among the analyzed animals and their ancestors (BACKLOG item, DECISION NEEDED, Effort S; Mark's pick, picker option 1, the leftover of S1178's pick). DONE; the item is removed from BACKLOG.md.
what_was_done: Claim 2d339c3f3. Measured through modGeneticValueServer on the example against the studbook before asking: with no focal animals Total Offspring 366 against 823 (122 of 332 rows short; Living 0 short); the 209 living females, Total 160 against 575 (109 rows), Living 135 against 208 (53 rows); moving Living alone would leave 44 rows with more living than total; the trim dates to the 1.0.7 app (inst/application/server.r:288); the tutorial promises scripts can match the app (a2interactive.Rmd:746-758). Mark ruled first try: D1 both columns count every offspring in the studbook; D2 a new optional reportGV() argument offspringPed (rulings 3c87a17a9). RED b9660caa0: 9 reportGV() blocks and 2 tab blocks, each failing for its planned reason. GREEN 3b5ac10f5 (reportGV(offspringPed = NULL): NULL counts in ped; otherwise id, sire, dam and every analyzed animal required before kinship(); both columns and nLivingOffspring count in it; help), 5718807ad (the tab passes the pedigree it received, kept out of reportArgs; two test stand-ins copying reportGV()'s argument list gained offspringPed = NULL), 09b1e209b (NEWS three bullets and the tutorial sentence and chunk, Mark's approved words). REFACTOR a04196e8c (tests only: the 5,3,2,0,1 totals 3 copies to 1; livingOffspringTrimmedReport() 9 calls to 1; the two stand-ins take ...). Mutants: columns in ped (6 blocks red), nLivingOffspring in ped (4 red), the tab passing no pedigree (2 red); R/ restored, git diff empty. Learning 1144.
next_steps: The picker's numbered items: the four DECISION items in BACKLOG.md 'Up Next' (the simulatedKValues.Rmd title, getPotentialParents() on text birth dates, the tutorial's 50-iteration seed, the Combined ranking), then outreach (Mark's review) and papers (BLOCKED on use evidence). Housekeeping owed: methodology/HANDOFFS.md is past its 196,608 B warn line, so a trim session is READY (methodology_trim.py --file methodology/HANDOFFS.md --budget-bytes 65536 --check, then --write). The a2interactive checklist for offspringPed is met by the match-the-app chunk (vignettes/a2interactive.Rmd:750-754, :799), Mark's D2; nothing further owed.
key_files: R/reportGV.R:83-88 (@param offspringPed), :193 (signature), :219-235 (NULL default and the two checks), :318 (offspringCounts on offspringPed), :406 (nLivingOffspring); R/modGeneticValue.R:310 and :336 (receivedPed passed as offspringPed); tests/testthat/helper-livingOffspring.R:46 (livingOffspringTotalExpected), :56 (livingOffspringTrimmed), :62 (livingOffspringTrimmedReport); tests/testthat/test_reportGV.R:1041 (the S1179 blocks); tests/testthat/test_modGeneticValue_offspringCounts.R:30 (the tab blocks); NEWS.Rmd:61-70; vignettes/a2interactive.Rmd:750-754 and :799.
gotchas: Before adding an argument to an exported function, git grep -n '<fn> = function(' for test stand-ins that copy its argument list (two in test_modGeneticValue.R broke in GREEN). An expect_error() pattern holding a new argument's name matches R's 'unused argument (x = ...)' and passes in RED: pin the whole message with fixed = TRUE. The tabs' wiring runs without a browser through shiny::testServer(appServer) with only modInputServer mocked (its stand-in needs isReady and debugMode), focal ids via pedigree-focalAnimalIds then pedigree-updateFocalAnimals, the report in shared$geneticValues (Learning 1144); the S1179 scripts are gone with the scratchpad. The tutorial reads ../inst/extdata relative to vignettes/, so run its purled code from a scratch vignettes/ folder beside a link to inst/.
runtime_smoke: The real appServer under shiny::testServer, only the Input tab mocked with the QC'd example studbook, the real Pedigree and Genetic Value tabs, 50 iterations: no focal animals, 3,694 rows handed to the tab, 332 report rows, Total Offspring 823 (studbook 823), Living 327 (327), 0 rows short; the 209 living females with Trim on, 1,091 rows handed over, 209 rows, Total 575 (575), Living 208 (208), 0 short. Control with the tab's change removed: 366 (122 rows short), 160 (109), Living 135 (53). quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 9be86709c6b5 · manifest d26a8cecc699 (run at a04196e8c, CPU 89.2% idle, memory 51% free).
changelog_ref: CHANGELOG.md 2026-11-17 S1179 DONE entry (claim 2d339c3f3 through REFACTOR a04196e8c).
commit: a04196e8c
```
S1179 resolved the filed tab item in one session with every pick first try: picker option 1, rulings D1 and D2, and the PRE-RED->RED, RED->GREEN (with the NEWS, tutorial and help words) and GREEN->REFACTOR gates. Self 8/10. Plus: measured Total Offspring in the default case before the ruling question and found the larger, older defect (122 of 332 rows, since 1.0.7); checked the tutorial's parity promise and put the approach to Mark; read each RED failure's reason; full suite twice (510 files, 0 failed), check 0/0/0, lint 0, gates 12/12 on an idle machine; three mutants; the real appServer path checked with a control run. Minus: RED missed two test stand-ins that copy reportGV()'s argument list, so GREEN had to touch a test file (reported in that commit); two shell slips already in the gotchas (\s in Rscript -e, zsh not splitting an unquoted variable); the first tutorial run failed on its relative path. Predecessor S1178 8/10: its recipe and figures reproduced exactly; it measured only Living Offspring, so "no focal animals, 0 short" hid the Total Offspring shortfall.

