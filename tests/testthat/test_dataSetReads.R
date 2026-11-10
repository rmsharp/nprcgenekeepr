## Package code must read a bundled data set as nprcgenekeepr::<name>. A bare
## name is found only while the package is attached (library()), so a script
## that calls nprcgenekeepr::qcStudbook() without library() stopped with
## "object 'speciesGestation' not found" (found S1141, fixed S1142).

pkgRoot <- testthat::test_path("..", "..")

## Every bundled data-set name that `path` uses as a bare symbol: not after
## ::, :::, $ or @, and not assigned, looped over or an argument in the same
## top-level expression (a local variable that shares a data set's name).
bareDataReads <- function(path, dataNames) {
  pd <- utils::getParseData(parse(path, keep.source = TRUE))
  if (is.null(pd) || nrow(pd) == 0L) {
    return(character())
  }
  parentOf <- integer(max(pd$id))
  parentOf[pd$id] <- pd$parent
  topOf <- function(id) {
    while (parentOf[id] > 0L) id <- parentOf[id]
    id
  }
  term <- pd[pd$terminal, ]
  term <- term[order(term$line1, term$col1), ]
  n <- nrow(term)
  before <- c("", term$token[-n])
  after <- c(term$token[-1L], "")
  twoBefore <- c("", before[-n])
  keep <- term$text %in% dataNames &
    term$token %in% c("SYMBOL", "SYMBOL_FORMALS")
  term <- term[keep, ]
  before <- before[keep]
  after <- after[keep]
  twoBefore <- twoBefore[keep]
  top <- vapply(term$id, topOf, integer(1L))
  qualified <- before %in% c("NS_GET", "NS_GET_INT", "'$'", "'@'")
  defines <- term$token == "SYMBOL_FORMALS" | before == "RIGHT_ASSIGN" |
    twoBefore == "FOR" |
    (!qualified & after %in% c("LEFT_ASSIGN", "EQ_ASSIGN"))
  key <- paste(top, term$text)
  read <- term$token == "SYMBOL" & !qualified & !key %in% key[defines]
  sprintf("%s:%d %s", basename(path), term$line1[read], term$text[read])
}

test_that("bareDataReads() finds bare reads, not qualified reads or locals", {
  path <- withr::local_tempfile(fileext = ".R")
  writeLines(c(
    "bare <- function() {",
    "  tbl <- pedOne",
    "  tbl",
    "}",
    "qualified <- function() nprcgenekeepr::pedOne",
    "internal <- function() nprcgenekeepr:::pedOne",
    "field <- function(x) x$pedOne",
    "slot <- function(x) x@pedOne",
    "local <- function() {",
    "  pedOne <- data.frame(id = 1)",
    "  pedOne$id",
    "}",
    "rightward <- function() {",
    "  1 -> pedOne",
    "  pedOne",
    "}",
    "argument <- function(pedOne) pedOne",
    "loop <- function(v) for (pedOne in v) print(pedOne)",
    "named <- function() list(pedOne = 1, qcPed = \"qcPed\")",
    "fieldSet <- function(x) {",
    "  x$qcPed <- 1",
    "  qcPed",
    "}",
    "late <- function(x = qcPed) x"
  ), path)
  expect_identical(
    bareDataReads(path, c("pedOne", "qcPed")),
    paste0(basename(path), c(":2 pedOne", ":22 qcPed", ":24 qcPed"))
  )
})

test_that("bareDataReads() finds nothing in an empty or data-free file", {
  empty <- withr::local_tempfile(fileext = ".R")
  writeLines(character(), empty)
  expect_identical(bareDataReads(empty, "pedOne"), character())
  plain <- withr::local_tempfile(fileext = ".R")
  writeLines("f <- function(x) x + 1", plain)
  expect_identical(bareDataReads(plain, "pedOne"), character())
})

test_that("no function in R/ reads a bundled data set by its bare name", {
  rDir <- file.path(pkgRoot, "R")
  skip_if_not(rSourceAvailable(rDir), "R/ not available (installed package)")
  dataNames <- sub("\\.[^.]+$", "", list.files(file.path(pkgRoot, "data")))
  expect_true("speciesGestation" %in% dataNames)
  files <- list.files(rDir, pattern = "\\.[Rr]$", full.names = TRUE)
  found <- unlist(lapply(files, bareDataReads, dataNames = dataNames))
  expect_identical(as.character(found), character(),
    info = paste(found, collapse = "\n")
  )
})

## The behavior a script sees: a fresh R that loads the installed package
## without attaching it. Under pkgload::load_all() the fresh R would load some
## other installed copy, so R CMD check and CI's R-CMD-check run this block.
test_that("species-table functions work with the package only loaded", {
  skip_on_covr()
  skip_if(exists(".__DEVTOOLS__", envir = asNamespace("nprcgenekeepr"),
                 inherits = FALSE),
          "loaded by pkgload::load_all(); a fresh R loads another copy")
  script <- withr::local_tempfile(fileext = ".R")
  writeLines(c(
    "invisible(loadNamespace(\"nprcgenekeepr\"))",
    "writeLines(paste(\"attached\", \"package:nprcgenekeepr\" %in% search()))",
    "ped <- nprcgenekeepr::rhesusPedigree",
    "ped$fromCenter <- TRUE",
    "sg <- nprcgenekeepr::speciesGestation",
    "calls <- list(",
    "  qcStudbook = quote(nprcgenekeepr::qcStudbook(",
    "    nprcgenekeepr::examplePedigree)),",
    "  checkParentAge = quote(nprcgenekeepr::checkParentAge(",
    "    nprcgenekeepr::qcPed)),",
    "  getPotentialParents = quote(nprcgenekeepr::getPotentialParents(ped)),",
    "  getSpeciesGestation = quote(stopifnot(identical(",
    "    nprcgenekeepr::getSpeciesGestation(\"CYNOMOLGUS\"), 170L))),",
    "  getSpeciesMinBreedingAge = quote(stopifnot(identical(",
    "    nprcgenekeepr::getSpeciesMinBreedingAge(\"CYNOMOLGUS\", \"M\"), 4))),",
    "  mergeSpeciesOverrides = quote(stopifnot(identical(",
    "    nprcgenekeepr:::mergeSpeciesOverrides(sg[0L, ]), sg)))",
    ")",
    "for (nm in names(calls)) {",
    "  res <- tryCatch({",
    "    eval(calls[[nm]])",
    "    \"OK\"",
    "  }, error = function(e) conditionMessage(e))",
    "  writeLines(paste(nm, res))",
    "}"
  ), script)
  withr::local_envvar(R_LIBS = paste(.libPaths(),
                                     collapse = .Platform$path.sep))
  out <- system2(file.path(R.home("bin"), "Rscript"),
                 c("--vanilla", shQuote(script)), stdout = TRUE,
                 stderr = FALSE)
  expect_identical(out, c(
    "attached FALSE",
    "qcStudbook OK",
    "checkParentAge OK",
    "getPotentialParents OK",
    "getSpeciesGestation OK",
    "getSpeciesMinBreedingAge OK",
    "mergeSpeciesOverrides OK"
  ), info = paste(out, collapse = " | "))
})
