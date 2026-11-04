## The clean-room similarity check (docs/planning/cleanroom-rewrite-plan.md
## section 4.4). It compares a delivered file with an original as tokens:
##   - containment: the share of the new code's winnowed k-gram fingerprints
##     (Schleimer, Wilkerson and Aiken (2003), "Winnowing: local algorithms
##     for document fingerprinting", SIGMOD) found among the original's, both
##     as written ("raw") and with every name and quoted text masked
##     ("normalized");
##   - the longest run of normalized tokens the two share;
##   - the quoted text they share, listed apart.
## Comments are dropped. Code R cannot parse (old S) goes through a backup
## tokenizer that gives the same tokens as R's parser on code both can read.
## Its tests are in tools/cleanroom/test_similarity.R.

## Parser token types that are names.
nameTokenTypes <- c(
  "SYMBOL", "SYMBOL_FUNCTION_CALL", "SYMBOL_FORMALS", "SYMBOL_SUB",
  "SYMBOL_PACKAGE", "SLOT"
)

## Words the parser reads as keywords or constants, never as names.
reservedWords <- c(
  "if", "else", "repeat", "while", "function", "for", "next", "break", "in",
  "TRUE", "FALSE", "NULL", "Inf", "NaN", "NA", "NA_integer_", "NA_real_",
  "NA_character_", "NA_complex_"
)

asCodeText <- function(code) paste(code, collapse = "\n")

## The parsed expressions of code, or NULL when R cannot parse it.
parseOrNull <- function(code, keepSource) {
  tryCatch(
    parse(text = asCodeText(code), keep.source = keepSource),
    error = function(e) NULL
  )
}

## The value of a quoted literal as written in code ("a\"b" gives a"b).
literalValues <- function(literals) {
  vapply(literals, function(literal) {
    value <- tryCatch(str2lang(literal), error = function(e) NULL)
    if (is.character(value)) value else substr(literal, 2L, nchar(literal) - 1L)
  }, "", USE.NAMES = FALSE)
}

tokenStreams <- function(raw, isName, isString, parsed) {
  normalized <- raw
  normalized[isName] <- "ID"
  normalized[isString] <- "STR"
  list(
    raw = raw,
    normalized = normalized,
    strings = literalValues(raw[isString]),
    parsed = parsed
  )
}

## Tokens of R code (a vector of lines or one string), from R's parser.
tokenizeCode <- function(code) {
  exprs <- parseOrNull(code, keepSource = TRUE)
  if (is.null(exprs)) {
    return(tokenizeRegex(code))
  }
  table <- utils::getParseData(exprs)
  if (is.null(table)) {
    return(tokenStreams(character(0L), logical(0L), logical(0L), TRUE))
  }
  data <- table[table$terminal & table$token != "COMMENT", ]
  data <- data[order(data$line1, data$col1), ]
  isString <- data$token == "STR_CONST"
  ## The parser shortens long quoted text in its table; take it from source
  ## (getParseText() needs the whole table, which carries the source file).
  raw <- data$text
  raw[isString] <- vapply(
    data$id[isString],
    function(id) utils::getParseText(table, id),
    ""
  )
  tokenStreams(raw, data$token %in% nameTokenTypes, isString, TRUE)
}

## Token patterns for the backup tokenizer, tried in this order at each place.
regexTokenPattern <- paste0("(?s)", paste(c(
  "#[^\\n]*",
  "\"(?:[^\"\\\\]|\\\\.)*\"",
  "'(?:[^'\\\\]|\\\\.)*'",
  "`(?:[^`\\\\]|\\\\.)*`",
  "0[xX][0-9a-fA-F]+[Li]?",
  "(?:[0-9]+\\.?[0-9]*|\\.[0-9]+)(?:[eE][+-]?[0-9]+)?[Li]?",
  "(?:[[:alpha:]]|\\.(?![0-9]))[[:alnum:]._]*",
  "%[^%\\n]*%",
  "<<-", "->>", ":::", "\\|>", "<-", "->", "<=", ">=", "==", "!=", "&&",
  "\\|\\|", "::", "\\[\\[", "\\*\\*",
  "\\s+",
  "."
), collapse = "|"))

## Tokens of code by regular expressions alone: the backup for code R
## cannot parse.
tokenizeRegex <- function(code) {
  text <- asCodeText(code)
  pieces <- regmatches(text, gregexpr(regexTokenPattern, text, perl = TRUE))
  pieces <- pieces[[1L]]
  pieces <- pieces[!grepl("^(#|\\s)", pieces, perl = TRUE)]
  isString <- grepl("^[\"']", pieces)
  isName <- startsWith(pieces, "`") |
    (grepl("^(?:[[:alpha:]]|\\.(?![0-9]))", pieces, perl = TRUE) &
      !pieces %in% reservedWords)
  tokenStreams(pieces, isName, isString, FALSE)
}

## The winnowed fingerprints of a token stream: an MD5 hash for each run of k
## tokens, and from each window of w consecutive hashes the smallest (the
## rightmost on a tie). Any run of w + k - 1 tokens two streams share gives
## both the same fingerprint.
winnowFingerprints <- function(tokens, k = 15L, w = 10L) {
  n <- length(tokens) - k + 1L
  if (n < 1L) {
    return(character(0L))
  }
  starts <- seq_len(n)
  kgrams <- do.call(paste, c(
    lapply(seq_len(k) - 1L, function(offset) tokens[starts + offset]),
    sep = "\x1f"
  ))
  hashes <- cli::hash_md5(kgrams)
  ranks <- match(hashes, sort(unique(hashes), method = "radix"))
  if (n <= w) {
    picked <- max(which(ranks == min(ranks)))
  } else {
    ## embed()'s first column is the rightmost hash of each window.
    windows <- stats::embed(ranks, w)
    column <- max.col(-windows, ties.method = "first")
    picked <- seq_len(nrow(windows)) + w - column
  }
  sort(unique(hashes[picked]), method = "radix")
}

## The length of the longest run of tokens that a and b both contain.
longestCommonRun <- function(a, b) {
  if (length(a) == 0L || length(b) == 0L) {
    return(0L)
  }
  levels <- unique(c(a, b))
  aCodes <- match(a, levels)
  bCodes <- match(b, levels)
  previous <- integer(length(bCodes))
  best <- 0L
  for (code in aCodes) {
    current <- (bCodes == code) * (c(0L, previous[-length(previous)]) + 1L)
    best <- max(best, current)
    previous <- current
  }
  as.integer(best)
}

containment <- function(newTokens, originalTokens, k, w) {
  fingerprints <- winnowFingerprints(newTokens, k, w)
  if (length(fingerprints) == 0L) {
    return(NA_real_)
  }
  mean(fingerprints %in% winnowFingerprints(originalTokens, k, w))
}

## Compares new code with original code (each a vector of lines or a string).
compareCode <- function(newCode, originalCode, k = 15L, w = 10L) {
  new <- tokenizeCode(newCode)
  original <- tokenizeCode(originalCode)
  list(
    containmentRaw = containment(new$raw, original$raw, k, w),
    containmentNormalized = containment(
      new$normalized, original$normalized, k, w
    ),
    longestRun = longestCommonRun(new$normalized, original$normalized),
    sharedStrings = sort(
      intersect(new$strings, original$strings),
      method = "radix"
    ),
    newTokens = length(new$raw),
    parsedNew = new$parsed,
    parsedOriginal = original$parsed
  )
}

## The name a top-level `name <- function` or `name = function` defines, or
## NA for any other expression.
assignedFunctionName <- function(expr) {
  isAssignment <- is.call(expr) && length(expr) == 3L &&
    (identical(expr[[1L]], as.name("<-")) ||
      identical(expr[[1L]], as.name("=")))
  if (!isAssignment) {
    return(NA_character_)
  }
  value <- expr[[3L]]
  target <- expr[[2L]]
  if (!is.call(value) || !identical(value[[1L]], as.name("function"))) {
    return(NA_character_)
  }
  if (is.name(target)) {
    return(as.character(target))
  }
  if (is.character(target) && length(target) == 1L) {
    return(target)
  }
  NA_character_
}

## The source text of the top-level function `name` defines in code.
extractFunctionCode <- function(code, name) {
  exprs <- parse(text = asCodeText(code), keep.source = TRUE)
  refs <- attr(exprs, "srcref")
  for (i in seq_along(exprs)) {
    if (identical(assignedFunctionName(exprs[[i]]), name)) {
      return(as.character(refs[[i]]))
    }
  }
  stop(
    sprintf("'%s' is not defined as a function at the top level", name),
    call. = FALSE
  )
}

## The names of the functions code defines at the top level, sorted. Code R
## cannot parse is searched line by line for `name <- function`, with S's `_`
## arrow allowed, on lines that start in the first column.
definedFunctionNames <- function(code) {
  exprs <- parseOrNull(code, keepSource = FALSE)
  if (is.null(exprs)) {
    lines <- unlist(strsplit(asCodeText(code), "\n", fixed = TRUE))
    pattern <- "^([[:alpha:].][[:alnum:]._]*)\\s*(<-|=|_)\\s*function\\b"
    found <- regmatches(lines, regexec(pattern, lines, perl = TRUE))
    names <- vapply(
      found,
      function(match) if (length(match)) match[[2L]] else NA_character_,
      ""
    )
  } else {
    names <- vapply(as.list(exprs), assignedFunctionName, "")
  }
  sort(unique(names[!is.na(names)]), method = "radix")
}

## The fingerprint list: the names of the functions the originals define (a
## list of code, one element per file), less the names in exclude.
fingerprintNames <- function(codes, exclude = character(0L)) {
  names <- unlist(lapply(codes, definedFunctionNames), use.names = FALSE)
  sort(setdiff(unique(names), exclude), method = "radix")
}

## For each target (a named token count), the perTarget candidates nearest it
## in token count, ties by name; a candidate serves one target only, and
## targets are served in the order given.
selectNegativeControls <- function(candidates, targets, perTarget = 2L) {
  if (length(candidates) < perTarget * length(targets)) {
    stop(
      sprintf(
        "%d candidates cannot give %d targets %d each",
        length(candidates), length(targets), perTarget
      ),
      call. = FALSE
    )
  }
  available <- candidates
  chosen <- vector("list", length(targets))
  for (i in seq_along(targets)) {
    distance <- abs(available - targets[[i]])
    pick <- order(distance, names(available), method = "radix")
    pick <- pick[seq_len(perTarget)]
    chosen[[i]] <- data.frame(
      target = names(targets)[[i]],
      control = names(available)[pick],
      tokens = unname(available[pick])
    )
    available <- available[-pick]
  }
  result <- do.call(rbind, chosen)
  rownames(result) <- NULL
  result
}
