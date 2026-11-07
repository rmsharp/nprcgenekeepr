## Saves today's results as data before a batch's old code is rewritten
## (Mark's ruling C3; docs/planning/cleanroom-rewrite-plan.md sections 4.2
## and 5). For each function of a batch it runs the function on every case
## (a named list of argument lists) and writes
## cleanroom/spec/<batch>/cases/<name>.rds and expected/<name>.rds, both
## .rds version 3. A case may not warn, give a message, print or fail: this
## tool saves values only. Neither file may hold code, and a file over
## 1,000,000 bytes is refused (the plan stores such a result as a digest).
## Run from the project root, with R/ committed:
##   Rscript tools/cleanroom/makeAcceptanceData.R <batch> [--spec-dir <dir>]
## It loads today's code with pkgload::load_all() and writes to
## cleanroom/spec/<batch>/ unless --spec-dir names another folder.
## Exit status: 0 written, 1 refused, 2 usage. It uses exportBatch.R's
## containsCode(), parseScriptArgs() and runOrExit(); its tests are in
## test_acceptanceData.R, beside it.

## Data paths use "/" on every system.
# nolint start: nonportable_path_linter.

## Refuses an empty case list and names that are missing or repeated.
requireCaseNames <- function(cases) {
  if (!length(cases)) {
    stop("no cases", call. = FALSE)
  }
  caseNames <- names(cases)
  if (is.null(caseNames) || anyNA(caseNames) || !all(nzchar(caseNames)) ||
        anyDuplicated(caseNames)) {
    stop("cases need unique, non-empty names", call. = FALSE)
  }
  invisible(caseNames)
}

## fn's result on one case; an error for a case that warns, gives a
## message, prints or fails.
caseResult <- function(fn, case, name) {
  if (!is.list(case)) {
    stop(sprintf("case %s is not a list of arguments", name), call. = FALSE)
  }
  refuse <- function(what, condition) {
    stop(sprintf(
      "case %s %s: %s", name, what, sub("\n$", "", conditionMessage(condition))
    ), call. = FALSE)
  }
  holder <- new.env()
  run <- function() assign("value", do.call(fn, case), envir = holder)
  output <- withCallingHandlers(
    tryCatch(
      utils::capture.output(run()),
      error = function(e) refuse("failed", e)
    ),
    warning = function(w) refuse("gave a warning", w),
    message = function(m) refuse("gave a message", m)
  )
  if (length(output)) {
    stop(sprintf("case %s printed output", name), call. = FALSE)
  }
  holder$value
}

## fn's result on every case, named as the cases are.
acceptanceResults <- function(fn, cases) {
  caseNames <- requireCaseNames(cases)
  results <- lapply(caseNames, function(name) {
    caseResult(fn, cases[[name]], name)
  })
  names(results) <- caseNames
  results
}

## A function that runs fn and gives the message of the error it stops with,
## so that a case set can hold today's errors as data; a call that does not
## stop is refused.
errorOf <- function(fn) {
  function(...) {
    text <- tryCatch({
      fn(...)
      NULL
    }, error = conditionMessage)
    if (is.null(text)) {
      stop("the call gave no error", call. = FALSE)
    }
    text
  }
}

## A function that runs fn and gives the digest of its result, for a result
## too large to store (valuesDigest(), supplied in spec/common/helpers/).
digestOf <- function(fn) {
  # nolint next: object_usage_linter. valuesDigest.R is sourced first.
  function(...) valuesDigest(fn(...))
}

## Refuses a case-set name that is not safe as a file name.
validCaseSetName <- function(name) {
  if (!is.character(name) || length(name) != 1L || is.na(name) ||
        !grepl("^[A-Za-z][A-Za-z0-9]*$", name)) {
    stop("case-set names are letters and digits, starting with a letter",
         call. = FALSE)
  }
  name
}

## Writes value to a temporary .rds (version 3) and returns its path, or
## refuses when it holds code or is over maxBytes.
stagedRds <- function(value, target, maxBytes) {
  # nolint next: object_usage_linter. exportBatch.R is sourced first.
  if (containsCode(value)) {
    stop(sprintf("%s would hold code", target), call. = FALSE)
  }
  staged <- tempfile(fileext = ".rds")
  saveRDS(value, staged, version = 3L)
  size <- file.size(staged)
  if (size > maxBytes) {
    unlink(staged)
    stop(sprintf(
      "%s would be %d bytes, over the limit of %d; %s", target, size,
      maxBytes, "store a digest (plan section 4.2)"
    ), call. = FALSE)
  }
  staged
}

## Writes cases/<name>.rds and expected/<name>.rds under specDir, after
## checking both; returns their paths.
writeAcceptanceData <- function(specDir, name, cases, results,
                                maxBytes = 1000000L) {
  validCaseSetName(name)
  requireCaseNames(cases)
  if (!identical(names(results), names(cases))) {
    stop("results are named differently from the cases", call. = FALSE)
  }
  targets <- file.path(c("cases", "expected"), paste0(name, ".rds"))
  staged <- c(
    stagedRds(cases, targets[[1L]], maxBytes),
    stagedRds(results, targets[[2L]], maxBytes)
  )
  paths <- file.path(specDir, targets)
  for (i in seq_along(paths)) {
    dir.create(dirname(paths[[i]]), recursive = TRUE, showWarnings = FALSE)
    file.copy(staged[[i]], paths[[i]], overwrite = TRUE)
  }
  unlink(staged)
  invisible(paths)
}

## Runs every function on its cases, then writes all of them; returns the
## paths written.
makeAcceptanceData <- function(specDir, functions, cases,
                               maxBytes = 1000000L) {
  if (!identical(sort(names(functions)), sort(names(cases)))) {
    stop("functions and cases are named differently", call. = FALSE)
  }
  setNames <- names(functions)
  results <- lapply(setNames, function(name) {
    acceptanceResults(functions[[name]], cases[[name]])
  })
  names(results) <- setNames
  written <- lapply(setNames, function(name) {
    writeAcceptanceData(specDir, name, cases[[name]], results[[name]],
                        maxBytes)
  })
  invisible(unlist(written, use.names = FALSE))
}

## The files under paths in the git repository at repoRoot that differ from
## the last commit, new files included.
uncommittedCode <- function(repoRoot, paths = "R") {
  out <- suppressWarnings(system2("git", c(
    "-C", shQuote(repoRoot), "status", "--porcelain",
    "--untracked-files=all", "--", paths
  ), stdout = TRUE, stderr = TRUE))
  status <- attr(out, "status")
  if (!is.null(status) && status != 0L) {
    stop(sprintf("git status failed in %s", repoRoot), call. = FALSE)
  }
  sort(substring(out, 4L), method = "radix")
}

## Cases named "<prefix>: <name>", so that a case set's groups read apart.
prefixed <- function(prefix, cases) {
  stats::setNames(cases, paste0(prefix, ": ", names(cases)))
}

## ---- batch A: dataframe2string() and .extractKinship2Structure() ----
## The inputs: those today's tests and the help page's example use, the
## package's small pedigrees, and the edge cases measured in S1133
## (docs/planning/cleanroom-rewrite-plan.md Phase 3). Each case is a list of
## arguments.

## dataframe2string()'s cases.
frameCasesA <- function() {
  sireAges <- summary(nprcgenekeepr::qcStudbook(
    nprcgenekeepr::pedOne,
    reportErrors = TRUE
  ))$sp
  twoRows <- data.frame(a = 1L:2L, b = c("x", "y"))
  numbers <- data.frame(p = c(pi, exp(1.0)), q = 1L:2L)
  mixed <- data.frame(
    n = c(1.5, NA), s = c(NA, "q"), f = factor(c("u", NA)), l = c(TRUE, NA)
  )
  withMatrix <- data.frame(id = 1L:2L)
  withMatrix$mat <- matrix(1L:4L, 2L)
  otherClass <- data.frame(a = 1L:2L, b = 3L:4L)
  class(otherClass) <- c("otherFrame", "data.frame")
  plain <- function(object, ...) list(object = object, ...)
  list(
    sireAgesNoRowNames = plain(sireAges, addRowNames = FALSE, digits = 2L),
    sireAgesRowNames = plain(sireAges, addRowNames = TRUE, digits = 2L),
    sireAgesExtraArgument = plain(sireAges, rowNames = FALSE, digits = 2L),
    sireAgesNoRows = plain(sireAges[0L, ], addRowNames = FALSE, digits = 2L),
    sireAgesNoColumns = plain(sireAges[, 0L], addRowNames = FALSE,
                              digits = 2L),
    sireAgesPlainRowNames = plain(data.frame(sireAges, row.names = NULL),
                                  addRowNames = FALSE, digits = 2L),
    noRows = plain(data.frame(a = 1L)[0L, , drop = FALSE]),
    noColumnsOneRow = plain(data.frame(a = 1L)[, 0L, drop = FALSE]),
    noColumnsThreeRows = plain(data.frame(a = 1L:3L)[, 0L, drop = FALSE]),
    noColumnsNoRows = plain(data.frame()),
    twoRows = plain(twoRows),
    pedOne = plain(nprcgenekeepr::pedOne),
    pedSix = plain(nprcgenekeepr::pedSix),
    lacy1989Ped = plain(nprcgenekeepr::lacy1989Ped),
    smallPed = plain(nprcgenekeepr::smallPed, addRowNames = FALSE),
    qcPedHead = plain(utils::head(nprcgenekeepr::qcPed, 12L)),
    oneColumnNoRowNames = plain(data.frame(a = 1L:3L), addRowNames = FALSE),
    oneColumnRowNames = plain(data.frame(a = 1L:3L)),
    oneColumnPadding = plain(data.frame(abcd = c("a", "ab", "abc")),
                             addRowNames = FALSE),
    unevenPadding = plain(data.frame(abcd = c("a", "ab", "abc"), z = 1L:3L),
                          addRowNames = FALSE),
    missingValues = plain(mixed),
    missingDate = plain(data.frame(d = as.Date(c("2020-01-02", NA)),
                                   z = 1L:2L)),
    wideCharacters = plain(data.frame(
      w = c("été", "日本", "a"), z = 1L:3L
    )),
    textRowNames = plain(data.frame(a = 1L:2L, row.names = c("r1", "second"))),
    rowNamesText = plain(twoRows, addRowNames = "yes"),
    rowNamesMissing = plain(twoRows, addRowNames = NA),
    rowNamesTwice = plain(twoRows, addRowNames = c(TRUE, TRUE)),
    rowNamesFalse = plain(twoRows, addRowNames = FALSE),
    defaultDigits = plain(numbers),
    twoDigits = plain(numbers, digits = 2L),
    matrixColumn = plain(withMatrix),
    emptyColumnName = plain(stats::setNames(data.frame(1L:2L, 3L:4L),
                                            c("", "b"))),
    missingColumnName = plain(stats::setNames(data.frame(1L:2L, 3L:4L),
                                              c(NA, "b"))),
    listColumn = plain(data.frame(id = 1L:2L, l = I(list(1L:2L, "a")))),
    scientific = plain(data.frame(x = c(1e-10, 123456789.0), y = 1L:2L)),
    negativeNumbers = plain(data.frame(x = c(-1.25, 10.0, -300.0),
                                       y = c("a", "bb", "ccc"))),
    otherClass = plain(otherClass)
  )
}

## Parent positions as a pedigree object holds them: each animal's father
## and mother as positions in id, 0 when unknown or not in the pedigree.
parentPositions <- function(ped) {
  position <- function(parent) {
    at <- match(parent, ped$id)
    at[is.na(at)] <- 0L
    at
  }
  list(id = ped$id, findex = position(ped$sire), mindex = position(ped$dam))
}

## .extractKinship2Structure()'s cases.
pedigreeCasesA <- function() {
  ped <- function(id, findex, mindex) {
    list(id = id, findex = findex, mindex = mindex)
  }
  trio <- ped(c("F1", "M1", "C1"), c(0L, 0L, 1L), c(0L, 0L, 2L))
  multiMate <- ped(
    c("P1", "P2", "P3", "C1", "C2", "C3", "C4"),
    c(0L, 0L, 0L, 1L, 1L, 1L, 1L), c(0L, 0L, 0L, 2L, 2L, 3L, 2L)
  )
  numberIds <- multiMate
  numberIds$id <- c(101.0, 102.0, 103.0, 1.0, 2.0, 3.0, 100000.0)
  factorIds <- multiMate
  factorIds$id <- factor(multiMate$id)
  doubles <- multiMate
  doubles$findex <- as.double(multiMate$findex)
  doubles$mindex <- as.double(multiMate$mindex)
  extra <- c(multiMate, list(sex = c(1L, 2L, 2L, 1L, 2L, 1L, 2L)))
  shown <- function(pedLike, displayedIds) {
    list(pedLike = pedLike, displayedIds = displayedIds)
  }
  list(
    trio = list(pedLike = trio),
    trioShown = shown(trio, c("M1", "C1")),
    trioShownNone = shown(trio, NULL),
    trioShownFactor = shown(trio, factor(c("C1", "F1"))),
    trioShownNumbers = shown(trio, c(2.0, 10.0)),
    loneFounder = list(pedLike = ped("F1", 0L, 0L)),
    oneKnownParent = list(pedLike = ped(
      c("F1", "M1", "C1", "C2"), c(0L, 0L, 1L, 0L), c(0L, 0L, 0L, 2L)
    )),
    multiMate = list(pedLike = multiMate),
    sevenSubjects = list(pedLike = ped(
      c("A", "B", "C", "D", "X", "Y", "Z"),
      c(0L, 0L, 0L, 0L, 1L, 3L, 3L), c(0L, 0L, 0L, 0L, 2L, 4L, 4L)
    )),
    twoFathers = list(pedLike = ped(
      c("M", "F1", "F2", "C1", "C2", "C3"),
      c(0L, 0L, 0L, 2L, 3L, 2L), c(0L, 0L, 0L, 1L, 1L, 1L)
    )),
    swappedRoles = list(pedLike = ped(
      c("A", "B", "C1", "C2"), c(0L, 0L, 1L, 2L), c(0L, 0L, 2L, 1L)
    )),
    childFirst = list(pedLike = ped(
      c("C", "F", "M"), c(2L, 0L, 0L), c(3L, 0L, 0L)
    )),
    noParents = list(pedLike = ped(c("a", "b"), c(0L, 0L), c(0L, 0L))),
    empty = list(pedLike = ped(character(0L), integer(0L), integer(0L))),
    factorIds = list(pedLike = factorIds),
    factorIdsNoParents = list(pedLike = ped(
      factor(c("a", "b")), c(0L, 0L), c(0L, 0L)
    )),
    numberIds = list(pedLike = numberIds),
    doublePositions = list(pedLike = doubles),
    extraFields = list(pedLike = extra),
    dataFrameInput = list(pedLike = as.data.frame(multiMate)),
    lacy1989Ped = list(pedLike = parentPositions(nprcgenekeepr::lacy1989Ped)),
    smallPed = list(pedLike = parentPositions(nprcgenekeepr::smallPed)),
    qcPed = list(pedLike = parentPositions(nprcgenekeepr::qcPed)),
    examplePedigree = list(
      pedLike = parentPositions(nprcgenekeepr::examplePedigree)
    )
  )
}

## Batch A: today's two functions and their cases, named by the case set
## (the delivered file's name, without the leading dot).
batchA <- function() {
  ns <- asNamespace("nprcgenekeepr")
  list(
    functions = list(
      dataframe2string = ns$dataframe2string,
      extractKinship2Structure = ns$.extractKinship2Structure
    ),
    cases = list(
      dataframe2string = frameCasesA(),
      extractKinship2Structure = pedigreeCasesA()
    )
  )
}

## ---- batch B: kinship() and mzTwinGroups() ----
## The inputs: the grid, the sparse cases and the checked inputs of
## tests/testthat/test_kinshipMemoryEquivalence.R (copied here, so that its
## plan Phase 8 repoint can read the saved cases instead), test_kinship.R's
## own fixtures, the edge cases measured in S1135, and the 6,090-animal
## colony of the memory gate (docs/planning/cleanroom-rewrite-plan.md
## section 3.4). Each case is a list of arguments.

## The package's namespace, for its internal functions.
packageB <- function() asNamespace("nprcgenekeepr")

## A seeded pedigree of n animals in birth order: a fifth are founders, each
## later animal draws a sire and a dam from the animals before it, one parent
## in ten is unknown, and one animal in twenty has an unknown sex.
seededPedigree <- function(n, seed) {
  withr::with_seed(seed, {
    id <- sprintf("A%03d", seq_len(n))
    founders <- max(2L, n %/% 5L)
    sire <- dam <- rep(NA_character_, n)
    sex <- sample(c("M", "F"), n, replace = TRUE)
    sex[seq_len(founders)] <- rep_len(c("M", "F"), founders)
    for (i in seq.int(founders + 1L, n)) {
      males <- which(sex[seq_len(i - 1L)] == "M")
      females <- which(sex[seq_len(i - 1L)] == "F")
      sire[i] <- id[males[sample.int(length(males), 1L)]]
      dam[i] <- id[females[sample.int(length(females), 1L)]]
      if (stats::runif(1L) < 0.1) sire[i] <- NA
      if (stats::runif(1L) < 0.1) dam[i] <- NA
    }
    unknown <- stats::runif(n) < 0.05
    sex[unknown] <- sample(c("U", NA), sum(unknown), replace = TRUE)
    list(id = id, sire = sire, dam = dam,
         gen = nprcgenekeepr::findGeneration(id, sire, dam), sex = sex)
  })
}

## n unknown parents, as text.
unknownIds <- function(n) rep(NA_character_, n)

## kinship()'s arguments for a pedigree with id, sire, dam and gen.
pedArgs <- function(p, ...) list(p$id, p$sire, p$dam, p$gen, ...)

## A data frame of declared twin pairs.
twinPairs <- function(id1, id2, code = "MZ twin", factors = FALSE) {
  data.frame(id1 = id1, id2 = id2, code = code, stringsAsFactors = factors)
}

## One seeded pedigree's calls: both chromosome types, chained MZ twins, and
## the generation numbers bent in each way the method reads them.
seededKinshipCases <- function(seed) {
  p <- seededPedigree(40L, seed)
  base <- pedArgs(p)
  x <- list(chrtype = "x", sex = p$sex)
  kids <- which(!is.na(p$sire) & !is.na(p$dam))
  twins <- twinPairs(p$id[kids[1L:2L]], p$id[kids[2L:3L]])
  shuffled <- withr::with_seed(seed, sample(p$gen))
  selfSire <- replace(p$sire, 40L, p$id[40L])
  absentDam <- replace(p$dam, 39L, "nobody")
  bent <- function(gen) list(p$id, p$sire, p$dam, gen)
  cases <- list(
    autosome = base,
    x = c(base, x),
    `MZ twins` = c(base, list(twinRelations = twins)),
    `MZ twins, x` = c(base, list(twinRelations = twins), x),
    `generations shuffled` = bent(shuffled),
    `generations shuffled, x` = c(bent(shuffled), x),
    `generations + 0.5` = bent(p$gen + 0.5),
    `generations doubled` = bent(p$gen * 2L),
    `all generation 0` = bent(0L * p$gen),
    `all generation 1` = bent(0L * p$gen + 1L),
    `all generation 1, x` = c(bent(0L * p$gen + 1L), x),
    `own sire` = list(p$id, selfSire, p$dam, p$gen),
    `own sire, x` = c(list(p$id, selfSire, p$dam, p$gen), x),
    `dam not in the pedigree` = list(p$id, p$sire, absentDam, p$gen),
    `generations as text` = bent(as.character(p$gen)),
    `ids as factors` = list(factor(p$id), factor(p$sire), factor(p$dam),
                            p$gen),
    `every sex unknown, x` = c(base, list(chrtype = "x", sex = rep(NA, 40L))),
    `chrtype "X"` = c(base, list(chrtype = "X", sex = p$sex))
  )
  names(cases) <- sprintf("seed %d, %s", seed, names(cases))
  cases
}

## The example studbook QC'd as the app does, the living animals its
## population, untrimmed (3,694 animals), and as the app trims it (708).
exampleColonyB <- function(trim) {
  ns <- packageB()
  sb <- nprcgenekeepr::qcStudbook(
    nprcgenekeepr::examplePedigree, minSireAge = 2L, minDamAge = 2L,
    reportChanges = FALSE, reportErrors = FALSE
  )
  p <- nprcgenekeepr::setPopulation(sb, sb$id[ns$isLivingAnimal(sb)])
  p$pedNum <- nprcgenekeepr::findPedigreeNumber(p$id, p$sire, p$dam)
  if (!"gen" %in% names(p)) {
    p$gen <- nprcgenekeepr::findGeneration(p$id, p$sire, p$dam)
  }
  if (trim) ns$trimToAnalysisPopulation(p) else p
}

## Figure S1's family of the kinship2 paper (test_kinship.R's fam1).
familyS1 <- function() {
  fam1 <- data.frame(
    id = as.character(1L:10L),
    sire = c(NA, NA, "1", "1", NA, NA, "3", "6", "6", "8"),
    dam = c(NA, NA, "2", "2", NA, NA, "5", "4", "4", "7"),
    sex = c("M", "F", "M", "F", "F", "M", "F", "M", "M", "F"),
    stringsAsFactors = FALSE
  )
  fam1$gen <- nprcgenekeepr::findGeneration(fam1$id, fam1$sire, fam1$dam)
  fam1
}

## A pedigree data frame from id, sire, dam and sex, with its generations.
smallPedB <- function(id, sire, dam, sex = NA_character_) {
  p <- data.frame(id = id, sire = sire, dam = dam, sex = sex,
                  stringsAsFactors = FALSE)
  p$gen <- nprcgenekeepr::findGeneration(p$id, p$sire, p$dam)
  p
}

## The grid of test_kinshipMemoryEquivalence.R, the three example cases
## left out (they are stored as digests).
gridCasesB <- function() {
  qc <- nprcgenekeepr::qcStudbook(
    nprcgenekeepr::qcPed, minSireAge = 2L, minDamAge = 2L,
    reportChanges = FALSE, reportErrors = FALSE
  )
  genotyped <- nprcgenekeepr::pedWithGenotype
  genotyped$gen <- nprcgenekeepr::findGeneration(
    genotyped$id, genotyped$sire, genotyped$dam
  )
  fam1 <- familyS1()
  twins89 <- twinPairs("8", "9")
  unknownDam <- smallPedB(
    c("F1", "M1", "U", "S", "J", "D"), c(NA, NA, "M1", "M1", "S", "S"),
    c(NA, NA, "F1", "U", NA, NA), c("F", "M", "U", "M", "M", "F")
  )
  c(
    list(
      lacy1989Ped = pedArgs(nprcgenekeepr::lacy1989Ped),
      qcPed = pedArgs(qc),
      `qcPed, x` = pedArgs(qc, chrtype = "x", sex = qc$sex),
      pedWithGenotype = pedArgs(genotyped),
      `fam1, MZ twins` = pedArgs(fam1, twinRelations = twins89),
      `fam1, MZ twins, x` = pedArgs(fam1, twinRelations = twins89,
                                    chrtype = "x", sex = fam1$sex),
      `a son of an unknown-sex dam, x` = pedArgs(unknownDam, chrtype = "x",
                                                 sex = unknownDam$sex),
      `one founder` = list("A", NA, NA, 0L),
      `one animal, parents not in the pedigree` = list("A", "S", "D", 1L),
      `one male, x` = list("A", NA, NA, 0L, chrtype = "x", sex = "M"),
      `one animal of unknown sex, x` = list("A", NA, NA, 0L,
                                            chrtype = "x", sex = "U")
    ),
    unlist(lapply(c(1L, 7L, 2026L), seededKinshipCases), recursive = FALSE)
  )
}

## The sparse cases of test_kinshipMemoryEquivalence.R: the grid with
## sparse = TRUE, and five more.
sparseCasesB <- function(grid) {
  cases <- lapply(grid, function(args) c(args, list(sparse = TRUE)))
  p <- seededPedigree(12L, 1L)
  founders <- smallPedB(c("a", "b", "c"), NA_character_, NA_character_,
                        c("M", "F", "F"))
  noDam <- smallPedB(c("M1", "F1", "S"), c(NA, NA, "M1"), NA_character_,
                     c("M", "F", "M"))
  c(cases, list(
    `sparse = TRUE` = pedArgs(p, sparse = TRUE),
    `sparse = TRUE, x` = pedArgs(p, sparse = TRUE, chrtype = "x",
                                 sex = p$sex),
    `founders only` = pedArgs(founders, sparse = TRUE),
    `founders only, x` = pedArgs(founders, sparse = TRUE, chrtype = "x",
                                 sex = founders$sex),
    `a son with no known dam, x` = pedArgs(noDam, sparse = TRUE,
                                           chrtype = "x", sex = noDam$sex)
  ))
}

## test_kinship.R's own fixtures that the grid does not hold.
kinshipTestCasesB <- function() {
  fam1 <- familyS1()
  trio <- smallPedB(c("P1", "P2", "A", "B", "C"),
                    c(NA, NA, "P1", "P1", "P1"), c(NA, NA, "P2", "P2", "P2"))
  sexUnknown <- replace(fam1$sex, 10L, "U")
  twins <- smallPedB(c("s", "d", "t1", "t2"), c(NA, NA, "s", "s"),
                     c(NA, NA, "d", "d"))
  noParents <- unknownIds(2L)
  list(
    fam1 = pedArgs(fam1),
    `fam1, x` = pedArgs(fam1, chrtype = "x", sex = fam1$sex),
    `fam1, autosome named` = pedArgs(fam1, chrtype = "autosome"),
    `fam1, x, sparse` = pedArgs(fam1, sparse = TRUE, chrtype = "x",
                                sex = fam1$sex),
    `fam1, x, an animal of unknown sex` = pedArgs(fam1, chrtype = "x",
                                                  sex = sexUnknown),
    `trio, MZ twins chained` = pedArgs(
      trio, twinRelations = twinPairs(c("A", "B"), c("B", "C"))
    ),
    `trio, DZ twins` = pedArgs(trio, twinRelations = twinPairs("A", "B",
                                                               "DZ twin")),
    `trio, UZ twins` = pedArgs(trio, twinRelations = twinPairs("A", "B",
                                                               "UZ twin")),
    `two founders` = list(c("A", "B"), noParents, noParents, c(0L, 0L)),
    `one founder, female, x` = list("A", NA, NA, 0L, chrtype = "x",
                                    sex = "F"),
    `twins, sparse` = pedArgs(twins, sparse = TRUE,
                              twinRelations = twinPairs("t1", "t2"))
  )
}

## Edge cases measured in S1135, each showing one rule of SPEC.md.
edgeCasesB <- function() {
  inbred <- smallPedB(c("S", "D", "X", "Z", "Y"), c(NA, NA, "S", "S", "S"),
                      c(NA, NA, "D", "D", "X"))
  mzFounders <- smallPedB(c("A", "B", "M", "F", "C", "D", "G"),
                          c(NA, NA, NA, NA, "M", "M", "C"),
                          c(NA, NA, NA, NA, "A", "B", "D"))
  trioIds <- c("P", "Q", "K")
  trioSire <- c(NA, NA, "P")
  trioDam <- c(NA, NA, "Q")
  none <- unknownIds(3L)
  mfs <- list(c("M", "F", "S"), c(NA, NA, "M"), c(NA, NA, "F"), c(0L, 0L, 1L))
  two <- unknownIds(2L)
  list(
    `MZ twins of unequal self-kinship` = pedArgs(
      inbred, twinRelations = twinPairs("Y", "Z")
    ),
    `MZ founders with descendants` = pedArgs(
      mzFounders, twinRelations = twinPairs("A", "B")
    ),
    `MZ founders, all generation 0` = list(c("A", "B"), two, two, c(0L, 0L),
                                           twinRelations = twinPairs("A", "B")),
    `MZ twins as factors` = list(c("A", "B"), two, two, c(0L, 0L),
                                 twinRelations = twinPairs("A", "B",
                                                           factors = TRUE)),
    `MZ pair given twice, both ways` = list(
      c("A", "B", "C"), none, none, c(0L, 0L, 1L),
      twinRelations = twinPairs(c("A", "B"), c("B", "A"))
    ),
    `two MZ groups` = list(
      c("A", "B", "C", "D"), rep(NA, 4L), rep(NA, 4L), c(1L, 1L, 1L, 1L),
      twinRelations = twinPairs(c("A", "C"), c("B", "D"))
    ),
    `twin table with no rows` = list(c("A", "B"), two, two, c(0L, 0L),
                                     twinRelations = twinPairs(character(0L),
                                                               character(0L),
                                                               character(0L))),
    `DZ twin not in the pedigree` = list(
      c("A", "B"), two, two, c(0L, 0L),
      twinRelations = twinPairs("A", "zz", "DZ twin")
    ),
    `generations all -1` = list(trioIds, trioSire, trioDam, c(-1L, -1L, -1L)),
    `generations 0 and -1` = list(trioIds, trioSire, trioDam, c(0L, 0L, -1L)),
    `generations 1 only` = list(c("A", "B"), two, two, c(1L, 1L)),
    `generations 0.5 and 2` = list(c("A", "B"), two, two, c(0.5, 2.0)),
    `numeric ids` = list(c(1.0, 2.0, 3.0), c(NA, NA, 1.0), c(NA, NA, 2.0),
                         c(0.0, 0.0, 1.0)),
    `named ids` = list(c(A = "A", B = "B"), two, two, c(0L, 0L)),
    `chrtype "a"` = list("A", NA, NA, 0L, chrtype = "a"),
    `chrtype "AUTO"` = list("A", NA, NA, 0L, chrtype = "AUTO"),
    `chrtype both values` = list(c("A", "B"), two, two, c(0L, 0L),
                                 chrtype = c("autosome", "x")),
    `autosome, a sex of another length` = list(c("A", "B"), two, two,
                                               c(0L, 0L), sex = "M"),
    `x, sex as a factor` = c(mfs, list(chrtype = "x",
                                       sex = factor(c("M", "F", "M")))),
    `x, sex "m" and "H"` = c(mfs, list(chrtype = "x",
                                       sex = c("m", "H", "M"))),
    `x, an unknown-sex founder, a later generation` = list(
      c("U", "F", "S"), none, c(NA, NA, "F"), c(0L, 0L, 1L),
      chrtype = "x", sex = c("U", "F", "M")
    ),
    `x, an unknown-sex founder, all generation 0` = list(
      c("U", "F"), two, two, c(0L, 0L), chrtype = "x", sex = c("U", "F")
    ),
    `x, an unknown-sex founder, all generation 0, sparse` = list(
      c("U", "F"), two, two, c(0L, 0L), sparse = TRUE, chrtype = "x",
      sex = c("U", "F")
    ),
    `x, males only, sparse` = list(c("A", "B"), two, two, c(0L, 0L),
                                   sparse = TRUE, chrtype = "x",
                                   sex = c("M", "M"))
  )
}

## The cases of the kinship set: every one gives a matrix, quietly.
kinshipCasesB <- function() {
  grid <- gridCasesB()
  p <- seededPedigree(12L, 1L)
  c(
    prefixed("grid", grid),
    prefixed("sparse", sparseCasesB(grid)),
    prefixed("checked", list(`a missing id` = pedArgs(
      list(id = replace(p$id, 2L, NA), sire = p$sire, dam = p$dam,
           gen = p$gen)
    ))),
    prefixed("kinship tests", kinshipTestCasesB()),
    prefixed("edge", edgeCasesB())
  )
}

## The cases whose matrix is too large to store: the example, whole and as
## the app trims it, and the colony of the memory gate.
kinshipDigestCasesB <- function() {
  whole <- exampleColonyB(trim = FALSE)
  trimmed <- exampleColonyB(trim = TRUE)
  perf <- new.env()
  # nolint next: undesirable_function_linter.
  sys.source(file.path("tools", "perf", "harness.R"), envir = perf)
  colony <- perf$synthetic10000(FALSE)$ped
  list(
    `grid: example (all 3,694)` = pedArgs(whole),
    `grid: example (app trim)` = pedArgs(trimmed),
    `grid: example (app trim), x` = pedArgs(trimmed, chrtype = "x",
                                            sex = trimmed$sex),
    `budget: synthetic colony (6,090)` = pedArgs(colony)
  )
}

## The inputs today's kinship() stops on, with the messages Mark kept (C12).
kinshipErrorCasesB <- function() {
  p <- seededPedigree(12L, 1L)
  two <- unknownIds(2L)
  list(
    `checked: a duplicated id` = list(c(p$id[1L], p$id[-12L]), p$sire, p$dam,
                                      p$gen),
    `checked: an unknown chrtype` = pedArgs(p, chrtype = "y"),
    `checked: x without a sex` = pedArgs(p, chrtype = "x"),
    `checked: x with a short sex` = pedArgs(p, chrtype = "x", sex = "M"),
    `checked: a twin not in the pedigree` = pedArgs(
      p, twinRelations = twinPairs("zz", p$id[2L])
    ),
    `edge: chrtype with a space` = list("A", NA, NA, 0L, chrtype = "x "),
    `edge: x with a long sex` = list(c("A", "B"), two, two, c(0L, 0L),
                                     chrtype = "x", sex = c("M", "F", "M")),
    `edge: a missing twin id` = list(c("A", "B"), two, two, c(0L, 0L),
                                     twinRelations = twinPairs(NA, "A")),
    `edge: a duplicated id before x without a sex` = list(
      c("A", "A"), two, two, c(0L, 0L), chrtype = "x"
    ),
    `edge: an unknown chrtype before a short sex` = list(
      c("A", "B"), two, two, c(0L, 0L), chrtype = "y", sex = "M"
    ),
    `edge: x without a sex before an absent twin` = list(
      c("A", "B"), two, two, c(0L, 0L), chrtype = "x",
      twinRelations = twinPairs("A", "zz")
    )
  )
}

## mzTwinGroups()'s cases: positions of declared pairs and their count.
mzCasesB <- function() {
  pairs <- function(first, second, n) {
    list(first = first, second = second, n = n)
  }
  list(
    `no pairs` = pairs(integer(0L), integer(0L), 3L),
    `no pairs, no positions` = pairs(integer(0L), integer(0L), 0L),
    `one pair` = pairs(1L, 2L, 2L),
    `one pair, more positions` = pairs(2L, 4L, 5L),
    `a chain` = pairs(c(1L, 2L), c(2L, 3L), 3L),
    `a chain given backwards` = pairs(c(3L, 2L), c(2L, 1L), 3L),
    `a chain out of order` = pairs(c(3L, 1L, 2L), c(4L, 2L, 3L), 5L),
    `a long descending chain` = pairs(c(5.0, 4.0, 3.0, 2.0),
                                      c(4.0, 3.0, 2.0, 1.0), 6.0),
    `two groups` = pairs(c(1L, 3L), c(2L, 4L), 4L),
    `a pair given twice` = pairs(c(1L, 2L), c(2L, 1L), 2L),
    `a position paired with itself` = pairs(1L, 1L, 2L),
    `two groups joined late` = pairs(c(4L, 1L, 2L), c(5L, 3L, 5L), 6L)
  )
}

## Batch B: today's two functions and their four case sets.
batchB <- function() {
  ns <- packageB()
  list(
    functions = list(
      kinship = ns$kinship,
      kinshipDigest = digestOf(ns$kinship),
      kinshipError = errorOf(ns$kinship),
      mzTwinGroups = ns$mzTwinGroups
    ),
    cases = list(
      kinship = kinshipCasesB(),
      kinshipDigest = kinshipDigestCasesB(),
      kinshipError = kinshipErrorCasesB(),
      mzTwinGroups = mzCasesB()
    )
  )
}

## ---- batch C: shrinkPedigree() ----
## The inputs: the fixtures of tests/testthat/test_shrinkPedigree.R, the help
## page's example and the vignette's two calls, small and seeded pedigrees of
## the package's data, and the edge cases measured in S1137
## (docs/planning/cleanroom-rewrite-plan.md Phase 9). Each case is a list of
## arguments. Every input passes Mark's ruling C15's checks, and no tie in them
## is between ids that byte order and the locale order differently (C16), so
## today's results are the results spec C requires.

## A pedigree data frame of id, sire and dam, with any further columns.
pedC <- function(id, sire, dam, ...) {
  data.frame(id = id, sire = sire, dam = dam, ..., stringsAsFactors = FALSE)
}

## shrinkPedigree()'s arguments.
shrinkArgs <- function(ped, genotyped, ...) {
  list(ped = ped, genotyped = genotyped, ...)
}

## Two founders and their two offspring, and one offspring.
familyC <- function() {
  pedC(c("F1", "F2", "C1", "C2"), c(NA, NA, "F1", "F1"), c(NA, NA, "F2", "F2"))
}
trioC <- function() pedC(c("F1", "F2", "C1"), c(NA, NA, "F1"), c(NA, NA, "F2"))

## The fixtures of test_shrinkPedigree.R that give a result.
shrinkTestCasesC <- function() {
  family <- familyC()
  couple <- pedC(c("P3", "P4", "C4", "G3", "C4a"), c(NA, NA, "P3", NA, "C4"),
                 c(NA, NA, "P4", NA, "G3"))
  remarried <- pedC(c("P3", "P4", "P5", "C1", "C2"),
                    c(NA, NA, NA, "P3", "P3"), c(NA, NA, NA, "P4", "P5"))
  stray <- pedC(c("F1", "F2", "C1", "X"), c(NA, NA, "F1", NA),
                c(NA, NA, "F2", NA))
  priority <- pedC(c("G1", "G2", "M1", "L1", "L2", "L3", "G3"),
                   c(NA, NA, "G1", "M1", "M1", "M1", NA),
                   c(NA, NA, "G2", "G3", "G3", "G3", NA))
  numberTie <- pedC(c("F1", "F2", "9", "10"), c(NA, NA, "F1", "F1"),
                    c(NA, NA, "F2", "F2"))
  cascade <- pedC(c("F1", "F2", "G", "M", "L"), c(NA, NA, NA, "F1", "M"),
                  c(NA, NA, NA, "F2", "G"))
  composite <- pedC(
    c("P1", "P2", "P3", "P4", "P5", "P6", "C1", "C2", "C3", "C4", "C4a",
      "G3", "M1", "L1", "L2", "L3"),
    c(NA, NA, NA, NA, NA, NA, "P1", "P1", "P1", "P3", "C4", NA, "P1", "M1",
      "M1", "M1"),
    c(NA, NA, NA, NA, NA, NA, "P2", "P2", "P2", "P4", "P6", NA, "P2", "G3",
      "G3", "G3")
  )
  list(
    `an ungenotyped leaf` = shrinkArgs(family, c(TRUE, TRUE, FALSE, TRUE),
                                       affected = c(NA, NA, TRUE, TRUE)),
    `a founder couple with one child` = shrinkArgs(
      couple, c(FALSE, FALSE, TRUE, TRUE, TRUE),
      affected = c(NA, NA, TRUE, NA, TRUE)
    ),
    `a sire with two mates` = shrinkArgs(
      remarried, c(FALSE, FALSE, FALSE, TRUE, TRUE),
      affected = c(NA, NA, NA, TRUE, TRUE)
    ),
    `a childless founder, genotyped` = shrinkArgs(
      stray, rep(TRUE, 4L), affected = c(NA, NA, TRUE, TRUE)
    ),
    `an uninformative offspring` = shrinkArgs(
      family, rep(TRUE, 4L), affected = c(NA, NA, FALSE, TRUE)
    ),
    `an uninformative offspring, affected unknown` = shrinkArgs(
      family, rep(TRUE, 4L), affected = c(NA, NA, NA, TRUE)
    ),
    `a parent not genotyped` = shrinkArgs(
      trioC(), c(TRUE, FALSE, TRUE), affected = c(NA, NA, FALSE)
    ),
    `one known parent` = shrinkArgs(
      pedC(c("F1", "C1"), c(NA, "F1"), c(NA, NA)), c(TRUE, TRUE),
      affected = c(NA, FALSE)
    ),
    `the third trim's order` = shrinkArgs(
      priority, c(TRUE, FALSE, TRUE, TRUE, TRUE, TRUE, FALSE),
      affected = c(NA, NA, TRUE, NA, FALSE, TRUE, NA), maxBits = 1.0
    ),
    `a tie between 9 and 10` = shrinkArgs(
      numberTie, c(TRUE, FALSE, TRUE, TRUE), affected = c(NA, NA, FALSE, FALSE),
      maxBits = 1.0
    ),
    `no affected given` = shrinkArgs(family, rep(TRUE, 4L)),
    `a cascade in the third trim` = shrinkArgs(
      cascade, rep(TRUE, 5L), affected = c(NA, NA, NA, TRUE, TRUE),
      maxBits = 0.0
    ),
    `every tier` = shrinkArgs(
      composite,
      c(TRUE, TRUE, FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE, TRUE,
        FALSE, TRUE, TRUE, TRUE, TRUE),
      affected = c(NA, NA, NA, NA, NA, NA, FALSE, NA, TRUE, TRUE, TRUE, NA,
                   TRUE, NA, FALSE, TRUE),
      maxBits = 1.0
    )
  )
}

## The help page's example, the vignette's two calls and the package's data.
shrinkDataCasesC <- function() {
  three <- c("id", "sire", "dam")
  example <- nprcgenekeepr::examplePedigree
  qc <- nprcgenekeepr::qcPed
  rhesus <- nprcgenekeepr::rhesusPedigree
  living <- is.na(qc$exit)
  seeded <- function(n, share) withr::with_seed(1L, stats::runif(n) < share)
  list(
    `the help page's example` = shrinkArgs(example[, three],
                                           rep(TRUE, nrow(example)),
                                           maxBits = 16L),
    `the vignette's qcPed, living animals genotyped` = shrinkArgs(
      qc[, three], living
    ),
    `the vignette's qcPed, maxBits 8` = shrinkArgs(qc[, three], living,
                                                   maxBits = 8L),
    `qcPed, every column, a third genotyped` = shrinkArgs(
      qc, seeded(nrow(qc), 0.3)
    ),
    `rhesusPedigree, a third genotyped, a tenth affected` = shrinkArgs(
      rhesus[, three], seeded(nrow(rhesus), 0.3),
      affected = withr::with_seed(2L, stats::runif(nrow(rhesus)) < 0.1)
    ),
    `smallPed, every column, all genotyped` = shrinkArgs(
      nprcgenekeepr::smallPed, rep(TRUE, nrow(nprcgenekeepr::smallPed))
    ),
    `lacy1989Ped, all genotyped, maxBits 0` = shrinkArgs(
      nprcgenekeepr::lacy1989Ped, rep(TRUE, 7L), maxBits = 0L
    )
  )
}

## Edge cases measured in S1137, each showing one rule of SPEC.md.
shrinkEdgeCasesC <- function() {
  family <- familyC()
  trio <- trioC()
  named <- family
  rownames(named) <- c("w", "x", "y", "z")
  chain <- pedC(c("S1", "D1", "S2", "D2", "C1", "C2", "G"),
                c(NA, NA, NA, NA, "S2", "S1", "C2"),
                c(NA, NA, NA, NA, "D2", "D1", "C1"))
  textAffected <- pedC(c("F1", "F2", "C1", "C2"), c(NA, NA, "F1", "F1"),
                       c(NA, NA, "F2", "F2"),
                       affected = c(NA, NA, "TRUE", "FALSE"),
                       sex = factor(c("M", "F", "M", "F")))
  capitals <- pedC(c("F1", "F2", "B", "A"), c(NA, NA, "F1", "F1"),
                   c(NA, NA, "F2", "F2"))
  list(
    `own sire` = shrinkArgs(pedC(c("F2", "C1"), c(NA, "C1"), c(NA, "F2")),
                            c(TRUE, TRUE)),
    `a cycle` = shrinkArgs(pedC(c("A", "B"), c("B", "A"), c(NA, NA)),
                           c(FALSE, FALSE)),
    `a cycle, genotyped` = shrinkArgs(
      pedC(c("A", "B", "C"), c("B", "A", "A"), c(NA, NA, NA)),
      rep(TRUE, 3L), maxBits = 0L
    ),
    `a removed sire still named by a child` = shrinkArgs(
      pedC(c("S", "D", "C1", "C2"), c(NA, NA, "S", "S"), c(NA, NA, "D", NA)),
      c(FALSE, FALSE, TRUE, TRUE), affected = c(NA, NA, TRUE, TRUE)
    ),
    `couples in a chain` = shrinkArgs(chain, c(rep(FALSE, 6L), TRUE),
                                      affected = rep(TRUE, 7L)),
    `two couples` = shrinkArgs(chain, c(rep(FALSE, 4L), rep(TRUE, 3L)),
                               affected = rep(TRUE, 7L)),
    `a couple whose one child is a genotyped leaf` = shrinkArgs(
      pedC(c("S", "D", "C1"), c(NA, NA, "S"), c(NA, NA, "D")),
      c(FALSE, FALSE, TRUE), affected = c(NA, NA, TRUE)
    ),
    `numeric ids` = shrinkArgs(
      data.frame(id = c(100000.0, 2.0, 3.0), sire = c(NA, NA, 100000.0),
                 dam = c(NA, NA, 2.0)),
      c(TRUE, TRUE, FALSE), affected = c(NA, NA, NA)
    ),
    `factor ids` = shrinkArgs(
      data.frame(id = factor(c("F1", "F2", "C1")),
                 sire = factor(c(NA, NA, "F1")), dam = factor(c(NA, NA, "F2"))),
      c(TRUE, TRUE, FALSE)
    ),
    `genotyped as 0 and 1` = shrinkArgs(trio, c(1.0, 0.0, 1.0)),
    `genotyped as text` = shrinkArgs(trio, c("TRUE", "FALSE", "TRUE")),
    `genotyped as a factor` = shrinkArgs(trio,
                                         factor(c("TRUE", "FALSE", "TRUE"))),
    `genotyped as a list` = shrinkArgs(trio, list(TRUE, FALSE, TRUE)),
    `genotyped with names, read by position` = shrinkArgs(
      family, c(C2 = TRUE, C1 = FALSE, F2 = TRUE, F1 = TRUE),
      affected = c(NA, NA, TRUE, TRUE)
    ),
    `the affected column` = shrinkArgs(
      cbind(trio, affected = c(NA, NA, TRUE)), rep(TRUE, 3L)
    ),
    `the affected argument over the column` = shrinkArgs(
      cbind(trio, affected = c(NA, NA, TRUE)), rep(TRUE, 3L),
      affected = rep(FALSE, 3L)
    ),
    `affected as other text` = shrinkArgs(trio, rep(TRUE, 3L),
                                          affected = c("a", "b", "c")),
    `affected as numbers` = shrinkArgs(trio, rep(TRUE, 3L),
                                       affected = c(0.0, 0.0, 2.0)),
    `an affected column of text, a factor column` = shrinkArgs(
      textAffected, rep(TRUE, 4L)
    ),
    `maxBits Inf` = shrinkArgs(trio, rep(TRUE, 3L),
                               affected = rep(TRUE, 3L), maxBits = Inf),
    `maxBits -Inf` = shrinkArgs(trio, rep(TRUE, 3L),
                                affected = rep(TRUE, 3L), maxBits = -Inf),
    `maxBits 1.5` = shrinkArgs(family, c(TRUE, FALSE, TRUE, TRUE),
                               affected = c(NA, NA, FALSE, FALSE),
                               maxBits = 1.5),
    `no rows` = shrinkArgs(trio[0L, ], logical(0L)),
    `text row names` = shrinkArgs(named, c(TRUE, TRUE, FALSE, TRUE),
                                  affected = c(NA, NA, TRUE, TRUE)),
    `a tie between capitals` = shrinkArgs(capitals, c(TRUE, FALSE, TRUE, TRUE),
                                          affected = c(NA, NA, FALSE, FALSE),
                                          maxBits = 1.0)
  )
}

## The cases of the shrinkPedigree set: every one gives a result, quietly.
shrinkCasesC <- function() {
  c(
    prefixed("tests", shrinkTestCasesC()),
    prefixed("data", shrinkDataCasesC()),
    prefixed("edge", shrinkEdgeCasesC())
  )
}

## The inputs today's shrinkPedigree() stops on with its own four messages,
## which C15 keeps.
shrinkErrorCasesC <- function() {
  trio <- trioC()
  list(
    `checked: no sire or dam column` = shrinkArgs(data.frame(id = "A"), TRUE),
    `checked: no id column` = shrinkArgs(data.frame(sire = NA, dam = NA), TRUE),
    `checked: a matrix` = shrinkArgs(as.matrix(trio), rep(TRUE, 3L)),
    `checked: no pedigree` = shrinkArgs(NULL, logical(0L)),
    `checked: genotyped short` = shrinkArgs(trio, TRUE),
    `checked: genotyped NULL` = shrinkArgs(trio, NULL),
    `checked: genotyped missing` = shrinkArgs(trio, c(TRUE, NA, TRUE)),
    `checked: genotyped as words` = shrinkArgs(trio, c("yes", "no", "yes")),
    `checked: affected short` = shrinkArgs(trio, rep(TRUE, 3L),
                                           affected = TRUE),
    `checked: affected long` = shrinkArgs(trio, rep(TRUE, 3L),
                                          affected = rep(TRUE, 4L)),
    `order: no sire column before genotyped short` = shrinkArgs(
      data.frame(id = "A", dam = NA), c(TRUE, TRUE)
    ),
    `order: genotyped short before missing` = shrinkArgs(trio, c(TRUE, NA)),
    `order: genotyped missing before affected short` = shrinkArgs(
      trio, c(TRUE, NA, TRUE), affected = TRUE
    )
  )
}

## ---- spec D: .solveJointQP(), in batch C (Mark's ruling C14) ----
## The inputs: every .solveJointQP() call the diagrams of
## tests/testthat/test_diagramSolverEquivalence.R's grid make, the call of the
## example as the app trims it (the input of the diagram's time gate, read
## through tools/perf/harness.R), the fixtures of
## tests/testthat/test_solveJointQP.R with their weight settings, and the two
## shapes Mark's ruling C20 keeps (one node; every node in its own row), plus
## other weights and spacing. Each case is a list of named arguments. The
## builders are copied from those two test files, so that the inputs stay as
## they were made when the tests change at plan Phase 14.

## A seeded pedigree of n animals in birth order for the diagram, with pinned
## random-number kinds (test_diagramSolverEquivalence.R's seededDiagramPed()).
seededDiagramPedD <- function(n, seed) {
  withr::with_seed(seed, .rng_kind = "Mersenne-Twister",
                   .rng_normal_kind = "Inversion",
                   .rng_sample_kind = "Rejection", code = {
    founders <- max(2L, n %/% 5L)
    id <- sprintf("A%03d", seq_len(n))
    sex <- rep_len(c("M", "F"), n)
    sex[sample.int(n, max(1L, n %/% 20L))] <- "U"
    sex[1L:2L] <- c("M", "F")
    sire <- rep(NA_character_, n)
    dam <- rep(NA_character_, n)
    for (i in seq.int(founders + 1L, n)) {
      males <- which(sex[seq_len(i - 1L)] == "M")
      females <- which(sex[seq_len(i - 1L)] == "F")
      if (stats::runif(1L) >= 0.1) {
        sire[i] <- id[males[sample.int(length(males), 1L)]]
      }
      if (stats::runif(1L) >= 0.1) {
        dam[i] <- id[females[sample.int(length(females), 1L)]]
      }
    }
    ped <- data.frame(id = id, sire = sire, dam = dam, sex = sex,
                      stringsAsFactors = FALSE)
    ped$gen <- nprcgenekeepr::findGeneration(ped$id, ped$sire, ped$dam)
    ped
  })
}

## A child whose sire and dam both have no row: its mating has no anchor
## (issue #154), in both test files.
orphanUnitPedD <- function() {
  data.frame(id = "CHILD", sire = "DANGLING_SIRE", dam = "DANGLING_DAM",
             sex = "F", gen = 0L, stringsAsFactors = FALSE)
}

## The pedigrees of the grid (test_diagramSolverEquivalence.R's
## diagramGridPeds()).
diagramGridPedsD <- function() {
  lacy <- nprcgenekeepr::lacy1989Ped
  lacy$sex <- "U"
  lacy$sex[lacy$id %in% lacy$dam] <- "F"
  lacy$sex[lacy$id %in% lacy$sire] <- "M"
  peds <- list(
    `lacy1989Ped, sexes added` = lacy,
    qcPed = nprcgenekeepr::qcPed,
    pedWithGenotype = nprcgenekeepr::pedWithGenotype,
    `the rhesus fixture` = utils::read.csv(
      system.file("extdata", "examples", "obfuscated_rhesus_mhc_ped.csv",
                  package = "nprcgenekeepr"),
      stringsAsFactors = FALSE
    ),
    `an orphan mating unit` = orphanUnitPedD()
  )
  for (seed in c(1L, 7L, 2026L)) {
    peds[[sprintf("seeded, 40 animals, seed %d", seed)]] <-
      seededDiagramPedD(40L, seed)
  }
  peds[["seeded, 12 animals, seed 1"]] <- seededDiagramPedD(12L, 1L)
  peds[["seeded, 150 animals, seed 7"]] <- seededDiagramPedD(150L, 7L)
  peds
}

## The .solveJointQP() calls makePedigreeMatingLayout() makes for ped, each a
## list of named arguments, named "call <i>"; today's function answers each.
diagramSolverCallsD <- function(ped) {
  ns <- asNamespace("nprcgenekeepr")
  today <- ns$.solveJointQP
  store <- new.env()
  store$calls <- list()
  answer <- function(provisionalPos, matingUnits, duplicates, childEdges,
                     ...) {
    args <- list(provisionalPos = provisionalPos, matingUnits = matingUnits,
                 duplicates = duplicates, childEdges = childEdges, ...)
    store$calls[[length(store$calls) + 1L]] <- args
    do.call(today, args)
  }
  testthat::with_mocked_bindings(
    suppressMessages(suppressWarnings(
      ns$makePedigreeMatingLayout(ped, edgeStyle = "direct")
    )),
    .solveJointQP = answer, .package = "nprcgenekeepr"
  )
  stats::setNames(store$calls, sprintf("call %d", seq_along(store$calls)))
}

## The grid's calls, named "<pedigree>, call <i>" as the equivalence test
## names them.
gridCasesD <- function() {
  peds <- diagramGridPedsD()
  cases <- lapply(names(peds), function(name) {
    calls <- diagramSolverCallsD(peds[[name]])
    stats::setNames(calls, paste0(name, ", ", names(calls)))
  })
  do.call(c, cases)
}

## The example as the app trims it (708 animals), read as the diagram's time
## gate reads it.
exampleCasesD <- function() {
  harness <- new.env(parent = asNamespace("nprcgenekeepr"))
  sys.source(file.path("tools", "perf", "harness.R"), envir = harness)
  calls <- diagramSolverCallsD(harness$exampleTrim(FALSE)$ped)
  stats::setNames(calls, paste0("the app's trimmed example, ", names(calls)))
}

## A fixture pedigree with its generations (test_solveJointQP.R's builders).
pedD <- function(id, sire, dam, sex) {
  ped <- data.frame(id = id, sire = sire, dam = dam, sex = sex,
                    stringsAsFactors = FALSE)
  ped$gen <- nprcgenekeepr::findGeneration(ped$id, ped$sire, ped$dam)
  ped
}

## The solver's arguments for a fixture pedigree, as test_solveJointQP.R
## builds them: the forest, and the layout's positions as provisionalPos.
fixtureArgsD <- function(ped, ...) {
  ns <- asNamespace("nprcgenekeepr")
  forest <- ns$.buildMatingUnitForest(ped)
  list(provisionalPos = ns$.positionMatingUnitForest(ped, forest),
       matingUnits = forest$matingUnits, duplicates = forest$duplicates,
       childEdges = forest$childEdges, ...)
}

## test_solveJointQP.R's fixture pedigrees, by the names its tests use.
fixturePedsD <- function() {
  trackBFull <- pedD(
    c("P1", "P2", "P3", "P4", "P5", "P6", "C1", "C2", "C3", "C4", "C4a", "G3",
      "M1", "L1", "L2", "L3"),
    c(NA, NA, NA, NA, NA, NA, "P1", "P1", "P1", "P3", "C4", NA, "P1", "M1",
      "M1", "M1"),
    c(NA, NA, NA, NA, NA, NA, "P2", "P2", "P2", "P4", "P6", NA, "P2", "G3",
      "G3", "G3"),
    c("M", "F", "M", "F", "F", "F", "F", "M", "F", "M", "F", "F", "M", "F",
      "M", "M")
  )
  genotyped <- c(P1 = TRUE, P2 = TRUE, P3 = FALSE, P4 = FALSE, P5 = TRUE,
                 P6 = TRUE, C1 = TRUE, C2 = FALSE, C3 = TRUE, C4 = TRUE,
                 C4a = TRUE, G3 = FALSE, M1 = TRUE, L1 = TRUE, L2 = TRUE,
                 L3 = TRUE)[trackBFull$id]
  affected <- c(P1 = NA, P2 = NA, P3 = NA, P4 = NA, P5 = NA, P6 = NA,
                C1 = FALSE, C2 = NA, C3 = TRUE, C4 = TRUE, C4a = TRUE,
                G3 = NA, M1 = TRUE, L1 = NA, L2 = FALSE,
                L3 = TRUE)[trackBFull$id]
  trackBShrunk <- nprcgenekeepr::shrinkPedigree(
    trackBFull, genotyped, affected = affected, maxBits = 1L
  )$ped
  trackBShrunk$gen <- nprcgenekeepr::findGeneration(
    trackBShrunk$id, trackBShrunk$sire, trackBShrunk$dam
  )
  list(
    trackBFull = trackBFull,
    trackBShrunk = trackBShrunk,
    trackC = data.frame(
      id = c("F1", "F2", "F3", "A", "B", "C"),
      sire = c(NA, NA, NA, "F1", "F1", "A"),
      dam = c(NA, NA, NA, "F2", "F3", "B"),
      sex = c("M", "F", "F", "M", "F", "M"),
      gen = c(0L, 0L, 0L, 1L, 1L, 2L), stringsAsFactors = FALSE
    ),
    d1 = pedD(
      c("F1", "M1", "A1", "S1", "K1", "K2", "K3", "K4", "F2", "M2", "B1"),
      c(NA, NA, "F1", NA, "S1", "S1", "S1", "S1", NA, NA, "F2"),
      c(NA, NA, "M1", NA, "A1", "A1", "A1", "A1", NA, NA, "M2"),
      c("M", "F", "F", "M", "M", "F", "M", "F", "M", "F", "M")
    ),
    d2 = pedD(
      c("A1", "A2", "A3", "B1", "B2", "B3", "C1", "C2", "C3"),
      c(NA, NA, "A1", NA, NA, "B1", NA, NA, "C1"),
      c(NA, NA, "A2", NA, NA, "B2", NA, NA, "C2"),
      c("M", "F", "F", "M", "F", "M", "M", "F", "F")
    ),
    d3 = pedD(
      c("A1", "A2", "A3", "B1", "B2", "B3", "B4", "B5"),
      c(NA, NA, "A1", NA, NA, "B1", "B3", NA),
      c(NA, NA, "A2", NA, NA, "B2", "B5", NA),
      c("M", "F", "F", "M", "F", "M", "F", "F")
    ),
    orphanUnit = orphanUnitPedD(),
    danglingNonAnchor = data.frame(
      id = c("REAL_SIRE", "CHILD"), sire = c(NA, "REAL_SIRE"),
      dam = c(NA, "DANGLING_DAM"), sex = c("M", "F"), gen = c(0L, 1L),
      stringsAsFactors = FALSE
    ),
    danglingDuplicateRealId = data.frame(
      id = c("SIRE1", "SIRE2", "CHILD1", "CHILD2"),
      sire = c(NA, NA, "SIRE1", "SIRE2"),
      dam = c(NA, NA, "DANGLING_DAM", "DANGLING_DAM"),
      sex = c("M", "M", "F", "M"), gen = c(0L, 0L, 1L, 1L),
      stringsAsFactors = FALSE
    ),
    spouseDupMarryIn = pedD(
      c("G1", "G2", "M", "A1", "A2", "A", "C"),
      c(NA, NA, "G1", NA, NA, "A1", "A"),
      c(NA, NA, "G2", NA, NA, "A2", "M"),
      c("M", "F", "F", "M", "F", "M", "F")
    ),
    polygamyWideB1 = pedD(
      c("F", "D1a", "D1b", "D2a", "D2b", "W1", "W2", "K1a", "K1b", "K1c",
        "K2a", "K2b", "K2c"),
      c(NA, NA, NA, NA, NA, "D1a", "D2a", "F", "F", "F", "F", "F", "F"),
      c(NA, NA, NA, NA, NA, "D1b", "D2b", "W1", "W1", "W1", "W2", "W2",
        "W2"),
      c("M", "M", "F", "M", "F", "F", "F", "M", "F", "M", "F", "M", "F")
    )
  )
}

## The legacy shape test_solveJointQP.R hand-builds: a duplicate whose
## realId is a dangling parent with no node of its own, its node placed one
## unit right of the second mating unit's.
legacyDuplicateArgsD <- function(ped) {
  args <- fixtureArgsD(ped)
  unit <- args$matingUnits$id[2L]
  args$duplicates <- data.frame(id = "__dup_DANGLING_DAM_1",
                                realId = "DANGLING_DAM", matingUnitId = unit,
                                stringsAsFactors = FALSE)
  node <- args$provisionalPos[args$provisionalPos$id == unit, , drop = FALSE]
  node$id <- args$duplicates$id
  node$x <- node$x + 1.0
  args$provisionalPos <- rbind(args$provisionalPos, node)
  args
}

## test_solveJointQP.R's fixtures with the settings its tests use.
fixtureCasesD <- function() {
  peds <- fixturePedsD()
  plain <- c("trackBFull", "trackBShrunk", "trackC", "d1", "d2", "d3",
             "orphanUnit", "danglingNonAnchor")
  cases <- stats::setNames(lapply(plain, function(name) {
    fixtureArgsD(peds[[name]])
  }), plain)
  cases[["danglingDuplicateRealId, a legacy duplicate"]] <-
    legacyDuplicateArgsD(peds$danglingDuplicateRealId)
  for (name in c("spouseDupMarryIn", "polygamyWideB1")) {
    for (w in c(1.0, 0.0)) {
      cases[[sprintf("%s, wDup %s", name, format(w))]] <-
        fixtureArgsD(peds[[name]], wDup = w)
    }
  }
  for (name in c("trackC", "trackBFull")) {
    for (w in c(0.01, 0.1, 1.0, 2.0, 10.0, 100.0)) {
      cases[[sprintf("%s, wUnion and wDup %s", name, format(w))]] <-
        fixtureArgsD(peds[[name]], wUnion = w, wDup = w)
    }
  }
  cases
}

## The shapes C20 keeps, built on the 87-node grid call the equivalence
## test's unusual inputs start from, and other weights and spacing.
edgeCasesD <- function(grid) {
  base <- grid[["seeded, 40 animals, seed 7, call 1"]]
  oneNode <- base
  oneNode$provisionalPos <- base$provisionalPos[1L, , drop = FALSE]
  for (frame in c("matingUnits", "duplicates", "childEdges")) {
    oneNode[[frame]] <- base[[frame]][0L, , drop = FALSE]
  }
  ownRows <- base
  ownRows$provisionalPos$gen <- seq_len(nrow(base$provisionalPos))
  list(
    `one node` = oneNode,
    `every node in its own row` = ownRows,
    `other weights and spacing` = fixtureArgsD(
      fixturePedsD()$polygamyWideB1, wSpouse = 5.0, alignChild = 0.5,
      wUnion = 0.5, wDup = 3.0, minSep = 2.0
    )
  )
}

## The cases of the solveJointQP set: every one gives a result, quietly.
solveJointQPCasesD <- function() {
  grid <- gridCasesD()
  c(
    prefixed("grid", grid),
    prefixed("example", exampleCasesD()),
    prefixed("tests", fixtureCasesD()),
    prefixed("edge", edgeCasesD(grid))
  )
}

## Batch C: today's two functions and their three case sets.
batchC <- function() {
  ns <- asNamespace("nprcgenekeepr")
  list(
    functions = list(
      shrinkPedigree = ns$shrinkPedigree,
      shrinkPedigreeError = errorOf(ns$shrinkPedigree),
      solveJointQP = ns$.solveJointQP
    ),
    cases = list(
      shrinkPedigree = shrinkCasesC(),
      shrinkPedigreeError = shrinkErrorCasesC(),
      solveJointQP = solveJointQPCasesD()
    )
  )
}

## Each batch's cases: a function returning list(functions, cases), both
## named by the case-set name.
acceptanceCases <- list(A = batchA, B = batchB, C = batchC)

if (sys.nframe() == 0L) {
  # nolint next: undesirable_function_linter.
  source(file.path("tools", "cleanroom", "exportBatch.R"))
  # nolint next: undesirable_function_linter.
  source(file.path("cleanroom", "spec", "common", "helpers", "valuesDigest.R"))
  # nolint next: object_usage_linter. exportBatch.R is sourced above.
  parsed <- parseScriptArgs(
    commandArgs(trailingOnly = TRUE),
    valued = "--spec-dir"
  )
  if (is.null(parsed)) {
    message("usage: makeAcceptanceData.R <batch> [--spec-dir <dir>]")
    quit(status = 2L)
  }
  batch <- parsed$positional
  # nolint next: object_usage_linter. exportBatch.R is sourced above.
  runOrExit(function() {
    makeSet <- acceptanceCases[[batch]]
    if (is.null(makeSet)) {
      stop(sprintf("no acceptance cases for batch %s", batch), call. = FALSE)
    }
    changed <- uncommittedCode(".")
    if (length(changed)) {
      stop(sprintf(
        "R/ has uncommitted changes (%s): commit them first",
        toString(changed)
      ), call. = FALSE)
    }
    pkgload::load_all(".", quiet = TRUE)
    set <- makeSet()
    specDir <- parsed[["spec-dir"]] %||% file.path("cleanroom", "spec", batch)
    written <- makeAcceptanceData(specDir, set$functions, set$cases)
    commit <- system2("git", c("rev-parse", "HEAD"), stdout = TRUE)
    cat(sprintf("today's code: commit %s\n", commit))
    writeLines(written)
  })
}

# nolint end
