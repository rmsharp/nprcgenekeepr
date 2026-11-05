#!/usr/bin/env bash
# Starts the clean-room container for one batch, on the host (Mark's Mac):
#   cleanroom/container/run.sh <batch> [command ...]
# It mounts only the batch's work folder, ~/cleanroom-work/<batch> (written by
# tools/cleanroom/exportBatch.R; CLEANROOM_WORK_ROOT moves ~/cleanroom-work),
# at /work, and a named volume that keeps Claude Code's login in the
# implementer's ~/.claude: no other host folder and no Docker socket. The
# image is nprc-cleanroom (CLEANROOM_IMAGE names another); build it first:
#   docker build -t nprc-cleanroom cleanroom/container
# With no command it opens a shell in /work, where "claude" starts a session.
# Exit status 2 for a bad batch name or a missing work folder, before Docker
# is called. Works under macOS's /bin/bash 3.2 and newer bash
# (docs/planning/cleanroom-rewrite-plan.md section 4.3).
set -euo pipefail

batch="${1:-}"
if [[ ! "$batch" =~ ^[A-Za-z0-9]+$ ]]; then
  echo "usage: run.sh <batch> [command ...] (letters and digits only)" >&2
  exit 2
fi
shift

work="${CLEANROOM_WORK_ROOT:-$HOME/cleanroom-work}/$batch"
case "$work" in
  /*) ;;
  *) work="$PWD/$work" ;;
esac
if [[ ! -d "$work" ]]; then
  echo "run.sh: no work folder $work; export the batch first" \
    "(tools/cleanroom/exportBatch.R)" >&2
  exit 2
fi

image="${CLEANROOM_IMAGE:-nprc-cleanroom}"
interactive=()
if [[ -t 0 && -t 1 ]]; then
  interactive=(-it)
fi

exec docker run --rm ${interactive[@]+"${interactive[@]}"} \
  --name "cleanroom-$batch" \
  --hostname cleanroom \
  --cap-add NET_ADMIN --cap-add NET_RAW \
  --security-opt no-new-privileges \
  --mount "type=bind,source=$work,target=/work" \
  --mount "type=volume,source=nprc-cleanroom-login,target=/home/implementer/.claude" \
  "$image" ${@+"$@"}
