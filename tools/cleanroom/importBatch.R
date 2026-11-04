## Imports what one clean-room batch delivered: the only way anything comes
## back out through the wall (docs/planning/cleanroom-rewrite-plan.md section
## 4.1). From the batch's work folder it takes only out/R/*.R (top level),
## out/tests/**/*.R and everything under evidence/, into
## cleanroom/delivered/<batch>/R/, tests/ and evidence/, unchanged, and writes
## cleanroom/ledger/<batch>-import.sha256 listing each with its SHA-256.
## It refuses first when any specification file changed or is missing since
## the export (checked against cleanroom/ledger/<batch>-export.sha256, not
## against the work folder's own MANIFEST.sha256, which must also be
## unchanged), when anything under out/ or evidence/ is a symbolic link, when
## out/R holds no code, or when delivered/<batch> already holds files.
## Run from the project root:
##   Rscript tools/cleanroom/importBatch.R <batch>
## (it reads ~/cleanroom-work/<batch>).
## Options: --cleanroom <dir>, --from <dir>. Exit status: 0 done, 1 refused,
## 2 usage. It uses exportBatch.R's helpers. Its tests are in
## test_bundle.R, beside it.

## Bundle, ledger and delivered paths use "/" on every system.
# nolint start: nonportable_path_linter, object_usage_linter.

## Stops unless every specification file in the work folder is as exported.
requireUnchangedBundle <- function(batch, cleanroomDir, from) {
  path <- sprintf("ledger/%s-export.sha256", batch)
  record <- file.path(cleanroomDir, path)
  if (!file.exists(record)) {
    stop(sprintf("no export record %s", path), call. = FALSE)
  }
  if (!dir.exists(from)) {
    stop(sprintf("no work folder %s", from), call. = FALSE)
  }
  exported <- readLines(record, warn = FALSE)
  sums <- substr(exported, 1L, 64L)
  paths <- substring(exported, 67L)
  missing <- paths[!file.exists(file.path(from, paths))]
  if (length(missing)) {
    stop(
      sprintf("missing since export: %s", toString(missing)),
      call. = FALSE
    )
  }
  changed <- paths[unname(tools::sha256sum(file.path(from, paths))) != sums]
  if (length(changed)) {
    stop(
      sprintf("changed since export: %s", toString(changed)),
      call. = FALSE
    )
  }
  manifest <- file.path(from, "MANIFEST.sha256")
  if (!file.exists(manifest) ||
        !identical(readLines(manifest, warn = FALSE), exported)) {
    stop("MANIFEST.sha256 changed since export", call. = FALSE)
  }
  paths
}

## Stops when anything under the given folders of from is a symbolic link.
refuseLinks <- function(from, dirs) {
  entries <- unlist(lapply(dirs, function(dir) {
    file.path(dir, list.files(
      file.path(from, dir),
      recursive = TRUE, all.files = TRUE, include.dirs = TRUE
    ))
  }))
  links <- entries[nzchar(Sys.readlink(file.path(from, entries)))]
  if (length(links)) {
    stop(sprintf(
      "symbolic link in the work folder: %s", toString(links)
    ), call. = FALSE)
  }
}

## The files to take: source (in the work folder) and target (delivered).
deliveredFiles <- function(from) {
  rDir <- file.path(from, "out", "R")
  code <- list.files(rDir, pattern = "[.]R$", all.files = TRUE)
  code <- code[!dir.exists(file.path(rDir, code))]
  if (!length(code)) {
    stop("no delivered code in out/R", call. = FALSE)
  }
  tests <- list.files(
    file.path(from, "out", "tests"),
    pattern = "[.]R$", recursive = TRUE, all.files = TRUE
  )
  evidence <- list.files(
    file.path(from, "evidence"),
    recursive = TRUE, all.files = TRUE
  )
  data.frame(
    source = c(
      file.path("out", "R", code), file.path("out", "tests", tests),
      file.path("evidence", evidence)
    ),
    target = c(
      file.path("R", code), file.path("tests", tests),
      file.path("evidence", evidence)
    )
  )
}

## Imports a batch's delivered code, tests and evidence.
importBatch <- function(batch, cleanroomDir = "cleanroom",
                        from = file.path(workRoot(), batch)) {
  validBatchName(batch)
  bundle <- requireUnchangedBundle(batch, cleanroomDir, from)
  refuseLinks(from, c("out", "evidence"))
  files <- deliveredFiles(from)
  dest <- file.path(cleanroomDir, "delivered", batch)
  if (length(list.files(dest, recursive = TRUE, all.files = TRUE))) {
    stop(sprintf("delivered/%s already holds files", batch), call. = FALSE)
  }
  targets <- file.path(dest, files$target)
  for (dir in unique(dirname(targets))) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }
  copied <- file.copy(file.path(from, files$source), targets)
  if (!all(copied)) {
    stop(sprintf("could not copy %s", files$source[!copied][[1L]]),
         call. = FALSE)
  }
  files$sha256 <- unname(tools::sha256sum(targets))
  record <- files[order(files$target, method = "radix"), ]
  writeLines(
    paste0(record$sha256, "  ", record$target),
    file.path(cleanroomDir, "ledger", sprintf("%s-import.sha256", batch))
  )
  everything <- list.files(from, recursive = TRUE, all.files = TRUE)
  everything <- everything[!startsWith(everything, ".git/")]
  skipped <- setdiff(everything, c(files$source, bundle, "MANIFEST.sha256"))
  invisible(list(imported = files, skipped = skipped))
}

if (sys.nframe() == 0L) {
  # nolint next: undesirable_function_linter.
  source(file.path("tools", "cleanroom", "exportBatch.R"))
  parsed <- parseScriptArgs(
    commandArgs(trailingOnly = TRUE),
    valued = c("--cleanroom", "--from")
  )
  if (is.null(parsed)) {
    message("usage: importBatch.R <batch> [--cleanroom <dir>] [--from <dir>]")
    quit(status = 2L)
  }
  args <- list(batch = parsed$positional)
  if (!is.null(parsed$cleanroom)) args$cleanroomDir <- parsed$cleanroom
  args$from <- parsed$from
  done <- runOrExit(function() do.call(importBatch, args))
  cat(sprintf(
    "imported %d files into delivered/%s\n", nrow(done$imported),
    parsed$positional
  ))
}

# nolint end
