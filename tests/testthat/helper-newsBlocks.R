## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Shared by test_newsReleaseState.R, the one test that reads the release notes:
## find the newest version block and read its bullets.

## The newest version block with something in it: from that "# nprcgenekeepr"
## heading up to (not including) the next one. A development block that has only
## its heading is passed over; if no block has a body, the first is returned.
## Returns the heading's 1-based line number in the file and the block's lines;
## an empty block if no heading exists.
newsTopBlock <- function(lines) {
  heads <- grep("^# nprcgenekeepr", lines)
  if (length(heads) == 0L) {
    return(list(start = 0L, lines = character(0L)))
  }
  ends <- c(heads[-1L] - 1L, length(lines))
  hasBody <- vapply(seq_along(heads), function(i) {
    any(nzchar(trimws(lines[seq(heads[i], ends[i])][-1L])))
  }, logical(1L))
  pick <- if (any(hasBody)) which(hasBody)[1L] else 1L
  list(start = heads[pick], lines = lines[heads[pick]:ends[pick]])
}

## The bullet entries of a block. An entry starts at a line beginning "- " and
## runs over the indented lines that follow it; `line` is the file line the
## entry starts on and `text` its wrapped lines joined into one string.
newsEntries <- function(block) {
  ls <- block$lines
  starts <- grep("^- ", ls)
  entries <- lapply(starts, function(i) {
    j <- i
    while (j < length(ls) && grepl("^ {2,}\\S", ls[j + 1L])) {
      j <- j + 1L
    }
    text <- paste(trimws(ls[i:j]), collapse = " ")
    data.frame(line = block$start + i - 1L, text = sub("^- ", "", text),
               stringsAsFactors = FALSE)
  })
  if (length(entries) == 0L) {
    return(data.frame(line = integer(0L), text = character(0L),
                      stringsAsFactors = FALSE))
  }
  do.call(rbind, entries)
}
