# Batch B: the implementer session and its import (2026-11-06, Phase 7 and session S1136)

Batch B, `kinship()` and `mzTwinGroups()`, went through the wall and back
(docs/planning/cleanroom-rewrite-plan.md Phases 7 and 8). Mark ran the
container session; Claude, on this side, imported and re-checked what came
back.

## Phase 7 (Mark, in the container)

- **Bundle:** digest `985c88ee...`, approved by Mark (`B-approval.md`), 20
  files in `~/cleanroom-work/B` (`B-export.sha256`).
- **Container:** `cleanroom/container/run.sh B`, container `cleanroom-B`
  (`docker run --rm`, so it is gone). Image `nprc-cleanroom`,
  `sha256:529e1491fe17...`, the one built for batch Z (`Z-image.md`) and
  used for batch A, the only `nprc-cleanroom` image on the Mac; Claude Code
  2.1.318 (`../delivered/B/evidence/claude-version.txt`).
- **Self-check:** all five lines PASS
  (`../delivered/B/evidence/selfcheck-20261106T063701Z.txt`).
- **The work (06:36 to 06:45 UTC):** Mark's only message was "Begin batch B
  as /work/CLAUDE.md says." The implementer read the bundle, set up git
  (`286d90b`, the bundle as received), and asked Mark at each gate: PRE-RED
  to RED (yes), its own tests, 15 blocks, with the acceptance tests all
  failing (`db3ef2f`); RED to GREEN (yes), `kinship()` and `mzTwinGroups()`
  with the message constant `mzTwinIdsAbsentMessage` (`09cea71`; its message
  says two of its own RED expectations were wrong and were corrected); GREEN
  to REFACTOR, where Mark chose to stop at GREEN. No `questions.md` was
  written. Its 23 shell commands and one file write all stayed in `/work`,
  apart from running `/opt/cleanroom/selfcheck.sh`.
- **Its git identity:** unlike batch A's implementer
  (`implementer@cleanroom.invalid`), it set its commits' author to
  `Implementer` with Mark's login email. That address is in none of Mark's
  messages, so it most likely came from Claude Code's own context for the
  logged-in account (an inference). `../delivered/B/evidence/git-log.txt`
  keeps it as delivered (its hash is pinned); the address is already the
  author of every commit in this repository.
- **Collect:** `collect-evidence.sh` wrote `evidence/` (version, git log,
  transcript). Only B's session was on the login volume: S1135 moved two
  stray sessions of the old `cleanroom-A` container to
  `~/cleanroom-evidence/A/stray-2026-11-06/` first. No screenshots were taken.

## Import (S1136)

- `Rscript tools/cleanroom/importBatch.R B`: 9 files into `../delivered/B/`
  (`B-import.sha256`). The 20 bundle files in the work folder still matched
  the export record, and the 9 copies match the work folder
  (`shasum -a 256 -c` in `delivered/B`: 9 OK; `cmp` against `out/` and
  `evidence/`: identical).
- **Transcript (Mark's C8):** the original,
  `transcripts/-work/e7d540cb-604f-4c9f-846c-5f5096f807a5.jsonl`, 550,163 B,
  201 records, SHA-256
  `e2265da45d00b2f9d1bae29e92b38db997989527f20a16de9af78629b07504be` (as in
  `B-import.sha256`), is kept on Mark's Mac at
  `~/cleanroom-evidence/B/transcripts/-work/`, not in this repository.
  Committed: `B-transcript-cleaned.jsonl`, SHA-256
  `481f147b307eefbddec3ecccbf744dfc76275e2b63486469ea416f9e0b229fd4`: the
  87 user and assistant records, with the 18 reasoning signatures removed
  and, unlike A's, the login email replaced by `<email removed>` in the two
  git commands that held it. The 114 bookkeeping records were dropped whole.

## Re-checked on this Mac (the authority)

- Acceptance tests against the delivered code: 208 blocks, 421
  expectations, 0 failed, 0 errors, 0 skipped (4.8 s, the 502 MB memory
  test included).
- The implementer's own tests: 15 blocks, 58 expectations, 0 failed.
- `lintr::lint_dir("out/R")`: no lints. Its tests in `out/tests` have 85
  lints (81 implicit integers), left as delivered: Phase 7's done criterion
  lints `out/R` only.
- C4 against all 84 files of the originals cache, per delivered function:

  | Function | Raw containment | Longest normalized run (of 40) |
  |---|---|---|
  | `kinship()` | 0.010 (fail) | 29 |
  | `mzTwinGroups()` | 0 | 19 |

- The two batch-B gates on a scratch copy with the swap (one run each):
  `reportGV` 0.19 s of 0.3 (today's code 0.18); memory 455.0 MB of 502
  (today's code 454.7).

## The cleared stretches (Mark, S1136, under C4)

`kinship()`'s raw matches are 10 overlapping 15-token windows in two
stretches, against `nprcgenekeepr-6652419a7/kinship.R` and
`nprcgenekeepr-6652419a7/helper-perfReference.R`, the cache's copies of this
package's own old `kinship()` and its frozen test copy. There are none
against any kinship2, kinship, Therneau 2003 or base R file.

1. 20 tokens, the end of the signature, which SPEC.md fixes (its
   "Signature" section: the eight arguments, their order and defaults):

   ```
   , pdepth , sparse = FALSE , twinRelations = NULL , chrtype = "autosome" ,
   sex = NULL ) {
   ```

2. 18 tokens, the end of the line before and the `chrtype` line, which
   SPEC.md fixes (`chrtype` is turned to lower case with `casefold()` and
   matched as `match.arg(<that value>, c("autosome", "x"))` matches it):

   ```
   ) } chrtype <- match.arg ( casefold ( chrtype ) , c ( "autosome" , "x" ) )
   ```

Mark cleared both as trivial. They are listed, token for token and once per
original, in `B-cleared.tsv`, which `tests/testthat/test_cleanroomProvenance.R`
reads: a raw match is accepted only inside a listed stretch for that file and
that original.
