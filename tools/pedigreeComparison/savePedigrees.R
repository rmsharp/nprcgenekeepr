## Phase 1 step 3: save each test pedigree once as a comparison CSV, so every
## package reads the same file. The five real pedigrees are committed; the
## seven synthetic colonies are rebuilt here from seed 1 and ignored by git
## (Mark's ruling, S1122; 300 and 3,000 added for timing, S1123; 2,000 for
## drawing timing, S1125). Writes
## data/*.csv beside this script and results/pedigreeFiles.csv (rows and md5
## of each file).
##   CMP_LIB=<scratch>/rlib Rscript tools/pedigreeComparison/savePedigrees.R
# nolint start: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "setupComparison.R"))
source(file.path("tools", "pedigreeComparison", "comparisonFormats.R"))
source(file.path("tools", "pedigreeComparison", "generateColonyPedigree.R"))
# nolint end
here <- file.path("tools", "pedigreeComparison")
dataDir <- file.path(here, "data")
dir.create(dataDir, showWarnings = FALSE)
asId <- function(x) {
  x <- as.character(x)
  x[x %in% c("0", "")] <- NA_character_
  x
}

sp <- new.env()
utils::data("sample.ped", package = "kinship2", envir = sp)
samplePed <- with(sp$sample.ped, data.frame(
  id = asId(id), sire = asId(father), dam = asId(mother),
  sex = c("M", "F")[sex], affected = affected, avail = avail, famid = ped,
  stringsAsFactors = FALSE
))
rhesusFile <- system.file("extdata", "examples",
  "obfuscated_rhesus_mhc_ped.csv",
  package = "nprcgenekeepr"
)
rhesus <- utils::read.csv(rhesusFile, stringsAsFactors = FALSE)
keep <- c("id", "sire", "dam", "sex", "birth")
real <- list(
  samplePed = list(samplePed, "kinship2 sample.ped (2 families)"),
  smallPed = list(
    nprcgenekeepr::smallPed[, c("id", "sire", "dam", "sex")],
    "nprcgenekeepr smallPed"
  ),
  lacy1989Ped = list(
    deriveSex(nprcgenekeepr::lacy1989Ped[, c("id", "sire", "dam")]),
    "nprcgenekeepr lacy1989Ped, sex derived (sires M, dams F, rest U)"
  ),
  rhesus375 = list(
    transform(rhesus[, keep], birth = as.Date(birth)),
    "obfuscated_rhesus_mhc_ped.csv"
  ),
  examplePedigree = list(
    nprcgenekeepr::examplePedigree[, keep],
    "nprcgenekeepr examplePedigree"
  )
)
files <- list()
for (nm in names(real)) {
  f <- file.path(dataDir, paste0(nm, ".csv"))
  files[[nm]] <- data.frame(
    file = basename(f), rows = nrow(real[[nm]][[1L]]),
    md5 = writeComparisonPedigree(real[[nm]][[1L]], f),
    source = real[[nm]][[2L]], committed = TRUE
  )
}
twinFile <- system.file("extdata", "examples",
  "obfuscated_rhesus_mhc_twin_relations.csv",
  package = "nprcgenekeepr"
)
twinCopy <- file.path(dataDir, "rhesus375_twinRelations.csv")
invisible(file.copy(twinFile, twinCopy, overwrite = TRUE))
files$twins <- data.frame(
  file = basename(twinCopy), rows = nrow(utils::read.csv(twinCopy)),
  md5 = unname(tools::md5sum(twinCopy)),
  source = "obfuscated_rhesus_mhc_twin_relations.csv", committed = TRUE
)
for (n in c(300L, 1000L, 2000L, 3000L, 10000L, 30000L, 100000L)) {
  f <- file.path(dataDir, sprintf("synthetic_%d.csv", n))
  files[[f]] <- data.frame(
    file = basename(f), rows = n,
    md5 = writeComparisonPedigree(generateColonyPedigree(n, 1L), f),
    source = "generateColonyPedigree(n, seed = 1)", committed = FALSE
  )
}
out <- do.call(rbind, files)
rownames(out) <- NULL
dir.create(file.path(here, "results"), showWarnings = FALSE)
utils::write.csv(out, file.path(here, "results", "pedigreeFiles.csv"),
  row.names = FALSE
)
print(out)
