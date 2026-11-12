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

This file currently holds **3** receipt(s). Computed by `methodology_trim.py` on every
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

```handoff
session: S1161
date: 2026-11-12
status: pending
active_task: the CRAN page's vignettes are out of date (BACKLOG item, DECISION NEEDED; Mark's pick, picker option 1, the item S1160 named first at Mark's word): a scope question for Mark first (update the 2020 manual, vignettes/a3manual.Rmd, for 3.0.0, or move it off CRAN as methodology/ROADMAP.md Slice 4 plans; whether to check the other three vignettes), then the work his pick names. Any fix reaches CRAN's page only with the next release.
what_was_done: pending
```

```handoff
session: S1160
date: 2026-11-12
status: complete
self_score: 7
predecessor_score: 8
active_task: the NPRC outreach drafts ready to send (BACKLOG item "NPRC outreach & announcement plan", DECISION NEEDED; Mark's pick, picker option 1, Claude's recommendation). DONE: both emails in docs/planning/nprc-outreach-announcement-plan.md are brought to the published 3.0.0 and ask each center whether it uses the package; Mark sent the first one (A2, to Texas Biomed) on 2026-11-12, logged in the plan's send log. The BACKLOG item stays open (DECISION NEEDED): the Working Group email (A) is unreviewed and the contacts are re-checked at send time.
what_was_done: Claim 00afed711. Measured before the scope question: CRAN's page lists 3.0.0, Published 2026-11-01 (tarball Date/Publication 2026-11-01 23:40:02 UTC); the CRAN tarball's NEWS.md is identical to tag v3.0.0's; every 3.0.0 feature the drafts name is in it; 14 speciesGestation rows at the tag; 6 of 6 plan links return 200; the live news page opens on an empty "3.0.0.9000 (development version)" heading (_pkgdown.yml has no development: mode). Mark's scope pick "Text ready; contacts at send" (Claude's recommendation). 45e0d8bfe: Appendix A "which CRAN published on 1 November 2026" (was "was accepted onto CRAN on [date]"); both release-notes links to #nprcgenekeepr-300-20261030; a package-use question in A and A2 (what the center uses it for, and whether Mark may mention it in a journal article; journal-papers-scoping.md section 5); banner, Status, Sessions, section 2, section 7 Phase 0, section 8 item 6, section 9. Both emails shown to Mark in full; Mark asked for them without the quote bars and what "[new today]" meant, and got plain text. Mark then reported he had sent the A2 email, with his own opening paragraph (a former colleague; an offer to help set up LabKey authentication), to Francisco Daniel Nicolalde, Director of Computational Research Services, Texas Biomed. Mark's pick "Log it with his name": cd31f2f20 adds the section 7 send log, Nicolalde in the section 6 Southwest list (owner-sourced, no email recorded), banner/Status/Phase 2/Phase 4/section 9 notes and the BACKLOG item's new wording. DONE record 00e627434 (CHANGELOG DONE entry, Learning 1125).
next_steps: FIRST (Mark after close-out: "I want to plan to correct this in the next session"): the BACKLOG item "The CRAN page's vignettes are out of date" (DECISION NEEDED: update the 2020 manual for 3.0.0 or move it off CRAN per methodology/ROADMAP.md Slice 4; whether to check the other three vignettes; any fix reaches CRAN only with the next release). Other picks for Mark: outreach follow-up (DECISION NEEDED: Mark reviews the Working Group email, Appendix A, and chooses its recipient per section 8 item 1, support@nhprc.org or a named chair; the contact re-check is owed at send time; a session helps only with a specific follow-up or the re-check); journal papers (BLOCKED on use evidence; the emails now ask, so watch for replies); larger-colony build cost (BLOCKED on a studbook above 3,694 rows); BACKLOG.md compression (READY, Effort L, recurring; 102 lines). If Texas Biomed replies about LabKey authentication, the "Act on the LabKey integration research recommendations" item's live-server blocker may lift (Mark delayed the LabKey items at S1031; ask before reopening). Local commits are unpushed (332 at Phase 0, plus this session's five).
key_files: docs/planning/nprc-outreach-announcement-plan.md:3 (status banner), :293 (Nicolalde, Southwest list), :386 (send log), :460 (Appendix A), :472 (CRAN date), :512 (3.0.0 notes link), :517 (A's use question), :526 (Appendix A2), :557 (A2's use question); BACKLOG.md:75 (outreach item); docs/planning/journal-papers-scoping.md:85 (section 5, evidence of use); tests/testthat/test_originFundingWording.R:166 (the only test that reads the plan: three funding sentences pinned).
gotchas: The plan is in the public repository: the send log names the recipient (Mark's pick) but never copies Mark's own added wording. Mark's sent email signs "R. Mark Sharp, Ph.D." with no affiliation line, so the [affiliation / contact info] placeholder is still undecided for A. The live news page opens on the 3.0.0.9000 heading, empty until the commits are pushed and then listing post-3.0.0 work; the anchor link avoids both. Show any draft email to Mark as plain paste-ready text, with the changes listed after (memory show-draft-emails-as-plain-text). The contact list is still as of 2026-07-28, and Jon Hennebold's two spellings are unresolved.
runtime_smoke: No runtime change, so no app run: every file this session changed is .Rbuildignore'd (docs/, BACKLOG*.md, PROJECT_LEARNINGS*.md, methodology/). Gates: quality_ratchet: 12 pass, 0 fail, 0 unmeasured (S1154's run cited, results 6d752f82abdf); no file changed since it is read by a timing gate, and nothing changed since S1159's by-hand tarball (3,527,522 B at 4283e3502) is in the build; by hand: changelog entry limit 0 over (125 covered). Readers: test_originFundingWording.R 17 blocks; plan and BACKLOG readers 31 blocks; ledger readers 43 blocks; all 0 failed.
changelog_ref: 00e627434
commit: 00e627434
```

Mark's picks went as recommended, each first try (option 1; scope "Text ready; contacts at send"; send log "Log it with his name"); one question, how to record the emails' sign-off, came back as "clarify" and was answered by the send. Self 7: + CRAN's own tarball checked against the tag, links and counts measured before any option text; minus the emails first shown as blockquotes with inline markers (Mark asked for plain text), and a sign-off question asked before allowing that Mark might already have sent one.

```handoff
session: S1159
date: 2026-11-12
status: complete
self_score: 8
predecessor_score: 9
active_task: the Diagram legend fills sex symbols that should be open (BACKLOG item, READY, Effort M; found S1158 by Mark; Mark's pick, picker option 1, Claude's recommendation). DONE: the legend draws its five sex symbols open (white) and every row with vis.js's blue outline, as the diagram draws animals. Strict TDD; Mark's scope picks (the Affected outline too; retake the five guide pictures now) and the PRE-RED, RED->GREEN and GREEN->REFACTOR gates, each first try, option 1 Claude's recommendation; the NEWS text approved as drafted.
what_was_done: Claim e8457b0d9. Measured before asking: vis.js's parseColor (vis-network.min.js in visNetwork 2.1.4) turns one hex string into a fill plus an outline 20% darker, a named colour into an outline equal to the fill; visNetwork's legend nests dotted columns (visNetworkdataframeToD3) and skips NA cells. In Chrome (chromote on a saved widget) the legend drew the sex rows #97C2FC/#2B7CE9 and Affected #CC79A7/#a3507e, the diagram #FFFFFF/#2B7CE9 and #CC79A7/#2B7CE9; a scratch copy of the widget with a fill-only color.background column drew the diagram's values exactly. Five of six capture-script pictures show the legend (diagram_colony_overview.png has none); no caption or alt text describes the fill. RED 392dd347e: test_drawPedigreeDiagram.R's three colour checks require color.background (.legendFill(): .affectedColor(FALSE) x5, condition colours, NA) and no color or color.border column; the browser legend test reads Female's and Affected's drawn fill and outline against an animal's; unit 2 blocks/6 expectations fail, browser 2 fail, all on colours. GREEN a85311021: R/drawPedigreeDiagram.R color -> color.background; NEWS.Rmd/NEWS.md fix line. Pictures 025b9a1fc: pedigree-diagram-screenshots.R into scratch (25/25, 86 s), each read, two opened for Mark, five copied (147-214 B smaller each; the overview byte-identical, not copied). REFACTOR 4283e3502: the legend built from sexRows, conditionRows, deceasedRow; widget JSON, legend and height identical before/after for 8 cases. DONE record f12810715: CHANGELOG entry (577 B), BACKLOG item removed, Learning 1124. Close-out: the pedkindraw drift duty: its copy of R/drawPedigreeDiagram.R still has the old legend, so a "Not yet mirrored (S1159)" line went into the pedkindraw BACKLOG item.
next_steps: Picks for Mark: NPRC outreach (DECISION NEEDED, Mark reviews the drafts in docs/planning/nprc-outreach-announcement-plan.md appendices A and A2 and picks the send time); journal papers (BLOCKED on whether any center uses the package; docs/planning/journal-papers-scoping.md section 5); larger-colony build cost (BLOCKED on a studbook above 3,694 rows); BACKLOG.md compression (READY, Effort L, recurring, last pass S1108; the file is 102 lines). The legend fix reaches pedkindraw through its own Phase 9 item (that repository's methodology/BACKLOG.md), not here. Local commits are unpushed (325 at Phase 0, plus this session's seven).
key_files: R/drawPedigreeDiagram.R:101 (sexRows), :114 (conditionRows), :128 (deceasedRow), :132 (legendNodes), :169 (addNodes); tests/testthat/test_drawPedigreeDiagram.R:33 (.legendFill), :96, :126, :135 (colour checks); tests/testthat/test-e2e-pedigree-module.R:828 (drawn colours); NEWS.Rmd:25 (fix line); BACKLOG.md:51 (pedkindraw not-yet-mirrored line); R/deceasedSlash.R:84 (the Deceased picture's own white fill and #2B7CE9 outline); vignettes/articles/pedigree-diagram-screenshots.R (the five pictures).
gotchas: On a data frame, $color partially matches color.background: test a column's absence with [["color"]]. A single vis.js colour string also sets a darker outline; set color.background only to keep the default #2B7CE9. The R-side widget data cannot show the drawn outline; read HTMLWidgets.find(sel).legend.body.nodes[*].options.color in Chrome. testthat::test_file(desc = "...") runs one browser block (26 s with NPRC_RUN_E2E=true); its as.data.frame() reported 3 rows for one block, so cite expectations (51). vis.js's default blue #2B7CE9 is written 4 times in 3 files (R/deceasedSlash.R:84, R/affectedConditions.R:130, R/makePedigreeDiagramData.R:2191, :2663); Mark took the narrower REFACTOR, so they stay. GNU stat is first on PATH here: use wc -c for file sizes.
runtime_smoke: Real app (load_all(), shinytest2, Chrome): the capture script's five Diagram pictures show the legend's sex symbols open white with the blue outline and the Affected hexagon pink with the blue outline, no error banner; two opened for Mark. The browser legend test read the drawn colours: an animal #FFFFFF #2B7CE9, Female the same, Affected #CC79A7 #2B7CE9 (51 expectations, 0 failed, after GREEN and after REFACTOR). Full suite 504 files, 4,659 blocks, 0 failed, 0 errors after GREEN and after REFACTOR; devtools::check() 0/0/0 at GREEN (8.5 min; REFACTOR output byte-identical). quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6d752f82abdf · manifest d26a8cecc699 (S1154's run at ce7c6001f, cited: R/drawPedigreeDiagram.R is called by no timing gate, the diagram scenario times makePedigreeMatingLayout() only; per Mark's S1150 ruling not re-run); by hand at 4283e3502 with the gate's steps in a fixed scratch folder: tarball_size_clean_export 3,527,522 B (limit 5,000,000); changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: f12810715
commit: f12810715
```

All picks went Mark's way first try; Mark added nothing beyond the picks. Self 8: + the outline mechanism read from the shipped vis.js source and measured in Chrome before any test; the scratch-copy fix proved the approach before RED; REFACTOR proved by identical serialized output; every retaken picture read before copying. - the pedkindraw drift duty in BACKLOG.md was found only at close-out, after the fix was committed.

```handoff
session: S1158
date: 2026-11-12
status: complete
self_score: 7
predecessor_score: 8
active_task: the vignettes/a2interactive.Rmd checklist pass for the colony overview (not a BACKLOG item; S1157's next_steps named it; Mark's pick, picker option 1, Claude's recommendation). DONE: the tutorial demonstrates makeColonyOverview(), drawColonyOverview() and getMaternalLinePedigree(), the three exports added since the last pass (S1087). Strict TDD; Mark's scope pick (all three, two pictures) and the PRE-RED, RED->GREEN and GREEN->REFACTOR gates, each first try, option 1 Claude's recommendation; the text approved unchanged.
what_was_done: Claim 50506369e. Measured before asking: 239 exports, 179 never called in the script, but the checklist's scope is what came since the S1087 pass (0e65b544e): git diff of NAMESPACE gave the three exports; a formals diff of R/ at both commits found only kinship()'s fatherId/motherId, the S1135 rename the script passes by position. examplePedigree and the tutorial's breederPed (qcStudbook of ExamplePedigree.csv) give identical overviews: 28 drawn lines, 115 links, 270 smaller lines holding 294 animals; the smallest drawn line TH7HTY has 11 animals, 21 rows with its sires; the chunks run in 0.28 s with no warning or message; the two widgets carry 22,520 and 15,659 B of data. RED 4375e2715: test_inventoryTutorialSections.R gains a seventh place "### Colonies Too Large to Draw" (names, chunks colony-overview, colony-overview-draw, colony-overview-line), checks that its objects equal direct calls and that the draw chunks call the package's functions, and a guard that examplePedigree has the CSV's 3,694 animals, sires and dams and more than the tab's 750; 15 blocks, 8 failing with 24 expectations, all on the missing section. Text drafted to scratch, quoted in full in the RED->GREEN question, approved as written. GREEN d304797db: the section at vignettes/a2interactive.Rmd:672-728, byte-identical to the draft, every count inline R; five words added to inst/WORDLIST. Full suite 504 files, 4,659 blocks, 0 failed, 0 errors; devtools::check() 0/0/0; lint 0 on the tutorial and test. Built tarball's rendered tutorial opened for Mark; element pictures of both widgets read. Mark then reported that the legend fills the sex symbols that should be open; Claude traced it (R/drawPedigreeDiagram.R:142, color NA; nodes white via .affectedColor() since S552/S569; three tests pin the NAs; 3.0.0 shipped it) and asked; Mark: next session. REFACTOR 33d1dccca: the test uses the package's internal blankToNa() instead of a local copy (15 blocks, 250 expectations, 0 failed). DONE record b3c6e970f: CHANGELOG.md DONE entry (764 B), the BACKLOG item for the legend fill (READY, Effort M), Learning 1123. Close-out: S1157 folded into the S947-S1157 block; the S911-S946 narrative condensed to two lines after checking all 36 sessions have ledger entries (notes 43,359 B).
next_steps: Picks for Mark: the Diagram legend fill (BACKLOG item, READY, Effort M; Mark said next session): give the five sex rows of drawPedigreeDiagram()'s legend the diagram's own open (white) fill, change the three pinned expectations in test_drawPedigreeDiagram.R (lines 81, 110, 119) under strict TDD, add a NEWS fix line under the Pedigree Diagram tab, and count which guide screenshots under vignettes/articles/shiny_app_use/ show the legend before offering to retake them. Then outreach (DECISION NEEDED, Mark's review of the drafts), papers (BLOCKED on use evidence) and larger-colony cost (BLOCKED on a bigger studbook). The local commits are unpushed (319 at Phase 0, plus this session's six).
key_files: vignettes/a2interactive.Rmd:672-728 (the new section; diagrams at :487, :551, :722); tests/testthat/test_inventoryTutorialSections.R:66-82 (S1158 header note), places$colonyOverview, and the three new test_that blocks after the kinship-matrix check; inst/WORDLIST (last five lines); R/drawPedigreeDiagram.R:125-152 (visLegend addNodes, color at :142); R/makePedigreeDiagramData.R:179 (.affectedColor()); tests/testthat/test_drawPedigreeDiagram.R:78-84, :110, :119 (pinned legend colors); BACKLOG.md:8-20 (the legend item).
gotchas: Run pkgbuild::build() (and any Rscript that needs the package's dependencies) from the project root with absolute scratch paths: from the scratchpad, renv is off and the build fails on quadprog. Cite the tarball gate's own method (git archive HEAD, 3,526,734 B at 33d1dccca); a git ls-files tar of the working tree built 3,530,344 B. chromote's screenshot(selector=) on the tall tutorial returns the page top; use Page$captureScreenshot() with a clip at the element's page coordinates and captureBeyondViewport = TRUE. The legend's last label "Same animal, again" is clipped at the tutorial's 672 px width in every diagram, the existing ones too (not filed; Mark has not ruled on it). A vis.js color given as one string may also set the border (unverified), so the legend fix may need background and border set apart. Take cited line numbers from grep -n: Claude told Mark .affectedColor() was at 181 (it is 179).
runtime_smoke: The deliverable is documentation; no R/ code changed. The tutorial was built into the package tarball with renv on (pkgbuild::build(), 30 s) and its rendered HTML read: the section's text with the computed numbers as approved, two visNetwork widgets (overview 800 px, line diagram 500 px), element pictures of both checked; the page was opened in Mark's browser at #colonies-too-large-to-draw. devtools::check() 0/0/0 (8.4 min, it renders the tutorial again); full suite 504 files, 4,659 blocks, 0 failed, 0 errors. quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6d752f82abdf · manifest d26a8cecc699 (S1154's run at ce7c6001f, cited: no R/ or tools/ file changed, so no timing gate's input; per Mark's S1150 ruling not re-run); by hand at 33d1dccca with the gate's steps in a fixed scratch folder: tarball_size_clean_export 3,526,734 B (limit 5,000,000); changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: b3c6e970f
commit: b3c6e970f
```

```handoff
session: S1157
date: 2026-11-12
status: complete
self_score: 7
predecessor_score: 8
active_task: methodology/SESSION_NOTES.md is past the Read tool's one-page limit (BACKLOG item, DECISION NEEDED; Mark's pick, picker option 1). DONE: Mark ruled option 1 of four (Claude's recommendation, first try): the archive links move to an index file and the notes' alarm drops to 45,000 B. Strict TDD, REFACTOR skipped at Mark's word. The BACKLOG item is removed.
what_was_done: Claim d21cdb393 (2026-11-11). Measured before asking: the notes were 55,450 B; a whole-file Read stopped at line 352 of 416 (45,346 B, 25,097 tokens, 1.81 B a token; the tool says PARTIAL and names the next offset); the size check never fired because it estimates 2.27 B a token; the 23 archive-link paragraphs were 10,944 B (lines 5-96); the two oldest condensed blocks the BACKLOG item named were 5,582 B, not about 10,000 B; methodology_trim.py counts only '### What Session N Did' headings as records, so a dry run at --budget-bytes 43000 would archive all the condensed history (55,450 to 11,930 B). Four options put to Mark (move the links and lower the alarm; cut S873-S1019, 11,389 B; archive all summaries; leave it); the option text said 22 links (23 by script). RED eb7354557: test_archivePointersResolve.R fails on a missing ledger instead of skipping (skip kept for a built package), allows no links in the notes, and checks that every link in methodology/archive/SESSION_NOTES-index.md opens and that the notes link to it (14 blocks, 2 failed, 12 passed). GREEN 55114d3bb: the index (title, one paragraph, the 23 paragraphs byte for byte with 46 targets re-pointed, script-asserted) and a two-line link in the notes (55,450 to 44,722 B); 14 of 14. Settings 3bf01b150 (message byte figure corrected by amend before any push): .context-budget.json notes max_bytes 65,536 to 45,000 B with its note; CLAUDE.md's context-budget sentence (+69 B, 21,250 B). DONE record 1de39d756: CHANGELOG.md DONE entry (728 B), BACKLOG.md item removed, CLOSEOUT_CHECKLISTS.md's trimmer checklist corrected, PROJECT_LEARNINGS.md Learning 1122. Close-out: S1156 folded into the S947-S1156 block, the stale 55,300 B gotcha corrected; notes 44,286 B at rest, and a whole-file Read returned all 319 lines in one page.
next_steps: No work is left on this item. Picks for Mark: outreach (DECISION NEEDED, Mark's review of the drafts; CRAN listed 3.0.0 on 2026-11-01); papers (BLOCKED on use evidence); larger-colony build cost (BLOCKED on a bigger studbook); the vignettes/a2interactive.Rmd checklist pass, not a BACKLOG item, which should demonstrate makeColonyOverview(), drawColonyOverview() and getMaternalLinePedigree(). Each close-out from now on keeps methodology/SESSION_NOTES.md under 45,000 B at rest by condensing the oldest summaries by hand (it is 44,286 B now; a claim stub adds about 400 B). The local commits are unpushed.
key_files: methodology/SESSION_NOTES.md:5-6 (the link to the index); methodology/archive/SESSION_NOTES-index.md (98 lines, the 23 links); methodology/.context-budget.json:41 (max_bytes 45000) and the note below it; CLAUDE.md:223-226 (context-budget sentence); tests/testthat/test_archivePointersResolve.R:128-180 (skipWithoutMethodology(), expectPointersOpen(minimum), the index and link checks); docs/conventions/CLOSEOUT_CHECKLISTS.md:31 (trimmer checklist, budget sentence); methodology/methodology_trim.py:553 (the notes' record rule, a synced file with the local patch).
gotchas: Do not run methodology_trim.py on SESSION_NOTES.md to shrink it: it archives the whole condensed history in one record; condense by hand. The notes' alarm (45,000 B) and the trimmer budget (65,536 B) differ on purpose now (CLAUDE.md, CLOSEOUT_CHECKLISTS.md). A later trim writes its link into the notes' header; test_archivePointersResolve.R accepts it there, and it may move to the index (targets drop 'archive/'). A whole-file Read costs about 25,000 tokens when it fits; do it once, on the final file. The tarball gate's own command (mktemp, then rm -rf "$X") is refused by the harness safety check; run it in a fixed scratchpad folder with no removal. Counts in option text: take them from a script, not from line numbers by eye.
runtime_smoke: No package code changed: one test file, ledger and settings files, CLAUDE.md and a checklist. Checked where they run: context_budget.py reads the notes 44,286 B of 45,000, all files ok; a whole-file Read of the notes returned all 319 lines in one page; test_archivePointersResolve.R 14 of 14 and the other readers (test_contextBudgetLedgers.R, test_handoffsReceiptPlacement.R, test_docsAuditLooseEnds.R, test_docsAuditSixRulings.R, test_originFundingWording.R, test_workflowPathsIgnore.R) 0 failed; lint 0 on the test file. Not run: devtools::check() and the full suite (the changed test skips in a built package, as before; no R/ file changed). quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6d752f82abdf · manifest d26a8cecc699 (S1154's run at ce7c6001f, cited: this session changed no R/ or tools/ file, so no timing gate's input; per Mark's S1150 ruling not re-run); by hand at 3bf01b150: tarball_size_clean_export 3,516,945 B (limit 5,000,000); changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: 1de39d756
commit: 1de39d756
```

```handoff
session: S1156
date: 2026-11-11
status: complete
self_score: 8
predecessor_score: 9
active_task: #138 build slice 4, the guide and help pages for the colony overview (BACKLOG item, READY; Mark's pick, picker option 1, Claude's recommendation). DONE, documentation only (design D7). #138 is closed and its BACKLOG block removed; no #138 work is left. One new BACKLOG item: methodology/SESSION_NOTES.md past the Read tool's one-page limit (DECISION NEEDED, Mark).
what_was_done: Claim e9970707d. Read the three places and the article, the overview code (R/modPedigree.R:582-851) and the hover text (R/drawColonyOverview.R:54-66), and measured every number the drafts cite on examplePedigree (3,694 rows; 28 drawn lines, 9 with no living animal, 115 links; smaller lines 294/270/255; VF5TA6 49 animals, 96 drawn). Added section 6 to vignettes/articles/pedigree-diagram-screenshots.R (the example colony via makeExamplePedigreeFile() as the guide script does, a 2,600 px window, an element picture of #pedigree-pedigreeDiagramUI; new_app() gains a height argument), ran it into scratch (25/25 steps) and opened the picture for Mark. Showed Mark all five texts in prose: the three places (narrowing kept as the second route, since the app's own message still says it), the article section "Colonies too large to draw", and "Everything this tab renders" made "Every diagram this tab draws". Mark: "No changes". Put them in; 28 reader test files, 285 blocks: test_captureHarness.R failed one block (a bare wait_for_element(); the scripts must use if (!wait_for_element(...))), fixed, then 71 blocks 0 failed; the capture re-run gave a byte-identical picture. Rendered both articles (quarto 1.7.33) and a3manual.Rmd from scratch copies with a scratch install on R_LIBS, exit 0; docs commit 0f925b725. Mark read the rendered section: "Reads fine, go on". devtools::check() 0/0/0 (tests 409 s, vignettes rebuilt). Closed #138 with gh (reason completed; comment cites the DONE entry). DONE record 54d5bd8d3: CHANGELOG entry, BACKLOG block removed plus the new notes-limit item, design doc status line, Learning 1121.
next_steps: #138 is finished. Picks for Mark: the SESSION_NOTES.md size decision (BACKLOG, DECISION NEEDED: lower the 65,536 B ceiling and trimmer budget to about 45,000 B, or cut the older condensed blocks "Sessions 873-910" and "911-946" by about 10,000 B; either is one short session); outreach (DECISION NEEDED, Mark's review of the drafts); papers (BLOCKED on use evidence); larger-colony build cost (BLOCKED on a bigger studbook). The vignettes/a2interactive.Rmd checklist pass, whenever it runs, should demonstrate makeColonyOverview(), drawColonyOverview() and getMaternalLinePedigree(). The local commits are unpushed; they ride with the next push.
key_files: vignettes/articles/pedigree-diagram.qmd:42 (the limit paragraph), :313 (Colonies too large to draw), :341 (Every diagram this tab draws); vignettes/articles/colony-manager-guide.qmd:413; vignettes/manual_components/_pedigree_browser.Rmd:67; vignettes/articles/pedigree-diagram-screenshots.R:72 (new_app height), :236 (section 6); vignettes/articles/shiny_app_use/diagram_colony_overview.png; tests/testthat/test_captureHarness.R:430 (the wait_for_element rule); BACKLOG.md:70 (the notes-limit item); docs/planning/colony-overview-design.md:3 (status).
gotchas: The Read tool cuts methodology/SESSION_NOTES.md at about 45,350 B (25,000 tokens; measured S1156 as lines 1-349 = 45,352 B), not the 55,300 B older notes give, so at Phase 0 read it in two pages (offset 350) until Mark rules on the BACKLOG item. Capture scripts: every wait_for_element()/wait_for_module_ready() call must read if (!wait_for_element(...)) or test_captureHarness.R fails. Running pedigree-diagram-screenshots.R retakes all six pictures; point NPRC_SHOT_DIR at scratch and copy only the one you mean to change. macOS open refuses a path with #anchor; use a file:// URL. The rendered copies under the scratchpad die with it.
runtime_smoke: Docs only, no package code; the docs were checked where they run. Real app (load_all(), shinytest2, Chrome): the example colony's Diagram tab showed the plain 3,694-animal message, key line, 28 circles (9 gray), Export button and the 294/270/255 note; the picture was taken from it twice, byte-identical. Both articles rendered with quarto and a3manual.Rmd with rmarkdown (scratch install on R_LIBS), exit 0, new text and picture present; Mark read the rendered section. devtools::check() at 0f925b725: 0 errors, 0 warnings, 0 notes; tests passed (409 s). quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6d752f82abdf · manifest d26a8cecc699 (S1154's run at ce7c6001f, cited: this session changed no file the ten timing gates run, only vignettes and docs; not re-run, per Mark's S1150 ruling); by hand at 0f925b725: tarball_size_clean_export 3,516,884 B (limit 5,000,000); changelog_entries_over_limit 0 after the DONE entry.
changelog_ref: 54d5bd8d3
commit: 54d5bd8d3
```

S1156 built #138's slice 4 and closed #138. Mark answered three questions (the picker, the five texts, the rendered section), each first try with Claude's recommendation. Self 8/10: + every number in the drafts was measured before they were shown, the texts and picture went in unchanged, the renders ran from scratch copies with nothing left in the tree, and the full check passed; - the first version of the capture step used a bare wait_for_element(), which a capture-harness test refuses, costing one 3-minute re-run. Predecessor S1155 9/10: its next_steps named the three places with line numbers and the whole check order; it missed how to load the example colony in the capture script, and its "under the Read limit" was wrong (this session's Read stopped at line 349 of 410).

```handoff
session: S1155
date: 2026-11-11
status: complete
self_score: 8
predecessor_score: 9
active_task: #138 build slice 3, the colony overview on the Diagram tab (BACKLOG item, READY; Mark's pick, picker option 1, Claude's recommendation). DONE under strict TDD. The BACKLOG item stays open, READY, picking up at slice 4 (one slice left); #138 stays open until slice 4.
what_was_done: Claim c491eec62. Measured every number in the draft sentences on the example colony before asking (294, 270, 255; VE6WXY 226 and 422: all matched). Found the draft no-line note's second sentence repeated the plain limit message word for word (R/modPedigree.R:592-593); Mark approved the four sentences with it cut (D10), then "gray" (the package's spelling) together with the PRE-RED gate. Prototyped a hand-built 420-animal colony (first version had a sire cycle, caught by findGeneration's warning) and timed a 403-row line (0.25 s Direct). RED 1ed1402e9: tests/testthat/test_modPedigree_colonyOverview.R, 24 blocks, 23 failing on the missing overview, 1 guard passing; a first run errored two blocks on an unset clearFocalAnimals input (test-side, fixed before commit); existing test_modPedigree*.R 149 blocks pass. GREEN ec642f9d0: R/modPedigree.R (chosenLine, colonyOverview, the priority-1 id-set observer, diagramData, the tab's two blocks, output$colonyOverview with {priority: 'event'}, click and Back observers), modPedigreeUI help sentence (Mark's pick at the gate), slowTestFiles.txt names the new file (5.4 s). Real app in Chrome (scratch install): pictures opened for Mark, "Reads fine, go on". NEWS da0067b63 (Mark approved Claude's sentence replacing "Script only."). REFACTOR b3b4884b4 (four identical test readers into tests/testthat/helper-diagramTab.R) and d5b884750 (.clickToInput() builds both click strings). Docs 4fa6590fe: design status, D10, section 5.5's Built S1155 note; BACKLOG item at slice 4.
next_steps: Build slice 4 (docs/planning/colony-overview-design.md section 6, Slice 4; Mark's D7). It is documentation, not TDD code: rewrite the three places that send a user to "narrow the focal-animal selection" so they describe the overview (vignettes/articles/colony-manager-guide.qmd:415, vignettes/articles/pedigree-diagram.qmd:44, vignettes/manual_components/_pedigree_browser.Rmd:67); add a short Pedigree Diagram article section with one picture made by vignettes/articles/pedigree-diagram-screenshots.R; check the NEWS bullet still describes the tab (it does since S1155: "When a pedigree is too large to draw, the Diagram tab shows this overview..."). Mark writes or approves each sentence (show one per place, quoted inside the question text). Render the changed articles with quarto; test_wordlist_coverage.R after the last text commit; devtools::check(). Then remove the BACKLOG block, add the CHANGELOG entry and close #138 citing it (GitHub issue close-out checklist). The a2interactive.Rmd demonstration of the three exported functions waits for that checklist's dedicated pass. Other picks: outreach (Mark's review), papers (BLOCKED), larger-colony cost (BLOCKED).
key_files: R/modPedigree.R:517 (.clickToInput), :582 (chosenLine), :585 (colonyOverview), :595 (id-set observer), :606 (diagramData), :618 (.chosenLineHeading), :634 (.colonyOverviewBlock), :670 (pedigreeDiagramUI), :833 (output$colonyOverview), :844 (click observer), :851 (Back); tests/testthat/test_modPedigree_colonyOverview.R:31 (colonyOfLines fixture), :58 (oneLineColony), :74 (withColonyTab); tests/testthat/helper-diagramTab.R (limitMessage, styleButtons, directOfferMessage, plainLimitMessage); docs/planning/colony-overview-design.md section 5.5 (Built S1155) and section 6 (Slice 4); BACKLOG.md:70 (the item).
gotchas: A click input that can legitimately repeat the same value needs {priority: 'event'} or the browser drops the repeat; testServer() cannot see it. Design section 6's app recipe (R_LIBS plus RENV_CONFIG_AUTOLOADER_ENABLED=false) fails: shinytest2 load_all()s an app folder with a DESCRIPTION above it and the user library lacks quadprog; copy inst/shinytest/app.R to a scratch folder, keep renv on, put the scratch library first with .libPaths(), and stop unless find.package() is the scratch copy (the existing vignettes/articles/pedigree-diagram-screenshots.R runs with load_all() in renv and does not hit this). Element pictures after scrollIntoView() are offset; use a tall viewport (2,600 px). In testServer() set clearFocalAnimals = FALSE or Update Focal Animals errors. makeColonyOverview() stops on a dam loop, but the app's QC does not let one through (measured S1155 on a three-animal loop: qcStudbook() stops on the low parent age, and without a birth column it stops on the missing field), so the tab has no loop case to show.
runtime_smoke: Real app (scratch install, example colony, Chrome via shinytest2): overview below the plain 3,694-animal message with the note "294 animals in 270 smaller maternal lines..."; hover on VF5TA6 showed its tooltip and faded unlinked lines; a click drew "Maternal line of VF5TA6: 49 animals and the sires of their young (96 animals in all)." and the diagram; Back restored the overview; a second click on VF5TA6 drew it again; the focal box stayed empty. Clean regression read after GREEN and after REFACTOR: 504 files, 4,654 blocks, 0 failed, 0 errors, 226 skipped (8.9 and 8.7 min). devtools::check() after GREEN and after REFACTOR: 0 errors, 0 warnings, 0 notes each. quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6d752f82abdf · manifest d26a8cecc699 (S1154's run at ce7c6001f, cited: no file the ten timing gates run changed, only R/modPedigree.R, which none calls; not re-run, per Mark's S1150 ruling); tarball_size_clean_export measured by hand at 4fa6590fe: 3,516,632 B (limit 5,000,000); changelog_entries_over_limit by hand after the DONE entry: 0.
changelog_ref: d5b884750
commit: 4fa6590fe
```

S1155 built #138's slice 3 under strict TDD. Mark answered six questions (the sentences, the spelling with the RED gate, the GREEN gate, the pictures with the NEWS sentence, the REFACTOR gate), each Claude's recommendation, first try. Self 8/10: + every number in the draft sentences was measured before asking, and the repeated no-line sentence was found and cut; the browser's drop of a repeated click value was found before GREEN and checked live; RED failure messages were read and a test-side error fixed before the commit; suite and check ran after GREEN and after REFACTOR. - the first wording question missed "grey", though the condensed gotchas read at Phase 0 said the package spells "gray"; the first fixture had a sire cycle; the app check needed two re-runs (the recipe, then the scrolled pictures); the RED gate said about 22 tests and there were 24. Predecessor S1154 9/10: its next_steps named the sentence question, the eight visNetwork sites and the data source, and its 400-animal Rectilinear gotcha shaped the big-line test. Missing: the design's app recipe does not run as written. Wrong: none found.

```handoff
session: S1154
date: 2026-11-11
status: complete
self_score: 8
predecessor_score: 9
active_task: #138 build slice 2, getMaternalLinePedigree() exported for scripts (BACKLOG item, READY; Mark's pick, picker option 1, Claude's recommendation). DONE under strict TDD. The BACKLOG item stays open, READY, picking up at slice 3 (two slices left); #138 stays open until slice 4.
what_was_done: Claim abbea206f. Recounted design section 4's drawing sizes from the raw files before the scope question (all matched: largest VXTG4H 423 and LY72I0 473, next VE6WXY 422 and 03GU1U 456, median 68 and 70, 2 over 400, 0 over 750). Mark's D6 at the scope question (a third exported function). Laid out and drew all 56 lines before RED: Direct 5.9 s in all, slowest 0.61 s, no warning (one run, 76% idle); Rectilinear warns of 16 to 37 edge collisions on the four over 400. RED f8cd56fde: tests/testthat/test_getMaternalLinePedigree.R (16 blocks) and 4 blocks in test_colonyOverviewColonies.R; all 20 failed on the missing function (messages checked). GREEN 082c93c21 (RED's G1 expected value typed logical, corrected to NA_character_, disclosed) and b0c7b0b71 (R/getMaternalLinePedigree.R, man page, NAMESPACE, _pkgdown.yml, .foundingDamRow() taking the caller's name). Picture of the largest line (fitted and zoomed at VXTG4H) opened for Mark: "Reads fine, go on". NEWS 02092ca2f (Mark approved Claude's sentence, first try). REFACTOR 625ac7e98: .checkPedColumns() and .maternalLines() shared by both exports; record of 32 items, 30 identical, the two dam-loop errors' internal call text changed, messages identical. Docs ce7c6001f: design status, D6, section 5.4's Built S1154 note; BACKLOG item at slice 3.
next_steps: Build slice 3 under strict TDD (docs/planning/colony-overview-design.md section 5.5 and section 6, Slice 3). Start with Mark's scope question: the four proposed sentences (key line, smaller-lines note, no-drawn-line note, chosen-line heading; section 5.5), shown one per place, recommendation first, quoted inside the question text. RED: testServer() tests for every row of the section 5.5 table with a fixture holding lines of 10+ (pedigreeOfSize() has none); check the eight grepl("visNetwork", html) sites listed in section 6 at RED and point any that break at the diagram's own output id. The chosen line's rows come from getMaternalLinePedigree(pedigreeData(), line). Then the real-app click check in Chrome (design section 6, Surface), lint, the clean regression read, devtools::check(), gates. Other picks: outreach (Mark's review), papers (BLOCKED), larger-colony cost (BLOCKED).
key_files: R/getMaternalLinePedigree.R:45 (getMaternalLinePedigree); R/makeColonyOverview.R:126 (.checkPedColumns), R/makeColonyOverview.R:160 (.maternalLines), R/makeColonyOverview.R:201 (.foundingDamRow); tests/testthat/test_getMaternalLinePedigree.R:24 (the 14-row fixture); tests/testthat/test_colonyOverviewColonies.R:169 (drawing sizes), tests/testthat/test_colonyOverviewColonies.R:146 (.expectDrawsDirect); docs/planning/colony-overview-design.md:172 (Built S1154), :182 (section 5.5, slice 3's spec), :272 (Slice 3); R/modPedigree.R:579 and :592 (the limit messages slice 3 puts the overview under); BACKLOG.md:70 (the item).
gotchas: Write an expected data frame's all-NA columns as NA_character_; c(NA, NA) is logical and RED cannot show it. With Rectilinear edges the four line drawings over 400 warn of edge collisions; the tab draws only Direct over 400, so slice 3's chosen-line state for those shows the S1077 message. The diagram widget adds nodes of its own (__union_, __dup_, __bar_, __drop_). findGeneration() warns on rows whose parents are absent; makePedigreeMatingLayout() does not (it reads gen). The example colony's largest drawing is VXTG4H (423), not VE6WXY (422), though VE6WXY has the most animals. The picture scripts lived in the scratchpad (chromote, saveWidget with selfcontained = FALSE, network.focus at scale 1).
runtime_smoke: Largest line drawn in headless Chrome (chromote): fitted and zoomed pictures opened for Mark, who said reads fine, go on. The Shiny app is unchanged until slice 3, so no app run. Clean regression read after GREEN and after REFACTOR: 503 files, 4,630 blocks, 0 failed, 0 errors, 226 skipped (7.9 and 8.0 min). devtools::check() after GREEN and after REFACTOR: 0 errors, 0 warnings, 0 notes each. quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6d752f82abdf · manifest d26a8cecc699 (run at ce7c6001f, 82% idle, 52% memory free, 69 s).
changelog_ref: 625ac7e98
commit: ce7c6001f
```

S1154 built #138's slice 2 under strict TDD. Mark answered four questions (scope D6, the picture, the NEWS sentence, and three phase gates), each Claude's recommendation, first try. Self 8/10: + every size was recounted from the raw data before the scope question and the drawing was tried in both edge styles before RED, so RED pinned Direct for the four largest; RED failure messages were checked; the refactor was proved by a 32-item record. - RED's G1 expected rows typed `dam` logical, found only at GREEN and corrected in its own commit; the REFACTOR gate option promised unchanged calls, and two internal call texts changed (said in the commit). Predecessor S1153 9/10: its next_steps named the scope question, every size and the picture, and all reproduced; its gotchas (spelling after document(), edit once Rcmd check runs, 5-file commits) were each used. Missing: the Rectilinear warnings over 400. Wrong: BACKLOG.md:83, moved to :70 by pedkindraw S4 after it was written.

```handoff
session: S1153
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 9
active_task: #138 build slice 1, makeColonyOverview() and drawColonyOverview() exported for scripts (BACKLOG item, READY; Mark's pick, picker option 1, Claude's recommendation). DONE under strict TDD. The BACKLOG item stays open, READY, picking up at slice 2 (three slices left); #138 stays open until slice 4.
what_was_done: Claim 974aa7046. Recounted every design section 4 figure from the raw files by the section 5.1 definitions before RED (all matched; also 617 and 771 young across drawn lines, largest lines VE6WXY 226 and LY72I0 255). Mark's D9 at PRE-RED (hover "Click to draw this line" only with onClick). RED 0a567d619: tests/testthat/test_makeColonyOverview.R (18 blocks), test_colonyOverviewColonies.R (2), test_drawColonyOverview.R (22); all 42 failed on the missing functions (messages checked). GREEN 40e9b52ed (R/makeColonyOverview.R, R/drawColonyOverview.R, two man pages, NAMESPACE) and 23c82bb27 (_pkgdown.yml, slowTestFiles.txt names the colony file, 0.51 s): 42 pass first run. Chrome pictures of both colonies: labels measured 8 px at font 14, 10 px at font 18 with ring spacing from the widest label and 800 px height; opened for Mark ("go on"). Timing, idle machine, median of 3, jmac: make 0.003 s, draw 0.002 s. Spelling: "grey" in help failed test_wordlist_coverage.R, fixed to "gray". NEWS 0afdba2f5 (Mark approved Claude's draft). REFACTOR 471589138: .checkOnClick() shared by drawPedigreeDiagram() and drawColonyOverview(), errors and calls identical before and after. Close-out: design doc D9 and the constants (section 5.3), BACKLOG item at slice 2, Learning 1118.
next_steps: Build slice 2 under strict TDD (docs/planning/colony-overview-design.md section 6, Slice 2; spec section 5.4). Start with Mark's scope question: getMaternalLinePedigree(ped, line) as a third exported function (D6, Claude's recommendation for script parity, the S1030 ruling) or carried by the overview. RED pins a hand-built pedigree's rows, NA parents and kept columns, both colonies' sizes (largest 423 and 473, median 68 and 70, 2 over 400, 0 over 750), and that the two largest lines of each colony go through makePedigreeMatingLayout() and drawPedigreeDiagram() without error or warning; time the layout of all 56 lines once and list the test file in slowTestFiles.txt if slow. Then _pkgdown.yml, extend the slice 1 NEWS entry to name it, lint, the clean regression read, devtools::check(), gates. A picture of the largest line, opened for Mark. Other picks: pedkindraw 5a (Mark, in /Users/rmsharp/Development/pedkindraw, prompt in S1150's receipt), outreach (Mark's review), papers (BLOCKED).
key_files: R/makeColonyOverview.R:64 (makeColonyOverview), R/makeColonyOverview.R:151 (.foundingDamRow, the loop stop); R/drawColonyOverview.R:42 (drawColonyOverview), R/drawColonyOverview.R:146 (.overviewFontSize), R/drawColonyOverview.R:161 (.overviewPositions); R/drawPedigreeDiagram.R:286 (.checkOnClick); tests/testthat/test_makeColonyOverview.R:27 (the 19-row fixture); tests/testthat/test_colonyOverviewColonies.R:64 (colony counts); tests/testthat/test_drawColonyOverview.R:19 (.handOverview); docs/planning/colony-overview-design.md:22 (D9), :151 (the slice 1 constants), :161 (section 5.4, slice 2's spec); BACKLOG.md:83 (the item).
gotchas: Measure a widget's fitted label size with HTMLWidgets.find('.visNetwork').network.getScale() times the font size (18), never by eye. The package spells "gray": run test_wordlist_coverage.R right after devtools::document(), before the 8-minute suite. devtools::check() builds a tarball first: edit tracked files only once an Rcmd check process runs. A two-export GREEN is 7 files: commit in parts of 5. test_colonyOverviewColonies.R is in slowTestFiles.txt, so a CRAN check skips it; the two hand-built files call both exports there. The picture script lived in the scratchpad; design section 5.3 holds the constants. The gate run waited 1400 s for 80% idle (mediaanalysisd at 157% CPU).
runtime_smoke: Both colonies' overviews saved with htmlwidgets::saveWidget() and drawn in headless Chrome (chromote): 28 circles each, no overlaps, labels 10 px measured; pictures opened for Mark, who said go on. The Shiny app is unchanged until slice 3, so no app run. Clean regression read after REFACTOR: 502 files, 4,610 blocks, 0 failed, 0 errors, 226 skipped (7.8 min). devtools::check() after GREEN and after REFACTOR: 0 errors, 0 warnings, 0 notes each. quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 6ecd10899df4 · manifest d26a8cecc699 (run at 471589138, 85% idle).
changelog_ref: 471589138
```

S1153 built #138's slice 1 under strict TDD. Mark answered six questions (scope D9, three phase gates, the pictures, the NEWS draft), each Claude's recommendation, first try. Self 8/10: + every pinned count was recounted from the raw data before RED; each RED failure message was checked; the label size was measured (8 px) and raised to 10 px before Mark saw the pictures; the refactor was proved identical by a before/after record. - "grey" in the help page surfaced only in the 8-minute suite; GREEN reached 7 files before its first commit (split into two); three status nudges early on. Predecessor S1152 9/10: next_steps gave both signatures, the counts and the picture step, and every count reproduced; it did not mention the CRAN skip list or that GREEN would exceed the 5-file cap.

```handoff
session: S1152
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 9
active_task: #138 design, the colony overview (BACKLOG item, READY; Mark's pick, picker option 1, Claude's recommendation). DONE: Mark ruled D1-D4, each Claude's recommendation, first try. The BACKLOG item stays open, READY, picking up at build slice 1 (Effort M per slice, four slices). #138 stays open until slice 4.
what_was_done: Claim e96085bd4. Research: methodology/workstreams/DESIGN_WORKSTREAM.md; R/modPedigree.R read whole (caps 454/466, messages 565-597, diagramLayout 715-738, click 769-779, population 371-375 via R/setPopulation.R); drawPedigreeDiagram(); isLivingAnimal(); the docs naming the limit; the tests reading the limit message. Measured on both colonies (scratch scripts from the scoping doc's definitions): 28 lines of 10+ each; 115/126 linked pairs, 42/54 with 5+ young, 21/28 with 10+ (16 of 28 lines then look unlinked); 8 lines linked to none (all grey); line plus sires largest 423/473, median 68/70, 2 over 400, 0 over 750; smaller lines 294/314 animals, 255/270 with no recorded relatives; line walk 0.002/0.003 s. Five probe pictures (force layout, 10+ only, circle, circle by size, one line selected); three opened for Mark. One four-question box (links, click, place, which lines): all recommended options. 4a85b0209: docs/planning/colony-overview-design.md (rulings, what exists, measurements, functions, tab states and reset rule, proposed sentences, exclusions, four slices, risks); scoping doc status line; BACKLOG.md:83-92. Three picture-read figures corrected by counting before that commit. Close-out: Learning 1117; SESSION_NOTES.md S1151 folded and six duplicate gotchas cut, 54,591 B; CHANGELOG.md DONE entry. Not pushed.
next_steps: Build slice 1 under strict TDD (docs/planning/colony-overview-design.md section 6, Slice 1): makeColonyOverview(ped, minLineSize = 10L) and drawColonyOverview(overview, onClick = NULL), exported, specs in sections 5.1-5.3. Start with the PRE-RED scope question if any spec point is Mark's (none expected); RED pins both colonies' counts (28 lines; 115 and 126 links; 9 and 10 grey; smaller-line note figures) and a small hand-built pedigree; GREEN; before the full suite, save both colonies' overviews as pages, take pictures in Chrome and open them for Mark (set the circle radius from them). Also _pkgdown.yml, one NEWS.Rmd entry (Pedigree Browser section, general description), lint, the clean regression read, devtools::check(), and the quality gates (R/ changes). Other picks: pedkindraw 5a (Mark starts it in /Users/rmsharp/Development/pedkindraw with the prompt in S1150's receipt), BACKLOG compression, outreach (Mark's review), papers (BLOCKED on use evidence). Nothing since S1114 is pushed.
key_files: docs/planning/colony-overview-design.md:7 (rulings), :51 (measurements), :90 (definitions), :103 (makeColonyOverview), :126 (drawColonyOverview), :149 (getMaternalLinePedigree), :160 (the tab), :216 (slice 1); R/modPedigree.R:565 (renderUI with the limit messages), R/modPedigree.R:715 (diagramLayout), R/modPedigree.R:769 (click), R/modPedigree.R:371 (population from focal ids); tests/testthat/test_modPedigree_directReachable.R:84 (one of the eight "visNetwork" checks); tests/testthat/helper-pedigreeOfSize.R:6; BACKLOG.md:83 (the item).
gotchas: Count from the data, never from a probe picture (three such figures were wrong). pedigreeOfSize() has no maternal line of 10+ (largest 2), so over-limit tests built on it draw no overview. processedPedigree() changes on every focal-id change (the population column), so clear a drawn line on a change of the animal-id set, not of pedigreeData(). The largest drawing is 423 (line VXTG4H, example), the largest line VE6WXY draws 422. The S1077 message wording is an owner ruling: the overview goes below it, the message stays word for word. saveWidget() replaces a widget's elementId; find the network with HTMLWidgets.find('.visNetwork').network. Run gates only when git diff --name-only 1adaf9457..HEAD lists a measured file; slice 1 will.
runtime_smoke: n/a for runtime (design and docs only; no package code). Gates not re-run (Mark's S1150 ruling): git diff --name-only 1adaf9457..HEAD over R, tests, tools, DESCRIPTION, NAMESPACE, inst, data, src, vignettes and the gate settings lists 0 files, so S1149's run still describes this code: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 1cec90f0401a · manifest d26a8cecc699 (run at 1adaf9457; quality_ratchet.py --status reads the same).
changelog_ref: 4a85b0209
```

S1152 designed the #138 colony overview. Mark answered one four-question box with three probe pictures open, each the recommended option, first try. Self 8/10: + the link weights and five probe pictures came before the question, which settled the link choice with measured consequences; reading the code found that a focal-animal drill-down would change every tab's population. - three figures read off probe pictures went into the first draft (caught by counting before the commit); the third export (getMaternalLinePedigree) came after telling Mark "two calls", so slice 2 opens with that question; three status nudges. Predecessor S1151 9/10: its next_steps named each design question and the definitions remade every count.

```handoff
session: S1151
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 8
active_task: #138 scoping (BACKLOG item, READY; Mark's pick, picker option 1). DONE: Mark ruled "Design a colony overview" (Claude's recommendation, first try). The BACKLOG item stays open, retitled "Colony overview for colonies beyond the Diagram tab's cap", READY, for the design session (Effort M). #138 stays open until the overview ships.
what_was_done: Claim a452ec3ff (SESSION_NOTES.md: seven duplicate gotchas cut first, 54,943 B). Research: the cap (R/modPedigree.R:454,466; message 565-597), the audit's Finding #7, S1125's drawing capacity (docs/research/pedigree-package-comparison-2026-11.md section 9: no package draws 2,000 animals in 120 s, the time is the R layout). Measured on examplePedigree and the jmac file after qcStudbook(minSireAge = 0, minDamAge = 0): rows 3,694/4,055 (stand-ins 1,372/1,463); largest family 2,922/3,262, next 105; 298/316 maternal lines, 28 of 10+ holding 87%/88% of real animals; largest line with sires 422/473, 0 over 750, 2 each over 400; focal trim on the three largest lines' earliest dams keeps 377, 376 and 464; 185/208 line-to-line links with small lines merged. Drew the 422-animal line (direct, 696 nodes, 0.62 s one loaded run): fitted, no ids readable; Claude opened the picture for Mark before the question. One question, four options (overview recommended; founder pick list; close; faster layout). e5b42d5d0: docs/planning/colony-overview-scoping.md (ruling, problem, measurements, options, design questions, next steps) and BACKLOG.md:83-91 (retitled, cap cite fixed from :453,465). Close-out: Learning 1116; SESSION_NOTES.md S1150 folded, 54,582 B; CHANGELOG.md DONE entry. Not pushed.
next_steps: The #138 design session, one session under methodology/workstreams/DESIGN_WORKSTREAM.md: read docs/planning/colony-overview-scoping.md, settle its section 5 (unit and small-line grouping; links, measuring link weights before choosing a node-link drawing over a table or matrix; all or living animals; drill-down set, line plus sires 422 or the founder focal trim 377, and what happens over the 400 Rectilinear cap; place in the app; the exported function, camelCase; the guide update S436 requires), putting the open ones to Mark in plain words, recommendation first. Write the design to docs/planning/ with test-first build slices, each with completion criteria and its surface (real-app pictures for the visual parts). No code. Other picks: pedkindraw 5a (Mark starts it in /Users/rmsharp/Development/pedkindraw with the prompt in S1150's receipt), BACKLOG compression, outreach (Mark's review), papers (BLOCKED on use evidence). Nothing since S1114 is pushed.
key_files: docs/planning/colony-overview-scoping.md:6 (ruling), :27 (measurements), :89 (design questions); R/modPedigree.R:454,466 (caps), R/modPedigree.R:565 (the over-limit message), R/modPedigree.R:390 (applyFocalTrim); docs/research/pedigree-package-comparison-2026-11.md:634 (drawing capacity); vignettes/articles/colony-manager-guide.qmd:413 (the guide's cap sentence); BACKLOG.md:83 (the item).
gotchas: The line figures leave out the generated unknown-parent stand-ins (isGeneratedUnknownId()); with Display Unknown IDs on (the default) the tab gets them too. findGeneration() warns and leaves ids unplaced on a subset whose parents are absent: set those parents to NA first. The probe scripts lived in the scratchpad and are gone; the scoping doc's section 3 gives the data and definitions to remake them. The 0.62 s drawing time is one run under load 8.8, not a timing figure. Run gates only when git diff --name-only 1adaf9457..HEAD lists a measured file.
runtime_smoke: n/a for runtime (scoping and docs only; no package code). Gates not re-run (Mark's S1150 ruling): git diff --name-only 1adaf9457..HEAD over R, tests, tools, DESCRIPTION, NAMESPACE, inst, data, src, vignettes and the gate settings lists 0 files, so S1149's run still describes this code: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 1cec90f0401a · manifest d26a8cecc699 (run at 1adaf9457; quality_ratchet.py --status reads the same).
changelog_ref: e5b42d5d0
```

```handoff
session: S1150
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 8
active_task: pedkindraw Phase 5 set-up (BACKLOG item, READY; Mark's pick, picker option 1). DONE as ruling R15: Claude cloned the empty rmsharp/pedkindraw to /Users/rmsharp/Development/pedkindraw; Phase 5 runs there as two sessions Mark starts (5a set-up, 5b the R skeleton, which may push once after a clean local check). The BACKLOG item stays open (READY) for 5a.
what_was_done: Claim e9e4783e7 (SESSION_NOTES.md first cut 630 B of duplicate gotchas, Sessions 873-946, to fit the Read limit). Mark asked mid-turn "Should we start a separate local repository now?": answered yes, then two questions (who builds: a new session there; push: once, after a clean local check), then a third after reading the methodology's starter-kit/BOOTSTRAP.md First Session Checklist (Claude Code reads CLAUDE.md only at session start): two sessions. All three were Claude's recommendation. Clone (non-commit action): git clone into /Users/rmsharp/Development/pedkindraw, empty, branch master, nothing pushed. bin/sync --layout new --dry-run from the methodology folder and from the clone: 31 files under methodology/, nothing written. 617420377: R15 in docs/planning/standalone-pedigree-package-plan.md (status :9, rulings row :84, Phase 5 heading :289 and Split paragraph to :304) and BACKLOG.md:50-55. A gate waiter was started, then stopped unrun at Mark's pick after he asked what the gates are for; he ruled they run only when needed (Claude's memory updated). Close-out: Learning 1115; SESSION_NOTES.md S1149 folded and 704 B more cut (S1099-S1105 result summaries), 54,908 B; CHANGELOG.md DONE entry. Not pushed.
next_steps: pedkindraw Phase 5a: Mark opens Claude Code in /Users/rmsharp/Development/pedkindraw and pastes: "This is pedkindraw's first session, Phase 5a of /Users/rmsharp/Development/nprcgenekeepr/docs/planning/standalone-pedigree-package-plan.md (ruling R15). This folder is an empty clone of rmsharp/pedkindraw. Read that plan's section 2 rulings and its Phase 5 section, and /Users/rmsharp/Development/nprcgenekeepr/docs/planning/pedkindraw-api-contract.md. Set-up only: dry-run, then run /Users/rmsharp/Development/methodology/bin/sync /Users/rmsharp/Development/pedkindraw --layout new and commit its files as one commit; then write CLAUDE.md from methodology/CLAUDE_TEMPLATE.md, carrying nprcgenekeepr's Development Process Contract (strict TDD with AskUserQuestion phase gates) and a Build/Test/Verify table for an R package, and record this as Session 1 in methodology/SESSION_NOTES.md, HANDOFFS.md and CHANGELOG.md. No R package files and no push this session; those are 5b, in a new session. Say what you will do and wait for my go before writing anything." Then 5b in a new session there. In this repository, from BACKLOG.md: #138 scoping, BACKLOG compression, outreach (Mark's review), papers (BLOCKED). Nothing since S1114 is pushed.
key_files: docs/planning/standalone-pedigree-package-plan.md:84 (R15), :289-304 (Phase 5 and its Split paragraph), :9 (status); BACKLOG.md:50-55 (the item's next step); /Users/rmsharp/Development/methodology/starter-kit/BOOTSTRAP.md:453-469 (First Session Checklist, the reason for the split); methodology/SESSION_NOTES.md:101-118 (S1150 block); PROJECT_LEARNINGS.md Learning 1115.
gotchas: The methodology checkout is 1 commit ahead of its origin (a docs commit, 34067813), so a sync reports v4.2-2724-g34067813. The clone's branch is master, git's default (init.defaultBranch is unset); GitHub sets its default branch at the first push. LICENSE's YEAR line and Authors@R are Mark's to decide at 5b (not asked). At Phase 3E, run git diff --name-only <last clean run>..HEAD over the measured paths before any gate run; run the gates (and ask Mark to idle the Mac) only when it lists a file. SESSION_NOTES.md must stay at or under about 55,000 B to read in one call.
runtime_smoke: n/a for runtime (decision, clone and docs only; no package code). Gates not re-run, by Mark's pick and his ruling that they run only when needed: git diff --name-only 1adaf9457..HEAD over R, tests, tools, DESCRIPTION, NAMESPACE, inst, data, src, vignettes and the gate settings lists 0 files, so S1149's run still describes this code: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 1cec90f0401a · manifest d26a8cecc699 (run at 1adaf9457; quality_ratchet.py --status reads the same).
changelog_ref: 617420377
```

```handoff
session: S1149
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 8
active_task: pedkindraw's License line (plan Phase 5's "First:" step; BACKLOG item, DECISION NEEDED; Mark's pick, picker option 1). DONE: ruled R14, MIT, as nprcgenekeepr. The BACKLOG item stays open (READY) for the build itself.
what_was_done: Claim 7f7b74b40. Research: R11 said the license is ruled once the rewrite exists; docs/planning/cleanroom-rewrite-plan.md's Phase 15 Done record (S1140 sweep: no tracked file matches kinship2, kinship 1.1.3 or Therneau's 2003 code) and C2 (pedkindraw copies the rewrite) show the condition met. Measured from installed DESCRIPTIONs: Matrix 1.7-6 and quadprog 1.5-8 GPL (>= 2), data.table MPL-2.0, visNetwork MIT; nprcgenekeepr already imports Matrix and quadprog under MIT (S671 note). One question, three options (MIT as nprcgenekeepr, recommended; GPL (>= 2) as kinship2; hold for an outside check); Mark took MIT first try. 1adaf9457: R14 recorded in docs/planning/standalone-pedigree-package-plan.md (status line, section 1.3, rulings row, open line, Phase 5's License line), docs/planning/pedkindraw-api-contract.md (status, section 10 item 1) and BACKLOG.md (DECISION NEEDED to READY, rulings R1-R14). Close-out: CHANGELOG.md DONE entry (751 B); Learning 1114; SESSION_NOTES.md (S1148 folded, 56,061 B). Not pushed.
next_steps: pedkindraw Phase 5, the skeleton, in a clone of rmsharp/pedkindraw (empty on GitHub, not cloned on this Mac): Mark starts that session there; it writes that repository's notes and sets LICENSE's YEAR line (not asked; nprcgenekeepr's reads 2017-2026). In this repository, from BACKLOG.md: #138 scoping (design only), BACKLOG compression (not pressing), outreach (Mark's review; the send window is now) and papers (BLOCKED on use evidence). Nothing since S1114 is pushed.
key_files: docs/planning/standalone-pedigree-package-plan.md:83 (R14), :290 (Phase 5 License line), :8 and :61 (status, section 1.3); docs/planning/pedkindraw-api-contract.md:246 (section 10 item 1), :10 (status); BACKLOG.md:40-62 (the item, READY); docs/planning/cleanroom-rewrite-plan.md:712-730 (Phase 15 Done record, the basis); PROJECT_LEARNINGS.md Learning 1114.
gotchas: The contract's section 10 items 2 (R11's reach into the layout engine) and 3 (nprcgenekeepr's own license) still read open, though C2 and L1 settled them; left as found, a Phase 8 session should not ask Mark item 2 again. SESSION_NOTES.md sits near its 25,000-token read limit (about 56,750 B): run context_budget.py before a claim commit and keep the stub short. The dashboard's HIGH risk is the last gate run; it clears only with a run on a quiet machine.
runtime_smoke: n/a for runtime (decision and docs only, no code). Gate run at 1adaf9457, the work commit, started by a waiter once the CPU was 80.6% idle and memory 55% free (after 792 s of waiting; load average 6.15 at start, 5.86 at end, 73 s run): quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 1cec90f0401a · manifest d26a8cecc699. The four timing gates S1148 failed under load all pass (groupAddAssign_1000 4.89 s of 7.1, harem 3.98 of 5.9, diagram 3.49 of 4.6, backfill_jmac 0.89 of 1.3), so the dashboard HIGH risk clears.
changelog_ref: 1adaf9457
commit: 1adaf9457
```
Decision session: no code changed, so no runtime behavior to smoke-test. Self 8/10: + the deciding facts were read from the rewrite plan's own final record and the dependency licenses measured before the question, which Mark answered first try with the recommended option; - the turn's first text lacked the TDD-phase declaration (acknowledged and corrected in the report), and the first claim stub went 127 B over the notes' read limit before the budget check caught it.

```handoff
session: S1148
date: 2026-11-10
status: complete
self_score: 7
predecessor_score: 9
active_task: tools/cleanroom/runCalibration.R, stopped since S1136 (BACKLOG item, DECISION NEEDED; Mark's pick, picker option 2). DONE as "Retire it" (Mark's pick after asking what a run gives); the BACKLOG item is removed.
what_was_done: Claim 0491fbbc8. Measured first, on a scratch copy of the runner that read the six old files (positive controls and list B) from cleanroom/originals/nprcgenekeepr-6652419a7/ instead of R/ and wrote to the scratchpad: exit 0 in about 3 minutes, 4,851 rows, 21 controls, 77 originals, fingerprints A 74, B 10; fingerprints.txt byte-identical to the committed file (S1137's bitSize hand edit included) and calibration.tsv byte-identical to S1131's local copy; the six cached files are byte-identical to R/ at efad469b9. First question recommended Repoint; Mark asked "What is the benefit of running this code?"; answer: nothing current (C4 set, three tools read the committed list without the script, no clean-room batch coming), only reproducible evidence; recommendation flipped, Mark picked Retire. c634b351b: the script's header (RETIRED paragraph, lines 3-15) and docs/research/cleanroom-similarity-calibration.md's Reproduce block (S1131 commands kept and labelled; never fetch at HEAD; the S1148 remake recorded). Close-out: BACKLOG item removed; CHANGELOG.md DONE entry (764 B); Learning 1113; SESSION_NOTES.md (S1147 folded). Mid-turn, Mark asked about the dashboard's MEDIUM flag (jspdf.debug.js, 17,129 lines, in the git-ignored docs/research/pedigree-package-comparison-2026-11/timing/lib/): answered "safe to delete, keep for now" (it supports six saved interactive drawing pages); nothing deleted. Not pushed.
next_steps: From BACKLOG.md, in its order: pedkindraw Phase 5 (Mark's License line first; the build runs from a clone of rmsharp/pedkindraw, still empty on GitHub and not cloned locally), #138 scoping (a design session, no code), BACKLOG compression (not pressing: 9,857 B after this session); outreach (Mark's review; nine days after CRAN's 2026-11-01 listing, the send window S1144 named is now) and papers (BLOCKED on use evidence) keep options. Nothing since S1114 is pushed.
key_files: tools/cleanroom/runCalibration.R:1-15 (RETIRED header); docs/research/cleanroom-similarity-calibration.md:34-47 (Reproduce block); tools/cleanroom/fetchOriginals.R:171 (nprcCommit defaults to HEAD); .gitignore:130-132 (calibration.tsv ignored); PROJECT_LEARNINGS.md Learning 1113.
gotchas: The dashboard's one MEDIUM risk is a git-ignored file, not a repository risk; deleting timing/lib/ alone breaks six saved drawing pages, the whole picture folder (51 MB) is remade by runDrawing.R and runDrawingTiming.R. The scratch copy that remade the calibration died with the scratchpad; the doc says how it differed (rDir pointed at the cache folder). Never run fetchOriginals.R at HEAD.
runtime_smoke: n/a for runtime (comments and doc only). quality_ratchet: 8/12 pass · 4 fail · 0 unmeasured · results 2f642a0dea1b · manifest d26a8cecc699 (run at c634b351b, the last work commit, with load average 115.6 at its end from other work on this Mac: a VM, miniforge Python, headless Chromium, next-server). The four fails are timing gates: groupAddAssign_1000 13.81 s of 7.1, groupAddAssign_harem_1000 14.63 of 5.9, diagram_example_direct 24.84 of 4.6, backfill_jmac 2.34 of 1.3. No file they measure changed since S1147's 12/12 at 4269a58a7 (git diff --name-only over R, tests, tools/perf, DESCRIPTION, NAMESPACE, inst, data, src: 0 files), so read as load, not regression; thresholds untouched. Re-run --run on a quiet machine (12/12 expected, an estimate). The calibration remake on the scratch copy exited 0 (see what_was_done).
changelog_ref: c634b351b
commit: c634b351b
```

```handoff
session: S1147
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 9
active_task: The methodology sync the S1032 sync held back (BACKLOG item, READY since S1146; Mark's pick, picker option 4). DONE; the BACKLOG item is removed.
what_was_done: Claim 3743c29af. Scope from bin/status (not the item's three files): five files behind plus close_out_report.py missing. bd47968ee: bin/sync --force from ../methodology at 34067813 (v4.2-2724; a fork session committed there mid-sync, its CHANGELOG.md only), 6 files each byte-identical to the fork's starter-kit blob: SESSION_RUNNER.md (95005e87 and 8f63492b: 3G prints close_out_report.py's output as the last message; 3E: a run with unmeasured gates is not clean), SAFEGUARDS.md (the close-out hook paragraph names close_out_report.py --hook), close_out_report.py 1.2.1 (new), CLAUDE_TEMPLATE.md (budget:protected markers), BOOTSTRAP.md (file lists), context_budget.py 1.4.1 (line cap and purpose floor in bytes; widest SESSION_NOTES.md line 269 B in characters and bytes, cap 280, no finding changes). Trimmer: base proved (the project's file minus e90a9b997's 2-hunk patch is canonical 8db5e821, unchanged since S1032), --force then git apply gave a file identical to HEAD, so no trimmer commit; --check on SESSION_NOTES.md, HANDOFFS.md and CHANGELOG.md byte-identical to before the sync, no NO_CONFIG. Cause of "gate run: not cited": close_out_report.py:133 searches only runtime_smoke; receipts S719-S979 cited there (180), S981-S1146 on a quality_ratchet: key line (165, no recorded reason). 4269a58a7: HANDOFFS.md front matter gains "Citing the gate run" (:66-74), the canonical rule minus what_was_done, which the script does not read. Learning 1112.
next_steps: From BACKLOG.md, in its order: pedkindraw Phase 5 (Mark's License line first; the build runs from a clone of rmsharp/pedkindraw, still empty on GitHub), tools/cleanroom/runCalibration.R (Mark: repoint at cleanroom/originals/nprcgenekeepr-6652419a7/, which is git-ignored, or retire), #138 scoping, BACKLOG compression; outreach (Mark's review) and papers (BLOCKED on use evidence) keep options. Nothing since S1114 is pushed.
key_files: methodology/close_out_report.py:78,133 (_GATE pattern; facts() reads runtime_smoke only); methodology/HANDOFFS.md:66-74 (Citing the gate run); methodology/SESSION_RUNNER.md:284,298 (3E unmeasured rule; 3G report); docs/conventions/CLOSEOUT_CHECKLISTS.md:31 (trimmer patch, still e90a9b997); PROJECT_LEARNINGS.md Learning 1112.
gotchas: Phase 3G now ends with python3 methodology/close_out_report.py --deliverable --outcome --well --badly --predecessor --next (each text at most 300 characters, no pipe or newline, the report at most 2,000 B); it refuses (exit 2) while the newest receipt is pending, so complete the receipt and commit first. The ratchet's summary line goes inside runtime_smoke, never on a key line of its own. The canonical seed also allows what_was_done; the script does not (whether to report that upstream is Mark's call). A sync's dry run and real run can see different fork commits; compare written files to the fork's committed blobs.
runtime_smoke: The synced tools run on this tree. close_out_report.py 1.2.1 on scratch copies of this ledger: the S1146 receipt as written prints "gate run: not cited", the same receipt with the gate line inside runtime_smoke prints "gate run: 12/12 pass · 0 fail · 0 unmeasured"; on the live ledger it refused (exit 2) while this receipt was pending. context_budget.py 1.4.1 --status OK, both synced files ok (were warn). test_contextBudgetLedgers.R 26, test_handoffsReceiptPlacement.R 10, test_docsAuditLooseEnds.R 53, test_docsAuditSixRulings.R 15 blocks, 0 failed (NOT_CRAN true, load_all). Gate run: quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 506f04d61a08 · manifest d26a8cecc699 (run at 4269a58a7, the last work commit; the 20-minute wait for load under 4 ran out, so it ran at load average 17.82 before and 12.88 after; perf_diagram_example_direct_seconds 3.51 s of 4.6).
changelog_ref: 4269a58a7
commit: 4269a58a7
```

```handoff
session: S1146
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 9
active_task: One release-notes line in NEWS.Rmd's 3.0.0.9000 block (Kinship & Pedigree Calculations) on the clean-room rewrite's speed gain (BACKLOG item, Mark's S1145 request; picker option 1). DONE; the BACKLOG item is removed.
what_was_done: Claim 1ce2e53a3. Docs only, no TDD gates (no test of a note's wording, Mark's S1115 ruling). Figures read from docs/research/cleanroom-vs-3.0.0-comparison-2026-11.md section 4.2: medians of three quiet-machine runs, shrinkPedigree() 6.7x faster at 300 animals and 5.6x at 1,000 (0.70 s to 0.10 s; 20.5 s to 3.7 s), footprint 0.37 and 0.35 of 3.0.0's; the 548 s at 3,000 animals is one run outside the quiet rule, left out. The first wording box (draft in prose above it and in previews) was rejected: Mark "I do not see the proposed line"; re-asked with the line quoted in the question, Mark picked "As drafted" over "Also say the rest held". NEWS 9edb0e7fc: NEWS.Rmd:22-24 and NEWS.md re-knit (rmarkdown::render, github_document; the same 3 lines, no reflow; NEWS.html removed). At Phase 0, read-only: the fork's close_out_report.py 1.2.1 (29bac609, 2026-11-05) printed a report from this ledger's S1145 receipt instead of refusing; recorded at close-out in the BACKLOG sync item, now READY. Learning 1111.
next_steps: From BACKLOG.md, in its order: pedkindraw Phase 5 (Mark's License line first; the build runs from a clone of rmsharp/pedkindraw), tools/cleanroom/runCalibration.R (Mark: repoint at cleanroom/originals/ or retire), #138 scoping, the methodology sync (READY: bin/sync --force, the trimmer patch per CLOSEOUT_CHECKLISTS.md, and check why close_out_report.py says "gate run: not cited" for a receipt with a quality_ratchet: line), BACKLOG compression; outreach (Mark's review) and papers (BLOCKED on use evidence) keep options. Nothing since S1114 is pushed; CRAN sees the NEWS line only with the next release (Mark's timing).
key_files: NEWS.Rmd:16-24 (Kinship & Pedigree Calculations, new bullet at 22-24); NEWS.md:9-15; BACKLOG.md:83-95 (methodology-sync item, S1146 note); docs/research/cleanroom-vs-3.0.0-comparison-2026-11.md:126-187 (section 4.2); PROJECT_LEARNINGS.md Learning 1111.
gotchas: An AskUserQuestion box covers the prose above it and a preview shows only on a focused option, so quote a short draft inside the question text. rmarkdown::render("NEWS.Rmd") can leave NEWS.html; delete it before committing. The tests whose code reads the notes' text are test_newsReleaseState.R and test_wordlist_coverage.R (test_contributingGuide.R and test_workflowPathsIgnore.R only name the files). No full suite or check() was run: NEWS text plus build-ignored files only.
runtime_smoke: n/a, docs only: no code changed. The notes' surface is R's NEWS reader: tools:::.build_news_db_from_package_NEWS_md("NEWS.md") parses the new bullet in 3.0.0.9000 with 0 bad entries. test_newsReleaseState.R 14 blocks and test_wordlist_coverage.R 3 blocks, 0 failed, 0 errors (NOT_CRAN true, load_all).
changelog_ref: 9edb0e7fc
commit: 9edb0e7fc
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 172341d93380 · manifest d26a8cecc699 (run at 9edb0e7fc, the work commit; load average 2.12 before and 3.41 after; perf_diagram_example_direct_seconds 3.45 s of 4.6)
```
The speed gain from the clean-room rewrite is in the 3.0.0.9000 release notes as one plain bullet with Mark's approved wording. Self 8/10: + every figure read from the report's table, the one-off run left out; the blocked sync item's blocker checked and measured, not assumed; only the notes' readers run, plus R's own NEWS parser. - the first wording question hid the draft from Mark, one extra round trip, though memory already said to show the whole text.

```handoff
session: S1145
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 9
active_task: Let CRAN's linux-arm64 job run the read fix's tests: take test_readWithFinalNewline.R and test_modInput_incomplete_final_line.R off tests/testthat/slowTestFiles.txt and fix the list header's count of files CRAN runs (BACKLOG item found S1119; Mark's pick, picker option 1). DONE; the BACKLOG item is removed.
what_was_done: Claim bf65fc1a6. Strict TDD. Before the scope question, a CRAN-mode run of the unlisted files (NOT_CRAN "false", cranTestFilter(), load_all, 14 s, 0 failed): of 115 unlisted files, 81 gave results, 2 skipped every block (test_cleanroomProvenance.R, test_roxygenVersion.R), 32 skipped whole (31 with a top-level testthat::skip_on_cran(), test_basic.R all comments); S1104 counted 80 for 3.0.0, and test_dataSetReads.R came since. Exports: the same 236 names as 3.0.0's NAMESPACE. Mark's scope pick "Dated count" (over "no number" and "count plus a test"). RED 7eb919335: test_slowTestFiles.R block "a CRAN check runs the read fix's tests" (both files exist and slowTestFiles.txt names neither), failing "Lengths differ: 2 is not 0". GREEN 396b482d7: the two lines removed by a script asserting each (383 names left); test_slowTestFiles.R 8 blocks, test_readWithFinalNewline.R 10, test_modInput_incomplete_final_line.R 2, 0 failed; CRAN mode then 83 files with results, both files among them (0.29 s, 0.32 s). REFACTOR 5070096a9: header's two "79"s replaced by the dated count Mark approved in the gate preview. Mid-session, Mark asked for a BACKLOG item to mention the speed gains from removing the old kinship code: 98a3f6a86, figures from docs/research/cleanroom-vs-3.0.0-comparison-2026-11.md section 1 (shrinkPedigree() 6.7x at 300 animals, 5.6x at 1,000, 92 s against 548 s at 3,000, about a third of the memory; the rest the same within a few percent); no app tab calls shrinkPedigree(). Learning 1110.
next_steps: From BACKLOG.md: the speed-gain NEWS line (READY, Effort S; now first in Up Next), pedkindraw Phase 5 (Mark's License line first), runCalibration.R (repoint or retire), #138 scoping, BACKLOG compression. Mark's call, not filed: test_dataSetReads.R, unlisted and new since 3.0.0, took 0.53 s in one CRAN-mode run under load 6, just over the contributing guide's 0.5 s. CRAN sees this session's change only with the next release (Mark's timing). Nothing since S1114 is pushed.
key_files: tests/testthat/slowTestFiles.txt:1-16 (header) and its list; tests/testthat/test_slowTestFiles.R:80-90 (new block); tests/testthat/helper-slowTestFiles.R (slowTestFiles(), cranTestFilter()); tests/testthat.R; BACKLOG.md (speed-gain item opens Up Next); PROJECT_LEARNINGS.md Learning 1110.
gotchas: A scan for a top-level skip_on_cran() must match the testthat::skip_on_cran() form too: a `::` call's head is `::`, so identical(e[[1]], as.name("skip_on_cran")) found 1 file where 31 skip; the files that give no rows in a CRAN-mode test_dir() run are the reliable list. "Files a CRAN check runs" means files with a non-skipped result; files that skip every block still appear in test_dir()'s rows. An Rscript -e regex holding a backslash-dot failed with "unrecognized escape"; put such R code in a script file, as the kept gotcha says.
runtime_smoke: No runtime surface changed: a test list, its header comment and one test block; nothing under R/. The CRAN-mode run (NOT_CRAN "false" with tests/testthat.R's cranTestFilter()) is this change's surface on this Mac; CRAN's linux-arm64 job is the real one and sees it only in the next release. Full suite (NOT_CRAN true, unfiltered) 0 failed, 0 errors, 499 files, 4,568 blocks, 18,854 expectations, 226 skipped, 509 s; lintr::lint_package() 0; devtools::check() 0 errors, 0 warnings, 0 notes.
changelog_ref: 5070096a9
commit: 5070096a9
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 19c0776a4a06 · manifest d26a8cecc699 (run at 98a3f6a86, the last commit before close-out; load average 3.39 before and 3.22 after; perf_diagram_example_direct_seconds 3.47 s of 4.6)
```

```handoff
session: S1144
date: 2026-11-10
status: complete
self_score: 8
predecessor_score: 9
active_task: Read CRAN's check page for 3.0.0 (5 flavors still on 2.0.0 at S1127's read of 2026-11-03: the three windows, r-patched-linux, r-release-linux) and record the result in the BACKLOG.md item (Mark's pick, picker option 1). DONE; the BACKLOG item is removed.
what_was_done: Claim 922ed97ec. Read and record, no code, no TDD phase. The page's stamp, "Last updated on 2026-11-10 18:51:18 CET", was new since S1127's 2026-11-03 22:58 CET, read first. All 13 flavors on 3.0.0, all OK; the five that were on 2.0.0 moved (r-patched-linux's row has blank timing cells but OK); no additional-issues section. Package page (curl -L): Version 3.0.0, published 2026-11-01; Windows binaries r-devel, r-release, r-oldrel all nprcgenekeepr_3.0.0.zip (2.0.0 at S1127); macOS arm64 and x86_64 release and oldrel 3.0.0. noSuggests (stats.ox.ac.uk/pub/bdr/noSuggests/, newest file 2026-11-10 16:45): no nprcgenekeepr entry. r-devel/linux-arm64-checks (pushed 2026-11-10 16:29 UTC): index.csv's 41 lines have no nprcgenekeepr; the last commit touching it is 80903912d (2026-11-02, the 3.0.0 OK that dropped the 2.0.0 flag). Result commit 620ebfb83: BACKLOG.md's block removed (14 lines, a script asserting both edges); docs/planning/cran-3.0.0-submission-plan.md Phase 10 marked fully done in its status line (:5), Phase 10 text (:978) and table row (:1061); docs/planning/journal-papers-scoping.md Next step 1 DONE (:146) and a note in section 2 (:22). git grep -i "check page" outside the ledgers found those five claims; no test reads either document. Learning 1109.
next_steps: No follow-up owed. From BACKLOG.md: the arm64 read-fix tests (READY; reaches CRAN only with a release), pedkindraw Phase 5 (Mark's License line first), runCalibration.R (repoint or retire), #138 scoping, BACKLOG compression. Outreach: Windows users now install 3.0.0, so S1120's send-date point is settled and only Mark's review of the drafts is left. Papers: the scoping doc's step 1 is done; step 2 is Mark's (use evidence). After close-out Mark said "set CRAN 3.0.0 plan status line to complete": its status line now reads COMPLETE. Release and push timing are Mark's; nothing since S1114 is pushed.
key_files: BACKLOG.md (Up Next now opens with the arm64 read-fix tests); docs/planning/cran-3.0.0-submission-plan.md:5,978,1061; docs/planning/journal-papers-scoping.md:22,146; tests/testthat/test_docsAuditLooseEnds.R:41 and tests/testthat/test_docsAuditSixRulings.R:63 (the readers of BACKLOG.md's text); PROJECT_LEARNINGS.md Learning 1109.
gotchas: On CRAN's check page a blank timing cell is not a missing check (r-patched-linux). One release's timeline: the last five flavors and the Windows binaries moved between 2026-11-03 22:58 and 2026-11-10 18:51 CET, so time an outreach send or a citation about a week after a release (Learning 1109). zsh expands a word starting with "=" (echo ===PKG stopped with "==PKG not found"); quote it.
runtime_smoke: No runtime surface changed: BACKLOG.md and two planning documents only, none built into the package. test_docsAuditLooseEnds.R (10 blocks) and test_docsAuditSixRulings.R (4 blocks) 0 failed under load_all with NOT_CRAN. The app was not started: no app code changed.
changelog_ref: 620ebfb83
commit: 620ebfb83
quality_ratchet: 12/12 pass · 0 fail · 0 unmeasured · results 3c57f210eade · manifest d26a8cecc699 (run at 620ebfb83, the work commit; load average 5.85 before and 6.22 after, Jump at about 210% CPU; perf_diagram_example_direct_seconds 4.19 s of 4.6)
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

