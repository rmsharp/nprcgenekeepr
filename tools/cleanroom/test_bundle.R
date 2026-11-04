## Tests for tools/cleanroom/exportBatch.R and importBatch.R, the only two
## ways anything crosses the clean-room wall
## (docs/planning/cleanroom-rewrite-plan.md sections 4.1-4.2 and Phase 2).
## Export copies cleanroom/spec/common/ and cleanroom/spec/<batch>/ into one
## work folder (mounted as /work in the container) with MANIFEST.sha256, after
## checking every file: no fingerprint name (nameScan.R's rule), no C4 fail
## against the originals cache (Mark's ruling C4: raw containment above 0 at
## k = 15, window 10, or a normalized run over 40), no code inside an .rds,
## no other non-text file. A real export also needs Mark's approval record
## for exactly that content, and leaves a copy of the manifest in
## cleanroom/ledger/. Import takes back only out/R/*.R, out/tests/**/*.R and
## evidence/, after checking that no specification file changed.
## Every folder here is temporary; the names are made up.
## Run from the project root:
##   Rscript -e 'testthat::test_file("tools/cleanroom/test_bundle.R")'

library(testthat) # nolint: undesirable_function_linter.

## Paths below are bundle and git paths, which use "/" on every system.
# nolint start: nonportable_path_linter.

sourceCleanroomScript("similarity.R")
sourceRepoScript("cleanroom", "container", "nameScan.R")
sourceCleanroomScript("exportBatch.R")
sourceCleanroomScript("importBatch.R")

repoRoot <- findRepoRoot()

## An original the C4 cases copy from.
originalCode <- c(
  "summarizeSpread <- function(values, weights = NULL, trim = 0.1) {",
  "  if (is.null(weights)) {",
  "    weights <- rep(1, length(values))",
  "  }",
  "  keep <- !is.na(values) & !is.na(weights)",
  "  values <- values[keep]",
  "  weights <- weights[keep]",
  "  ordered <- order(values)",
  "  values <- values[ordered]",
  "  weights <- weights[ordered]",
  "  cut <- floor(length(values) * trim)",
  "  if (cut > 0) {",
  "    inner <- seq(cut + 1, length(values) - cut)",
  "    values <- values[inner]",
  "    weights <- weights[inner]",
  "  }",
  "  centre <- sum(values * weights) / sum(weights)",
  "  spread <- sqrt(sum(weights * (values - centre)^2) / sum(weights))",
  "  list(centre = centre, spread = spread, used = length(values))",
  "}"
)

## The same code with every name it defines renamed.
renamedCode <- function() {
  code <- originalCode
  swaps <- c(
    summarizeSpread = "fooBar", values = "vv", weights = "ww", trim = "tt",
    keep = "kk", ordered = "oo", cut = "cc", inner = "ii", centre = "mm",
    spread = "ss", used = "uu"
  )
  for (old in names(swaps)) {
    code <- gsub(sprintf("\\b%s\\b", old), swaps[[old]], code, perl = TRUE)
  }
  code
}

unrelatedCode <- c(
  "countVowels <- function(text) {",
  "  chars <- strsplit(tolower(text), \"\")[[1L]]",
  "  sum(chars %in% c(\"a\", \"e\", \"i\", \"o\", \"u\"))",
  "}"
)

writeFile <- function(root, path, lines) {
  file <- file.path(root, path)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  writeLines(lines, file)
  file
}

## A cleanroom/ folder: spec/common, spec/Z (the batch exported here),
## spec/A (another batch), ledger/, container/, originals/, and a made-up
## fingerprint list.
makeCleanroom <- function() {
  root <- tempfile("cleanroom")
  writeFile(root, "spec/common/CLAUDE.md", "The implementer brief.")
  writeFile(root, "spec/common/.lintr", "linters: linters_with_defaults()")
  writeFile(root, "spec/common/helpers/digestOf.R",
            "digestOf <- function(x) x")
  writeFile(root, "spec/Z/SPEC.md", c("# Toy batch", "Write clampValues()."))
  writeFile(root, "spec/Z/tests/testthat/test-clampValues.R",
            "test_that(\"x\", expect_equal(clampValues(1, 0, 2), 1))")
  dir.create(file.path(root, "spec/Z/cases"))
  saveRDS(list(x = c(1.0, 5.0, 9.0)), file.path(root, "spec/Z/cases/input.rds"),
          version = 3L)
  writeFile(root, "spec/A/SPEC.md", "Another batch.")
  dir.create(file.path(root, "ledger"))
  writeFile(root, "container/Dockerfile", "FROM scratch")
  writeFile(root, "originals/pkg-1.0/orig.R", originalCode)
  writeFile(root, "originals/MANIFEST.tsv", "path\tsha256")
  writeFile(root, "fingerprints.txt", c(
    "# list A: made up", "secretHelper", "alpha.beta", "[.pedigree"
  ))
  root
}

fingerprintsOf <- function(root) file.path(root, "fingerprints.txt")

check <- function(root, batch = "Z") {
  checkBundle(batch, root, fingerprintsOf(root)) # nolint: object_usage_linter.
}

approve <- function(root, batch = "Z", digest = check(root, batch)$digest,
                    approver = "Mark") {
  lines <- sprintf("bundle-sha256: %s", digest)
  if (!is.null(approver)) {
    lines <- c(lines, sprintf("approved-by: %s", approver))
  }
  writeFile(root, sprintf("ledger/%s-approval.md", batch), lines)
}

export <- function(root, dest = tempfile("work"), batch = "Z") {
  # nolint next: object_usage_linter.
  exportBatch(batch, root, dest = dest, fingerprintFile = fingerprintsOf(root))
}

problemKinds <- function(result) sort(unique(result$problems$kind))

## ---- the bundle's contents ----

test_that("the bundle holds spec/common and spec/<batch> only, at its top", {
  root <- makeCleanroom()
  files <- bundleFiles("Z", root)
  expect_identical(
    files$target,
    c(".lintr", "CLAUDE.md", "SPEC.md", "cases/input.rds",
      "helpers/digestOf.R", "tests/testthat/test-clampValues.R")
  )
  expect_true(all(startsWith(files$source, "spec/common/") |
                    startsWith(files$source, "spec/Z/")))
  expect_identical(
    files$source[files$target == "SPEC.md"], "spec/Z/SPEC.md"
  )
})

test_that("a file in both spec/common and spec/<batch> is refused", {
  root <- makeCleanroom()
  writeFile(root, "spec/Z/CLAUDE.md", "A second brief.")
  expect_error(bundleFiles("Z", root), "both spec/common and spec/Z")
})

test_that("a specification file named MANIFEST.sha256 is refused", {
  root <- makeCleanroom()
  writeFile(root, "spec/Z/MANIFEST.sha256", "x")
  expect_error(bundleFiles("Z", root), "MANIFEST.sha256 is reserved")
})

test_that("batch names other than letters and digits are refused", {
  root <- makeCleanroom()
  for (batch in c("../A", "A/B", "", "Z ", "Z.1")) {
    expect_error(bundleFiles(batch, root), "letters and digits only",
                 info = batch)
    expect_error(importBatch(batch, root, from = tempfile()),
                 "letters and digits only", info = batch)
  }
  expect_error(bundleFiles(c("A", "Z"), root), "letters and digits only")
})

test_that("a batch with no specification folder is refused", {
  root <- makeCleanroom()
  expect_error(bundleFiles("Q", root), "no specification folder spec/Q")
})

## ---- the checks ----

test_that("a clean bundle checks clean, and the check writes nothing", {
  root <- makeCleanroom()
  before <- list.files(root, recursive = TRUE, all.files = TRUE)
  result <- check(root)
  expect_true(result$ok)
  expect_identical(nrow(result$problems), 0L)
  expect_match(result$digest, "^[0-9a-f]{64}$")
  dest <- tempfile("work")
  checked <- exportBatch("Z", root, dest = dest,
                         fingerprintFile = fingerprintsOf(root), check = TRUE)
  expect_true(checked$ok)
  expect_false(dir.exists(dest))
  expect_identical(
    list.files(root, recursive = TRUE, all.files = TRUE), before
  )
})

test_that("the digest is the SHA-256 of the manifest and follows content", {
  root <- makeCleanroom()
  result <- check(root)
  files <- bundleFiles("Z", root)
  lines <- manifestLines(file.path(root, files$source), files$target)
  expect_match(lines, "^[0-9a-f]{64}  \\S")
  expect_identical(
    sub("^.{64}  ", "", lines), files$target
  )
  expect_identical(result$digest, cli::hash_sha256(
    paste0(paste(lines, collapse = "\n"), "\n")
  ))
  writeFile(root, "spec/Z/SPEC.md", "Changed.")
  expect_false(identical(check(root)$digest, result$digest))
})

test_that("a fingerprint name in a bundle file is refused, file and line", {
  root <- makeCleanroom()
  writeFile(root, "spec/Z/SPEC.md", c("# Toy", "use __secretHelper__ here"))
  result <- check(root)
  expect_false(result$ok)
  expect_identical(problemKinds(result), "name")
  hit <- result$problems[result$problems$kind == "name", ]
  expect_identical(hit$file, "SPEC.md")
  expect_identical(hit$line, 2L)
  expect_match(hit$detail, "secretHelper")
})

test_that("a longer word and a plain-word name are not hits", {
  root <- makeCleanroom()
  writeFile(root, "spec/Z/SPEC.md",
            c("secretHelperX and the word pedigree", "x.alpha.betaX"))
  expect_true(check(root)$ok)
  writeFile(root, "spec/common/CLAUDE.md", "see alpha.beta")
  result <- check(root)
  expect_identical(result$problems$file, "CLAUDE.md")
})

test_that("a raw copy of an original's code fails C4", {
  root <- makeCleanroom()
  writeFile(root, "spec/Z/sketch.R", originalCode)
  result <- check(root)
  expect_false(result$ok)
  expect_identical(problemKinds(result), "similarity")
  row <- result$similarity[result$similarity$file == "sketch.R", ]
  expect_identical(row$original, "pkg-1.0/orig.R")
  expect_gt(row$containmentRaw, 0.0)
  expect_true(row$fail)
})

test_that("a renamed copy fails C4 on its normalized run alone", {
  root <- makeCleanroom()
  writeFile(root, "spec/Z/sketch.R", renamedCode())
  result <- check(root)
  row <- result$similarity[result$similarity$file == "sketch.R", ]
  expect_identical(row$containmentRaw, 0.0)
  expect_gt(row$longestRun, 40L)
  expect_true(row$fail)
  expect_false(result$ok)
})

test_that("unrelated code passes C4, and every text file is compared", {
  root <- makeCleanroom()
  writeFile(root, "spec/Z/sketch.R", unrelatedCode)
  result <- check(root)
  expect_true(result$ok)
  expect_setequal(
    result$similarity$file,
    c(".lintr", "CLAUDE.md", "SPEC.md", "helpers/digestOf.R", "sketch.R",
      "tests/testthat/test-clampValues.R")
  )
  expect_true(all(result$similarity$original == "pkg-1.0/orig.R"))
  expect_false(any(result$similarity$fail))
})

test_that("C4's limits are k = 15, window 10 and a run of 40", {
  limits <- formals(checkBundle)
  expect_identical(limits$k, 15L)
  expect_identical(limits$w, 10L)
  expect_identical(limits$maxRun, 40L)
})

test_that("an .rds holding a function, a call or an environment is refused", {
  root <- makeCleanroom()
  rds <- file.path(root, "spec/Z/cases/input.rds")
  withAttribute <- 1L:3L
  attr(withAttribute, "maker") <- function() 1L
  bad <- list(
    list(f = function(x) x), quote(x + 1L), list(e = new.env()),
    withAttribute, expression(1L + 2L)
  )
  for (value in bad) {
    saveRDS(value, rds, version = 3L)
    result <- check(root)
    expect_identical(problemKinds(result), "code-in-data")
    expect_identical(result$problems$file, "cases/input.rds")
  }
  saveRDS(data.frame(id = c("a", "b"), x = 1L:2L), rds, version = 3L)
  expect_true(check(root)$ok)
})

test_that("a non-text file other than an .rds is refused", {
  root <- makeCleanroom()
  writeBin(as.raw(c(0x89, 0x50, 0x00, 0x0d)),
           file.path(root, "spec/Z/picture.png"))
  result <- check(root)
  expect_identical(problemKinds(result), "not-text")
  expect_identical(result$problems$file, "picture.png")
})

## ---- export ----

test_that("export refuses without an approval record", {
  root <- makeCleanroom()
  dest <- tempfile("work")
  expect_error(export(root, dest), "no approval record ledger/Z-approval.md")
  expect_false(dir.exists(dest))
})

test_that("export refuses an approval for other content or no approver", {
  root <- makeCleanroom()
  approve(root, digest = strrep("0", 64L))
  expect_error(export(root), "approval is for other content")
  approve(root, approver = NULL)
  expect_error(export(root), "approval names no approver")
})

test_that("export refuses a bundle that fails a check, approved or not", {
  root <- makeCleanroom()
  writeFile(root, "spec/Z/sketch.R", originalCode)
  approve(root)
  dest <- tempfile("work")
  expect_error(export(root, dest), "export refused.*similarity")
  expect_false(dir.exists(dest))
})

test_that("export refuses a destination that already holds files", {
  root <- makeCleanroom()
  approve(root)
  dest <- tempfile("work")
  writeFile(dest, "old.txt", "left over")
  expect_error(export(root, dest), "destination is not empty")
})

test_that("export writes the bundle, MANIFEST.sha256 and the ledger copy", {
  root <- makeCleanroom()
  approve(root)
  dest <- tempfile("work")
  result <- export(root, dest)
  files <- bundleFiles("Z", root)
  expect_setequal(
    list.files(dest, recursive = TRUE, all.files = TRUE),
    c(files$target, "MANIFEST.sha256")
  )
  for (i in seq_len(nrow(files))) {
    expect_identical(
      unname(tools::md5sum(file.path(dest, files$target[[i]]))),
      unname(tools::md5sum(file.path(root, files$source[[i]]))),
      info = files$target[[i]]
    )
  }
  manifest <- readLines(file.path(dest, "MANIFEST.sha256"))
  expect_identical(
    manifest,
    paste0(unname(tools::sha256sum(file.path(dest, files$target))), "  ",
           files$target)
  )
  ledger <- file.path(root, "ledger/Z-export.sha256")
  expect_identical(
    unname(tools::md5sum(ledger)),
    unname(tools::md5sum(file.path(dest, "MANIFEST.sha256")))
  )
  expect_identical(result$digest, check(root)$digest)
  expect_identical(
    result$digest,
    unname(tools::sha256sum(file.path(dest, "MANIFEST.sha256")))
  )
  expect_false(file.exists(file.path(dest, "Dockerfile")))
})

test_that("an empty destination folder is accepted", {
  root <- makeCleanroom()
  approve(root)
  dest <- tempfile("work")
  dir.create(dest)
  expect_no_error(export(root, dest))
  expect_true(file.exists(file.path(dest, "MANIFEST.sha256")))
})

## ---- import ----

## An exported work folder, with what an implementer session leaves in it.
exportedWork <- function() {
  root <- makeCleanroom()
  approve(root)
  work <- tempfile("work")
  export(root, work)
  writeFile(work, "out/R/clampValues.R",
            "clampValues <- function(x, lower, upper) x")
  writeFile(work, "out/R/notes.txt", "notes")
  writeFile(work, "out/R/sub/extra.R", "extra <- 1")
  writeFile(work, "out/tests/testthat/test-own.R", "test_that(\"o\", NULL)")
  writeFile(work, "out/tests/readme.txt", "readme")
  writeFile(work, "out/other.R", "other <- 1")
  writeFile(work, "evidence/selfcheck-20261104T120000Z.txt", "1 PASS")
  writeFile(work, "evidence/transcripts/session.jsonl", "{}")
  writeFile(work, "scratch.R", "scratch <- 1")
  writeFile(work, "questions.md", "none")
  list(root = root, work = work)
}

delivered <- function(root, batch = "Z") {
  file.path(root, "delivered", batch)
}

test_that("import takes only out/R/*.R, out/tests/**/*.R and evidence/", {
  setup <- exportedWork()
  result <- importBatch("Z", setup$root, from = setup$work)
  expected <- c(
    "R/clampValues.R", "evidence/selfcheck-20261104T120000Z.txt",
    "evidence/transcripts/session.jsonl", "tests/testthat/test-own.R"
  )
  expect_setequal(
    list.files(delivered(setup$root), recursive = TRUE, all.files = TRUE),
    expected
  )
  expect_setequal(result$imported$target, expected)
  for (i in seq_len(nrow(result$imported))) {
    expect_identical(
      unname(tools::md5sum(file.path(delivered(setup$root),
                                     result$imported$target[[i]]))),
      unname(tools::md5sum(file.path(setup$work,
                                     result$imported$source[[i]])))
    )
  }
  expect_true(all(c("out/R/notes.txt", "out/R/sub/extra.R", "out/other.R",
                    "out/tests/readme.txt", "scratch.R") %in%
                    result$skipped))
})

test_that("import writes a ledger record of every file it took", {
  setup <- exportedWork()
  result <- importBatch("Z", setup$root, from = setup$work)
  record <- readLines(file.path(setup$root, "ledger/Z-import.sha256"))
  targets <- sort(result$imported$target, method = "radix")
  expect_identical(
    record,
    paste0(
      unname(tools::sha256sum(file.path(delivered(setup$root), targets))),
      "  ", targets
    )
  )
})

test_that("import refuses when a specification file changed", {
  setup <- exportedWork()
  writeFile(setup$work, "tests/testthat/test-clampValues.R",
            "test_that(\"x\", succeed())")
  expect_error(
    importBatch("Z", setup$root, from = setup$work),
    "changed since export: tests/testthat/test-clampValues.R"
  )
  expect_false(dir.exists(delivered(setup$root)))
})

test_that("import checks the ledger copy, not the work folder's manifest", {
  setup <- exportedWork()
  test <- "tests/testthat/test-clampValues.R"
  writeFile(setup$work, test, "test_that(\"x\", succeed())")
  manifest <- file.path(setup$work, "MANIFEST.sha256")
  lines <- readLines(manifest)
  mine <- endsWith(lines, test)
  lines[mine] <- paste0(
    unname(tools::sha256sum(file.path(setup$work, test))), "  ", test
  )
  writeLines(lines, manifest)
  expect_error(importBatch("Z", setup$root, from = setup$work),
               "changed since export")
})

test_that("import refuses when the work folder's manifest changed alone", {
  setup <- exportedWork()
  cat("extra line\n", file = file.path(setup$work, "MANIFEST.sha256"),
      append = TRUE)
  expect_error(importBatch("Z", setup$root, from = setup$work),
               "MANIFEST.sha256 changed since export")
})

test_that("import refuses when a specification file is missing", {
  setup <- exportedWork()
  unlink(file.path(setup$work, "SPEC.md"))
  expect_error(importBatch("Z", setup$root, from = setup$work),
               "missing since export: SPEC.md")
})

test_that("import refuses a symbolic link under out/ or evidence/", {
  for (place in c("out/R/link.R", "evidence/link.txt")) {
    setup <- exportedWork()
    target <- writeFile(tempfile("outside"), "secret.R", "x <- 1")
    file.symlink(target, file.path(setup$work, place))
    expect_error(importBatch("Z", setup$root, from = setup$work),
                 "symbolic link", info = place)
    expect_false(dir.exists(delivered(setup$root)), info = place)
  }
})

test_that("import refuses a work folder with no code in out/R", {
  setup <- exportedWork()
  unlink(file.path(setup$work, "out/R/clampValues.R"))
  expect_error(importBatch("Z", setup$root, from = setup$work),
               "no delivered code in out/R")
})

test_that("import refuses when delivered/<batch> already holds files", {
  setup <- exportedWork()
  writeFile(delivered(setup$root), "R/old.R", "old <- 1")
  expect_error(importBatch("Z", setup$root, from = setup$work),
               "delivered/Z already holds files")
})

test_that("import refuses a batch that was never exported", {
  setup <- exportedWork()
  unlink(file.path(setup$root, "ledger/Z-export.sha256"))
  expect_error(importBatch("Z", setup$root, from = setup$work),
               "no export record ledger/Z-export.sha256")
})

## ---- the scripts' exit codes ----

runScript <- function(script, args) {
  withr::with_dir(repoRoot, {
    out <- suppressWarnings(system2(
      "Rscript", c(file.path("tools", "cleanroom", script), args),
      stdout = TRUE, stderr = TRUE
    ))
  })
  status <- attr(out, "status")
  list(status = if (is.null(status)) 0L else status, output = out)
}

test_that("exportBatch.R --check exits 0 when clean and 1 when refused", {
  root <- makeCleanroom()
  args <- c("Z", "--check", "--cleanroom", root,
            "--fingerprints", fingerprintsOf(root))
  clean <- runScript("exportBatch.R", args)
  expect_identical(clean$status, 0L)
  expect_true(any(grepl(check(root)$digest, clean$output, fixed = TRUE)))
  writeFile(root, "spec/Z/SPEC.md", "uses secretHelper")
  refused <- runScript("exportBatch.R", args)
  expect_identical(refused$status, 1L)
  expect_true(any(grepl("SPEC.md", refused$output, fixed = TRUE)))
})

test_that("exportBatch.R exports to --dest and exits 2 without a batch", {
  root <- makeCleanroom()
  approve(root)
  dest <- tempfile("work")
  done <- runScript("exportBatch.R", c(
    "Z", "--cleanroom", root, "--fingerprints", fingerprintsOf(root),
    "--dest", dest
  ))
  expect_identical(done$status, 0L)
  expect_true(file.exists(file.path(dest, "MANIFEST.sha256")))
  expect_identical(runScript("exportBatch.R", character(0L))$status, 2L)
})

test_that("importBatch.R exits 0 after an import and 1 on a refusal", {
  setup <- exportedWork()
  args <- c("Z", "--cleanroom", setup$root, "--from", setup$work)
  expect_identical(runScript("importBatch.R", args)$status, 0L)
  expect_identical(runScript("importBatch.R", args)$status, 1L)
  expect_identical(runScript("importBatch.R", character(0L))$status, 2L)
})

# nolint end
