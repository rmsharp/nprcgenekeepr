## Tests for the Phase 2 drawing captures (docs/planning/standalone-pedigree-
## package-plan.md, Phase 2): each package draws a pedigree into a picture
## and hands back what it drew, as the `symbols` and `segments` tables that
## drawnParentLinks() reads (tests/test_drawingTrace.R). These test the
## capture, not whether a package draws the right parents: that is measured,
## by runDrawing.R. They need the comparators (CMP_LIB, filled by
## installComparators.R) and skip without them; nprcgenekeepr's also needs
## Chrome. Run from the project root:
##   CMP_LIB=<scratch>/rlib Rscript -e 'testthat::test_file(
##     "tools/pedigreeComparison/tests/test_drawingCapture.R")'

library(testthat) # nolint: undesirable_function_linter.

sourceComparisonScript("comparisonFormats.R")
sourceComparisonScript("drawingTrace.R")
sourceComparisonScript("drawingCapture.R")
sourceComparisonScript("timingHarness.R")

projectRoot <- normalizePath(file.path("..", "..", ".."))
cmpReady <- function() {
  lib <- Sys.getenv("CMP_LIB")
  nzchar(lib) && dir.exists(lib)
}
chromeReady <- function() {
  !is.null(tryCatch(chromote::find_chrome(), error = function(e) NULL))
}
if (cmpReady()) {
  ## The comparators after renv's library, then R's own, as in
  ## setupComparison.R; nprcgenekeepr from this repository.
  useTimingLibraries(npgLib = character()) # nolint: object_usage_linter.
  suppressMessages(pkgload::load_all(projectRoot, quiet = TRUE))
}

## smallPed with a placeholder dam for A, the one animal with one known
## parent, so that every package accepts it.
small <- function() {
  completeParentage( # nolint: object_usage_linter.
    readComparisonPedigree( # nolint: object_usage_linter.
      file.path("..", "data", "smallPed.csv")
    )
  )
}
isPng <- function(file) {
  signature <- as.raw(c(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a))
  file.exists(file) && identical(readBin(file, "raw", 8L), signature)
}
## One capture function per package, by name, so that a test that fails
## names the package.
captures <- c(
  kinship2 = "drawKinship2", Pedixplorer = "drawPedixplorer",
  ggpedigree = "drawGgpedigree", nprcgenekeepr = "drawNprcgenekeepr"
)
skipUnlessReady <- function(package) {
  skip_if_not(cmpReady(), "CMP_LIB not set")
  if (identical(package, "nprcgenekeepr")) {
    skip_if_not(chromeReady(), "no Chrome")
  }
}
capture <- function(package, ped, twins = NULL) {
  file <- tempfile(fileext = ".png")
  d <- match.fun(captures[[package]])(ped, file, twins = twins)
  d$file <- file
  d
}

for (package in names(captures)) {
  test_that(paste(package, "hands back its symbols and lines as tables"), {
    skipUnlessReady(package)
    d <- capture(package, small())
    expect_named(d$symbols, c("id", "x", "y", "w", "h"))
    expect_named(d$segments, c("x0", "y0", "x1", "y1", "dashed"))
    expect_type(d$symbols$id, "character")
    expect_type(d$segments$dashed, "logical")
    expect_gt(nrow(d$segments), 0L)
    expect_true(all(is.finite(unlist(d$symbols[c("x", "y", "w", "h")]))))
    expect_true(all(is.finite(unlist(d$segments[c("x0", "y0", "x1", "y1")]))))
  })

  test_that(paste(package, "draws every animal of smallPed"), {
    skipUnlessReady(package)
    p <- small()
    d <- capture(package, p)
    expect_setequal(unique(d$symbols$id), p$id)
  })

  ## Lines and symbols in one frame, y growing toward later generations: a
  ## line rises from every animal that has parents. Whether it reaches the
  ## right parents is what runDrawing.R measures.
  test_that(paste(package, "draws a line up from every animal with parents"), {
    skipUnlessReady(package)
    p <- small()
    d <- capture(package, p)
    links <- drawnParentLinks(d$symbols, d$segments)
    expect_setequal(unique(links$child), p$id[!is.na(p$sire)])
  })

  test_that(paste(package, "writes the drawing as a PNG picture"), {
    skipUnlessReady(package)
    d <- capture(package, small())
    expect_true(isPng(d$file))
  })

  test_that(paste(package, "draws the feature pedigree, twins and all"), {
    skipUnlessReady(package)
    feat <- featurePedigree() # nolint: object_usage_linter.
    d <- capture(package, feat$ped, twins = feat$twins)
    expect_setequal(unique(d$symbols$id), feat$ped$id)
    expect_true(isPng(d$file))
  })
}

## samplePed's animal 113 has no parents, mates or offspring; ggpedigree
## gave it an NA position (S1124), which emptied every line it drew.
for (package in names(captures)) {
  test_that(paste(package, "hands back only the animals it placed"), {
    skipUnlessReady(package)
    p <- completeParentage( # nolint: object_usage_linter.
      readComparisonPedigree( # nolint: object_usage_linter.
        file.path("..", "data", "samplePed.csv")
      )
    )
    d <- capture(package, p)
    expect_true(all(is.finite(d$symbols$x) & is.finite(d$symbols$y)))
    links <- drawnParentLinks(d$symbols, d$segments, d$tol)
    withParents <- intersect(d$symbols$id, p$id[!is.na(p$sire)])
    expect_setequal(unique(links$child), withParents)
  })
}

## Pedixplorer::Pedigree() refuses an id with an underscore (S1124); the
## capture has to hand back the ids it was given.
test_that("Pedixplorer hands back ids that contain an underscore", {
  skipUnlessReady("Pedixplorer")
  d <- capture("Pedixplorer", small())
  expect_true("unknown_dam_of_A" %in% d$symbols$id)
})
