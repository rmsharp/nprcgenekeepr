## Tests for cleanroom/container/nameScan.R, the one rule for finding the
## fingerprint names (the internal names of the GPL originals, listed in
## tools/cleanroom/results/fingerprints.txt) in a file. exportBatch.R uses it
## on the specification bundle, and the container's self-check uses it on the
## whole filesystem (docs/planning/cleanroom-rewrite-plan.md section 4.3, line
## 3). The container holds only a SHA-256 of each name (Mark's ruling, S1132),
## so the implementer never sees the names.
## The rule: a name is found where no letter or digit touches it. Text splits
## into words made of letters, digits and dots; every run of a word's dotted
## parts is a candidate. A name is compared by its word part: symbols are
## dropped and dots trimmed from its ends ("%*%.x" is "x").
## The names below are made up; none is a real fingerprint name, except in
## the last two blocks, which read the real list.
## Run from the project root:
##   Rscript -e 'testthat::test_file("tools/cleanroom/test_nameScan.R")'

library(testthat) # nolint: undesirable_function_linter.

## Paths below are git paths, which use "/" on every system.
# nolint start: nonportable_path_linter.

sourceRepoScript("cleanroom", "container", "nameScan.R")

repoRoot <- findRepoRoot()

test_that("a name's word part drops symbols and trims dots from its ends", {
  expect_identical(
    nameCore(c("%*%.gamma", "[.pedigree", ".hiddenHelper", "alpha.beta",
               "plain", "%*%.delta.epsilon")),
    c("gamma", "pedigree", "hiddenHelper", "alpha.beta", "plain",
      "delta.epsilon")
  )
})

test_that("the fingerprint cores drop plain words and repeats, sorted", {
  cores <- fingerprintCores(c(
    "secretHelper", ".hiddenHelper", "hiddenHelper", "[.pedigree",
    "alpha.beta", "%*%.gamma"
  ))
  expect_identical(
    cores, c("alpha.beta", "gamma", "hiddenHelper", "secretHelper")
  )
  expect_identical(
    fingerprintCores(c("pedigree", "word"), exclude = "word"), "pedigree"
  )
})

test_that("text splits into words of letters, digits and dots only", {
  expect_identical(
    textWords("a__b.c(d) `e2`; f-g"),
    c("a", "b.c", "d", "e2", "f", "g")
  )
  expect_identical(textWords(c("x y", "", "z")), c("x", "y", "z"))
  expect_identical(textWords(character(0L)), character(0L))
})

test_that("every run of a word's dotted parts is a candidate", {
  expect_setequal(
    wordVariants("this.is.alpha"),
    c("this", "this.is", "this.is.alpha", "is", "is.alpha", "alpha")
  )
  expect_setequal(wordVariants("alpha."), "alpha")
  expect_setequal(wordVariants("..x..y."), c("x", "x.y", "y"))
  expect_setequal(wordVariants(c("a", "a")), "a")
  expect_identical(wordVariants("..."), character(0L))
})

test_that("a name is found wherever no letter or digit touches it", {
  lines <- c(
    "call __secretHelper__ here",
    "a sentence ends with secretHelper.",
    "x.secretHelper(1)",
    "`secretHelper()`",
    "secretHelperX is a longer word",
    "XsecretHelper is too",
    "this.alpha.beta.z holds the dotted name",
    "SecretHelper differs in case"
  )
  hits <- scanText(lines, hashNames(c("secretHelper", "alpha.beta")))
  expect_identical(hits$line, c(1L, 2L, 3L, 4L, 7L))
  expect_identical(
    hits$name,
    c(rep("secretHelper", 4L), "alpha.beta")
  )
})

test_that("a clean text has no hits, and an empty text none either", {
  hashes <- hashNames("secretHelper")
  expect_identical(nrow(scanText("nothing to see", hashes)), 0L)
  expect_identical(nrow(scanText(character(0L), hashes)), 0L)
  expect_named(scanText("x", hashes), c("line", "name"))
})

test_that("names are hashed with SHA-256, written as lowercase hex", {
  expect_identical(
    hashNames("abc"),
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
  )
  expect_length(hashNames(c("a", "b")), 2L)
})

test_that("a word list is scanned for the hashed names", {
  hashes <- hashNames(c("secretHelper", "alpha.beta"))
  expect_identical(
    scanWords(c("plain", "x.alpha.beta", "secretHelper", "other"), hashes),
    c("alpha.beta", "secretHelper")
  )
  expect_identical(scanWords("plain", hashes), character(0L))
})

test_that("a hash file is read without its comments and blank lines", {
  file <- tempfile(fileext = ".txt")
  hash <- hashNames("secretHelper")
  writeLines(c("# a header", "", hash, "  "), file)
  expect_identical(readNameHashes(file), hash)
  writeLines(c(hash, "secretHelper"), file)
  expect_error(readNameHashes(file), "not a SHA-256")
})

test_that("the hash file holds sorted hashes of the cores and no name", {
  fingerprints <- tempfile(fileext = ".txt")
  writeLines(c(
    "# list A: made up", "secretHelper", "[.pedigree", "%*%.gamma",
    "# list B", ".hiddenHelper", "hiddenHelper", ""
  ), fingerprints)
  out <- tempfile(fileext = ".txt")
  writeNameHashes(fingerprints, out)
  written <- readLines(out)
  expect_match(written[[1L]], "^# ")
  expect_identical(
    readNameHashes(out),
    sort(hashNames(c("gamma", "hiddenHelper", "secretHelper")),
         method = "radix")
  )
  for (name in c("secretHelper", "gamma", "hiddenHelper", "pedigree")) {
    expect_false(any(grepl(name, written, fixed = TRUE)), info = name)
  }
})

test_that("the container's hash file matches the fingerprint list", {
  committed <- file.path(repoRoot, "cleanroom", "container", "name-hashes.txt")
  fingerprints <- file.path(
    repoRoot, "tools", "cleanroom", "results", "fingerprints.txt"
  )
  expect_true(file.exists(committed))
  fresh <- tempfile(fileext = ".txt")
  writeNameHashes(fingerprints, fresh)
  expect_identical(readLines(committed), readLines(fresh))
  names <- readLines(fingerprints)
  names <- names[nzchar(names) & !startsWith(names, "#")]
  cores <- fingerprintCores(names)
  expect_length(readNameHashes(committed), length(cores))
  text <- paste(readLines(committed), collapse = "\n")
  for (core in cores) {
    expect_false(grepl(core, text, fixed = TRUE), info = core)
  }
})

## Mark's ruling C17 (docs/planning/cleanroom-rewrite-plan.md section 2):
## bitSize is an element of shrinkPedigree()'s exported result, and of
## kinship2's exported shrink function's, so it is public and leaves list A;
## the internal names of the shrink parts stay.
test_that("bitSize is off the fingerprint list; the other shrink names stay", {
  lines <- readLines(file.path(
    repoRoot, "tools", "cleanroom", "results", "fingerprints.txt"
  ))
  names <- lines[nzchar(lines) & !startsWith(lines, "#")]
  expect_false("bitSize" %in% names)
  for (name in c("excludeStrayMarryin", "excludeUnavailFounders",
                 "findAvailAffected", "findAvailNonInform", "findUnavailable",
                 "pedigree.shrink", "pedigree.trim", "plot.pedigree.shrink",
                 "print.pedigree.shrink", ".bitSizeOf", ".isParentOf",
                 ".strayMarryinIds")) {
    expect_true(name %in% names, info = name)
  }
  hashes <- readNameHashes(
    file.path(repoRoot, "cleanroom", "container", "name-hashes.txt")
  )
  expect_false(hashNames("bitSize") %in% hashes)
  expect_match(grep("^# excluded:", lines, value = TRUE),
               "result names: bitSize", fixed = TRUE)
  headA <- grep("^# list A: ", lines)
  headB <- grep("^# list B: ", lines)
  inA <- lines[seq.int(headA + 1L, headB - 1L)]
  expect_identical(
    as.integer(sub("^# list A: ([0-9]+) .*$", "\\1", lines[[headA]])),
    sum(nzchar(inA) & !startsWith(inA, "#"))
  )
})

# nolint end
