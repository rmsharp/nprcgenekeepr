## Exports one clean-room batch: the only way anything goes in through the
## wall (docs/planning/cleanroom-rewrite-plan.md sections 4.1-4.2).
## cleanroom/spec/common/ and cleanroom/spec/<batch>/ are copied into one work
## folder (mounted as /work in the container) with MANIFEST.sha256, which
## sha256sum -c reads. Every file is checked first:
##   - no fingerprint name (cleanroom/container/nameScan.R's rule);
##   - Mark's ruling C4 against every file in the originals cache: a file
##     fails when its raw containment at k = 15, window 10, is above 0 or its
##     longest normalized run is over 40 (tools/cleanroom/similarity.R);
##   - an .rds holds data only, never a function, a call or an environment;
##   - every other file is text.
## A check writes nothing. An export also needs Mark's approval record,
## cleanroom/ledger/<batch>-approval.md, naming the bundle's digest (the
## SHA-256 of its MANIFEST.sha256) on a "bundle-sha256:" line and the
## approver on an "approved-by:" line; it then leaves a copy of the manifest
## in cleanroom/ledger/<batch>-export.sha256.
## Run from the project root:
##   Rscript tools/cleanroom/exportBatch.R <batch> --check
##   Rscript tools/cleanroom/exportBatch.R <batch>
## (the second writes to ~/cleanroom-work/<batch>).
## Options: --cleanroom <dir>, --dest <dir>, --fingerprints <file>,
## --originals <dir>. CLEANROOM_WORK_ROOT moves ~/cleanroom-work.
## Exit status: 0 done or clean, 1 refused, 2 usage. Its tests are in
## test_bundle.R, beside it.

## Bundle and ledger paths use "/" on every system.
# nolint start: nonportable_path_linter.

## A batch is named by letters and digits only, so the name is safe in a
## path.
validBatchName <- function(batch) {
  if (!is.character(batch) || length(batch) != 1L || is.na(batch) ||
        !grepl("^[A-Za-z0-9]+$", batch)) {
    stop("batch names are letters and digits only", call. = FALSE)
  }
  batch
}

## The folder that holds one work folder per batch.
workRoot <- function() {
  Sys.getenv(
    "CLEANROOM_WORK_ROOT", file.path(path.expand("~"), "cleanroom-work")
  )
}

allFiles <- function(dir) {
  sort(list.files(dir, recursive = TRUE, all.files = TRUE), method = "radix")
}

## TRUE when dir, or any folder inside it, holds a file.
holdsFiles <- function(dir) length(allFiles(dir)) > 0L

## Copies each source to its target, making the folders it needs.
copyFiles <- function(sources, targets) {
  for (dir in unique(dirname(targets))) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }
  copied <- file.copy(sources, targets)
  if (!all(copied)) {
    stop(sprintf("could not copy %s", sources[!copied][[1L]]), call. = FALSE)
  }
  invisible(targets)
}

## The bundle's files: source (under cleanroomDir) and target (in the bundle).
bundleFiles <- function(batch, cleanroomDir) {
  validBatchName(batch)
  common <- file.path(cleanroomDir, "spec", "common")
  own <- file.path(cleanroomDir, "spec", batch)
  for (dir in c(own, common)) {
    if (!dir.exists(dir)) {
      stop(
        sprintf("no specification folder spec/%s", basename(dir)),
        call. = FALSE
      )
    }
  }
  commonFiles <- allFiles(common)
  ownFiles <- allFiles(own)
  both <- intersect(commonFiles, ownFiles)
  if (length(both)) {
    stop(sprintf(
      "both spec/common and spec/%s hold %s", batch,
      toString(both)
    ), call. = FALSE)
  }
  targets <- c(commonFiles, ownFiles)
  if ("MANIFEST.sha256" %in% targets) {
    stop("MANIFEST.sha256 is reserved for the bundle's manifest", call. = FALSE)
  }
  sources <- c(
    file.path("spec", "common", commonFiles), file.path("spec", batch, ownFiles)
  )
  order <- order(targets, method = "radix")
  data.frame(source = sources[order], target = targets[order])
}

## Manifest lines in sha256sum's format: "<sha256>  <target>".
manifestLines <- function(files, targets) {
  paste0(unname(tools::sha256sum(files)), "  ", targets)
}

## The SHA-256 of the manifest file those lines make.
manifestDigest <- function(lines) {
  cli::hash_sha256(paste0(paste(lines, collapse = "\n"), "\n"))
}

isTextFile <- function(path) {
  bytes <- readBin(path, "raw", n = file.size(path))
  !any(bytes == as.raw(0L))
}

## TRUE when x, or anything inside it or its attributes, is code.
containsCode <- function(x) {
  if (is.function(x) || is.language(x) || is.environment(x)) {
    return(TRUE)
  }
  if ((is.list(x) || is.pairlist(x)) && any(vapply(x, containsCode, NA))) {
    return(TRUE)
  }
  attrs <- attributes(x)
  !is.null(attrs) && any(vapply(attrs, containsCode, NA))
}

problemRow <- function(file, kind, detail,
                       line = rep(NA_integer_, length(file))) {
  data.frame(file = file, kind = kind, line = line, detail = detail)
}

noProblems <- function() {
  problemRow(character(0L), character(0L), character(0L), integer(0L))
}

## Problems with the .rds files: unreadable, or holding code.
dataProblems <- function(paths, targets) {
  rows <- lapply(seq_along(paths), function(i) {
    value <- tryCatch(readRDS(paths[[i]]), error = function(e) e)
    if (inherits(value, "error")) {
      problemRow(targets[[i]], "unreadable-data", conditionMessage(value))
    } else if (containsCode(value)) {
      problemRow(targets[[i]], "code-in-data", "holds code, not data")
    }
  })
  do.call(rbind, c(list(noProblems()), rows))
}

## Problems with the text files: fingerprint names, file by file and line by
## line.
nameProblems <- function(paths, targets, hashes) {
  rows <- lapply(seq_along(paths), function(i) {
    # nolint next: object_usage_linter. nameScan.R is sourced first.
    hits <- scanText(readLines(paths[[i]], warn = FALSE), hashes)
    if (nrow(hits)) {
      problemRow(
        targets[[i]], "name", sprintf("fingerprint name %s", hits$name),
        hits$line
      )
    }
  })
  do.call(rbind, c(list(noProblems()), rows))
}

## Every text file against every original, with Mark's ruling C4.
similarityTable <- function(paths, targets, originalsDir, k, w, maxRun) {
  if (!length(paths)) {
    return(data.frame(
      file = character(0L), original = character(0L),
      containmentRaw = numeric(0L), longestRun = integer(0L),
      fail = logical(0L)
    ))
  }
  originals <- sort(list.files(
    originalsDir,
    pattern = "[.][RrSsq]$", recursive = TRUE
  ), method = "radix")
  if (!length(originals)) {
    stop(sprintf(
      "no originals in %s; run tools/cleanroom/fetchOriginals.R",
      originalsDir
    ), call. = FALSE)
  }
  originalCode <- lapply(
    file.path(originalsDir, originals), readLines,
    warn = FALSE
  )
  rows <- lapply(seq_along(paths), function(i) {
    code <- readLines(paths[[i]], warn = FALSE)
    do.call(rbind, lapply(seq_along(originals), function(j) {
      # nolint next: object_usage_linter. similarity.R is sourced first.
      result <- compareCode(code, originalCode[[j]], k = k, w = w)
      data.frame(
        file = targets[[i]], original = originals[[j]],
        containmentRaw = result$containmentRaw,
        longestRun = result$longestRun,
        fail = isTRUE(result$containmentRaw > 0.0) ||
          result$longestRun > maxRun
      )
    }))
  })
  do.call(rbind, rows)
}

similarityProblems <- function(table) {
  failed <- table[table$fail, ]
  problemRow(
    failed$file, rep("similarity", nrow(failed)),
    sprintf(
      "raw %.3f, run %d against %s", failed$containmentRaw,
      failed$longestRun, failed$original
    )
  )
}

## Checks a batch's bundle and writes nothing.
checkBundle <- function(batch, cleanroomDir, fingerprintFile,
                        originalsDir = file.path(cleanroomDir, "originals"),
                        k = 15L, w = 10L, maxRun = 40L) {
  files <- bundleFiles(batch, cleanroomDir)
  paths <- file.path(cleanroomDir, files$source)
  isData <- endsWith(files$target, ".rds")
  isText <- !isData
  isText[isText] <- vapply(paths[isText], isTextFile, NA)
  isOther <- !isData & !isText
  # nolint next: object_usage_linter. nameScan.R is sourced first.
  hashes <- hashNames(fingerprintCores(contentLines(fingerprintFile)))
  similarity <- similarityTable(
    paths[isText], files$target[isText], originalsDir, k, w, maxRun
  )
  problems <- rbind(
    dataProblems(paths[isData], files$target[isData]),
    problemRow(
      files$target[isOther], rep("not-text", sum(isOther)),
      rep("not text and not an .rds", sum(isOther))
    ),
    nameProblems(paths[isText], files$target[isText], hashes),
    similarityProblems(similarity)
  )
  rownames(problems) <- NULL
  list(
    ok = nrow(problems) == 0L,
    problems = problems,
    similarity = similarity,
    digest = manifestDigest(manifestLines(paths, files$target)),
    files = files
  )
}

describeProblems <- function(problems) {
  where <- ifelse(
    is.na(problems$line), problems$file,
    paste0(problems$file, ":", problems$line)
  )
  paste(where, problems$kind, problems$detail, collapse = "; ")
}

## The digest and approver an approval record names (NA when absent).
readApproval <- function(file) {
  lines <- trimws(readLines(file, warn = FALSE))
  field <- function(name) {
    found <- lines[startsWith(lines, paste0(name, ":"))]
    value <- trimws(sub("^[^:]*:", "", found[1L]))
    if (length(found) && nzchar(value)) value else NA_character_
  }
  list(digest = field("bundle-sha256"), approver = field("approved-by"))
}

## The approval for exactly this bundle, or an error.
requireApproval <- function(batch, cleanroomDir, digest) {
  path <- sprintf("ledger/%s-approval.md", batch)
  file <- file.path(cleanroomDir, path)
  if (!file.exists(file)) {
    stop(sprintf("no approval record %s", path), call. = FALSE)
  }
  approval <- readApproval(file)
  if (!identical(approval$digest, digest)) {
    stop(sprintf(
      "approval is for other content: %s names %s, the bundle is %s",
      path, approval$digest, digest
    ), call. = FALSE)
  }
  if (is.na(approval$approver)) {
    stop(sprintf("approval names no approver: %s", path), call. = FALSE)
  }
  approval
}

## Checks a batch and, unless check is TRUE, exports it to dest.
exportBatch <- function(batch, cleanroomDir = "cleanroom",
                        dest = file.path(workRoot(), batch),
                        fingerprintFile = file.path(
                          "tools", "cleanroom", "results", "fingerprints.txt"
                        ),
                        originalsDir = file.path(cleanroomDir, "originals"),
                        check = FALSE) {
  result <- checkBundle(batch, cleanroomDir, fingerprintFile, originalsDir)
  if (check) {
    return(result)
  }
  if (!result$ok) {
    stop(
      sprintf("export refused: %s", describeProblems(result$problems)),
      call. = FALSE
    )
  }
  requireApproval(batch, cleanroomDir, result$digest)
  if (holdsFiles(dest)) {
    stop(sprintf("destination is not empty: %s", dest), call. = FALSE)
  }
  files <- result$files
  targets <- file.path(dest, files$target)
  copyFiles(file.path(cleanroomDir, files$source), targets)
  manifest <- manifestLines(targets, files$target)
  writeLines(manifest, file.path(dest, "MANIFEST.sha256"))
  ledger <- file.path(cleanroomDir, "ledger")
  dir.create(ledger, recursive = TRUE, showWarnings = FALSE)
  writeLines(manifest, file.path(ledger, sprintf("%s-export.sha256", batch)))
  invisible(list(dest = dest, digest = result$digest, manifest = manifest))
}

## Splits command-line arguments into one positional value, flags and
## valued options; NULL when they do not fit.
parseScriptArgs <- function(args, flags = character(0L),
                            valued = character(0L)) {
  parsed <- list(positional = character(0L), flags = character(0L))
  i <- 1L
  while (i <= length(args)) {
    arg <- args[[i]]
    if (arg %in% flags) {
      parsed$flags <- c(parsed$flags, arg)
    } else if (arg %in% valued && i < length(args)) {
      parsed[[sub("^--", "", arg)]] <- args[[i + 1L]]
      i <- i + 1L
    } else if (startsWith(arg, "--")) {
      return(NULL)
    } else {
      parsed$positional <- c(parsed$positional, arg)
    }
    i <- i + 1L
  }
  if (length(parsed$positional) != 1L) NULL else parsed
}

## Runs a command-line action: exit 1 with the message on an error.
runOrExit <- function(action) {
  tryCatch(action(), error = function(e) {
    message(conditionMessage(e))
    quit(status = 1L)
  })
}

if (sys.nframe() == 0L) {
  # nolint next: undesirable_function_linter.
  source(file.path("tools", "cleanroom", "similarity.R"))
  # nolint next: undesirable_function_linter.
  source(file.path("cleanroom", "container", "nameScan.R"))
  parsed <- parseScriptArgs(
    commandArgs(trailingOnly = TRUE),
    flags = "--check",
    valued = c("--cleanroom", "--dest", "--fingerprints", "--originals")
  )
  if (is.null(parsed)) {
    message(
      "usage: exportBatch.R <batch> [--check] [--cleanroom <dir>] ",
      "[--dest <dir>] [--fingerprints <file>] [--originals <dir>]"
    )
    quit(status = 2L)
  }
  batch <- parsed$positional
  cleanroomDir <- parsed$cleanroom
  if (is.null(cleanroomDir)) cleanroomDir <- "cleanroom"
  args <- list(batch = batch, cleanroomDir = cleanroomDir)
  args$dest <- parsed$dest
  args$fingerprintFile <- parsed$fingerprints
  args$originalsDir <- parsed$originals
  if ("--check" %in% parsed$flags) {
    result <- runOrExit(function() do.call(exportBatch, c(args, check = TRUE)))
    if (nrow(result$problems)) writeLines(describeProblems(result$problems))
    cat(sprintf("bundle digest: %s\n", result$digest))
    if (!result$ok) quit(status = 1L)
  } else {
    done <- runOrExit(function() do.call(exportBatch, args))
    cat(sprintf("exported %s to %s\nbundle digest: %s\n", batch, done$dest,
                done$digest))
  }
}

# nolint end
