## Tests for the clean-room similarity check, tools/cleanroom/similarity.R
## (docs/planning/cleanroom-rewrite-plan.md section 4.4 and Phase 1). The check
## compares a delivered file with an original: the share of the new file's
## winnowed k-gram fingerprints found in the original, as written and with
## every name masked, and the longest run of masked tokens the two share.
## Run from the project root:
##   Rscript -e 'testthat::test_file("tools/cleanroom/test_similarity.R")'

library(testthat) # nolint: undesirable_function_linter.

sourceCleanroomScript("similarity.R")

codeA <- c(
  "scaleColumns <- function(data, columns, center = TRUE) {",
  "  for (column in columns) {",
  "    values <- data[[column]]",
  "    if (center) {",
  "      values <- values - mean(values, na.rm = TRUE)",
  "    }",
  "    spread <- sd(values, na.rm = TRUE)",
  "    if (!is.na(spread) && spread > 0) {",
  "      values <- values / spread",
  "    }",
  "    data[[column]] <- values",
  "  }",
  "  attr(data, \"scaled\") <- columns",
  "  data",
  "}"
)

## codeA with every name changed, function calls and argument names included.
renamedA <- c(
  "adjustFields <- function(frame, fields, shift = TRUE) {",
  "  for (field in fields) {",
  "    numbers <- frame[[field]]",
  "    if (shift) {",
  "      numbers <- numbers - average(numbers, drop.na = TRUE)",
  "    }",
  "    width <- deviation(numbers, drop.na = TRUE)",
  "    if (!missing(width) && width > 0) {",
  "      numbers <- numbers / width",
  "    }",
  "    frame[[field]] <- numbers",
  "  }",
  "  property(frame, \"scaled\") <- fields",
  "  frame",
  "}"
)

## Code with no relation to codeA.
codeB <- c(
  "joinLabels <- function(words, separator = \", \") {",
  "  trimmed <- trimws(words)",
  "  kept <- trimmed[nzchar(trimmed)]",
  "  if (length(kept) == 0L) {",
  "    return(\"\")",
  "  }",
  "  counts <- table(kept)",
  "  ordered <- names(sort(counts, decreasing = TRUE))",
  "  paste(ordered, collapse = separator)",
  "}"
)

## codeA with a roxygen block, an inline comment and a comment line.
commentedA <- c(
  "#' Scale columns",
  "#' @param data a data frame",
  paste(codeA[1L], "# entry"),
  codeA[2L],
  "    # read one column",
  codeA[3L:15L]
)

## Old S code that R no longer parses: `_` was S's assignment arrow.
sCode <- c(
  "# S-PLUS era",
  "kin _ matrix(0, n, n)",
  "for (i in 1:n) kin[i,i] _ 1/2"
)

test_that("tokenizing drops comments and masks names and quoted text", {
  tokens <- tokenizeCode("x <- f(y, \"a\") # note")
  expect_identical(
    tokens$raw,
    c("x", "<-", "f", "(", "y", ",", "\"a\"", ")")
  )
  expect_identical(
    tokens$normalized,
    c("ID", "<-", "ID", "(", "ID", ",", "STR", ")")
  )
  expect_identical(tokens$strings, "a")
  expect_true(tokens$parsed)
})

test_that("a vector of lines and one string with newlines tokenize alike", {
  expect_identical(
    tokenizeCode(codeA),
    tokenizeCode(paste(codeA, collapse = "\n"))
  )
})

test_that("comments added or removed change no token", {
  expect_identical(tokenizeCode(commentedA), tokenizeCode(codeA))
})

test_that("the backup tokenizer matches R's parser on code both read", {
  snippets <- list(
    codeA,
    codeB,
    "x[[1]][[\"a\"]] <- y$b@c",
    paste(
      "f <- function(x, ...) x %in% c(1L, 2.5e-3, 0x1F, .5, 1i, 1., 0x10L)",
      "|| !TRUE && NA_integer_"
    ),
    "y <<- -x ** 2; z -> w; v ->> u",
    paste(
      "g <- \\(a) a |> sum();",
      "h = base::paste0(\"#no comment\", 'it\\'s') # a comment"
    ),
    "`odd name` <- 1; if (a >= b) NULL else if (a != b) Inf else NaN",
    "repeat { break }; while (FALSE) next; for (i in seq_len(3)) i[-1]",
    "m <- y ~ x + I(x^2); ?help; a:::b(..1) %% 2 %/% 3",
    c("s <- \"line one", "line two\"", "t <- 'a\\\\b'"),
    "x = list(a = 1, b = 2)[-1]; x[[\"a\"]] <- NULL; x <= 2 | x >= 3 & x == 4",
    "z <- 1e5L + 1e-3 + 100 + 0xFFL + .Machine$integer.max"
  )
  for (snippet in snippets) {
    parsed <- tokenizeCode(snippet)
    backup <- tokenizeRegex(snippet)
    label <- paste(snippet, collapse = "\n")
    expect_true(parsed$parsed, info = label)
    expect_false(backup$parsed, info = label)
    expect_identical(backup$raw, parsed$raw, info = label)
    expect_identical(backup$normalized, parsed$normalized, info = label)
    expect_identical(backup$strings, parsed$strings, info = label)
  }
})

test_that("S code R cannot parse still tokenizes", {
  tokens <- tokenizeCode(sCode)
  expect_false(tokens$parsed)
  expect_identical(tokens$raw, c(
    "kin", "_", "matrix", "(", "0", ",", "n", ",", "n", ")",
    "for", "(", "i", "in", "1", ":", "n", ")",
    "kin", "[", "i", ",", "i", "]", "_", "1", "/", "2"
  ))
  expect_identical(tokens$normalized, c(
    "ID", "_", "ID", "(", "0", ",", "ID", ",", "ID", ")",
    "for", "(", "ID", "in", "1", ":", "ID", ")",
    "ID", "[", "ID", ",", "ID", "]", "_", "1", "/", "2"
  ))
})

test_that("winnowing is deterministic and needs at least k tokens", {
  tokens <- tokenizeCode(codeA)$normalized
  expect_identical(winnowFingerprints(tokens), winnowFingerprints(tokens))
  expect_identical(
    winnowFingerprints(tokens[1L:14L], k = 15L, w = 10L),
    character(0L)
  )
  ## One k-gram, fewer than w: that k-gram is the one fingerprint.
  expect_length(winnowFingerprints(tokens[1L:15L], k = 15L, w = 10L), 1L)
})

test_that("winnowing keeps about two of every w + 1 k-grams", {
  withr::local_seed(20261104L)
  tokens <- sample(c(letters, LETTERS), 2000L, replace = TRUE)
  share <- length(winnowFingerprints(tokens, k = 15L, w = 10L)) /
    (2000L - 15L + 1L)
  expect_gt(share, 0.12)
  expect_lt(share, 0.26)
})

test_that("a shared run of w + k - 1 tokens always shares a fingerprint", {
  withr::local_seed(1131L)
  x <- sample(letters, 300L, replace = TRUE)
  y <- c(
    sample(LETTERS, 150L, replace = TRUE),
    x[101L:124L],
    sample(LETTERS, 150L, replace = TRUE)
  )
  shared <- intersect(
    winnowFingerprints(x, k = 15L, w = 10L),
    winnowFingerprints(y, k = 15L, w = 10L)
  )
  expect_gt(length(shared), 0L)
})

test_that("the longest common run counts contiguous shared tokens", {
  expect_identical(
    longestCommonRun(c("a", "b", "c", "d"), c("x", "b", "c", "y")),
    2L
  )
  expect_identical(longestCommonRun(c("a", "b"), c("c", "d")), 0L)
  expect_identical(longestCommonRun(letters, letters), 26L)
  expect_identical(longestCommonRun(character(0L), letters), 0L)
  expect_identical(
    longestCommonRun(c("q", "a", "b", "c"), c("a", "b", "c", "z", "a")),
    3L
  )
})

test_that("a comparison reports each measure by name", {
  expect_named(compareCode(codeA, codeB), c(
    "containmentRaw", "containmentNormalized", "longestRun",
    "sharedStrings", "newTokens", "parsedNew", "parsedOriginal"
  ))
})

test_that("identical code scores 1 and shares its whole length", {
  result <- compareCode(codeA, codeA)
  n <- length(tokenizeCode(codeA)$raw)
  expect_identical(result$containmentRaw, 1.0)
  expect_identical(result$containmentNormalized, 1.0)
  expect_identical(result$longestRun, n)
  expect_identical(result$newTokens, n)
})

test_that("renamed names score 1 with names masked and near 0 as written", {
  result <- compareCode(renamedA, codeA)
  expect_identical(result$containmentNormalized, 1.0)
  expect_lt(result$containmentRaw, 0.1)
})

test_that("unrelated code scores 0 as written and low with names masked", {
  result <- compareCode(codeB, codeA)
  expect_identical(result$containmentRaw, 0.0)
  expect_lt(result$containmentNormalized, 0.2)
  expect_lt(result$longestRun, 15L)
})

test_that("comments do not change the scores", {
  expect_identical(compareCode(commentedA, codeA), compareCode(codeA, codeA))
})

test_that("quoted text the two files share is listed apart", {
  newCode <- c(
    "f <- function(x) {",
    "  attr(x, \"scaled\") <- \"yes\"",
    "  stop(\"no data\")",
    "}"
  )
  expect_identical(compareCode(newCode, codeA)$sharedStrings, "scaled")
})

test_that("code shorter than one k-gram gives NA, not 0", {
  result <- compareCode("x <- 1", codeA)
  expect_true(is.na(result$containmentRaw))
  expect_true(is.na(result$containmentNormalized))
})

test_that("code R cannot parse is compared through the backup tokenizer", {
  result <- compareCode(sCode, sCode)
  expect_false(result$parsedNew)
  expect_false(result$parsedOriginal)
  expect_identical(result$containmentRaw, 1.0)
})

fileCode <- c(
  "#' First",
  "f <- function(x) {",
  "  x + 1",
  "}",
  "",
  "#' Second",
  "g = function(y) {",
  "  y * 2",
  "}",
  "a <- 1; h <- function() 3"
)

test_that("one function's code is cut out of a file", {
  expect_identical(
    extractFunctionCode(fileCode, "g"),
    c("g = function(y) {", "  y * 2", "}")
  )
  expect_identical(
    extractFunctionCode(fileCode, "f"),
    c("f <- function(x) {", "  x + 1", "}")
  )
  expect_identical(extractFunctionCode(fileCode, "h"), "h <- function() 3")
})

test_that("a name the file does not define as a function is an error", {
  expect_error(extractFunctionCode(fileCode, "missingName"), "not defined")
  expect_error(extractFunctionCode(fileCode, "a"), "not defined")
})

test_that("top-level function definitions are listed by name", {
  code <- c(
    "f <- function() 1",
    "g = function(x) x",
    "\"q\" <- function() 2",
    "notAFunction <- 5",
    "outer <- function() { inner <- function() 3; inner() }"
  )
  expect_identical(definedFunctionNames(code), c("f", "g", "outer", "q"))
})

test_that("function definitions in S code R cannot parse are found too", {
  code <- c("kin _ function(x) x", "y _ 2", "z <- function() 1")
  expect_identical(definedFunctionNames(code), c("kin", "z"))
})

test_that("the fingerprint list keeps the originals' names less the excluded", {
  codes <- list(
    c("alignPed <- function() 1", "kinship <- function() 2"),
    "spouseList <- function() 3"
  )
  expect_identical(
    fingerprintNames(codes, exclude = "kinship"),
    c("alignPed", "spouseList")
  )
})

test_that("negative controls are the candidates nearest each target in size", {
  candidates <- c(a = 100L, b = 105L, c = 300L, d = 310L, e = 95L)
  chosen <- selectNegativeControls(candidates, c(T1 = 100L, T2 = 305L))
  expect_identical(chosen, data.frame(
    target = c("T1", "T1", "T2", "T2"),
    control = c("a", "b", "c", "d"),
    tokens = c(100L, 105L, 300L, 310L)
  ))
})

test_that("a candidate serves one target only, earlier targets first", {
  candidates <- c(a = 100L, b = 101L, c = 102L, d = 99L)
  chosen <- selectNegativeControls(candidates, c(T1 = 100L, T2 = 101L))
  expect_identical(chosen$control, c("a", "b", "c", "d"))
})

test_that("too few candidates for the targets is an error", {
  expect_error(
    selectNegativeControls(c(a = 1L), c(T1 = 1L)),
    "candidates"
  )
})

## The whole-package sweep (docs/planning/cleanroom-rewrite-plan.md Phase 15,
## Mark's ruling C25): each file against each original under C4's two rules,
## raw containment above 0 and a normalized run over 40 tokens.

test_that("the sweep names the originals each file hits under each rule", {
  result <- sweepCode(
    list(copy = codeA, renamed = renamedA, unrelated = codeB),
    list(beta = codeA, alpha = codeA)
  )
  expect_identical(result$file, c("copy", "renamed", "unrelated"))
  expect_identical(result$tokens, c(
    length(tokenizeCode(codeA)$raw),
    length(tokenizeCode(renamedA)$raw),
    length(tokenizeCode(codeB)$raw)
  ))
  expect_identical(result$rawHits, c("alpha;beta", "", ""))
  expect_identical(result$runHits, c("alpha;beta", "alpha;beta", ""))
})

test_that("the sweep agrees with compareCode() on C4's two measures", {
  codes <- list(
    a = codeA, renamed = renamedA, b = codeB, commented = commentedA,
    both = c(codeB, codeA), s = sCode
  )
  originals <- list(oa = codeA, ob = codeB, orenamed = renamedA, os = sCode)
  result <- sweepCode(codes, originals)
  for (i in seq_along(codes)) {
    rawHit <- character(0L)
    runHit <- character(0L)
    for (name in names(originals)) {
      scores <- compareCode(codes[[i]], originals[[name]])
      if (isTRUE(scores$containmentRaw > 0.0)) rawHit <- c(rawHit, name)
      if (scores$longestRun > 40L) runHit <- c(runHit, name)
    }
    expect_identical(
      result$rawHits[[i]],
      paste(sort(rawHit, method = "radix"), collapse = ";"),
      info = names(codes)[[i]]
    )
    expect_identical(
      result$runHits[[i]],
      paste(sort(runHit, method = "radix"), collapse = ";"),
      info = names(codes)[[i]]
    )
  }
})

test_that("a shared run counts only when longer than the limit", {
  run <- compareCode(renamedA, codeA)$longestRun
  below <- sweepCode(list(n = renamedA), list(o = codeA), runLimit = run - 1L)
  at <- sweepCode(list(n = renamedA), list(o = codeA), runLimit = run)
  expect_identical(below$runHits, "o")
  expect_identical(at$runHits, "")
})

test_that("short, empty and unparsable code is swept without error", {
  result <- sweepCode(
    list(short = "x <- 1", empty = character(0L), s = sCode),
    list(s = sCode, a = codeA)
  )
  expect_identical(result$tokens, c(3L, 0L, length(tokenizeCode(sCode)$raw)))
  expect_identical(result$parsed, c(TRUE, TRUE, FALSE))
  expect_identical(result$rawHits, c("", "", "s"))
  expect_identical(result$runHits, c("", "", ""))
  expect_identical(sweepCode(list(a = codeA), list())$rawHits, "")
})

test_that("the sweep needs named lists of code", {
  expect_error(sweepCode(list(codeA), list(o = codeA)), "named")
  expect_error(sweepCode(list(a = codeA), list(codeA)), "named")
})

test_that("a copied block is one stretch, with its first and last line", {
  stretches <- sharedStretches(c(codeB, codeA), codeA)
  n <- length(tokenizeCode(codeA)$raw)
  first <- length(codeB) + 1L
  last <- length(codeB) + length(codeA)
  expect_identical(stretches$kind, c("raw", "normalized"))
  expect_identical(stretches$tokens, c(n, n))
  expect_identical(stretches$firstLine, c(first, first))
  expect_identical(stretches$lastLine, c(last, last))
  expect_true(all(startsWith(stretches$text, "scaleColumns <- function (")))
})

test_that("two copied blocks are two stretches", {
  stretches <- sharedStretches(c(codeA, codeB, codeA), codeA)
  raw <- stretches[stretches$kind == "raw", ]
  second <- length(codeA) + length(codeB) + 1L
  expect_identical(raw$firstLine, c(1L, second))
  expect_identical(raw$lastLine, c(length(codeA), second + length(codeA) - 1L))
})

test_that("code that shares nothing gives no stretch", {
  stretches <- sharedStretches(codeB, codeA)
  expect_identical(nrow(stretches), 0L)
  expect_named(stretches, c("kind", "tokens", "firstLine", "lastLine", "text"))
})

test_that("a stretch of code R cannot parse has no line numbers", {
  stretches <- sharedStretches(sCode, sCode)
  expect_identical(stretches$kind, "raw")
  expect_identical(stretches$tokens, length(tokenizeCode(sCode)$raw))
  expect_identical(stretches$firstLine, NA_integer_)
  expect_identical(stretches$lastLine, NA_integer_)
})

test_that("a line is placed in its function, its test or the top level", {
  code <- c(
    "f <- function(x) {",
    "  x + 1",
    "}",
    "",
    "test_that(\"adds one\", {",
    "  expect_identical(f(1), 2)",
    "})",
    "y <- c(1,",
    "       2)",
    "# a comment",
    "z <- 3"
  )
  expect_identical(enclosingDefinition(code, 2L), "f()")
  expect_identical(enclosingDefinition(code, 6L), "test_that(\"adds one\")")
  expect_identical(enclosingDefinition(code, 9L), "top level, lines 8-9")
  expect_identical(enclosingDefinition(code, 11L), "top level, line 11")
  expect_identical(enclosingDefinition(code, 4L), NA_character_)
  expect_identical(enclosingDefinition(code, 10L), NA_character_)
})

test_that("a long test description is put on one line and shortened", {
  code <- c(
    "test_that(\"a description that runs on",
    "           over two lines and well past sixty characters\", {",
    "  expect_true(TRUE)",
    "})"
  )
  expect_identical(
    enclosingDefinition(code, 3L),
    paste0(
      "test_that(\"a description that runs on over two lines and well ",
      "past s...\")"
    )
  )
})

test_that("only R code chunks and r blocks are read from R Markdown", {
  lines <- c(
    "---", "title: \"x\"", "---",
    "Text with `r 1 + 1` inline.",
    "```{r setup, include=FALSE}", "a <- 1", "```",
    "More text.",
    "```{r, eval=FALSE}", "b <- 2", "```",
    "```{python}", "c = 3", "```",
    "  ```{r}", "  #| echo: false", "  d <- 4", "  ```",
    "```r", "e <- 5", "```",
    "```", "not code", "```"
  )
  expect_identical(
    rmdCode(lines),
    c("a <- 1", "b <- 2", "  #| echo: false", "  d <- 4", "e <- 5")
  )
  expect_identical(rmdCode(c("Only text.", "```", "x", "```")), character(0L))
})

test_that("a help page's examples are read, dontrun code included", {
  rd <- withr::local_tempfile(fileext = ".Rd", lines = c(
    "\\name{f}", "\\alias{f}", "\\title{F}", "\\description{D.}",
    "\\examples{", "x <- 1", "\\dontrun{", "y <- 2", "}", "}"
  ))
  expect_identical(
    tokenizeCode(rdExampleCode(rd))$raw,
    c("x", "<-", "1", "y", "<-", "2")
  )
  noExamples <- withr::local_tempfile(fileext = ".Rd", lines = c(
    "\\name{g}", "\\alias{g}", "\\title{G}", "\\description{D.}"
  ))
  expect_identical(rdExampleCode(noExamples), character(0L))
})
