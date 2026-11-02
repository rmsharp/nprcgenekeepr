## Phase 1 step 2: what each package's main entry points accept and refuse.
## One 7-animal base pedigree (G is inbred: its parents D and E are full
## sibs) and 12 variants, each fed to each entry point as that package
## documents its input. Output: results/probeInputs.csv beside this script.
##   CMP_LIB=<scratch>/rlib Rscript tools/pedigreeComparison/probeInputs.R
# nolint start: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "setupComparison.R"))
source(file.path("tools", "pedigreeComparison", "comparisonFormats.R"))
# nolint end

base <- data.frame(
  id = c("A", "B", "C", "D", "E", "F", "G"),
  sire = c(NA, NA, NA, "A", "A", "A", "D"),
  dam = c(NA, NA, NA, "B", "B", "C", "E"),
  sex = c("M", "F", "F", "M", "F", "M", "F"),
  birth = as.Date(c(
    "2000-01-01", "2000-01-01", "2000-06-01", "2005-01-01",
    "2005-06-01", "2006-01-01", "2010-01-01"
  )),
  stringsAsFactors = FALSE
)
variant <- function(change) change(base)
setValue <- function(d, column, id, value) {
  d[[column]][d$id == id] <- value
  d
}
recodeMissing <- function(d, code) {
  d$sire[is.na(d$sire)] <- code
  d$dam[is.na(d$dam)] <- code
  d
}
toIntegerIds <- function(d) {
  m <- stats::setNames(seq_along(d$id), d$id)
  d$id <- unname(m[d$id])
  d$sire <- unname(m[d$sire])
  d$dam <- unname(m[d$dam])
  d
}
cases <- list(
  base = base,
  partialParentage = variant(function(d) setValue(d, "sire", "D", NA)),
  parentWithoutRow = variant(function(d) setValue(d, "sire", "D", "Z")),
  damCodedMale = variant(function(d) setValue(d, "sex", "B", "M")),
  parentSexUnknown = variant(function(d) setValue(d, "sex", "A", "U")),
  duplicateId = rbind(base, base[base$id == "C", ]),
  cycle = variant(function(d) {
    setValue(setValue(d, "sire", "A", "D"), "dam", "A", "C")
  }),
  selfParent = variant(function(d) setValue(d, "sire", "D", "D")),
  missingCodeZero = variant(function(d) recodeMissing(d, "0")),
  missingCodeEmpty = variant(function(d) recodeMissing(d, "")),
  sexUnknownLeaf = variant(function(d) setValue(d, "sex", "G", "U")),
  sexHermaphrodite = variant(function(d) setValue(d, "sex", "G", "H")),
  integerIds = toIntegerIds(base)
)

## Run one call; report its value's summary, or its error, plus the first
## warning and message it raised.
outcome <- function(expr, summarize = function(x) "ok") {
  w <- character()
  msg <- character()
  r <- withCallingHandlers(
    tryCatch(
      list(ok = TRUE, value = expr),
      error = function(e) list(ok = FALSE, msg = conditionMessage(e))
    ),
    warning = function(cw) {
      w <<- c(w, conditionMessage(cw))
      invokeRestart("muffleWarning")
    },
    message = function(cm) {
      msg <<- c(msg, conditionMessage(cm))
      invokeRestart("muffleMessage")
    }
  )
  txt <- if (r$ok) {
    tryCatch(summarize(r$value), error = function(e) "ok (unsummarized)")
  } else {
    paste("ERROR:", r$msg)
  }
  if (length(w) > 0L) txt <- paste0(txt, " [warning: ", w[1L], "]")
  if (length(msg) > 0L) {
    txt <- paste0(txt, " [message: ", trimws(msg[1L]), "]")
  }
  gsub("[\r\n]+", " ", substr(txt, 1L, 300L))
}

## K(D,E) and K(G,G), looked up by id where the matrix carries names
## (BGmisc may reorder or add rows), by position otherwise. D, E and G are
## rows 4, 5 and 7 in every case.
kinOf <- function(d) {
  function(m) {
    m <- as.matrix(m)
    k <- as.character(d$id[c(4L, 5L, 7L)])
    i <- c(4L, 5L, 7L)
    if (!is.null(rownames(m))) {
      stopifnot(k %in% rownames(m))
      i <- match(k, rownames(m))
    }
    sprintf(
      "ok: %dx%d, K(D,E)=%.4g, K(G,G)=%.4g", nrow(m), ncol(m),
      m[i[1L], i[2L]], m[i[3L], i[3L]]
    )
  }
}
dep <- function(x) paste("ok:", toString(x))
k2summary <- function(p) {
  sprintf("ok: n=%d, sex %s", length(p$id), paste(as.integer(p$sex),
    collapse = ""
  ))
}
pdxSummary <- function(p) {
  if (methods::is(p, "Pedigree")) {
    s <- as.character(Pedixplorer::sex(Pedixplorer::ped(p)))
    return(sprintf(
      "ok: Pedigree n=%d, sex %s", length(p),
      paste(substr(s, 1L, 1L), collapse = "")
    ))
  }
  if (is.data.frame(p)) {
    e <- grep("^error", names(p), value = TRUE)
    return(paste(
      "REFUSED (returns its normalised data frame):",
      paste(unique(stats::na.omit(unlist(p[e]))), collapse = "; ")
    ))
  }
  paste("returned", class(p)[1L])
}
flagsOf <- function(x) {
  names(x)[vapply(x, function(e) length(e) > 0L && !isFALSE(e), logical(1L))]
}
bgChecks <- function(ped) {
  list(
    BGmisc::checkIDs(ped, verbose = FALSE),
    BGmisc::checkParentIDs(ped, verbose = FALSE),
    BGmisc::checkPedigreeNetwork(ped,
      personID = "ID", momID = "momID",
      dadID = "dadID", verbose = FALSE
    )
  )
}
## BGmisc's reports always carry descriptive fields; only flags beyond the
## base pedigree's are problems.
bgBase <- unique(unlist(lapply(bgChecks(toBGmisc(base)), flagsOf)))
bgSummary <- function(x) {
  extra <- setdiff(flagsOf(x), bgBase)
  if (length(extra) > 0L) paste("flags:", toString(extra)) else "ok: no flags"
}
qcSummary <- function(x) {
  if (is.data.frame(x)) {
    return(sprintf("ok: n=%d", nrow(x)))
  }
  f <- names(Filter(function(e) {
    length(e) > 0L && !isFALSE(e) && !all(is.na(e))
  }, x))
  f <- setdiff(f, "changedCols")
  if (length(f) == 0L) {
    return("ok: no errors")
  }
  paste("errors reported:", toString(f))
}
gen <- function(d) nprcgenekeepr::findGeneration(d$id, d$sire, d$dam)

entries <- list(
  `kinship2::pedigree` = function(d) {
    outcome(kinship2::pedigree(d$id, d$sire, d$dam, d$sex), k2summary)
  },
  `kinship2::kinship (vectors)` = function(d) {
    outcome(kinship2::kinship(d$id, d$sire, d$dam), kinOf(d))
  },
  `kinship2::kindepth` = function(d) {
    outcome(kinship2::kindepth(d$id, d$sire, d$dam), dep)
  },
  `ggpedigree::pedigree` = function(d) {
    outcome(ggpedigree::pedigree(d$id, d$sire, d$dam, d$sex), k2summary)
  },
  `Pedixplorer::Pedigree` = function(d) {
    outcome(Pedixplorer::Pedigree(data.frame(
      id = d$id, dadid = d$sire, momid = d$dam, sex = d$sex
    )), pdxSummary)
  },
  `Pedixplorer::kinship (vectors)` = function(d) {
    outcome(Pedixplorer::kinship(
      as.character(d$id), as.character(d$sire), as.character(d$dam), d$sex
    ), kinOf(d))
  },
  `Pedixplorer::kindepth (vectors)` = function(d) {
    outcome(Pedixplorer::kindepth(
      as.character(d$id), as.character(d$sire), as.character(d$dam)
    ), dep)
  },
  `BGmisc::checkIDs` = function(d) {
    outcome(BGmisc::checkIDs(toBGmisc(d), verbose = FALSE), bgSummary)
  },
  `BGmisc::checkParentIDs` = function(d) {
    outcome(BGmisc::checkParentIDs(toBGmisc(d), verbose = FALSE), bgSummary)
  },
  `BGmisc::checkPedigreeNetwork` = function(d) {
    outcome(BGmisc::checkPedigreeNetwork(toBGmisc(d),
      personID = "ID",
      momID = "momID", dadID = "dadID", verbose = FALSE
    ), bgSummary)
  },
  `BGmisc::ped2add` = function(d) {
    outcome(
      BGmisc::ped2add(toBGmisc(d), sparse = FALSE, verbose = FALSE),
      function(m) kinOf(d)(as.matrix(m) / 2.0)
    )
  },
  `nprcgenekeepr::findGeneration` = function(d) outcome(gen(d), dep),
  `nprcgenekeepr::kinship` = function(d) {
    outcome(nprcgenekeepr::kinship(d$id, d$sire, d$dam, gen(d)), kinOf(d))
  },
  `nprcgenekeepr::qcStudbook (R9, not copied)` = function(d) {
    outcome(nprcgenekeepr::qcStudbook(d, reportErrors = TRUE), qcSummary)
  }
)
res <- do.call(rbind, lapply(names(cases), function(cn) {
  data.frame(
    case = cn, entry = names(entries),
    outcome = vapply(entries, function(f) f(cases[[cn]]), "")
  )
}))
out <- file.path("tools", "pedigreeComparison", "results")
dir.create(out, showWarnings = FALSE)
utils::write.csv(res, file.path(out, "probeInputs.csv"), row.names = FALSE)
print(comparisonVersions())
for (cn in names(cases)) {
  cat("\n==", cn, "\n")
  r <- res[res$case == cn, ]
  cat(sprintf("  %-44s %s\n", r$entry, r$outcome), sep = "")
}
