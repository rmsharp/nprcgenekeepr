# Batch A: the implementer session and its import (2026-11-05, Phase 4 and session S1134)

Batch A, `dataframe2string()` and `.extractKinship2Structure()`, went
through the wall and back (docs/planning/cleanroom-rewrite-plan.md Phases 4
and 5). Mark ran the container session; Claude, on this side, imported and
re-checked what came back.

## Phase 4 (Mark, in the container)

- **Bundle:** digest `3f4200f22de73a02c4e4571f1fccfff50a375a06098eef5751eacb6456d375fe`,
  approved by Mark (`A-approval.md`), 14 files in `~/cleanroom-work/A`
  (`A-export.sha256`).
- **Container:** `cleanroom/container/run.sh A`, container `cleanroom-A`,
  started 22:09 UTC. Image `nprc-cleanroom`,
  `sha256:529e1491fe17...`, the one built for batch Z (`Z-image.md`);
  Claude Code 2.1.318 (`../delivered/A/evidence/claude-version.txt`).
- **Self-check:** all five lines PASS
  (`../delivered/A/evidence/selfcheck-20261105T221036Z.txt`).
- **The work (22:10 to 22:18 UTC):** Mark's only message was "go". The
  implementer read the bundle, set up git (`bdb21f1`, the bundle as
  received), and asked Mark at each gate: PRE-RED to RED (yes), its own
  tests, 31 blocks, with the 63 acceptance blocks all failing (`1d4cd6b`);
  RED to GREEN (yes), `dataframe2string()` with a helper of its own,
  `.padCells()`, and `.extractKinship2Structure()` (`c09418f`); GREEN to
  REFACTOR, where Mark chose to stop at GREEN. No `questions.md` was
  written. Its 11 shell commands all stayed in `/work`, apart from running
  `/opt/cleanroom/selfcheck.sh`.
- **Collect:** `collect-evidence.sh` wrote `evidence/` (version, git log,
  transcript). No screenshots were taken (Mark).

## Import (S1134)

- `Rscript tools/cleanroom/importBatch.R A`: 10 files into
  `../delivered/A/` (`A-import.sha256`). The 14 bundle files in the work
  folder still matched the export record, and the 10 copies match the work
  folder (`shasum -a 256 -c`: 10 OK).
- **Transcript (Mark's C8):** the original,
  `transcripts/-work/9d1bcb53-c617-417e-985f-e99a5c974f8e.jsonl`, 342,642 B,
  115 records, SHA-256
  `d4a573b3e5fb34b3553c8c2d7c0f607d9a9546b054f494721ee5195843a0ed22` (as in
  `A-import.sha256`), is kept on Mark's Mac at
  `~/cleanroom-evidence/A/transcripts/-work/`, not in this repository.
  Committed: `A-transcript-cleaned.jsonl`, SHA-256
  `ea983997690e18ea87796563f87455b96d14be00ea69d21509b82c1154003bb2`: the
  43 user and assistant records, with the 8 reasoning signatures removed.
  The 72 bookkeeping records were dropped whole; the email address and the
  account and organization IDs were only in them.

## Re-checked on this Mac (the authority)

- Acceptance tests against the delivered code: 63 blocks, 129
  expectations, 0 failed, 0 errors.
- The implementer's own tests: 31 blocks, 62 expectations, 0 failed.
- `lintr::lint_dir("out/R")`: no lints. Its tests in `out/tests` have 128
  lints (126 implicit integers, one implicit assignment, one
  `structure()` call), left as delivered: Phase 4's done criterion lints `out/R`
  only.
- C4 against all 84 files of the originals cache, per delivered function:

  | Function | Raw containment | Longest normalized run (of 40) |
  |---|---|---|
  | `dataframe2string()` | 0 | 23 |
  | `.padCells()` | 0 | 14 |
  | `.extractKinship2Structure()` | 0.075 (fail) | 24 |

## The cleared stretch (Mark, S1134, under C4)

`.extractKinship2Structure()`'s raw matches are 10 overlapping 15-token
windows, one stretch of 24 tokens, all against
`nprcgenekeepr-6652419a7/comparePedigreeStructure.R`, the cache's copy of
this package's own old version of the function. There are none against
any kinship2, kinship, Therneau 2003 or base R file. The stretch is the end
of the mate-pair table and the function's last statement:

```
) , stringsAsFactors = FALSE ) list ( parentChildEdges = parentChildEdges ,
matePairs = matePairs , individuals = as.character ( displayedIds ) ) }
```

SPEC.md fixes every name in it: the three result names and their order,
the argument `displayedIds`, `as.character()`, and text that is never a
factor. Mark cleared it as trivial. It is listed, token for token, in
`A-cleared.tsv`, which `tests/testthat/test_cleanroomProvenance.R` reads:
a raw match is accepted only inside a listed stretch for that file and
that original.
