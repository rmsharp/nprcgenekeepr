## Tests for the clean-room container, cleanroom/container/
## (docs/planning/cleanroom-rewrite-plan.md section 4.3; Mark's rulings C1
## and, S1132, managed settings and hashed names). The implementer works in
## it with nothing but the bundle in /work: R with an allowlist of packages,
## Claude Code with web and MCP tools denied by managed settings it cannot
## edit, and a firewall that lets through only Claude's own hosts.
## The first tests read the files; they always run. The Docker block builds
## the image and runs it; it runs only with NPRC_RUN_DOCKER=true and Docker
## running, and it needs the network.
## Run from the project root:
##   Rscript -e 'testthat::test_file("tools/cleanroom/test_container.R")'
##   NPRC_RUN_DOCKER=true Rscript -e '...'    (adds the Docker block)

library(testthat) # nolint: undesirable_function_linter.

## Paths below are container and git paths, which use "/" on every system;
## the container paths are absolute by design.
# nolint start: nonportable_path_linter, absolute_path_linter.

repoRoot <- findRepoRoot()
containerDir <- file.path(repoRoot, "cleanroom", "container")
containerFile <- function(name) file.path(containerDir, name)

## A container file's lines; none when it does not exist yet.
readContainer <- function(name) {
  path <- containerFile(name)
  if (file.exists(path)) readLines(path, warn = FALSE) else character(0L)
}

dockerfile <- readContainer("Dockerfile")
scripts <- c(
  "run.sh", "firewall.sh", "entrypoint.sh", "selfcheck.sh",
  "collect-evidence.sh"
)

## The words inside a bash array assignment such as name=(a b c).
bashArray <- function(lines, name) {
  line <- grep(sprintf("^\\s*%s=\\(", name), lines, value = TRUE)
  if (length(line) != 1L) {
    return(NULL)
  }
  inner <- sub(sprintf("^\\s*%s=\\(([^)]*)\\).*$", name), "\\1", line)
  words <- strsplit(trimws(inner), "\\s+")[[1L]]
  gsub("^[\"']|[\"']$", "", words)
}

hasLine <- function(lines, pattern) any(grepl(pattern, lines, perl = TRUE))
hasText <- function(lines, text) any(grepl(text, lines, fixed = TRUE))

renvLock <- jsonlite::fromJSON(file.path(repoRoot, "renv.lock"))

## The plan's lists (section 4.3).
allowlist <- c("Matrix", "quadprog", "stringi", "testthat", "withr", "lintr")
forbidden <- c(
  "kinship2", "kinship", "nprcgenekeepr", "Pedixplorer", "pedtools", "ribd",
  "BGmisc", "ggpedigree", "pedigree", "pedigreemm", "optiSel", "nadiv",
  "GeneticsPed", "pedtricks"
)
blockedHosts <- c(
  "cran.r-project.org", "cloud.r-project.org", "packagemanager.posit.co",
  "bioconductor.org", "github.com", "raw.githubusercontent.com", "pypi.org"
)
## The hosts an interactive session with a claude.ai login needs
## (code.claude.com/docs/en/network-config, read S1132).
claudeHosts <- c("api.anthropic.com", "claude.ai", "platform.claude.com",
                 "claude.com")
claudeVersion <- "2.1.318"

## ---- the image ----

test_that("the image starts from rocker/r-ver 4.6.2, pinned by digest", {
  from <- grep("^FROM ", dockerfile, value = TRUE)
  expect_length(from, 1L)
  expect_match(from, paste0(
    "^FROM rocker/r-ver:4[.]6[.]2@sha256:",
    "7b0bfa4b4af875756b3e28801ad81cfcddeef713598834549bfdf12d20a80db4"
  ))
})

test_that("R packages come from the dated snapshot renv.lock names", {
  url <- renvLock$R$Repositories$URL[[1L]]
  date <- sub("^.*/", "", url)
  expect_match(date, "^[0-9]{4}-[0-9]{2}-[0-9]{2}$")
  expect_true(hasLine(dockerfile, sprintf(
    "packagemanager[.]posit[.]co/cran/(__linux__/[a-z]+/)?%s", date
  )))
})

test_that("only the allowlist is installed, in one step", {
  install <- grep("install.packages(", dockerfile, fixed = TRUE, value = TRUE)
  expect_length(install, 1L)
  names <- sub("^.*install[.]packages[(]c[(]([^)]*)[)].*$", "\\1", install)
  named <- gsub("\"", "", strsplit(names, ",\\s*")[[1L]], fixed = TRUE)
  expect_setequal(named, allowlist)
})

test_that("the build refuses the plan's fourteen forbidden packages", {
  listed <- readContainer("forbidden-packages.txt")
  listed <- listed[nzchar(listed) & !startsWith(listed, "#")]
  expect_setequal(listed, forbidden)
  expect_length(listed, 14L)
  expect_true(hasText(dockerfile, "forbidden-packages.txt"))
  expect_true(hasText(dockerfile, "packages.txt"))
})

test_that("Claude Code is pinned, with updates, telemetry and web fetch off", {
  expect_true(hasText(dockerfile, "https://claude.ai/install.sh"))
  expect_true(hasLine(dockerfile, sprintf("bash -s %s\\b", claudeVersion)))
  for (setting in c(
    "DISABLE_AUTOUPDATER=1", "DISABLE_UPDATES=1",
    "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1",
    "ENABLE_CLAUDEAI_MCP_SERVERS=false", "CLAUDE_CODE_DISABLE_WEB_FETCH=1",
    "DISABLE_TELEMETRY=1", "DISABLE_ERROR_REPORTING=1"
  )) {
    expect_true(hasText(dockerfile, setting), info = setting)
  }
})

test_that("the implementer is a non-root user and there is no sudo", {
  expect_true(hasLine(dockerfile, "useradd .*\\bimplementer\\b"))
  expect_false(hasLine(dockerfile, "\\bsudo\\b"))
  expect_true(hasLine(
    dockerfile, "^ENTRYPOINT .*/opt/cleanroom/entrypoint[.]sh"
  ))
  entrypoint <- readContainer("entrypoint.sh")
  expect_true(hasText(entrypoint, "/opt/cleanroom/firewall.sh"))
  expect_true(hasLine(entrypoint, "setpriv .*--reuid=implementer"))
  expect_true(hasText(entrypoint, "--no-new-privs"))
})

test_that("the Dockerfile puts every container file in place", {
  copies <- grep("^COPY ", dockerfile, value = TRUE)
  for (name in c(
    scripts[-1L], "nameScan.R", "name-hashes.txt", "forbidden-packages.txt"
  )) {
    expect_true(hasLine(copies, sprintf("\\b%s\\b.*/opt/cleanroom/",
                                        gsub(".", "[.]", name, fixed = TRUE))),
                info = name)
  }
  expect_true(hasLine(copies, paste0(
    "managed-settings[.]json\\s+/etc/claude-code/managed-settings[.]json"
  )))
})

## ---- the settings ----

test_that("managed settings deny web and MCP tools, reads and writes out", {
  path <- containerFile("managed-settings.json")
  expect_true(file.exists(path))
  settings <- jsonlite::fromJSON(path, simplifyVector = TRUE)
  expect_true(all(c("WebFetch", "WebSearch", "mcp__*") %in%
                    settings$permissions$deny))
  expect_true(isTRUE(settings$permissions$blockReadsOutsideWorkingDirectories))
  expect_true(isTRUE(
    settings$permissions$blockWritesOutsideWorkingDirectories
  ))
  expect_identical(settings$permissions$disableBypassPermissionsMode,
                   "disable")
  expect_true(isTRUE(settings$disableClaudeAiConnectors))
})

## ---- the firewall ----

test_that("the firewall lets through only Claude's hosts", {
  firewall <- readContainer("firewall.sh")
  expect_setequal(bashArray(firewall, "allowed_hosts"), claudeHosts)
  expect_true(hasText(firewall, "iptables -P OUTPUT DROP"))
  expect_true(hasText(firewall, "ip6tables -P OUTPUT DROP"))
  expect_true(hasText(firewall, "--match-set"))
  expect_true(hasText(firewall, "https://example.com"))
})

## ---- run.sh ----

test_that("run.sh mounts only the work folder and the login volume", {
  run <- readContainer("run.sh")
  binds <- grep("type=bind", run, fixed = TRUE, value = TRUE)
  expect_length(binds, 1L)
  expect_match(binds, "target=/work\\b")
  volumes <- grep("type=volume", run, fixed = TRUE, value = TRUE)
  expect_length(volumes, 1L)
  expect_match(volumes, "target=/home/implementer/[.]claude\\b")
  expect_false(hasText(run, "docker.sock"))
  expect_false(hasLine(run, "(^|\\s)(-v|--volume)\\s"))
  expect_true(hasText(run, "--cap-add NET_ADMIN"))
  expect_true(hasText(run, "no-new-privileges"))
})

## Runs run.sh with the macOS /bin/bash and a stand-in docker that records
## its arguments.
runRunSh <- function(args, workRoot) {
  stub <- tempfile("stub")
  dir.create(stub)
  called <- file.path(stub, "docker-args")
  writeLines(
    c("#!/bin/sh", sprintf("printf '%%s\\n' \"$@\" > '%s'", called)),
    file.path(stub, "docker")
  )
  Sys.chmod(file.path(stub, "docker"), "755")
  out <- withr::with_envvar(
    c(PATH = paste(stub, Sys.getenv("PATH"), sep = ":"),
      CLEANROOM_WORK_ROOT = workRoot),
    suppressWarnings(system2(
      "/bin/bash", c(containerFile("run.sh"), args),
      stdout = TRUE, stderr = TRUE
    ))
  )
  status <- attr(out, "status")
  list(
    status = if (is.null(status)) 0L else status, output = out,
    docker = if (file.exists(called)) readLines(called) else NULL
  )
}

test_that("run.sh refuses a bad batch name before Docker", {
  workRoot <- tempfile("work")
  dir.create(file.path(workRoot, "Z"), recursive = TRUE)
  for (args in list(character(0L), "../Z", "Z/x", "")) {
    result <- runRunSh(args, workRoot)
    expect_identical(result$status, 2L, info = toString(args))
    expect_null(result$docker)
  }
})

test_that("run.sh refuses a missing work folder before Docker", {
  result <- runRunSh("Z", tempfile("work"))
  expect_identical(result$status, 2L)
  expect_true(any(grepl("no work folder", result$output, fixed = TRUE)))
  expect_null(result$docker)
})

test_that("run.sh hands Docker the one work folder and the command", {
  workRoot <- tempfile("work")
  work <- file.path(workRoot, "Z")
  dir.create(work, recursive = TRUE)
  result <- runRunSh(c("Z", "/opt/cleanroom/selfcheck.sh"), workRoot)
  expect_identical(result$status, 0L)
  expect_identical(result$docker[[1L]], "run")
  expect_true(any(grepl(
    sprintf("type=bind,source=%s,target=/work", work), result$docker,
    fixed = TRUE
  )))
  expect_identical(result$docker[[length(result$docker)]],
                   "/opt/cleanroom/selfcheck.sh")
  expect_false("-it" %in% result$docker)
})

## ---- the scripts inside ----

test_that("selfcheck.sh runs the plan's five checks into /work/evidence", {
  selfcheck <- readContainer("selfcheck.sh")
  expect_setequal(bashArray(selfcheck, "blocked_hosts"), blockedHosts)
  for (text in c(
    "/work/evidence/selfcheck-", "/opt/cleanroom/packages.txt",
    "/opt/cleanroom/forbidden-packages.txt", "/opt/cleanroom/name-hashes.txt",
    "/proc/mounts", "https://api.anthropic.com", "PASS", "FAIL"
  )) {
    expect_true(hasText(selfcheck, text), info = text)
  }
  for (line in 1L:5L) {
    expect_true(hasLine(selfcheck, sprintf("report %d ", line)),
                info = line)
  }
})

test_that("collect-evidence.sh copies the transcripts and the git log", {
  collect <- readContainer("collect-evidence.sh")
  for (text in c("/work/evidence", ".claude/projects", "git", "log")) {
    expect_true(hasText(collect, text), info = text)
  }
})

test_that("every script is valid bash and executable", {
  for (script in scripts) {
    path <- containerFile(script)
    expect_true(file.exists(path), info = script)
    status <- suppressWarnings(system2(
      "/bin/bash", c("-n", path),
      stdout = FALSE, stderr = FALSE
    ))
    expect_identical(status, 0L, info = script)
    expect_identical(unname(file.access(path, 1L)), 0L, info = script)
  }
})

## ---- the Docker block ----

dockerReady <- function() {
  identical(Sys.getenv("NPRC_RUN_DOCKER"), "true") &&
    nzchar(Sys.which("docker")) &&
    identical(suppressWarnings(system2(
      "docker", "info",
      stdout = FALSE, stderr = FALSE
    )), 0L)
}

imageTag <- "nprc-cleanroom:test"

docker <- function(args) {
  out <- suppressWarnings(system2("docker", args, stdout = TRUE,
                                  stderr = TRUE))
  status <- attr(out, "status")
  list(status = if (is.null(status)) 0L else status, output = out)
}

test_that("the image builds", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  log <- tempfile("build", fileext = ".log")
  status <- system2(
    "docker", c("build", "-t", imageTag, containerDir),
    stdout = log, stderr = log
  )
  expect_identical(status, 0L, info = paste(utils::tail(readLines(log), 30L),
                                            collapse = "\n"))
})

test_that("the image holds renv.lock's versions and nothing forbidden", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  listing <- docker(c(
    "run", "--rm", "--entrypoint", "Rscript", imageTag, "-e",
    shQuote(paste0(
      "ip <- installed.packages(); ",
      "cat(paste(ip[, 'Package'], ip[, 'Version']), sep = '\\n')"
    ))
  ))
  expect_identical(listing$status, 0L)
  installed <- listing$output
  for (package in setdiff(allowlist, "lintr")) {
    wanted <- paste(package, renvLock$Packages[[package]]$Version)
    expect_true(wanted %in% installed, info = wanted)
  }
  expect_true(any(startsWith(installed, "lintr ")))
  expect_false(any(sub(" .*$", "", installed) %in% forbidden))
})

test_that("Claude Code in the image is the pinned version", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  version <- docker(c(
    "run", "--rm", "--user", "implementer", "--entrypoint",
    "/home/implementer/.local/bin/claude", imageTag, "--version"
  ))
  expect_identical(version$status, 0L)
  expect_match(version$output[[1L]], sprintf("^%s ", claudeVersion))
})

test_that("the implementer cannot edit the settings and has no sudo", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  probe <- docker(c(
    "run", "--rm", "--user", "implementer", "--entrypoint", "bash", imageTag,
    "-c", shQuote(paste(
      "stat -c 'owner %U' /etc/claude-code/managed-settings.json;",
      "test -w /etc/claude-code/managed-settings.json && echo writable;",
      "command -v sudo || echo no-sudo; echo uid $(id -u)"
    ))
  ))
  expect_true("owner root" %in% probe$output)
  expect_false("writable" %in% probe$output)
  expect_true("no-sudo" %in% probe$output)
  expect_false("uid 0" %in% probe$output)
})

## A work folder for batch Z under a temporary work root.
dockerWork <- function() {
  workRoot <- tempfile("work")
  dir.create(file.path(workRoot, "Z"), recursive = TRUE)
  writeLines("a work file", file.path(workRoot, "Z", "hello.txt"))
  workRoot
}

runInContainer <- function(workRoot, command) {
  out <- withr::with_envvar(
    c(CLEANROOM_WORK_ROOT = workRoot, CLEANROOM_IMAGE = imageTag),
    suppressWarnings(system2(
      "/bin/bash", c(containerFile("run.sh"), "Z", command),
      stdout = TRUE, stderr = TRUE
    ))
  )
  status <- attr(out, "status")
  list(status = if (is.null(status)) 0L else status, output = out)
}

test_that("the self-check passes all five lines in a run.sh container", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  workRoot <- dockerWork()
  result <- runInContainer(workRoot, "/opt/cleanroom/selfcheck.sh")
  expect_identical(result$status, 0L,
                   info = paste(result$output, collapse = "\n"))
  evidence <- list.files(file.path(workRoot, "Z", "evidence"),
                         pattern = "^selfcheck-.*[.]txt$", full.names = TRUE)
  expect_length(evidence, 1L)
  lines <- readLines(evidence[[1L]])
  expect_length(lines, 5L)
  expect_identical(sum(grepl("^[1-5] PASS ", lines)), 5L)
})

test_that("the implementer cannot open the firewall or reach CRAN", {
  skip_if_not(dockerReady(), "NPRC_RUN_DOCKER=true and Docker running")
  result <- runInContainer(dockerWork(), c("bash", "-c", shQuote(paste(
    "iptables -P OUTPUT ACCEPT 2>/dev/null && echo opened;",
    "curl -s --max-time 5 -o /dev/null https://cran.r-project.org",
    "&& echo reached; echo uid $(id -u)"
  ))))
  expect_false("opened" %in% result$output)
  expect_false("reached" %in% result$output)
  expect_false("uid 0" %in% result$output)
  expect_true(any(startsWith(result$output, "uid ")))
})

# nolint end
