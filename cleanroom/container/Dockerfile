# The clean-room implementer's container (docs/planning/cleanroom-rewrite-plan.md
# section 4.3; Mark's rulings C1 and, S1132, managed settings and hashed
# names). Build it from the project root:
#   docker build -t nprc-cleanroom cleanroom/container
# and start a session with cleanroom/container/run.sh <batch>.
# Tests: tools/cleanroom/test_container.R.
FROM rocker/r-ver:4.6.2@sha256:7b0bfa4b4af875756b3e28801ad81cfcddeef713598834549bfdf12d20a80db4

ENV DEBIAN_FRONTEND=noninteractive

# System tools: iptables and ipset for the firewall, curl for the self-check
# and the Claude Code installer, git for the implementer's own commits, and
# libxml2 for lintr's xml2. Nothing that grants root rights.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl git iptables ipset libxml2-dev \
 && rm -rf /var/lib/apt/lists/*

# Only the allowlist and what it needs, from the dated snapshot renv.lock
# names. The image is Ubuntu 26.04 (resolute).
RUN Rscript -e 'install.packages(c("Matrix", "quadprog", "stringi", "testthat", "withr", "lintr"), repos = "https://packagemanager.posit.co/cran/__linux__/resolute/2026-10-31")'

# The base image ships twelve files that mention fingerprint names; none
# holds pedigree code and nothing here uses them (font settings, the font
# package's install scripts and dpkg records that list them, R's extensions
# manual, two survival-package docs). They are
# removed so that the self-check's line 3 holds with no exceptions (Mark's
# ruling, S1132). A new mention in a later base image fails that line.
RUN rm -f \
      /usr/share/fontconfig/conf.avail/09-autohint-if-no-hinting.conf \
      /usr/share/fontconfig/conf.avail/10-autohint.conf \
      /usr/share/fontconfig/conf.avail/65-fonts-persian.conf \
      /var/lib/dpkg/info/fontconfig-config.list \
      /var/lib/dpkg/info/fontconfig-config.md5sums \
      /var/lib/dpkg/info/fontconfig-config.postinst \
      /var/lib/dpkg/info/fontconfig-config.postrm \
      /var/lib/dpkg/info/fontconfig-config.preinst \
      /var/lib/dpkg/info/fontconfig-config.prerm \
      /usr/local/lib/R/doc/manual/R-exts.html \
      /usr/local/lib/R/library/survival/doc/survival.Rnw \
      /usr/local/lib/R/library/survival/NEWS.Rd

# The build fails if a forbidden package is installed, and records what is
# installed for the self-check's line 1.
COPY forbidden-packages.txt /opt/cleanroom/
RUN Rscript -e 'f <- readLines("/opt/cleanroom/forbidden-packages.txt"); f <- f[nzchar(f) & !startsWith(f, "#")]; ip <- installed.packages(); bad <- intersect(f, ip[, "Package"]); if (length(bad)) stop("forbidden packages installed: ", toString(bad)); writeLines(sort(unique(paste(ip[, "Package"], ip[, "Version"])), method = "radix"), "/opt/cleanroom/packages.txt")'

# The implementer: an ordinary user. Its Claude Code login is kept in the
# named volume run.sh mounts at ~/.claude.
RUN useradd --create-home --shell /bin/bash implementer \
 && mkdir -p /work /home/implementer/.claude \
 && chown implementer:implementer /work /home/implementer/.claude \
 && git config --system user.name "clean-room implementer" \
 && git config --system user.email "implementer@cleanroom.invalid" \
 && git config --system --add safe.directory /work

# Claude Code, pinned, installed as the implementer.
USER implementer
RUN curl -fsSL https://claude.ai/install.sh | bash -s 2.1.318
USER root

ENV DISABLE_AUTOUPDATER=1 \
    DISABLE_UPDATES=1 \
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
    DISABLE_TELEMETRY=1 \
    DISABLE_ERROR_REPORTING=1 \
    ENABLE_CLAUDEAI_MCP_SERVERS=false \
    CLAUDE_CODE_DISABLE_WEB_FETCH=1 \
    PATH=/home/implementer/.local/bin:$PATH

# The deny rules, as managed settings no other settings file can override.
COPY managed-settings.json /etc/claude-code/managed-settings.json
COPY firewall.sh entrypoint.sh selfcheck.sh collect-evidence.sh nameScan.R name-hashes.txt /opt/cleanroom/
RUN chmod 0644 /etc/claude-code/managed-settings.json /opt/cleanroom/*.txt \
      /opt/cleanroom/nameScan.R \
 && chmod 0755 /opt/cleanroom/*.sh

WORKDIR /work
ENTRYPOINT ["/opt/cleanroom/entrypoint.sh"]
CMD ["bash", "-l"]
