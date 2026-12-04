## The version comparison (S1141, Mark's request): nprcgenekeepr 3.0.0
## against today's clean-room code, each installed in its own scratch library
## and timed in fresh processes by the Phase 1 harness (timingHarness.R). The
## cases and their inputs, the run order, the kept results and their
## comparison, each run's row, and the side-by-side table. Needs
## comparisonFormats.R, timingHarness.R, tools/perf/harness.R and
## timingCases.R sourced first; the tests are in tests/test_versionTiming.R.

## The helpers come from the files sourced first, which lintr cannot see.
# nolint start: object_usage_linter.

## ---- the cases --------------------------------------------------------------

versionLadder <- sprintf(
  "synthetic_%d", c(300L, 1000L, 3000L, 10000L, 30000L)
)

## The four S1123 cases that time a rewritten part (kinship whole, sparse and
## X; shrinkPedigree), unchanged, on the synthetic ladder (shrinking stopped
## past 120 s at 3,000 in S1123); and two paths an app user runs on the
## example's app trim: the Diagram tab's layout (.solveJointQP()) and
## reportGV() (kinship()). Each case gains `inputs`, the input names it runs
## on, smallest first.
versionCases <- function() {
  old <- timingCases()
  names(old) <- vapply(old, `[[`, "", "id")
  ladder <- function(id, inputs) {
    k <- old[[id]]
    k$inputs <- inputs
    k
  }
  example <- function(id, computation, call) {
    k <- timingCase(id, computation, "nprcgenekeepr", function(p) p, call)
    k$inputs <- "exampleTrim"
    k
  }
  list(
    ladder("npg_kin", versionLadder),
    ladder("npg_kin_sparse", versionLadder),
    ladder("npg_kinX", versionLadder),
    ladder("npg_shrink", versionLadder[1L:3L]),
    example("npg_layout", "Diagram layout (direct edges)", function(x) {
      suppressMessages(suppressWarnings(
        nprcgenekeepr::makePedigreeMatingLayout(x, edgeStyle = "direct")
      ))
    }),
    example(
      "npg_reportGV", "Genetic value report (1,000 iterations)",
      function(x) {
        nprcgenekeepr::reportGV(x, guIter = 1000L, guThresh = 4L, byID = TRUE)
      }
    )
  )
}

## A case's input by name: "exampleTrim", the app's trim of examplePedigree
## (tools/perf/harness.R's exampleTrim(), run against the nprcgenekeepr that
## is loaded), or a comparison pedigree <dataDir>/<name>.csv. The trim
## attaches nprcgenekeepr first, as library() and the app do: qcStudbook()
## reads the speciesGestation data set by its bare name, which only an
## attached package finds (in 3.0.0 and today; found S1141).
versionInput <- function(name, dataDir,
                         perfHarness = file.path("tools", "perf",
                                                 "harness.R")) {
  if (identical(name, "exampleTrim")) {
    if (!"package:nprcgenekeepr" %in% search()) {
      attachNamespace("nprcgenekeepr")
    }
    e <- new.env(parent = asNamespace("nprcgenekeepr"))
    sys.source(perfHarness, envir = e) # nolint: undesirable_function_linter.
    return(e$exampleTrim(FALSE)$ped)
  }
  file <- file.path(dataDir, paste0(name, ".csv"))
  if (!file.exists(file)) {
    stop("no input '", name, "' (", file, ")", call. = FALSE)
  }
  readComparisonPedigree(file)
}

## ---- the run order ----------------------------------------------------------

## One warm-up per version, then `measuredRuns` rounds with the versions
## alternating, so that a change in the machine's load falls on both.
versionRunPlan <- function(versions, measuredRuns = 3L) {
  if (length(versions) == 0L) {
    stop("a run plan needs at least one version", call. = FALSE)
  }
  if (measuredRuns < 1L) {
    stop("a run plan needs at least one measured run", call. = FALSE)
  }
  data.frame(
    version = c(versions, rep(versions, measuredRuns)),
    kind = c(
      rep("warm-up", length(versions)),
      rep("measured", length(versions) * measuredRuns)
    ),
    stringsAsFactors = FALSE
  )
}

## ---- the kept results -------------------------------------------------------

valueDigest <- function(x) digest::digest(x, algo = "xxhash64")

## Writes <stem>.digest always and <stem>.rds when the value is at most maxMb.
keepValue <- function(value, stem, maxMb = 256.0) {
  d <- valueDigest(value)
  writeLines(d, paste0(stem, ".digest"))
  kept <- as.numeric(utils::object.size(value)) / 2.0^20.0 <= maxMb
  if (kept) saveRDS(value, paste0(stem, ".rds"))
  list(digest = d, kept = kept)
}

## ---- comparing two results --------------------------------------------------

## The largest absolute difference between the numbers of a and b, and the
## paths of the parts that differ otherwise (text, missing values, shape,
## names), found part by part through lists and data frame columns.
partDifference <- function(a, b, path) {
  if (inherits(a, "Matrix")) a <- as.matrix(a)
  if (inherits(b, "Matrix")) b <- as.matrix(b)
  none <- list(maxAbsDiff = 0.0, differs = character())
  if (identical(a, b)) {
    return(none)
  }
  whole <- list(maxAbsDiff = 0.0, differs = path)
  if (is.list(a) && is.list(b)) {
    if (length(a) != length(b) || !identical(names(a), names(b))) {
      return(whole)
    }
    parts <- lapply(seq_along(a), function(i) {
      partDifference(a[[i]], b[[i]], paste0(path, "$", names(a)[i]))
    })
    return(list(
      maxAbsDiff = max(0.0, vapply(parts, `[[`, 0.0, "maxAbsDiff")),
      differs = as.character(unlist(lapply(parts, `[[`, "differs")))
    ))
  }
  if (is.numeric(a) && is.numeric(b)) {
    if (length(a) != length(b) || !identical(dim(a), dim(b)) ||
          !identical(dimnames(a), dimnames(b)) ||
          !identical(names(a), names(b)) ||
          !identical(as.vector(is.na(a)), as.vector(is.na(b)))) {
      return(whole)
    }
    d <- abs(as.vector(a) - as.vector(b))
    return(list(maxAbsDiff = max(0.0, d[!is.na(d)]), differs = character()))
  }
  whole
}

outputDifference <- function(a, b) {
  if (identical(a, b)) {
    return(list(identical = TRUE, maxAbsDiff = 0.0, differs = character()))
  }
  p <- partDifference(a, b, "value")
  list(identical = FALSE, maxAbsDiff = p$maxAbsDiff, differs = p$differs)
}

## One line for a case and input: from the two digests, and the difference
## of the kept results (NULL when they were too large to keep).
outputVerdict <- function(oldDigest, newDigest, diff) {
  if (is.na(oldDigest) || is.na(newDigest)) {
    return("no result")
  }
  if (identical(oldDigest, newDigest)) {
    return("identical")
  }
  if (is.null(diff)) {
    return("differ (too large to keep, digests only)")
  }
  if (diff$maxAbsDiff == 0.0 && length(diff$differs) == 0L) {
    return("same values, not identical (type or attributes)")
  }
  text <- sprintf("largest difference %.3g", diff$maxAbsDiff)
  if (length(diff$differs) > 0L) {
    text <- paste0(text, "; differs in ", toString(diff$differs))
  }
  text
}

## ---- each run's row (S1195) -------------------------------------------------

## The row runVersionTiming.R writes for one run of case k on `input` with
## `version`: the idle share, free memory and load waitForQuiet() returned
## (`quiet`) and runLimited()'s figures (`r`), started when runLimited()
## launched the run.
versionRunRow <- function(k, input, version, kind, quiet, r) {
  data.frame(
    case = k$id, computation = k$computation, input = input,
    version = version, kind = kind, idle = quiet$idle,
    memFree = quiet$memFree, load = quiet$load, status = r$status,
    message = r$message, seconds = r$seconds, heapPeakMb = r$heapPeakMb,
    preRssMb = r$preRssMb, maxRssMb = r$maxRssBytes / 1048576.0,
    realSeconds = r$realSeconds, loaded = paste(r$loaded, collapse = ","),
    started = format(r$launched, "%Y-%m-%d %H:%M:%S")
  )
}

## ---- the side-by-side table -------------------------------------------------

## One row per case and input (cases in the order they first appear, then
## their inputs in that order): each version's status, median seconds, call
## memory (peak resident memory above the start, MiB) and heap peak, the
## speed ratio (old seconds over new) and memory ratio (new over old), and the
## output verdict from `outputs` (columns case, input, verdict; may be NULL).
versionComparisonTable <- function(cells, outputs, oldVersion = "3.0.0",
                                   newVersion = "new") {
  keys <- unique(cells[, c("case", "input")])
  caseOrder <- match(keys$case, unique(cells$case))
  keys <- keys[order(caseOrder, seq_len(nrow(keys))), ]
  one <- function(case, input, version) {
    r <- cells[cells$case == case & cells$input == input &
                 cells$version == version, , drop = FALSE]
    if (nrow(r) == 0L) {
      return(list(status = "not run", seconds = NA_real_, callMb = NA_real_,
                  heapMb = NA_real_))
    }
    ok <- identical(r$status[1L], "ok")
    list(
      status = r$status[1L],
      seconds = if (ok) r$seconds[1L] else NA_real_,
      callMb = if (ok) r$maxRssMb[1L] - r$preRssMb[1L] else NA_real_,
      heapMb = if (ok) r$heapPeakMb[1L] else NA_real_
    )
  }
  rows <- lapply(seq_len(nrow(keys)), function(i) {
    case <- keys$case[i]
    input <- keys$input[i]
    o <- one(case, input, oldVersion)
    n <- one(case, input, newVersion)
    verdict <- NA_character_
    if (!is.null(outputs)) {
      hit <- outputs$case == case & outputs$input == input
      if (any(hit)) verdict <- outputs$verdict[which(hit)[1L]]
    }
    data.frame(
      case = case, input = input, oldStatus = o$status, newStatus = n$status,
      oldSeconds = o$seconds, newSeconds = n$seconds,
      speedRatio = o$seconds / n$seconds, oldCallMb = o$callMb,
      newCallMb = n$callMb, memoryRatio = n$callMb / o$callMb,
      oldHeapMb = o$heapMb, newHeapMb = n$heapMb, output = verdict,
      stringsAsFactors = FALSE
    )
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}
# nolint end
