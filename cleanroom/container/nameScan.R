## The one rule for finding the clean room's fingerprint names in text
## (docs/planning/cleanroom-rewrite-plan.md sections 4.2-4.3). On this side,
## tools/cleanroom/exportBatch.R checks every specification file with it. In
## the container, the self-check (selfcheck.sh, line 3) checks every word on
## the filesystem with it, against name-hashes.txt: a SHA-256 of each name,
## so the container never holds the names themselves (Mark's ruling, S1132).
##
## The rule: text splits into words made of letters, digits and dots; every
## run of a word's dotted parts ("a.b.c" gives a, a.b, a.b.c, b, b.c, c) is
## compared with the names. So a name is found wherever no letter or digit
## touches it. A name is compared by its word part: symbols are dropped and
## dots trimmed from its ends.
##
## Command line (run with Rscript, which needs only base R and cli):
##   Rscript nameScan.R hash <fingerprints.txt> <out>   write the hash file
##   Rscript nameScan.R scan-words <hashes> <words>     print the names found
##                                                      among the words, one
##                                                      per line; exit 1 if any
## Its tests are in tools/cleanroom/test_nameScan.R.

## The word part of each name: letters, digits and inner dots.
nameCore <- function(names) {
  core <- gsub("[^A-Za-z0-9.]", "", names)
  gsub("^[.]+|[.]+$", "", core)
}

## The word parts to look for, sorted: no repeats, no empty part and none of
## the plain words in exclude.
fingerprintCores <- function(names, exclude = "pedigree") {
  cores <- nameCore(names)
  sort(setdiff(unique(cores[nzchar(cores)]), exclude), method = "radix")
}

## The words of text (a vector of lines): its runs of letters, digits and
## dots.
textWords <- function(lines) {
  words <- unlist(
    regmatches(lines, gregexpr("[A-Za-z0-9.]+", lines)),
    use.names = FALSE
  )
  if (is.null(words)) character(0L) else words
}

## Every run of each word's dotted parts, once.
wordVariants <- function(words) {
  words <- unique(words)
  dotted <- grepl(".", words, fixed = TRUE)
  runs <- lapply(words[dotted], function(word) {
    parts <- strsplit(word, ".", fixed = TRUE)[[1L]]
    parts <- parts[nzchar(parts)]
    n <- length(parts)
    unlist(lapply(seq_len(n), function(from) {
      vapply(
        seq.int(from, n),
        function(to) paste(parts[seq.int(from, to)], collapse = "."),
        ""
      )
    }))
  })
  unique(c(words[!dotted], unlist(runs, use.names = FALSE)))
}

## SHA-256 of each string, as lowercase hex.
hashNames <- function(x) cli::hash_sha256(x)

## The names among words whose hashes are in hashes, sorted.
scanWords <- function(words, hashes) {
  variants <- wordVariants(words)
  sort(variants[hashNames(variants) %in% hashes], method = "radix")
}

## Each line of text that holds a name, with the name.
scanText <- function(lines, hashes) {
  hits <- lapply(seq_along(lines), function(i) {
    found <- scanWords(textWords(lines[[i]]), hashes)
    if (length(found)) data.frame(line = i, name = found) else NULL
  })
  result <- do.call(rbind, hits)
  if (is.null(result)) {
    return(data.frame(line = integer(0L), name = character(0L)))
  }
  rownames(result) <- NULL
  result
}

## The non-comment, non-blank lines of a file, trimmed.
contentLines <- function(file) {
  lines <- trimws(readLines(file, warn = FALSE))
  lines[nzchar(lines) & !startsWith(lines, "#")]
}

## The hashes in a hash file.
readNameHashes <- function(file) {
  lines <- contentLines(file)
  bad <- which(!grepl("^[0-9a-f]{64}$", lines))
  if (length(bad)) {
    stop(
      sprintf("entry %d of %s is not a SHA-256", bad[[1L]], basename(file)),
      call. = FALSE
    )
  }
  lines
}

## Writes the hash file for a fingerprint list: one SHA-256 per word part.
writeNameHashes <- function(fingerprintFile, out, exclude = "pedigree") {
  hashes <- sort(
    hashNames(fingerprintCores(contentLines(fingerprintFile), exclude)),
    method = "radix"
  )
  writeLines(c(
    "# SHA-256 of the word part of each clean-room fingerprint name, one per",
    "# line, written by writeNameHashes() in nameScan.R; the names are not",
    # nolint next: nonportable_path_linter.
    "# held here (docs/planning/cleanroom-rewrite-plan.md section 4.3).",
    hashes
  ), out)
  invisible(hashes)
}

if (sys.nframe() == 0L) {
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) == 3L && args[[1L]] == "hash") {
    writeNameHashes(args[[2L]], args[[3L]])
  } else if (length(args) == 3L && args[[1L]] == "scan-words") {
    ## A pipe (/dev/stdin) is read raw, with a warning that says only that.
    words <- suppressWarnings(readLines(args[[3L]], warn = FALSE))
    found <- scanWords(words, readNameHashes(args[[2L]]))
    if (length(found)) {
      writeLines(found)
      quit(status = 1L)
    }
  } else {
    message(
      "usage: nameScan.R hash <fingerprints.txt> <out>\n",
      "       nameScan.R scan-words <hashes> <words>"
    )
    quit(status = 2L)
  }
}
