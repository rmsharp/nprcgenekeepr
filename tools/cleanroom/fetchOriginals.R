## Fills the git-ignored cleanroom/originals/ with the code the clean-room
## similarity check compares against (docs/planning/cleanroom-rewrite-plan.md
## section 4.4):
##   tarballs/                 kinship2 1.9.6.2 and kinship 1.1.3 from CRAN,
##                             each checked against a pinned SHA-256;
##   kinship2-1.9.6.2/, kinship-1.1.3/   their R/ files;
##   therneau2003/kinship.R    Therneau's 2003 kinship function as first
##                             committed here (6a05eeffd);
##   baseR-<version>/          print.data.frame() and format.data.frame(),
##                             deparsed from the running R;
##   nprcgenekeepr-<commit>/   nprcgenekeepr's derived files at a commit;
##   MANIFEST.tsv              every file above with its SHA-256.
## Run from the project root (it downloads the two tarballs, so it needs the
## network):
##   Rscript tools/cleanroom/fetchOriginals.R
## Its tests are in tools/cleanroom/test_fetchOriginals.R.

## Measured S1131 (2026-11-04); kinship2's MD5 matched CRAN's PACKAGES file.
originalTarballs <- data.frame(
  package = c("kinship2", "kinship"),
  version = c("1.9.6.2", "1.1.3"),
  sha256 = c(
    "85b628c95b8b077e8ff329e5b84d7bc7ab48063f5f0f3da3300b886ab90aea4e",
    "c1c95ff330e298fff6d181ff9d7ffd92e17efe391436748113c836a84b650391"
  )
)

## A package's current tarball sits in src/contrib, an older one in the
## archive; kinship2 1.9.6.2 moves there when a newer kinship2 is released.
tarballUrls <- function(package, version) {
  contrib <- "https://cran.r-project.org/src/contrib"
  file <- sprintf("%s_%s.tar.gz", package, version)
  c(
    file.path(contrib, file),
    file.path(contrib, "Archive", package, file)
  )
}

## TRUE when file's SHA-256 is expected; otherwise the file is deleted and
## the run stops.
fileSha256 <- function(files) unname(tools::sha256sum(files))

verifySha256 <- function(file, expected) {
  actual <- fileSha256(file)
  if (!identical(actual, expected)) {
    unlink(file)
    stop(sprintf(
      "SHA-256 of %s is %s, expected %s; the file was deleted",
      basename(file), actual, expected
    ), call. = FALSE)
  }
  TRUE
}

## Downloads destFile from the first of urls that answers, checks it, and
## returns that address.
fetchTarball <- function(urls, sha256, destFile) {
  for (url in urls) {
    downloaded <- tryCatch(
      {
        utils::download.file(url, destFile, mode = "wb", quiet = TRUE)
        TRUE
      },
      error = function(e) FALSE,
      warning = function(w) FALSE
    )
    if (downloaded && file.exists(destFile)) {
      verifySha256(destFile, sha256)
      return(url)
    }
    unlink(destFile)
  }
  stop(sprintf(
    "could not download %s from %s",
    basename(destFile), paste(urls, collapse = " or ")
  ), call. = FALSE)
}

## Copies a source tarball's R/ code files into destDir.
extractRFiles <- function(tarball, package, destDir) {
  members <- utils::untar(tarball, list = TRUE)
  ## Tar member names use "/" on every system.
  # nolint next: nonportable_path_linter.
  pattern <- sprintf("^%s/R/[^/]+[.][RrSsq]$", package)
  codeFiles <- grep(pattern, members, value = TRUE)
  scratch <- tempfile("untar")
  utils::untar(tarball, files = codeFiles, exdir = scratch)
  dir.create(destDir, recursive = TRUE, showWarnings = FALSE)
  file.copy(file.path(scratch, codeFiles), destDir, overwrite = TRUE)
  unlink(scratch, recursive = TRUE)
  file.path(destDir, basename(codeFiles))
}

gitArgs <- function(repoRoot, ...) c("-C", shQuote(repoRoot), ...)

## git show commit:file in repoRoot; stdout is passed to system2(), so TRUE
## returns the lines and a file name writes the bytes there.
gitShow <- function(repoRoot, commit, file, stdout) {
  system2(
    "git", gitArgs(repoRoot, "show", shQuote(paste0(commit, ":", file))),
    stdout = stdout
  )
}

## Writes Therneau's 2003 kinship function, alone, from the file it was
## first committed in.
writeTherneau2003 <- function(destDir, repoRoot, commit = "6a05eeffd",
                              file = file.path("R", "GeneticValueAnalysis.R")) {
  lines <- gitShow(repoRoot, commit, file, stdout = TRUE)
  dir.create(destDir, recursive = TRUE, showWarnings = FALSE)
  out <- file.path(destDir, "kinship.R")
  ## similarity.R, sourced first, defines extractFunctionCode().
  code <- extractFunctionCode(lines, "kinship") # nolint: object_usage_linter.
  writeLines(code, out)
  out
}

## Writes each base R function, deparsed from the running R, to <name>.R.
writeBaseR <- function(destDir,
                       functions = c("print.data.frame", "format.data.frame")) {
  dir.create(destDir, recursive = TRUE, showWarnings = FALSE)
  vapply(functions, function(name) {
    code <- deparse(get(name, envir = baseenv()))
    code[[1L]] <- paste(name, "<-", code[[1L]])
    out <- file.path(destDir, paste0(name, ".R"))
    writeLines(c(sprintf("## base R %s, deparsed", getRversion()), code), out)
    out
  }, "", USE.NAMES = FALSE)
}

## nprcgenekeepr's files that hold derived code: the scoping doc's rows 1-8
## (docs/planning/nprcgenekeepr-license-scoping.md section 4). They are git
## paths, which use "/" on every system.
# nolint start: nonportable_path_linter.
derivedFiles <- c(
  "R/kinship.R", "R/mzTwinGroups.R", "R/shrinkPedigree.R",
  "R/makePedigreeDiagramData.R", "R/comparePedigreeStructure.R",
  "R/dataframe2string.R", "tests/testthat/helper-perfReference.R"
)
# nolint end

## Writes files as git holds them at commit, byte for byte, into destDir.
writeDerivedFiles <- function(destDir, repoRoot, commit, files = derivedFiles) {
  dir.create(destDir, recursive = TRUE, showWarnings = FALSE)
  vapply(files, function(file) {
    out <- file.path(destDir, basename(file))
    status <- gitShow(repoRoot, commit, file, stdout = out)
    if (!identical(status, 0L)) {
      stop(sprintf("git show %s:%s failed", commit, file), call. = FALSE)
    }
    out
  }, "", USE.NAMES = FALSE)
}

## Writes MANIFEST.tsv: every file under dir, with its SHA-256.
writeManifest <- function(dir) {
  paths <- setdiff(list.files(dir, recursive = TRUE), "MANIFEST.tsv")
  paths <- sort(paths, method = "radix")
  manifest <- data.frame(
    path = paths,
    sha256 = fileSha256(file.path(dir, paths))
  )
  utils::write.table(
    manifest, file.path(dir, "MANIFEST.tsv"),
    sep = "\t", quote = FALSE, row.names = FALSE
  )
  manifest
}

## Fills dest with every original and writes its manifest.
fetchOriginals <- function(dest, repoRoot, nprcCommit = "HEAD",
                           tarballs = originalTarballs,
                           urlsFor = tarballUrls) {
  tarballDir <- file.path(dest, "tarballs")
  dir.create(tarballDir, recursive = TRUE, showWarnings = FALSE)
  for (i in seq_len(nrow(tarballs))) {
    package <- tarballs$package[[i]]
    version <- tarballs$version[[i]]
    tarball <- file.path(
      tarballDir, sprintf("%s_%s.tar.gz", package, version)
    )
    fetchTarball(urlsFor(package, version), tarballs$sha256[[i]], tarball)
    extractRFiles(
      tarball, package, file.path(dest, paste0(package, "-", version))
    )
  }
  writeTherneau2003(file.path(dest, "therneau2003"), repoRoot)
  writeBaseR(file.path(dest, paste0("baseR-", getRversion())))
  short <- system2(
    "git", gitArgs(repoRoot, "rev-parse", "--short=9", nprcCommit),
    stdout = TRUE
  )
  writeDerivedFiles(
    file.path(dest, paste0("nprcgenekeepr-", short)), repoRoot, short
  )
  writeManifest(dest)
}

if (sys.nframe() == 0L) {
  # nolint next: undesirable_function_linter.
  source(file.path("tools", "cleanroom", "similarity.R"))
  manifest <- fetchOriginals(file.path("cleanroom", "originals"), getwd())
  cat(sprintf("%d files in cleanroom/originals/\n", nrow(manifest)))
}
