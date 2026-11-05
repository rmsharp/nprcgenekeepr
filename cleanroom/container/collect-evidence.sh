#!/usr/bin/env bash
# Mark runs this in the container after leaving Claude Code, when the
# session's transcript is complete (docs/planning/cleanroom-rewrite-plan.md
# section 4.3). It copies the transcripts (~/.claude/projects/, in the login
# volume) and /work's git log into /work/evidence/, then deletes the
# transcripts from the volume, so that the volume keeps only the login and
# the next batch's session cannot read this one.
set -euo pipefail

evidence=/work/evidence
mkdir -p "$evidence/transcripts"

projects="$HOME/.claude/projects"
if [ -d "$projects" ]; then
  cp -R "$projects"/. "$evidence/transcripts/"
  rm -rf "$projects"
fi

if [ -d /work/.git ]; then
  git -C /work log --stat > "$evidence/git-log.txt"
fi

claude --version > "$evidence/claude-version.txt" 2>&1 || true
echo "evidence written to $evidence"
