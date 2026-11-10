## Calibration of the clean-room similarity check
## (docs/planning/cleanroom-rewrite-plan.md section 4.4, Phase 1).
## RETIRED (S1148, Mark's pick): kept as the record of how S1131 made
## tools/cleanroom/results/calibration.tsv (git-ignored) and
## tools/cleanroom/results/fingerprints.txt (committed; S1137 then took bitSize
## off list A under ruling C17). It stops since S1136: it reads its positive
## controls from today's R/, where batches A (S1134) and B (S1136) put the
## clean-room code (kinshipGeneral() left R/kinship.R at 234f20fd3). S1148
## remade both results byte for byte with a copy that reads the six old files
## (the positive controls and list B) from
## cleanroom/originals/nprcgenekeepr-6652419a7/ instead of R/; that folder holds
## them as R/ held them at S1131. Never run fetchOriginals.R at HEAD: it would
## add the clean-room code to the cache as a second old copy.
## As run at S1131, from the project root after fetchOriginals.R:
##   Rscript tools/cleanroom/runCalibration.R
## It compares each control with each GPL original in cleanroom/originals/:
##   positive controls: today's derived parts (scoping doc rows 1-6 and 8);
##   negative controls: for each positive, the two nprcgenekeepr functions
##     nearest it in token count, from R/ files that are not derived files
##     (fetchOriginals.R's derivedFiles) and never name kinship2 or Therneau
##     (selectNegativeControls()).
## It runs at k = 10, 15 and 25 tokens (window 10) and writes
## tools/cleanroom/results/calibration.tsv (one row per k, control and
## original file) and tools/cleanroom/results/fingerprints.txt. The logic is
## in similarity.R, whose tests are in tools/cleanroom/test_similarity.R; this
## file only wires it up.

# nolint start: undesirable_function_linter.
source(file.path("tools", "cleanroom", "similarity.R"))
source(file.path("tools", "cleanroom", "fetchOriginals.R"))
# nolint end

ks <- c(10L, 15L, 25L)
w <- 10L
originalsDir <- file.path("cleanroom", "originals")
resultsDir <- file.path("tools", "cleanroom", "results")
dir.create(resultsDir, showWarnings = FALSE)

## The GPL originals; nprcgenekeepr's own derived files are left out, since
## they are the positive controls.
originalFiles <- list.files(
  originalsDir,
  pattern = "[.][RrSsq]$", recursive = TRUE
)
originalFiles <- originalFiles[
  !grepl("^(nprcgenekeepr-|tarballs)", originalFiles)
]
originalCode <- lapply(file.path(originalsDir, originalFiles), readCode)

## similarity.R, sourced above, defines readCode(), extractFunctionCode() and
## tokenizeCode().
functionsCode <- function(file, functions) {
  # nolint next: object_usage_linter.
  code <- readCode(file)
  # nolint next: object_usage_linter.
  unlist(lapply(functions, function(name) extractFunctionCode(code, name)))
}

rDir <- "R"
positives <- list(
  "kinship()" = functionsCode(file.path(rDir, "kinship.R"), "kinship"),
  "kinshipGeneral()" = functionsCode(
    file.path(rDir, "kinship.R"), "kinshipGeneral"
  ),
  "mzTwinGroups()" = functionsCode(
    file.path(rDir, "mzTwinGroups.R"), "mzTwinGroups"
  ),
  "shrinkPedigree() and its 7 helpers" = functionsCode(
    file.path(rDir, "shrinkPedigree.R"),
    definedFunctionNames(readCode(file.path(rDir, "shrinkPedigree.R")))
  ),
  ".solveJointQP()" = functionsCode(
    file.path(rDir, "makePedigreeDiagramData.R"), ".solveJointQP"
  ),
  ".extractKinship2Structure()" = functionsCode(
    file.path(rDir, "comparePedigreeStructure.R"), ".extractKinship2Structure"
  ),
  "dataframe2string()" = functionsCode(
    file.path(rDir, "dataframe2string.R"), "dataframe2string"
  )
)
tokenCount <- function(code) {
  length(tokenizeCode(code)$raw) # nolint: object_usage_linter.
}
targets <- vapply(positives, tokenCount, 1L)

## Candidate negative controls: every top-level function in an R/ file that
## is not a derived file and never names kinship2 or Therneau.
rFiles <- list.files(rDir, pattern = "[.]R$", full.names = TRUE)
isDerivedR <- dirname(derivedFiles) == rDir
derivedR <- file.path(rDir, basename(derivedFiles[isDerivedR]))
rFiles <- setdiff(rFiles, derivedR)
clean <- rFiles[!vapply(rFiles, function(file) {
  any(grepl("kinship2|therneau", readCode(file), ignore.case = TRUE))
}, NA)]
candidateCode <- list()
for (file in clean) {
  code <- readCode(file)
  for (name in definedFunctionNames(code)) {
    candidateCode[[paste0(name, "()")]] <- extractFunctionCode(code, name)
  }
}
candidates <- vapply(candidateCode, tokenCount, 1L)
negatives <- selectNegativeControls(candidates, targets)

controls <- c(positives, candidateCode[negatives$control])
kinds <- c(
  rep("positive", length(positives)),
  rep("negative", nrow(negatives))
)
pairedWith <- c(names(positives), negatives$target)

## One row per original file for control i at k-gram size k.
compareControl <- function(k, i) {
  do.call(rbind, lapply(seq_along(originalFiles), function(j) {
    # nolint next: object_usage_linter.
    result <- compareCode(controls[[i]], originalCode[[j]], k, w)
    data.frame(
      k = k,
      control = names(controls)[[i]],
      kind = kinds[[i]],
      pairedWith = pairedWith[[i]],
      tokens = result$newTokens,
      original = originalFiles[[j]],
      containmentRaw = result$containmentRaw,
      containmentNormalized = result$containmentNormalized,
      longestRun = result$longestRun,
      sharedStrings = length(result$sharedStrings),
      parsedOriginal = result$parsedOriginal
    )
  }))
}

rows <- list()
for (k in ks) {
  for (i in seq_along(controls)) {
    cat(sprintf("k %d: %d of %d\n", k, i, length(controls)))
    rows[[length(rows) + 1L]] <- compareControl(k, i)
  }
}
calibration <- do.call(rbind, rows)
utils::write.table(
  calibration, file.path(resultsDir, "calibration.tsv"),
  sep = "\t", quote = FALSE, row.names = FALSE
)

## The fingerprint list: names the GPL originals define (list A) and the
## internal names of the derived parts that go away with the rewrite (list
## B), less nprcgenekeepr's exports and every name that base R, the
## recommended packages or the container's allowed packages (with their
## dependencies) define, since the container holds those.
namespaceLines <- readLines("NAMESPACE")
exports <- sub(
  "^export[(]`?([^`)]+)`?[)]$", "\\1",
  grep("^export[(]", namespaceLines, value = TRUE)
)
allowed <- c("Matrix", "quadprog", "stringi", "testthat", "withr", "lintr")
installed <- utils::installed.packages()
heldPackages <- unique(c(
  rownames(installed)[installed[, "Priority"] %in% c("base", "recommended")],
  allowed,
  unlist(tools::package_dependencies(
    allowed,
    db = installed, recursive = TRUE,
    which = c("Depends", "Imports", "LinkingTo")
  ))
))
heldNames <- unlist(lapply(heldPackages, function(package) {
  tryCatch(
    ls(asNamespace(package), all.names = TRUE),
    error = function(e) character(0L)
  )
}))
## kinship2's pedigree() constructor is also the plain word every
## specification uses, so a search for it would always fire.
plainWords <- "pedigree"
## Names of elements of exported results, public on both sides: bitSize is in
## shrinkPedigree()'s result and in kinship2's exported shrink function's
## (Mark's ruling C17, docs/planning/cleanroom-rewrite-plan.md section 2).
resultNames <- "bitSize"
exclude <- unique(c(exports, heldNames, plainWords, resultNames))
isGpl <- grepl("^(kinship2-|kinship-|therneau2003)", originalFiles)
gplCode <- originalCode[isGpl]
listA <- fingerprintNames(gplCode, exclude)
listB <- fingerprintNames(
  list(
    readCode(file.path(rDir, "kinship.R")),
    readCode(file.path(rDir, "shrinkPedigree.R"))
  ),
  exclude
)
writeLines(
  c(
    sprintf("# list A: %d names the GPL originals define", length(listA)),
    listA,
    sprintf("# list B: %d internal names of the derived parts", length(listB)),
    listB,
    sprintf(
      paste(
        "# excluded: %d exports, %d names from %d held packages,",
        "plain words: %s, result names: %s"
      ),
      length(exports), length(unique(heldNames)), length(heldPackages),
      toString(plainWords), toString(resultNames)
    )
  ),
  file.path(resultsDir, "fingerprints.txt")
)
cat(sprintf(
  "%d rows, %d controls, %d originals; fingerprints A %d, B %d\n",
  nrow(calibration), length(controls), length(originalFiles),
  length(listA), length(listB)
))
