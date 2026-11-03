## Phase 2's pictures and line checks (docs/planning/standalone-pedigree-
## package-plan.md, Phase 2): each test pedigree drawn by kinship2,
## Pedixplorer, ggpedigree and nprcgenekeepr on one canvas size, every
## picture and a side-by-side of the four written under
## docs/research/pedigree-package-comparison-2026-11/, and every drawn line
## read back and compared with the pedigree. Run from the project root:
##   CMP_LIB=<scratch>/rlib Rscript tools/pedigreeComparison/runDrawing.R
## Writes results/drawingLinks.csv (one row per pedigree, package and
## animal) and results/drawingSummary.csv (one row per pedigree and
## package). kinship2, Pedixplorer and ggpedigree get each animal with one
## known parent a placeholder for the other (completeParentage()), as they
## refuse it otherwise; nprcgenekeepr gets the pedigree as it is. Each is
## compared with the pedigree it was given.
# nolint start: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "setupComparison.R"))
source(file.path("tools", "pedigreeComparison", "comparisonFormats.R"))
source(file.path("tools", "pedigreeComparison", "drawingTrace.R"))
source(file.path("tools", "pedigreeComparison", "drawingCapture.R"))
# nolint end
## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.
here <- file.path("tools", "pedigreeComparison")
imgDir <- file.path("docs", "research", "pedigree-package-comparison-2026-11")
dir.create(imgDir, showWarnings = FALSE)

## Canvas per pedigree, the same for all four packages.
pedigrees <- list(
  lacy1989Ped = c(900L, 600L), smallPed = c(1200L, 800L),
  features = c(1200L, 800L), samplePed = c(1600L, 900L),
  rhesus375 = c(3600L, 1500L)
)
packages <- c(
  kinship2 = "drawKinship2", Pedixplorer = "drawPedixplorer",
  ggpedigree = "drawGgpedigree", nprcgenekeepr = "drawNprcgenekeepr"
)

loadPedigree <- function(name) {
  if (identical(name, "features")) {
    return(featurePedigree())
  }
  list(
    ped = readComparisonPedigree(file.path(here, "data", paste0(name, ".csv"))),
    twins = NULL
  )
}

## Run one capture, keeping its warnings and messages as notes.
captureOne <- function(fn, ped, file, twins, size) {
  notes <- character()
  d <- withCallingHandlers(
    tryCatch(
      match.fun(fn)(ped, file,
        twins = twins, width = size[1L],
        height = size[2L]
      ),
      error = function(e) e
    ),
    warning = function(w) {
      notes <<- c(notes, paste("warning:", conditionMessage(w)))
      invokeRestart("muffleWarning")
    },
    message = function(m) {
      notes <<- c(notes, paste("message:", trimws(conditionMessage(m))))
      invokeRestart("muffleMessage")
    }
  )
  list(d = d, notes = unique(notes))
}

## The four pictures of one pedigree in a 2 x 2 grid, each scaled to fit
## its panel; a package that refused gets its message instead.
sideBySide <- function(files, titles, failures, out, size) {
  grDevices::png(out, size[1L], size[2L])
  ## The device closes at the end, so its settings end with it.
  # nolint start: undesirable_function_linter.
  graphics::par(mfrow = c(2L, 2L), mar = c(0.5, 0.5, 3.0, 0.5))
  for (k in seq_along(titles)) {
    graphics::plot.new()
    graphics::plot.window(c(0.0, 1.0), c(0.0, 1.0))
    if (file.exists(files[k])) {
      img <- png::readPNG(files[k])
      ar <- dim(img)[2L] / dim(img)[1L]
      pin <- graphics::par("pin")
      pa <- pin[1L] / pin[2L]
      w <- if (ar > pa) 1.0 else ar / pa
      h <- if (ar > pa) pa / ar else 1.0
      graphics::rasterImage(img, (1.0 - w) / 2.0, (1.0 - h) / 2.0,
        (1.0 + w) / 2.0, (1.0 + h) / 2.0)
      graphics::rect((1.0 - w) / 2.0, (1.0 - h) / 2.0, (1.0 + w) / 2.0,
        (1.0 + h) / 2.0, border = "grey70")
    } else {
      graphics::text(0.5, 0.5, strwrap(failures[k], 60L), cex = 1.3)
    }
    graphics::title(titles[k], cex.main = 2.0)
  }
  # nolint end
  grDevices::dev.off()
}

linkRows <- list()
summaryRows <- list()
for (name in names(pedigrees)) {
  size <- pedigrees[[name]]
  input <- loadPedigree(name)
  files <- file.path(imgDir, sprintf("%s_%s.png", name, names(packages)))
  failures <- character(length(packages))
  for (k in seq_along(packages)) {
    package <- names(packages)[k]
    ped <- input$ped
    given <- "as it is"
    if (!identical(package, "nprcgenekeepr")) {
      full <- completeParentage(ped)
      if (nrow(full) > nrow(ped)) given <- "placeholder parents added"
      ped <- full
    }
    cat(name, package, "... ")
    r <- captureOne(packages[[k]], ped, files[k], input$twins, size)
    if (inherits(r$d, "error")) {
      failures[k] <- paste(package, "refused:", conditionMessage(r$d))
      unlink(files[k])
      cat("refused\n")
      summaryRows[[length(summaryRows) + 1L]] <- data.frame(
        pedigree = name, package = package, input = given,
        animals = nrow(ped), drawn = NA_integer_, right = NA_integer_,
        plusOthers = NA_integer_, wrong = NA_integer_, missing = NA_integer_,
        notDrawn = NA_integer_,
        extra = NA_integer_, settings = "",
        notes = paste(c(failures[k], r$notes), collapse = " || ")
      )
      next
    }
    d <- r$d
    links <- drawnParentLinks(d$symbols, d$segments, d$tol)
    cmp <- compareDrawnLinks(links, ped, unique(d$symbols$id))
    linkRows[[length(linkRows) + 1L]] <- cbind(
      pedigree = name, package = package, cmp
    )
    n <- function(s) sum(cmp$status == s)
    summaryRows[[length(summaryRows) + 1L]] <- data.frame(
      pedigree = name, package = package, input = given,
      animals = nrow(ped), drawn = length(unique(d$symbols$id)),
      right = n("right"), plusOthers = n("plus others"), wrong = n("wrong"),
      missing = n("missing"),
      notDrawn = n("not drawn"), extra = n("extra"),
      settings = d$settings, notes = paste(r$notes, collapse = " || ")
    )
    cat(sprintf(
      paste(
        "right %d, plus others %d, wrong %d, missing %d, not drawn %d,",
        "extra %d\n"
      ),
      n("right"), n("plus others"), n("wrong"), n("missing"),
      n("not drawn"), n("extra")
    ))
  }
  sideBySide(
    files, names(packages), failures,
    file.path(imgDir, sprintf("%s_sideBySide.png", name)),
    c(2L * min(size[1L], 1600L), 2L * round(min(size[1L], 1600L) *
      size[2L] / size[1L]) + 120L)
  )
}
links <- do.call(rbind, linkRows)
summary <- do.call(rbind, summaryRows)
summary$commit <- comparisonVersions()[["commit"]]
utils::write.csv(links, file.path(here, "results", "drawingLinks.csv"),
  row.names = FALSE
)
utils::write.csv(summary, file.path(here, "results", "drawingSummary.csv"),
  row.names = FALSE
)
print(comparisonVersions())
# nolint end
