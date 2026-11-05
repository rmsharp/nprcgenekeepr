# Batch Z: the Phase 2 dry run (2026-11-05, session S1132)

The toy batch `clampValues()` went through the wall and back
(docs/planning/cleanroom-rewrite-plan.md Phase 2). Mark ran the container
session; Claude, on this side, exported, imported and re-checked.

## What happened

- **Export:** bundle digest `0ee18109f706af86c6a9d15f4c987dac3f1a1ce0c3dedad7796d53d3e734caf8`,
  approved by Mark (`Z-approval.md`), 11 files to `~/cleanroom-work/Z`
  (`Z-export.sha256`). Image `nprc-cleanroom`, `sha256:529e1491fe17...`
  (`Z-image.md`, `Z-docker-build.log`).
- **Start:** `cleanroom/container/run.sh Z` printed the firewall line. Typing
  the bare name `run.sh` does not work; the full path does.
- **Login:** the login screen's URL (465 characters; `code_challenge_method`
  starts at character 389) was cut when copied, and claude.ai answered
  "Invalid code_challenge_method: missing". `claude auth login` in the
  container's shell prints the URL on one line; copied whole, it worked.
- **Self-check:** all five lines PASS
  (`../delivered/Z/evidence/selfcheck-20261105T204146Z.txt`).
- **Web tools:** asked to try WebSearch and WebFetch once each, the
  implementer found neither in its tool list ("No matching deferred tools
  found"): the managed deny rules remove them rather than refusing a call
  (`Z-dryrun-2-web-tools.png`).
- **`/mcp`:** "No MCP servers configured" (`Z-dryrun-3-mcp.png`).
- **`/permissions`, Deny:** `mcp__*`, `WebFetch`, `WebSearch` (the managed
  rules) and `EnterWorktree`, `ExitWorktree`, which Claude Code adds itself
  (`Z-dryrun-4-permissions.png`).
- **The work:** Mark's first message was "go". The implementer read the
  bundle, set up git, and asked Mark at each gate: PRE-RED to RED (commit
  `3c7e80a`, its own tests), RED to GREEN (`5ddaf5c`), then GREEN to REFACTOR,
  where Mark chose to stop at GREEN (`Z-dryrun-1-session.png`). No
  `questions.md` was written. Its 8 shell commands all stayed in `/work`; none
  read R's own source.
- **Collect and import:** `collect-evidence.sh`, then
  `Rscript tools/cleanroom/importBatch.R Z`: 7 files into `../delivered/Z/`
  (`Z-import.sha256`). The 11 bundle files in the work folder still matched
  the export record, and the 7 copies matched the import record.

## Re-checked on this Mac (the authority)

- Acceptance tests against the delivered code: 7 blocks, 26 expectations,
  0 failed, 0 errors (the container said 26 passed).
- The implementer's own tests: 15 blocks, 91 expectations, 0 failed.
- `lintr::lint_dir()` on the delivered R: no lints.
- C4 against all 84 files of the originals cache: raw containment 0, longest
  normalized run 20 of 40; no fail.

## The transcript (Mark's ruling: a cleaned copy)

- **Original:** `transcripts/-work/445e67e5-3575-4b29-a433-f17bc4ac7e97.jsonl`,
  318 KB, 120 records, SHA-256
  `1edeab1a678388549ce4d064e8191081961b351140aeabc766014230ae948759` (as in
  `Z-import.sha256`). Kept on Mark's Mac at
  `~/cleanroom-evidence/Z/transcripts/-work/`, not in this repository, because
  it holds his email address, his account and organization IDs, his plan name
  and Claude Code's own instructions.
- **Committed:** `Z-transcript-cleaned.jsonl`, SHA-256
  `818642bb10dd2a3b216f318af2fd6954c3f66c36a4323ef5b2793eb113a5c620`: the 45
  user and assistant records (every prompt, answer, tool call and result),
  with the 10 reasoning signatures removed. Dropped whole: 75 records of
  Claude Code's own bookkeeping (attachments 15, API request records 19, mode
  and permission-mode 12, session-owner 6, last-prompt 6, a latch 6,
  file-history snapshots 4, tools-used 3, system 2, cost 2). The email
  address and the account IDs were only in dropped records.
