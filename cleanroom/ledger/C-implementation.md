# Batch C: the implementer session and its import (2026-11-07, Phases 10 and 13 and session S1139)

Batch C, `shrinkPedigree()` and `.solveJointQP()` (specs C and D in one
bundle, Mark's ruling C14), went through the wall and back
(docs/planning/cleanroom-rewrite-plan.md Phases 10, 11, 13 and 14). Mark
ran the container session; Claude, on this side, imported and re-checked
what came back.

## Phases 10 and 13 (Mark, in the container)

- **Bundle:** digest `b55e54d7...`, approved by Mark (`C-approval.md`), 20
  files in `~/cleanroom-work/C` (`C-export.sha256`).
- **Container:** `cleanroom/container/run.sh C`, container `cleanroom-C`
  (`docker run --rm`, so it is gone). Image `nprc-cleanroom`,
  `sha256:d6af93ca33e5...`, rebuilt for C17 in S1138 (`C-image.md`);
  Claude Code 2.1.318 (`../delivered/C/evidence/claude-version.txt`).
- **Self-check:** all five lines PASS, at both starts
  (`../delivered/C/evidence/selfcheck-20261107T191120Z.txt` and
  `selfcheck-20261107T212511Z.txt`, identical).
- **The work (19:11 to 20:22 UTC):** Mark's only message was "Begin batch C
  as /work/CLAUDE.md says." The implementer read the bundle, set up git
  (`b18d643`, the bundle as received), and asked Mark at each gate: PRE-RED
  to RED (yes), its own tests, 22 blocks, with the 120 acceptance tests all
  failing (`6b8272e`); RED to GREEN (yes), `shrinkPedigree()` with four
  helpers and `.solveJointQP()` with five (`42d2556`; its message says three
  of its own RED expectations of a helper missed SPEC.md's rule that a
  promoted, childless offspring is then a childless founder, and were
  corrected); GREEN to REFACTOR (yes), lint-clean with no change of
  behaviour (`c06488a`). Unlike A's and B's implementers it went on to
  REFACTOR, so its tests have no lints. No `questions.md` was written. Its 19
  shell commands and two file writes (`out/R/shrinkPedigree.R` and
  `out/R/solveJointQP.R`) stayed in `/work`, apart from running
  `/opt/cleanroom/selfcheck.sh` and three scratch scripts in the container's
  own `/tmp` (a timing check and a draft of one helper).
- **Its git identity:** its first `git config` command named Mark's login
  email (most likely from Claude Code's own context for the logged-in
  account, as in batch B; an inference), but its four commits' author is
  `clean-room implementer <implementer@cleanroom.invalid>`
  (`../delivered/C/evidence/git-log.txt`).
- **A second start (21:25 to 21:27 UTC):** Mark started the batch again
  after rereading the instructions (his account). That session ran the
  self-check, the tests and a timing check, said the batch was already
  finished, changed nothing and committed nothing; `out/` is identical to
  `c06488a` (read from this side, S1138).
- **Collect:** `collect-evidence.sh` wrote `evidence/` (version, git log,
  both self-checks, both transcripts); the login volume was empty afterwards.
  No screenshots were taken.

## Import (S1139)

- `Rscript tools/cleanroom/importBatch.R C`: 11 files into `../delivered/C/`
  (`C-import.sha256`). The 20 bundle files in the work folder still matched
  the export record, and the 11 copies match the work folder
  (`shasum -a 256 -c` in `delivered/C`: 11 OK; `cmp` against `out/` and
  `evidence/`: identical).
- **Transcripts (Mark's C8):** the originals,
  `transcripts/-work/aca6e02d-22e4-4cad-9349-9d74be128a56.jsonl` (the work,
  564,216 B, 185 records) and
  `transcripts/-work/72bad33e-d62a-4e35-9f55-45310d8bf1d7.jsonl` (the second
  start, 243,174 B, 75 records), SHA-256 as in `C-import.sha256`, are kept on
  Mark's Mac at `~/cleanroom-evidence/C/transcripts/-work/`, not in this
  repository. Committed, by the method of A's and B's (a script that
  reproduces both of their cleaned copies byte for byte from the originals):
  `C-transcript-cleaned.jsonl`, SHA-256
  `ce41c795e58865ca9875aaaf0b0e67c66be514eabe50da91d35e8f245c9eb3ff`, the 77
  user and assistant records with the 20 reasoning signatures removed and the
  login email replaced by `<email removed>` in the one command that held it
  (108 bookkeeping records dropped); and `C-transcript-restart-cleaned.jsonl`,
  SHA-256 `1633dbd3faae8ae8b2b76dbe75a4be352e9177a46ed30a71ba601c7686a5ba61`,
  22 records with 6 signatures removed (53 dropped). Neither holds an email,
  account or organization ID.

## Re-checked on this Mac (the authority)

- Acceptance tests against the delivered code: 120 blocks, 534
  expectations, 0 failed, 0 errors, 0 skipped.
- The implementer's own tests: 22 blocks, 52 expectations, 0 failed.
- `lintr::lint_dir("out/R")` and `lintr::lint_dir("out/tests")`: no lints.
- C4 against all 84 files of the originals cache, per delivered file (the
  functions it defines, as the provenance test reads them):

  | Delivered file | Raw containment | Longest normalized run (of 40) |
  |---|---|---|
  | `shrinkPedigree.R` | 0.022 (fail) | 31 |
  | `solveJointQP.R` | 0.016 (fail) | 44 (fail) |

  Every raw match and both runs over 40 are against the cache's copies of
  this package's own old code (`nprcgenekeepr-6652419a7/`); there are none
  against any kinship2, kinship, Therneau 2003 or base R file. The highest
  run against an outside file is 31 tokens, `solveJointQP.R` against
  kinship2's `pedigree.shrink.R`: a list of named arguments
  (`ID , ID = ID , ...`), under 40.
- With the swap made on a scratch copy of the package (S1139, before RED):
  the package's test suite 4,556 blocks, 18,723 expectations, 15 failed, 0
  errors, all 15 in the two blocks of `test_diagramSolverEquivalence.R` that
  Mark's C20 retires (the 17 unusual inputs against the frozen copy, and
  which quadprog routine they reach); the grid's 17 solves gave today's
  positions to the last bit on this Mac. The diagram gate
  (`perf_diagram_example_direct_seconds`, 4.6 s), one run each: 3.51 s with
  the swap, 3.69 s with today's code (load average about 3.7).

## The cleared stretches (Mark, S1139, under C4)

All nine are against the cache's copies of this package's own old code;
none is against any kinship2, kinship, Therneau 2003 or base R file.

- `shrinkPedigree.R`, seven raw stretches of 17 to 24 tokens (its longest
  run is 31, under 40): the signature, which SPEC.md fixes; the four input
  checks whose messages Mark's C15 kept word for word (checks 1 and 3 to 5:
  the missing columns, the length of `genotyped`, a missing value in it, the
  length of `affected`), against the old `shrinkPedigree.R`, and part of
  check 1 against the old `makePedigreeDiagramData.R`; and the three lines
  reading `id`, `sire` and `dam` as text, against the old
  `makePedigreeDiagramData.R`.
- `solveJointQP.R`, two stretches that are also normalized runs over 40, 44
  tokens against the frozen test copy (`helper-perfReference.R`) and 42
  against the old `makePedigreeDiagramData.R`: the end of the function
  before it (`) pmat }`), the signature SPEC.md states (its nine arguments,
  their order and defaults), and the first line reading the node ids,
  `id <- provisionalPos$id`, with the start of the next. Each holds that
  file's raw matches against the same original.

Mark cleared all nine as trivial. They are listed, token for token and once
per original, in `C-cleared.tsv`, which
`tests/testthat/test_cleanroomProvenance.R` reads: a raw 15-token match, and
from batch C on a normalized run over 40 tokens, is accepted only inside a
listed stretch for that file and that original.
