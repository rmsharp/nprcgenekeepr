#!/usr/bin/env bash
# The container's first process (the Dockerfile's ENTRYPOINT), run as root:
# it turns the firewall on, and only then runs the command as the
# implementer, who has no root rights and cannot gain any
# (docs/planning/cleanroom-rewrite-plan.md section 4.3). If the firewall
# cannot start, nothing runs.
set -euo pipefail

/opt/cleanroom/firewall.sh

exec setpriv --reuid=implementer --regid=implementer --init-groups \
  --inh-caps=-all --bounding-set=-all --no-new-privs \
  env HOME=/home/implementer USER=implementer LOGNAME=implementer "$@"
