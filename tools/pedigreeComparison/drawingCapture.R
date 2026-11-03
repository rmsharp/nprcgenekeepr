## The Phase 2 drawing captures (docs/planning/standalone-pedigree-package-
## plan.md, Phase 2). Each draw*() function draws `ped` with one package and
## writes the picture to `file` (PNG). `ped` is a comparison pedigree (id,
## sire, dam, sex M/F/U/H; comparisonFormats.R), optionally with condition
## columns named affected* (logical) and a logical `deceased`; `twins` is
## NULL or a table of id1, id2 and code ("MZ twin", "DZ twin", "UZ twin").
## Each returns what it drew: list(symbols, segments, tol, settings), the
## two tables drawnParentLinks() reads (drawingTrace.R), the tolerance its
## coordinates need, and a note of any setting changed from the package's
## defaults. Needs comparisonFormats.R sourced and the packages on the
## library path. Tests: tests/test_drawingCapture.R.

conditionColumns <- function(ped) grep("^affected", names(ped), value = TRUE)

## An animal without a finite position was not drawn, and is left out.
symbolTable <- function(id, x, y, w, h) {
  s <- data.frame(
    id = as.character(id), x = as.numeric(x), y = as.numeric(y),
    w = rep_len(as.numeric(w), length(id)),
    h = rep_len(as.numeric(h), length(id)), stringsAsFactors = FALSE
  )
  s[is.finite(s$x) & is.finite(s$y), , drop = FALSE]
}

segmentTable <- function(x0, y0, x1, y1, dashed) {
  s <- data.frame(
    x0 = as.numeric(x0), y0 = as.numeric(y0), x1 = as.numeric(x1),
    y1 = as.numeric(y1), dashed = rep_len(as.logical(dashed), length(x0))
  )
  s[stats::complete.cases(s), , drop = FALSE]
}

## A line type that is drawn but not solid.
isDashed <- function(lty) !(as.character(lty) %in% c("1", "solid"))
isBlank <- function(lty) as.character(lty) %in% c("0", "blank")

## ---- kinship2 -------------------------------------------------------------

## The straight lines in a recorded base-graphics display list: every
## segments() call and every lines() call (drawn as a run of segments).
displayListLines <- function(recorded) {
  rows <- lapply(recorded[[1L]], function(entry) {
    a <- entry[[2L]]
    f <- a[[1L]]
    name <- if (inherits(f, "NativeSymbolInfo")) f$name else ""
    if (identical(name, "C_segments")) {
      n <- max(lengths(a[2L:5L]))
      lty <- rep_len(a[[7L]], n)
      keep <- !isBlank(lty)
      segmentTable(
        rep_len(a[[2L]], n)[keep], rep_len(a[[3L]], n)[keep],
        rep_len(a[[4L]], n)[keep], rep_len(a[[5L]], n)[keep],
        isDashed(lty)[keep]
      )
    } else if (identical(name, "C_plotXY") && identical(a[[3L]], "l") &&
                 !isBlank(a[[5L]]) && length(a[[2L]]$x) > 1L) {
      x <- a[[2L]]$x
      y <- a[[2L]]$y
      m <- length(x)
      segmentTable(x[-m], y[-m], x[-1L], y[-1L], isDashed(a[[5L]]))
    } else {
      NULL
    }
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

drawKinship2 <- function(ped, file, twins = NULL, width = 1600L,
                         height = 1000L) {
  k <- toKinship2(ped) # nolint: object_usage_linter.
  args <- list(id = k$id, dadid = k$dadid, momid = k$momid, sex = k$sex)
  cond <- conditionColumns(ped)
  if (length(cond) > 0L) {
    args$affected <- vapply(ped[cond], as.integer, integer(nrow(ped)))
  }
  if ("deceased" %in% names(ped)) args$status <- as.integer(ped$deceased)
  if (!is.null(twins)) {
    args$relation <- data.frame(
      id1 = twins$id1, id2 = twins$id2,
      code = match(twins$code, c("MZ twin", "DZ twin", "UZ twin"))
    )
  }
  po <- do.call(kinship2::pedigree, args)
  grDevices::png(file, width, height)
  grDevices::dev.control("enable")
  drawn <- graphics::plot(po)
  recorded <- grDevices::recordPlot()
  grDevices::dev.off()
  pl <- drawn$plist
  at <- which(pl$nid > 0L, arr.ind = TRUE)
  symbols <- symbolTable(
    po$id[pl$nid[at]], pl$pos[at], at[, 1L] + drawn$boxh / 2.0,
    drawn$boxw, drawn$boxh
  )
  list(
    symbols = symbols, segments = displayListLines(recorded), tol = 1.0e-6,
    settings = "plot.pedigree() defaults"
  )
}

## ---- Pedixplorer ----------------------------------------------------------

## Pedixplorer's plot data for `pp` on the open device, at its default
## settings where it accepts them: force = TRUE only when its alignment
## refuses (its message suggests it), smaller labels only when it says
## "reduce cex". Returns list(d, cex, force); stops on any other refusal.
pedixplorerPlotData <- function(pp) {
  attempt <- function(cex, force) {
    tryCatch(Pedixplorer::ped_to_plotdf(pp, cex = cex, force = force),
      error = function(e) e
    )
  }
  force <- FALSE
  for (cex in c(1.0, 0.5, 0.25, 0.125)) {
    d <- attempt(cex, force)
    if (!force && inherits(d, "error") &&
          grepl("kindepth", conditionMessage(d), fixed = TRUE)) {
      force <- TRUE
      d <- attempt(cex, force)
    }
    if (!inherits(d, "error") ||
          !grepl("reduce cex", conditionMessage(d), fixed = TRUE)) {
      break
    }
  }
  if (inherits(d, "error")) stop(d)
  list(d = d, cex = cex, force = force)
}

## Pedixplorer::Pedigree() refuses an id with an underscore, so ids are
## drawn with "." in its place: each animal's key, in `ped`'s order.
pedixplorerKey <- function(ped) {
  key <- gsub("_", ".", ped$id, fixed = TRUE)
  if (anyDuplicated(key) > 0L) stop("ids clash once '_' becomes '.'")
  key
}

## Pedixplorer's input for `ped`, on those keys.
pedixplorerFrame <- function(ped, key = pedixplorerKey(ped)) {
  x <- toPedixplorer(ped) # nolint: object_usage_linter.
  x$id <- key
  x$dadid <- key[match(ped$sire, ped$id)]
  x$momid <- key[match(ped$dam, ped$id)]
  x
}

## Draw Pedixplorer's plot data `d` (from ped_to_plotdf()) on the open device.
plotPedixplorerData <- function(d) {
  Pedixplorer::plot_fromdf(d$df,
    usr = d$par_usr$usr, boxw = d$par_usr$boxw, boxh = d$par_usr$boxh
  )
}

## The ids are handed back as given.
drawPedixplorer <- function(ped, file, twins = NULL, width = 1600L,
                            height = 1000L) {
  key <- pedixplorerKey(ped)
  x <- pedixplorerFrame(ped, key)
  cond <- conditionColumns(ped)
  for (cc in cond) x[[cc]] <- ped[[cc]]
  if ("deceased" %in% names(ped)) x$deceased <- ped$deceased
  args <- list(obj = x)
  if (length(cond) > 0L) args$col_aff <- cond
  if (!is.null(twins)) {
    args$rel_df <- data.frame(
      id1 = key[match(twins$id1, ped$id)],
      id2 = key[match(twins$id2, ped$id)], code = twins$code
    )
  }
  pp <- suppressWarnings(do.call(Pedixplorer::Pedigree, args))
  if (is.data.frame(pp)) stop("Pedixplorer::Pedigree() refused the pedigree")
  ## Its plot() draws one family, the first in data order; draw the largest,
  ## subset the way plot() subsets.
  fam <- Pedixplorer::famid(Pedixplorer::ped(pp))
  settings <- character()
  if (length(unique(fam)) > 1L) {
    famToPlot <- names(which.max(table(fam)))
    pp <- pp[fam == famToPlot]
    settings <- sprintf(
      "the largest of %d families (plot() draws the first)",
      length(unique(fam))
    )
  }
  grDevices::png(file, width, height)
  on.exit(grDevices::dev.off())
  plotData <- pedixplorerPlotData(pp)
  d <- plotData$d
  if (plotData$force) {
    settings <- c(settings, "force = TRUE (refused by default: kindepth)")
  }
  if (plotData$cex < 1.0) {
    settings <- c(settings, sprintf("label size cex = %g", plotData$cex))
  }
  plotPedixplorerData(d)
  df <- d$df
  first <- grepl("^(square|circle|diamond|triangle)_[0-9]+_1$", df$type)
  tipId <- sub(".*?<b>(.*?)</b>.*", "\\1", df$tips[first], perl = TRUE)
  back <- ped$id[match(tipId, key)]
  symbols <- symbolTable(
    back, df$x0[first], df$y0[first] + d$par_usr$boxh / 2.0,
    d$par_usr$boxw, d$par_usr$boxh
  )
  lines <- df[df$type %in% c("segments", "arc"), , drop = FALSE]
  segments <- segmentTable(
    lines$x0, lines$y0, lines$x1, lines$y1,
    lines$type == "arc" | isDashed(lines$lty)
  )
  list(
    symbols = symbols, segments = segments, tol = 2.0e-3,
    settings = paste(settings, collapse = "; ")
  )
}

## ---- ggpedigree -----------------------------------------------------------

## ggpedigree's input for `ped`: BGmisc's columns, sex 1 for male and 0 for
## female (U and H: unknown, NA), all in one family.
ggpedigreeFrame <- function(ped) {
  b <- toBGmisc(ped) # nolint: object_usage_linter.
  b$sex <- unname(c(M = 1L, F = 0L)[b$sex])
  b$famID <- 1L
  b
}

drawGgpedigree <- function(ped, file, twins = NULL, width = 1600L,
                           height = 1000L) {
  b <- ggpedigreeFrame(ped)
  args <- list(personID = "ID", code_male = 1L)
  cond <- conditionColumns(ped)
  if (length(cond) >= 1L) {
    b$status <- as.integer(ped[[cond[1L]]])
    args$status_column <- "status"
  }
  if (length(cond) >= 2L) {
    b$overlay <- as.integer(ped[[cond[2L]]])
    args$overlay_column <- "overlay"
  }
  if (!is.null(twins)) {
    b$twinID <- NA_character_
    b$zygosity <- NA_character_
    i1 <- match(twins$id1, b$ID)
    i2 <- match(twins$id2, b$ID)
    b$twinID[i1] <- twins$id2
    b$twinID[i2] <- twins$id1
    b$zygosity[c(i1, i2)] <- rep(sub(" twin", "", twins$code, fixed = TRUE), 2L)
  }
  args$ped <- b
  g <- suppressMessages(do.call(ggpedigree::ggPedigree, args))
  ggplot2::ggsave(file, g,
    width = width / 100.0, height = height / 100.0,
    dpi = 100.0
  )
  built <- ggplot2::ggplot_build(g)$data
  isSegment <- vapply(g$layers, function(l) {
    inherits(l$geom, "GeomSegment") && !inherits(l$geom, "GeomCurve")
  }, logical(1L))
  isCurve <- vapply(g$layers, function(l) inherits(l$geom, "GeomCurve"), TRUE)
  pieces <- lapply(which(isSegment | isCurve), function(i) {
    s <- built[[i]]
    lty <- if ("linetype" %in% names(s)) s$linetype else rep(1L, nrow(s))
    ## The y axis is reversed: built y is minus the generation row.
    segmentTable(s$x, -s$y, s$xend, -s$yend, isCurve[i] | isDashed(lty))
  })
  gd <- g$data
  list(
    symbols = symbolTable(gd$ID, gd$x_pos, gd$y_pos, 0.0, 0.0),
    segments = do.call(rbind, pieces), tol = 1.0e-6,
    settings = "ggPedigree() defaults"
  )
}

## ---- nprcgenekeepr --------------------------------------------------------

## The widget's own nodes and edges are what the browser draws; the picture
## is a Chrome screenshot of the widget saved as a web page.
drawNprcgenekeepr <- function(ped, file, twins = NULL, width = 1600L,
                              height = 1000L) {
  p <- ped
  p$gen <- findGeneration(p$id, p$sire, p$dam) # nolint: object_usage_linter.
  if ("deceased" %in% names(p)) {
    p$status <- ifelse(p$deceased, "DECEASED", "ALIVE")
    p$deceased <- NULL
  }
  # nolint next: object_usage_linter.
  layout <- suppressWarnings(makePedigreeMatingLayout(p,
    twinRelations = twins
  ))
  widget <- drawPedigreeDiagram(layout) # nolint: object_usage_linter.
  nodes <- widget$x$nodes
  edges <- widget$x$edges
  real <- layout$duplicateToReal
  animal <- nodes$id %in% c(p$id, names(real))
  ids <- ifelse(nodes$id %in% names(real), real[nodes$id], nodes$id)
  symbols <- symbolTable(
    ids[animal], nodes$x[animal], nodes$y[animal], 0.0, 0.0
  )
  from <- match(edges$from, nodes$id)
  to <- match(edges$to, nodes$id)
  dashed <- vapply(edges$dashes, function(d) !identical(d, FALSE), TRUE)
  segments <- segmentTable(
    nodes$x[from], nodes$y[from], nodes$x[to], nodes$y[to], dashed
  )
  widget$width <- width
  widget$height <- height
  page <- tempfile(fileext = ".html")
  htmlwidgets::saveWidget(widget, page, selfcontained = TRUE)
  session <- chromote::ChromoteSession$new(width = width, height = height)
  on.exit(session$close(), add = TRUE)
  session$go_to(paste0("file://", page), delay = 2.0)
  session$screenshot(filename = file, selector = "html", show = FALSE)
  list(
    symbols = symbols, segments = segments, tol = 1.0e-6,
    settings = "drawPedigreeDiagram() defaults"
  )
}
