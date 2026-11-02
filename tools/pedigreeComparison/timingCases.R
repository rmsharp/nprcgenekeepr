## The Phase 1 timing cases (docs/planning/standalone-pedigree-package-plan.md,
## Phase 1 steps 4-5): one per computation and package, with the calls and
## codings of runAgreement.R. prepare(p) builds the inputs and is not timed;
## call(x) is the timed call. A step a user must run first (nprcgenekeepr's
## findGeneration() before kinship(), kinship2's makefamid() before
## makekinship()) is part of the timed call; a pedigree object that shrinking
## and unrelated sets take is built in prepare(), because building it is its
## own row. Each case names only its own package, so that a child process
## loads only that one. Needs comparisonFormats.R sourced first; the tests are
## in tests/test_timingHarness.R.

## The inputs shared by every case: the pedigree, a seeded 30% available and
## 10% affected (as runAgreement.R's rhesus375 run), and 5 seeded probands
## with a known sire. The caller's random state is put back.
timingInputs <- function(p) {
  env <- globalenv()
  had <- exists(".Random.seed", envir = env, inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = env, inherits = FALSE)
  on.exit(if (had) {
    # nolint next: object_name_linter.
    assign(".Random.seed", old, envir = env)
  } else {
    rm(".Random.seed", envir = env)
  })
  set.seed(42L)
  avail <- as.integer(stats::runif(nrow(p)) < 0.3)
  affected <- as.integer(stats::runif(nrow(p)) < 0.1)
  set.seed(7L)
  withSire <- p$id[!is.na(p$sire)]
  probands <- if (length(withSire) > 5L) sample(withSire, 5L) else withSire
  list(p = p, avail = avail, affected = affected, probands = probands)
}

## BGmisc wants numeric ids (runAgreement.R's bgIds()).
bgNumeric <- function(p) {
  data.frame(
    ID = seq_along(p$id), momID = match(p$dam, p$id),
    dadID = match(p$sire, p$id), sex = p$sex
  )
}

timingCase <- function(id, computation, package, prepare, call) {
  list(
    id = id, computation = computation, package = package,
    prepare = prepare, call = call
  )
}

## toKinship2() and toPedixplorer() come from comparisonFormats.R, sourced
## first, which lintr cannot see.
# nolint start: object_usage_linter.
timingCases <- function() {
  kin <- "Kinship, autosomal"
  kinSparse <- "Kinship, autosomal, sparse or by family"
  kinX <- "Kinship, X chromosome"
  depth <- "Generation depth"
  family <- "Family (connected component)"
  shrink <- "Shrink to 16 bits"
  unrelated <- "Unrelated set"
  ancestors <- "Probands and their ancestors"
  descendants <- "Probands and their descendants"
  object <- "Build a pedigree object"
  list(
    timingCase(
      "k2_kin", kin, "kinship2", function(p) toKinship2(p),
      function(x) kinship2::kinship(x$id, x$dadid, x$momid, x$sex)
    ),
    timingCase(
      "pdx_kin", kin, "Pedixplorer", function(p) toPedixplorer(p),
      function(x) Pedixplorer::kinship(x$id, x$dadid, x$momid, x$sex)
    ),
    timingCase(
      "bg_add_dense", kin, "BGmisc", function(p) bgNumeric(p),
      function(x) BGmisc::ped2add(x, sparse = FALSE, verbose = FALSE)
    ),
    timingCase(
      "npg_kin", kin, "nprcgenekeepr", function(p) p,
      function(x) {
        g <- nprcgenekeepr::findGeneration(x$id, x$sire, x$dam)
        nprcgenekeepr::kinship(x$id, x$sire, x$dam, g)
      }
    ),
    timingCase(
      "bg_add_sparse", kinSparse, "BGmisc", function(p) bgNumeric(p),
      function(x) BGmisc::ped2add(x, sparse = TRUE, verbose = FALSE)
    ),
    timingCase(
      "npg_kin_sparse", kinSparse, "nprcgenekeepr", function(p) p,
      function(x) {
        g <- nprcgenekeepr::findGeneration(x$id, x$sire, x$dam)
        nprcgenekeepr::kinship(x$id, x$sire, x$dam, g, sparse = TRUE)
      }
    ),
    timingCase(
      "k2_makekinship", kinSparse, "kinship2", function(p) p,
      function(x) {
        f <- kinship2::makefamid(x$id, x$sire, x$dam)
        kinship2::makekinship(f, x$id, x$sire, x$dam)
      }
    ),
    timingCase(
      "k2_kinX", kinX, "kinship2", function(p) toKinship2(p),
      function(x) {
        kinship2::kinship(x$id, x$dadid, x$momid, x$sex, chrtype = "X")
      }
    ),
    timingCase(
      "pdx_kinX", kinX, "Pedixplorer", function(p) toPedixplorer(p),
      function(x) {
        Pedixplorer::kinship(x$id, x$dadid, x$momid, x$sex, chrtype = "X")
      }
    ),
    timingCase(
      "npg_kinX", kinX, "nprcgenekeepr", function(p) p,
      function(x) {
        g <- nprcgenekeepr::findGeneration(x$id, x$sire, x$dam)
        nprcgenekeepr::kinship(x$id, x$sire, x$dam, g,
          chrtype = "x",
          sex = x$sex
        )
      }
    ),
    timingCase(
      "k2_depth", depth, "kinship2", function(p) p,
      function(x) kinship2::kindepth(x$id, x$sire, x$dam)
    ),
    timingCase(
      "pdx_depth", depth, "Pedixplorer", function(p) p,
      function(x) Pedixplorer::kindepth(x$id, x$sire, x$dam)
    ),
    timingCase(
      "bg_gen", depth, "BGmisc", function(p) bgNumeric(p),
      function(x) BGmisc::ped2gen(x, verbose = FALSE)
    ),
    timingCase(
      "npg_gen", depth, "nprcgenekeepr", function(p) p,
      function(x) nprcgenekeepr::findGeneration(x$id, x$sire, x$dam)
    ),
    timingCase(
      "k2_fam", family, "kinship2", function(p) p,
      function(x) kinship2::makefamid(x$id, x$sire, x$dam)
    ),
    timingCase(
      "pdx_fam", family, "Pedixplorer", function(p) p,
      function(x) Pedixplorer::make_famid(x$id, x$sire, x$dam)
    ),
    timingCase(
      "bg_fam", family, "BGmisc", function(p) bgNumeric(p),
      function(x) {
        BGmisc::ped2fam(x,
          personID = "ID", momID = "momID", dadID = "dadID",
          famID = "famID"
        )
      }
    ),
    timingCase(
      "npg_fam", family, "nprcgenekeepr", function(p) p,
      function(x) nprcgenekeepr::findPedigreeNumber(x$id, x$sire, x$dam)
    ),
    timingCase(
      "k2_shrink", shrink, "kinship2",
      function(p) {
        i <- timingInputs(p)
        k <- toKinship2(p)
        list(
          ped = kinship2::pedigree(k$id, k$dadid, k$momid, k$sex,
            affected = i$affected
          ),
          avail = i$avail
        )
      },
      function(x) {
        kinship2::pedigree.shrink(x$ped, avail = x$avail, maxBits = 16L)
      }
    ),
    timingCase(
      "pdx_shrink", shrink, "Pedixplorer",
      function(p) {
        i <- timingInputs(p)
        q <- toPedixplorer(p)
        q$avail <- i$avail
        q$affection <- i$affected
        Pedixplorer::Pedigree(q)
      },
      function(x) Pedixplorer::shrink(x, max_bits = 16L)
    ),
    timingCase(
      "npg_shrink", shrink, "nprcgenekeepr", function(p) timingInputs(p),
      function(x) {
        nprcgenekeepr::shrinkPedigree(x$p,
          genotyped = x$avail == 1L,
          affected = x$affected == 1L, maxBits = 16L
        )
      }
    ),
    timingCase(
      "k2_unrel", unrelated, "kinship2",
      function(p) {
        i <- timingInputs(p)
        k <- toKinship2(p)
        list(
          ped = kinship2::pedigree(k$id, k$dadid, k$momid, k$sex,
            affected = i$affected
          ),
          avail = i$avail
        )
      },
      function(x) kinship2::pedigree.unrelated(x$ped, avail = x$avail)
    ),
    timingCase(
      "pdx_unrel", unrelated, "Pedixplorer",
      function(p) {
        i <- timingInputs(p)
        q <- toPedixplorer(p)
        q$avail <- i$avail
        q$affection <- i$affected
        Pedixplorer::Pedigree(q)
      },
      function(x) Pedixplorer::unrelated(x)
    ),
    timingCase(
      "npg_anc", ancestors, "nprcgenekeepr", function(p) timingInputs(p),
      function(x) nprcgenekeepr::trimPedigree(x$probands, x$p)
    ),
    timingCase(
      "pdx_anc", ancestors, "Pedixplorer",
      function(p) {
        i <- timingInputs(p)
        list(
          probands = match(i$probands, p$id), momx = match(p$dam, p$id),
          dadx = match(p$sire, p$id)
        )
      },
      function(x) {
        unlist(lapply(x$probands, Pedixplorer::ancestors,
          momx = x$momx, dadx = x$dadx
        ))
      }
    ),
    timingCase(
      "npg_desc", descendants, "nprcgenekeepr", function(p) timingInputs(p),
      function(x) nprcgenekeepr::getDescendantPedigree(x$probands, x$p)
    ),
    timingCase(
      "pdx_desc", descendants, "Pedixplorer", function(p) timingInputs(p),
      function(x) {
        Pedixplorer::descendants(x$probands, x$p$id, x$p$sire, x$p$dam)
      }
    ),
    timingCase(
      "k2_ped", object, "kinship2", function(p) toKinship2(p),
      function(x) kinship2::pedigree(x$id, x$dadid, x$momid, x$sex)
    ),
    timingCase(
      "pdx_ped", object, "Pedixplorer", function(p) toPedixplorer(p),
      function(x) Pedixplorer::Pedigree(x)
    )
  )
}
# nolint end
