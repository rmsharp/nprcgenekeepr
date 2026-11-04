## Tests for tools/cleanroom/fetchOriginals.R, which fills the git-ignored
## cleanroom/originals/ with the code the similarity check compares against
## (docs/planning/cleanroom-rewrite-plan.md section 4.4 and Phase 1): the two
## CRAN tarballs, each checked against a pinned SHA-256; Therneau's 2003
## kinship function as first committed here; base R's print.data.frame() and
## format.data.frame(); and nprcgenekeepr's derived files at a commit.
## The tests use local tarballs through file:// addresses, never the network.
## Run from the project root:
##   Rscript -e 'testthat::test_file("tools/cleanroom/test_fetchOriginals.R")'

library(testthat) # nolint: undesirable_function_linter.

## Every path written with "/" below is a git path, a CRAN address or a
## manifest path, which use "/" on every system, so file.path() does not apply.
# nolint start: nonportable_path_linter.

sourceCleanroomScript("similarity.R")
sourceCleanroomScript("fetchOriginals.R")

repoRoot <- findRepoRoot()
gitReady <- nzchar(Sys.which("git"))

## A tarball laid out like a CRAN source package, in a temporary folder.
makeTarball <- function() {
  root <- tempfile("pkgsrc")
  pkg <- file.path(root, "toyPkg")
  dir.create(file.path(pkg, "R"), recursive = TRUE)
  dir.create(file.path(pkg, "src"))
  writeLines("a <- function() 1", file.path(pkg, "R", "a.R"))
  writeLines("b <- function() 2", file.path(pkg, "R", "b.R"))
  writeLines("Package: toyPkg", file.path(pkg, "DESCRIPTION"))
  writeLines("int c;", file.path(pkg, "src", "c.c"))
  save(root, file = file.path(pkg, "R", "sysdata.rda"))
  tarball <- file.path(root, "toyPkg_0.1.tar.gz")
  withr::with_dir(root, utils::tar(
    basename(tarball), "toyPkg",
    compression = "gzip", tar = "internal"
  ))
  tarball
}

fileUrl <- function(path) paste0("file://", path)
sha256 <- function(path) unname(tools::sha256sum(path))

test_that("the pinned tarballs are kinship2 1.9.6.2 and kinship 1.1.3", {
  expect_identical(originalTarballs$package, c("kinship2", "kinship"))
  expect_identical(originalTarballs$version, c("1.9.6.2", "1.1.3"))
  ## Measured S1131 (2026-11-04); kinship2's MD5 matched CRAN's PACKAGES.
  expect_identical(originalTarballs$sha256, c(
    "85b628c95b8b077e8ff329e5b84d7bc7ab48063f5f0f3da3300b886ab90aea4e",
    "c1c95ff330e298fff6d181ff9d7ffd92e17efe391436748113c836a84b650391"
  ))
})

test_that("a tarball is looked for in src/contrib, then in the archive", {
  expect_identical(tarballUrls("kinship2", "1.9.6.2"), c(
    "https://cran.r-project.org/src/contrib/kinship2_1.9.6.2.tar.gz",
    paste0(
      "https://cran.r-project.org/src/contrib/Archive/kinship2/",
      "kinship2_1.9.6.2.tar.gz"
    )
  ))
})

test_that("a matching SHA-256 passes", {
  tarball <- makeTarball()
  expect_true(verifySha256(tarball, sha256(tarball)))
})

test_that("a wrong SHA-256 stops and deletes the file", {
  tarball <- makeTarball()
  expect_error(verifySha256(tarball, strrep("0", 64L)), "SHA-256")
  expect_false(file.exists(tarball))
})

test_that("the second address is tried when the first fails", {
  tarball <- makeTarball()
  dest <- tempfile(fileext = ".tar.gz")
  used <- fetchTarball(
    c(fileUrl(tempfile()), fileUrl(tarball)), sha256(tarball), dest
  )
  expect_identical(used, fileUrl(tarball))
  expect_identical(sha256(dest), sha256(tarball))
})

test_that("no address that answers is an error", {
  expect_error(
    fetchTarball(fileUrl(tempfile()), strrep("0", 64L), tempfile()),
    "could not download"
  )
})

test_that("only the R/*.R files come out of a tarball", {
  tarball <- makeTarball()
  dest <- tempfile("out")
  files <- extractRFiles(tarball, "toyPkg", dest)
  expect_identical(sort(basename(files)), c("a.R", "b.R"))
  expect_identical(sort(list.files(dest)), c("a.R", "b.R"))
  expect_identical(readLines(file.path(dest, "a.R")), "a <- function() 1")
})

test_that("the 2003 kinship function alone is cut from the first commit", {
  skip_if_not(gitReady, "git is not available")
  file <- writeTherneau2003(tempfile("therneau"), repoRoot)
  expect_identical(basename(file), "kinship.R")
  code <- readLines(file)
  expect_identical(definedFunctionNames(code), "kinship")
  env <- new.env()
  eval(parse(text = code, keep.source = FALSE), env)
  expect_named(
    formals(env$kinship),
    c("id", "father.id", "mother.id", "pdepth", "sparse")
  )
})

test_that("print/format.data.frame are written from the running R", {
  files <- writeBaseR(tempfile("baseR"))
  expect_identical(
    sort(basename(files)),
    c("format.data.frame.R", "print.data.frame.R")
  )
  env <- new.env()
  for (file in files) eval(parse(file, keep.source = FALSE), env)
  expect_identical(
    deparse(env$print.data.frame),
    deparse(base::print.data.frame)
  )
  expect_identical(
    deparse(env$format.data.frame),
    deparse(base::format.data.frame)
  )
})

test_that("the derived-file list names the scoping doc's rows 1-8", {
  expect_setequal(derivedFiles, c(
    "R/kinship.R", "R/mzTwinGroups.R", "R/shrinkPedigree.R",
    "R/makePedigreeDiagramData.R", "R/comparePedigreeStructure.R",
    "R/dataframe2string.R", "tests/testthat/helper-perfReference.R"
  ))
  expect_true(all(file.exists(file.path(repoRoot, derivedFiles))))
})

test_that("the derived files are written as git holds them at a commit", {
  skip_if_not(gitReady, "git is not available")
  files <- writeDerivedFiles(
    tempfile("derived"), repoRoot, "HEAD", "R/dataframe2string.R"
  )
  expected <- system2(
    "git", c("-C", repoRoot, "show", "HEAD:R/dataframe2string.R"),
    stdout = TRUE
  )
  expect_identical(basename(files), "dataframe2string.R")
  expect_identical(readLines(files), expected)
})

test_that("the manifest lists every file with its SHA-256", {
  dir <- tempfile("manifest")
  dir.create(file.path(dir, "sub"), recursive = TRUE)
  writeLines("one", file.path(dir, "b.R"))
  writeLines("two", file.path(dir, "sub", "a.R"))
  manifest <- writeManifest(dir)
  expect_identical(manifest$path, c("b.R", "sub/a.R"))
  expect_identical(manifest$sha256, sha256(file.path(dir, manifest$path)))
  expect_identical(
    utils::read.delim(
      file.path(dir, "MANIFEST.tsv"),
      stringsAsFactors = FALSE
    ),
    manifest
  )
  ## A second run does not list the manifest itself.
  expect_identical(writeManifest(dir)$path, c("b.R", "sub/a.R"))
})

test_that("fetchOriginals() lays out every source and a manifest", {
  skip_if_not(gitReady, "git is not available")
  tarball <- makeTarball()
  dest <- tempfile("originals")
  fetchOriginals(
    dest, repoRoot,
    nprcCommit = "HEAD",
    tarballs = data.frame(
      package = "toyPkg", version = "0.1", sha256 = sha256(tarball)
    ),
    urlsFor = function(package, version) fileUrl(tarball)
  )
  short <- system2(
    "git", c("-C", repoRoot, "rev-parse", "--short=9", "HEAD"),
    stdout = TRUE
  )
  expect_setequal(list.files(dest), c(
    "MANIFEST.tsv", "tarballs", "toyPkg-0.1", "therneau2003",
    paste0("baseR-", getRversion()), paste0("nprcgenekeepr-", short)
  ))
  expect_identical(
    list.files(file.path(dest, "tarballs")),
    "toyPkg_0.1.tar.gz"
  )
  expect_length(
    list.files(file.path(dest, paste0("nprcgenekeepr-", short))),
    length(derivedFiles)
  )
  manifest <- utils::read.delim(
    file.path(dest, "MANIFEST.tsv"),
    stringsAsFactors = FALSE
  )
  expect_true("therneau2003/kinship.R" %in% manifest$path)
})

test_that("cleanroom/originals/ is git-ignored and the rest of it is not", {
  skip_if_not(gitReady, "git is not available")
  checkIgnore <- function(path) {
    system2("git", c("-C", repoRoot, "check-ignore", "-q", path))
  }
  expect_identical(checkIgnore("cleanroom/originals/x"), 0L)
  expect_identical(checkIgnore("cleanroom/spec/x"), 1L)
})

test_that("cleanroom/ stays out of the built package", {
  buildIgnore <- readLines(file.path(repoRoot, ".Rbuildignore"))
  expect_true("^cleanroom$" %in% buildIgnore)
})
# nolint end
