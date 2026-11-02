## Phase 1 step 3: same-input agreement. Every package reads the same
## comparison CSV (savePedigrees.R) and computes the same thing; the results
## are compared with nprcgenekeepr's, or checked for validity where the
## method is random. Writes results/agreement.csv beside this script.
##   CMP_LIB=<scratch>/rlib Rscript tools/pedigreeComparison/runAgreement.R
## Seconds are one run each, for orientation only; the timing measurements
## (fresh process, warm-up, median of 3) are a separate step.
# nolint start: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "setupComparison.R"))
source(file.path("tools", "pedigreeComparison", "comparisonFormats.R"))
# nolint end
## The converters come from comparisonFormats.R, sourced above, which lintr
## cannot see.
# nolint start: object_usage_linter.
here <- file.path("tools", "pedigreeComparison")
readPed <- function(name) {
  f <- file.path(here, "data", paste0(name, ".csv"))
  readComparisonPedigree(f)
}

## Run one call: its value, its seconds, its error, and its first warning.
run <- function(expr) {
  w <- character()
  t0 <- proc.time()[["elapsed"]]
  r <- withCallingHandlers(
    tryCatch(list(ok = TRUE, value = expr),
      error = function(e) list(ok = FALSE, msg = conditionMessage(e))
    ),
    warning = function(cw) {
      w <<- c(w, conditionMessage(cw))
      invokeRestart("muffleWarning")
    },
    message = function(cm) invokeRestart("muffleMessage")
  )
  r$secs <- proc.time()[["elapsed"]] - t0
  r$warning <- if (length(w) > 0L) w[1L] else NA_character_
  r
}
rows <- new.env()
rows$list <- list()
record <- function(pedName, n, computation, package, status, detail, r) {
  note <- if (is.null(r) || is.na(r$warning)) "" else r$warning
  rows$list[[length(rows$list) + 1L]] <- data.frame(
    pedigree = pedName, n = n, computation = computation, package = package,
    status = status, detail = substr(gsub("[\r\n]+", " ", detail), 1L, 400L),
    seconds = if (is.null(r)) NA_real_ else round(r$secs, 3L),
    warning = substr(gsub("[\r\n]+", " ", note), 1L, 160L)
  )
}
## Agreement status of a largest difference d (NA: not comparable).
statusOf <- function(d) {
  if (is.na(d)) {
    return("not compared")
  }
  if (d < 1e-12) "agrees" else "differs"
}
## Run f() once per seed, each from set.seed(seed).
bySeed <- function(seeds, f) {
  lapply(seeds, function(s) withColonySeedLike(s, function() run(f())))
}

## ---- kinship -------------------------------------------------------------
## Each returns a matrix whose dimnames are the pedigree's ids.
bgIds <- function(p) {
  data.frame(
    ID = seq_along(p$id), momID = match(p$dam, p$id),
    dadID = match(p$sire, p$id), sex = p$sex
  )
}
kinFns <- list(
  kinship2 = function(p, chr) {
    k <- toKinship2(p)
    kinship2::kinship(k$id, k$dadid, k$momid, k$sex, chrtype = chr)
  },
  Pedixplorer = function(p, chr) {
    q <- toPedixplorer(p)
    Pedixplorer::kinship(q$id, q$dadid, q$momid, q$sex, chrtype = chr)
  },
  BGmisc = function(p, chr) {
    if (chr != "autosome") stop("no X-chromosome kinship export")
    a <- as.matrix(BGmisc::ped2add(bgIds(p), sparse = FALSE, verbose = FALSE))
    ids <- p$id[as.integer(rownames(a))]
    dimnames(a) <- list(ids, ids)
    a / 2.0
  },
  nprcgenekeepr = function(p, chr) {
    g <- nprcgenekeepr::findGeneration(p$id, p$sire, p$dam)
    if (chr == "X") {
      return(nprcgenekeepr::kinship(p$id, p$sire, p$dam, g,
        chrtype = "x",
        sex = p$sex
      ))
    }
    nprcgenekeepr::kinship(p$id, p$sire, p$dam, g)
  }
)
## Largest difference over the reference's ids, and whether both leave the
## same cells unknown (X-chromosome kinship is NA where a sex is unknown).
maxDiff <- function(m, ref) {
  ids <- rownames(ref)
  if (is.null(rownames(m)) || !all(ids %in% rownames(m))) {
    return(NA_real_)
  }
  m <- as.matrix(m)[ids, ids]
  if (!identical(is.na(m), is.na(ref))) {
    return(NA_real_)
  }
  if (all(is.na(ref))) 0.0 else max(abs(m - ref), na.rm = TRUE)
}
kinshipDetail <- function(m, d) {
  sprintf("max |difference| %.3g; %d unknown cells", d, sum(is.na(m)))
}
compareKinship <- function(pedName, p, chr, label = NULL) {
  if (is.null(label)) {
    label <- if (chr == "X") "kinship, X chromosome" else "kinship, autosomal"
  }
  res <- lapply(kinFns, function(f) run(f(p, chr)))
  ref <- res$nprcgenekeepr
  refused <- character()
  for (pk in names(res)) {
    r <- res[[pk]]
    if (!r$ok) {
      record(pedName, nrow(p), label, pk, "refused", r$msg, r)
      refused <- c(refused, pk)
      next
    }
    if (pk == "nprcgenekeepr") {
      record(pedName, nrow(p), label, pk, "reference", sprintf(
        "%d x %d; %d unknown cells", nrow(r$value), ncol(r$value),
        sum(is.na(r$value))
      ), r)
      next
    }
    d <- if (ref$ok) maxDiff(r$value, ref$value) else NA_real_
    detail <- kinshipDetail(r$value, d)
    record(pedName, nrow(p), label, pk, statusOf(d), detail, r)
  }
  ## A refusal of one-parent animals: retry with a placeholder parent for
  ## each (completeParentage()), compared on the original ids.
  half <- any(xor(is.na(p$sire), is.na(p$dam)))
  for (pk in setdiff(refused, "BGmisc")) {
    if (!half || !ref$ok) next
    r <- run(kinFns[[pk]](completeParentage(p), chr))
    d <- if (r$ok) maxDiff(r$value, ref$value) else NA_real_
    record(pedName, nrow(p), paste(label, "(placeholder parents added)"), pk,
      if (r$ok) statusOf(d) else "refused",
      if (r$ok) kinshipDetail(r$value, d) else r$msg, r
    )
  }
}

## A hand-checked case: C is inbred (its parents A and B are full sibs);
## X and Y are paternal half sibs through C out of unrelated dams. By hand:
## K(C,C) = 0.625; K(X,Y) = 0.15625; K(X,X) = 0.5 (X is not inbred).
handCase <- data.frame(
  id = c("P1", "P2", "A", "B", "C", "D", "E", "X", "Y"),
  sire = c(NA, NA, "P1", "P1", "A", NA, NA, "C", "C"),
  dam = c(NA, NA, "P2", "P2", "B", NA, NA, "D", "E"),
  sex = c("M", "F", "M", "F", "M", "F", "F", "F", "F"),
  stringsAsFactors = FALSE
)
compareHandCase <- function() {
  want <- c(0.625, 0.15625, 0.5)
  for (pk in names(kinFns)) {
    r <- run(kinFns[[pk]](handCase, "autosome"))
    label <- "kinship, hand-checked values"
    if (!r$ok) {
      record("hand case", 9L, label, pk, "refused", r$msg, r)
      next
    }
    got <- c(r$value["C", "C"], r$value["X", "Y"], r$value["X", "X"])
    good <- max(abs(got - want)) < 1e-12
    record("hand case", 9L, label, pk,
      if (good) "agrees with hand" else "differs from hand",
      sprintf(
        "K(C,C) %.6g, K(X,Y) %.6g, K(X,X) %.6g; by hand 0.625, 0.15625, 0.5",
        got[1L], got[2L], got[3L]
      ), r
    )
  }
}

## ---- generation depth and family ids -------------------------------------
canonical <- function(x) {
  x <- as.character(x)
  single <- is.na(x) | x == "0"
  x[single] <- paste0("single", which(single))
  match(x, unique(x))
}
compareVectors <- function(pedName, p, label, fns, transform = identity) {
  res <- lapply(fns, function(f) run(f(p)))
  ref <- res$nprcgenekeepr
  for (pk in names(res)) {
    r <- res[[pk]]
    if (!r$ok) {
      record(pedName, nrow(p), label, pk, "refused", r$msg, r)
      next
    }
    if (pk == "nprcgenekeepr") {
      record(pedName, nrow(p), label, pk, "reference", sprintf(
        "%d distinct", length(unique(r$value))
      ), r)
      next
    }
    bad <- sum(transform(r$value) != transform(ref$value), na.rm = TRUE) +
      sum(xor(is.na(transform(r$value)), is.na(transform(ref$value))))
    record(pedName, nrow(p), label, pk, if (bad == 0L) "agrees" else "differs",
      sprintf("%d of %d differ", bad, nrow(p)), r)
  }
}
depthFns <- list(
  kinship2 = function(p) kinship2::kindepth(p$id, p$sire, p$dam),
  Pedixplorer = function(p) Pedixplorer::kindepth(p$id, p$sire, p$dam),
  ## BGmisc counts founders as generation 1; the others count them as 0.
  BGmisc = function(p) {
    v <- BGmisc::ped2gen(bgIds(p), verbose = FALSE)
    if (!is.null(names(v))) v <- v[as.character(seq_along(p$id))]
    as.integer(v) - 1L
  },
  nprcgenekeepr = function(p) nprcgenekeepr::findGeneration(p$id, p$sire, p$dam)
)
familyFns <- list(
  kinship2 = function(p) kinship2::makefamid(p$id, p$sire, p$dam),
  Pedixplorer = function(p) Pedixplorer::make_famid(p$id, p$sire, p$dam),
  BGmisc = function(p) {
    f <- BGmisc::ped2fam(bgIds(p),
      personID = "ID", momID = "momID",
      dadID = "dadID", famID = "famID"
    )
    f$famID[match(seq_along(p$id), f$ID)]
  },
  nprcgenekeepr = function(p) {
    nprcgenekeepr::findPedigreeNumber(p$id, p$sire, p$dam)
  }
)

## ---- shrink and unrelated sets -------------------------------------------
k2Ped <- function(p, avail, affected) {
  k <- toKinship2(p)
  kinship2::pedigree(k$id, k$dadid, k$momid, k$sex, affected = affected)
}
pdxPed <- function(p, avail, affected) {
  q <- toPedixplorer(p)
  q$avail <- avail
  q$affection <- affected
  Pedixplorer::Pedigree(q)
}
setText <- function(ids) {
  sprintf("%d kept, md5 %s", length(ids), substr(
    tools::md5sum(textConnectionFile(sort(ids))), 1L, 8L
  ))
}
textConnectionFile <- function(x) {
  f <- tempfile()
  writeLines(x, f)
  f
}
compareShrink <- function(pedName, p, avail, affected, seeds = 1L:5L) {
  shrinkFns <- list(
    kinship2 = function() {
      s <- kinship2::pedigree.shrink(k2Ped(p, avail, affected),
        avail = avail,
        maxBits = 16L
      )
      list(kept = as.character(s$pedObj$id), bits = s$bitSize)
    },
    Pedixplorer = function() {
      s <- Pedixplorer::shrink(pdxPed(p, avail, affected), max_bits = 16L)
      kept <- Pedixplorer::id(Pedixplorer::ped(s$pedObj))
      list(kept = kept, bits = s$bit_size)
    },
    nprcgenekeepr = function() {
      s <- nprcgenekeepr::shrinkPedigree(p,
        genotyped = !is.na(avail) & avail == 1L,
        affected = !is.na(affected) & affected == 1L, maxBits = 16L
      )
      list(kept = s$ped$id, bits = s$bitSize)
    }
  )
  ref <- withColonySeedLike(1L, function() run(shrinkFns$nprcgenekeepr()))
  for (pk in names(shrinkFns)) {
    byseed <- bySeed(seeds, shrinkFns[[pk]])
    r <- byseed[[1L]]
    if (!r$ok) {
      record(pedName, nrow(p), "shrink (16 bits)", pk, "refused", r$msg, r)
      next
    }
    sets <- unique(lapply(byseed, function(b) sort(b$value$kept)))
    sameAsRef <- ref$ok && identical(sort(r$value$kept), sort(ref$value$kept))
    status <- if (sameAsRef) "agrees" else "differs"
    if (pk == "nprcgenekeepr") status <- "reference"
    refSet <- sort(ref$value$kept)
    refAmong <- ref$ok && any(vapply(sets, identical, logical(1L), refSet))
    among <- if (pk == "nprcgenekeepr") {
      ""
    } else {
      paste("; nprcgenekeepr's set among them:", refAmong)
    }
    bits <- r$value$bits
    record(pedName, nrow(p), "shrink (16 bits)", pk, status, sprintf(
      paste(
        "%s; bit sizes %s (%d steps, last %s);",
        "%d distinct kept set(s) over seeds %d-%d%s"
      ),
      setText(r$value$kept), toString(utils::head(bits, 3L)), length(bits),
      utils::tail(bits, 1L), length(sets), min(seeds), max(seeds),
      among
    ), r)
  }
}
## The same seed discipline as the generator, for the random methods.
withColonySeedLike <- function(seed, f) {
  env <- globalenv()
  had <- exists(".Random.seed", envir = env)
  old <- if (had) get(".Random.seed", envir = env)
  # nolint next: object_name_linter.
  on.exit(if (!is.null(old)) assign(".Random.seed", old, envir = env))
  set.seed(seed)
  f()
}
compareUnrelated <- function(pedName, p, avail, affected, kinRef,
                             seeds = 1L:5L) {
  fns <- list(
    kinship2 = function() {
      as.character(kinship2::pedigree.unrelated(k2Ped(p, avail, affected),
        avail = avail
      ))
    },
    Pedixplorer = function() {
      as.character(Pedixplorer::unrelated(pdxPed(p, avail, affected)))
    }
  )
  availIds <- p$id[!is.na(avail) & avail == 1L]
  for (pk in names(fns)) {
    byseed <- bySeed(seeds, fns[[pk]])
    r <- byseed[[1L]]
    if (!r$ok) {
      record(pedName, nrow(p), "unrelated set", pk, "refused", r$msg, r)
      next
    }
    checks <- vapply(byseed, function(b) {
      s <- b$value
      k <- kinRef[s, s, drop = FALSE]
      unrelated <- all(k[upper.tri(k)] == 0.0)
      others <- setdiff(availIds, s)
      free <- function(o) all(kinRef[o, s] == 0.0)
      addable <- vapply(others, free, logical(1L))
      maximal <- !any(addable)
      c(length(s), unrelated, maximal, all(s %in% availIds))
    }, numeric(4L))
    record(pedName, nrow(p), "unrelated set", pk,
      if (all(checks[2L:4L, ] == 1.0)) "valid" else "invalid",
      sprintf(
        paste(
          "sizes %s over seeds %d-%d; mutually unrelated %s; maximal %s;",
          "all available %s"
        ),
        toString(checks[1L, ]), min(seeds), max(seeds),
        all(checks[2L, ] == 1.0), all(checks[3L, ] == 1.0),
        all(checks[4L, ] == 1.0)
      ), r
    )
  }
}

## ---- trim to ancestors, descendants --------------------------------------
compareLineage <- function(pedName, p, probands) {
  sireIdx <- match(p$sire, p$id)
  damIdx <- match(p$dam, p$id)
  ancIdx <- unlist(lapply(match(probands, p$id), Pedixplorer::ancestors,
    momx = damIdx, dadx = sireIdx
  ))
  anc <- unique(c(probands, p$id[ancIdx]))
  r <- run(nprcgenekeepr::trimPedigree(probands, p)$id)
  record(pedName, nrow(p), "probands and their ancestors", "nprcgenekeepr",
    if (r$ok && setequal(r$value, anc)) "agrees" else "differs",
    sprintf(
      "trimPedigree() %s vs Pedixplorer::ancestors() %d",
      if (r$ok) length(r$value) else NA, length(anc)
    ), r
  )
  desc <- Pedixplorer::descendants(probands, p$id, p$sire, p$dam)
  desc <- unique(c(probands, desc))
  r <- run(nprcgenekeepr::getDescendantPedigree(probands, p)$id)
  record(pedName, nrow(p), "probands and their descendants", "nprcgenekeepr",
    if (r$ok && setequal(r$value, desc)) "agrees" else "differs",
    sprintf(
      "getDescendantPedigree() %s vs Pedixplorer::descendants() %d",
      if (r$ok) length(r$value) else NA, length(desc)
    ), r
  )
}

## ---- run -----------------------------------------------------------------
kinshipPeds <- c(
  "samplePed", "smallPed", "lacy1989Ped", "rhesus375", "examplePedigree",
  "synthetic_1000", "synthetic_10000"
)
allPeds <- c(kinshipPeds, "synthetic_30000", "synthetic_100000")
compareHandCase()
for (nm in allPeds) {
  p <- readPed(nm)
  cat(format(Sys.time(), "%H:%M:%S"), nm, nrow(p), "\n")
  if (nm %in% kinshipPeds) {
    compareKinship(nm, p, "autosome")
    compareKinship(nm, p, "X")
  }
  compareVectors(nm, p, "generation depth", depthFns)
  compareVectors(nm, p, "family (connected component)", familyFns, canonical)
}

## MZ twins: the rhesus pedigree and its twin-relations file.
p <- readPed("rhesus375")
twinFile <- file.path(here, "data", "rhesus375_twinRelations.csv")
tw <- utils::read.csv(twinFile, stringsAsFactors = FALSE)
mz <- tw[tw$code == "MZ twin", ]
twinFns <- list(
  kinship2 = function() {
    k <- toKinship2(p)
    code <- match(tw$code, c("MZ twin", "DZ twin", "UZ twin"))
    rel <- data.frame(id1 = tw$id1, id2 = tw$id2, code = code)
    kinship2::kinship(kinship2::pedigree(k$id, k$dadid, k$momid, k$sex,
      relation = rel
    ))
  },
  Pedixplorer = function() {
    Pedixplorer::kinship(Pedixplorer::Pedigree(toPedixplorer(p), rel_df = tw))
  },
  ## Pedixplorer refuses the file's UZ pair, two founders (no parents); the
  ## same run without that pair.
  `Pedixplorer (UZ founder pair dropped)` = function() {
    keep <- !(tw$code == "UZ twin" & is.na(p$sire[match(tw$id1, p$id)]))
    q <- toPedixplorer(p)
    Pedixplorer::kinship(Pedixplorer::Pedigree(q, rel_df = tw[keep, ]))
  },
  BGmisc = function() {
    b <- bgIds(p)
    b$twinID <- NA_integer_
    i1 <- match(mz$id1, p$id)
    i2 <- match(mz$id2, p$id)
    b$twinID[i1] <- i2
    b$twinID[i2] <- i1
    b$zygosity <- NA_character_
    b$zygosity[c(i1, i2)] <- "MZ"
    a <- BGmisc::ped2add(b, sparse = FALSE, verbose = FALSE, mz_twins = TRUE)
    a <- as.matrix(a)
    ids <- p$id[as.integer(rownames(a))]
    dimnames(a) <- list(ids, ids)
    a / 2.0
  },
  nprcgenekeepr = function() {
    g <- nprcgenekeepr::findGeneration(p$id, p$sire, p$dam)
    nprcgenekeepr::kinship(p$id, p$sire, p$dam, g,
      twinRelations = nprcgenekeepr::readTwinRelations(twinFile)
    )
  }
)
res <- lapply(twinFns, function(f) run(f()))
twinLabel <- "kinship, with MZ twins"
for (pk in names(res)) {
  r <- res[[pk]]
  if (!r$ok) {
    record("rhesus375", nrow(p), twinLabel, pk, "refused", r$msg, r)
    next
  }
  pair <- r$value[mz$id1, mz$id2]
  d <- maxDiff(r$value, res$nprcgenekeepr$value)
  status <- if (pk == "nprcgenekeepr") "reference" else statusOf(d)
  record("rhesus375", nrow(p), "kinship, with MZ twins", pk, status,
    sprintf("K(MZ pair) %.4g; max |difference| %.3g", pair, d), r)
}

## Shrink and unrelated sets: kinship2's sample.ped, each family, with its
## own avail and affected; the rhesus pedigree with a seeded 30% available,
## 10% affected.
sp <- readPed("samplePed")
for (fam in c("1", "2")) {
  q <- sp[sp$famid == fam, ]
  rownames(q) <- NULL
  nm <- paste0("samplePed family ", fam)
  avail <- as.integer(q$avail)
  affected <- as.integer(q$affected)
  compareShrink(nm, q, avail, affected)
  compareUnrelated(nm, q, avail, affected, kinFns$nprcgenekeepr(q, "autosome"))
}
set.seed(42L)
avail <- as.integer(stats::runif(nrow(p)) < 0.3)
affected <- as.integer(stats::runif(nrow(p)) < 0.1)
compareShrink("rhesus375 (seed 42)", p, avail, affected)
compareUnrelated(
  "rhesus375 (seed 42)", p, avail, affected,
  kinFns$nprcgenekeepr(p, "autosome")
)

for (nm in c("rhesus375", "examplePedigree", "synthetic_10000")) {
  q <- readPed(nm)
  set.seed(7L)
  compareLineage(nm, q, sample(q$id[!is.na(q$sire)], 5L))
}

out <- do.call(rbind, rows$list)
utils::write.csv(out, file.path(here, "results", "agreement.csv"),
  row.names = FALSE
)
print(comparisonVersions())
shown <- c("pedigree", "n", "computation", "package", "status", "detail")
print(out[, shown], right = FALSE)
# nolint end
