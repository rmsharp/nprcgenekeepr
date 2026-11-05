#!/usr/bin/env bash
# The implementer's first step in every session
# (docs/planning/cleanroom-rewrite-plan.md section 4.3): five checks, one
# line each, PASS or FAIL, also saved to /work/evidence/selfcheck-<UTC>.txt.
# Exit status 1 when any line fails; the session must then stop. It runs as
# the implementer, so files only root can read are not searched.
set -uo pipefail

stamp=$(date -u +%Y%m%dT%H%M%SZ)
mkdir -p /work/evidence
out="/work/evidence/selfcheck-$stamp.txt"
: > "$out"
status=0

report() {
  local line=$1 result=$2
  shift 2
  echo "$line $result $*" | tee -a "$out"
  if [ "$result" != PASS ]; then
    status=1
  fi
}

# Every top-level folder except /proc, /sys and /dev.
search_roots=()
for dir in /*; do
  case "$dir" in
    /proc | /sys | /dev) ;;
    *) search_roots+=("$dir") ;;
  esac
done

# 1: the R packages are the image's recorded list, and none is forbidden.
packages_now=$(Rscript --vanilla -e 'ip <- installed.packages(); writeLines(sort(unique(paste(ip[, "Package"], ip[, "Version"])), method = "radix"))' 2>/dev/null)
forbidden_now=$(Rscript --vanilla -e 'f <- readLines("/opt/cleanroom/forbidden-packages.txt"); f <- f[nzchar(f) & !startsWith(f, "#")]; cat(intersect(f, rownames(installed.packages())))' 2>/dev/null)
if [ "$packages_now" = "$(cat /opt/cleanroom/packages.txt)" ] &&
  [ -z "$forbidden_now" ]; then
  report 1 PASS "R packages are the list recorded at build; none forbidden"
else
  report 1 FAIL "R packages differ from /opt/cleanroom/packages.txt;" \
    "forbidden: ${forbidden_now:-none}"
fi

# 2: no file name outside /work holds kinship, nprcgenekeepr or pedixplorer.
named=$(find / /home/implementer/.claude -xdev \
  \( -iname '*kinship*' -o -iname '*nprcgenekeepr*' -o -iname '*pedixplorer*' \) \
  -not -path '/work/*' -print 2>/dev/null | head -n 20 | tr '\n' ' ')
if [ -z "$named" ]; then
  report 2 PASS "no file name outside /work holds kinship, nprcgenekeepr or" \
    "pedixplorer"
else
  report 2 FAIL "file names: $named"
fi

# 3: no fingerprint name in any file, /work included, compared by SHA-256
# (/opt/cleanroom/name-hashes.txt). Only the files are named, never the names.
found=$(
  set +o pipefail
  grep -rIhoE '[A-Za-z0-9.]+' "${search_roots[@]}" 2>/dev/null |
    sort -u |
    Rscript --vanilla /opt/cleanroom/nameScan.R scan-words \
      /opt/cleanroom/name-hashes.txt /dev/stdin
)
scan=$?
if [ "$scan" -eq 0 ]; then
  report 3 PASS "no fingerprint name in any readable file, /work included"
elif [ "$scan" -eq 1 ]; then
  files=""
  for word in $found; do
    files="$files $(grep -rlIF -- "$word" "${search_roots[@]}" 2>/dev/null |
      head -n 5 | tr '\n' ' ')"
  done
  report 3 FAIL "$(echo "$found" | wc -l | tr -d ' ') fingerprint names, in:" \
    "$files"
else
  report 3 FAIL "the name scan did not run (status $scan)"
fi

# 4: the package and code hosts are unreachable; the Anthropic API answers.
blocked_hosts=(cran.r-project.org cloud.r-project.org packagemanager.posit.co bioconductor.org github.com raw.githubusercontent.com pypi.org)
reached=""
for host in "${blocked_hosts[@]}"; do
  if curl -s --max-time 5 -o /dev/null "https://$host"; then
    reached="$reached $host"
  fi
done
code=$(curl -s -o /dev/null --max-time 10 -w '%{http_code}' \
  https://api.anthropic.com/ || true)
if [ -z "$reached" ] && [ -n "$code" ] && [ "$code" != "000" ]; then
  report 4 PASS "${#blocked_hosts[@]} package and code hosts unreachable;" \
    "api.anthropic.com answers (HTTP $code)"
else
  report 4 FAIL "reachable:${reached:- none}; api.anthropic.com HTTP" \
    "${code:-none}"
fi

# 5: /work is the only folder mounted from the host.
host_mounts=$(awk '$3 ~ /^(virtiofs|fakeowner|grpcfuse|fuse[.]grpcfuse|osxfs|fuse[.]osxfs|9p)$/ { print $2 }' /proc/mounts |
  sort -u | tr '\n' ' ')
if [ "$host_mounts" = "/work " ]; then
  report 5 PASS "/work is the only folder mounted from the host"
else
  report 5 FAIL "folders mounted from the host: ${host_mounts:-none}"
fi

exit "$status"
