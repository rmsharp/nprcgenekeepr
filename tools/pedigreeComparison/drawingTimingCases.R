## The Phase 2 drawing-timing cases (docs/planning/standalone-pedigree-
## package-plan.md, Phase 2, second session): one per package and drawing
## form, from a comparison pedigree to a picture (PNG) or to a web page a
## browser draws (HTML). prepare(p, width, height) builds the package's input
## and is not timed; call(x, stem, width, height) is the timed drawing: it
## writes <stem>.png or <stem>.html and returns that file. A step a user must
## run first (building kinship2's or Pedixplorer's pedigree object,
## nprcgenekeepr's findGeneration()) is inside the timed call; converting the
## pedigree to each package's codes (comparisonFormats.R) is not. `loads`
## names the packages drawOne.R loads before the clock besides `package`, so
## that no timed call includes loading one. kinship2, Pedixplorer and
## ggpedigree get a placeholder for the missing parent of an animal with one
## known parent (completeParentage()), as in runDrawing.R; nprcgenekeepr gets
## the pedigree as it is. Needs comparisonFormats.R, drawingCapture.R and
## drawingTiming.R sourced first; the tests are in tests/test_drawingTiming.R.

drawingCase <- function(id, package, kind, loads, prepare, call) {
  list(
    id = id, package = package, kind = kind, loads = loads,
    prepare = prepare, call = call
  )
}

## The helpers come from the files sourced first, which lintr cannot see.
# nolint start: object_usage_linter.

## Pedixplorer checks its labels' room against the open device, so both its
## cases draw on a device of the canvas size.
withCanvas <- function(width, height, code) {
  grDevices::png(tempfile(fileext = ".png"), width, height)
  on.exit(grDevices::dev.off())
  code
}

## Pedixplorer's app call at the first label size it accepts.
## `...` goes to that call (align_parents).
pedixplorerAppCall <- function(pp, cex, ...) {
  appPlot <- get("app_plot_fct", asNamespace("Pedixplorer"))
  suppressWarnings(appPlot(pp, cex = cex, interactive = TRUE, ...))
}
pedixplorerAppCex <- function(pp) {
  for (cex in c(1.0, 0.5, 0.25, 0.125)) {
    w <- tryCatch(pedixplorerAppCall(pp, cex), error = function(e) e)
    if (!inherits(w, "error")) {
      return(cex)
    }
    if (!grepl("reduce cex", conditionMessage(w), fixed = TRUE)) stop(w)
  }
  stop(w)
}

drawingCases <- function() {
  list(
    drawingCase("k2_static", "kinship2", "static", character(),
      prepare = function(p, width, height) toKinship2(completeParentage(p)),
      call = function(x, stem, width, height) {
        po <- kinship2::pedigree(x$id, x$dadid, x$momid, x$sex)
        file <- paste0(stem, ".png")
        grDevices::png(file, width, height)
        on.exit(grDevices::dev.off())
        graphics::plot(po)
        file
      }
    ),
    drawingCase("pdx_static", "Pedixplorer", "static", character(),
      prepare = function(p, width, height) {
        x <- pedixplorerFrame(completeParentage(p))
        settings <- withCanvas(width, height, {
          pp <- suppressWarnings(Pedixplorer::Pedigree(x))
          pedixplorerPlotData(pp)
        })
        list(input = x, cex = settings$cex, force = settings$force)
      },
      call = function(x, stem, width, height) {
        pp <- suppressWarnings(Pedixplorer::Pedigree(x$input))
        file <- paste0(stem, ".png")
        grDevices::png(file, width, height)
        on.exit(grDevices::dev.off())
        d <- suppressWarnings(
          Pedixplorer::ped_to_plotdf(pp, cex = x$cex, force = x$force)
        )
        Pedixplorer::plot_fromdf(d$df,
          usr = d$par_usr$usr, boxw = d$par_usr$boxw, boxh = d$par_usr$boxh
        )
        file
      }
    ),
    drawingCase("pdx_plotly", "Pedixplorer", "browser",
      c("plotly", "htmlwidgets"),
      prepare = function(p, width, height) {
        x <- pedixplorerFrame(completeParentage(p))
        cex <- withCanvas(width, height, {
          pedixplorerAppCex(suppressWarnings(Pedixplorer::Pedigree(x)))
        })
        list(input = x, cex = cex)
      },
      call = function(x, stem, width, height) {
        widget <- withCanvas(width, height, {
          pp <- suppressWarnings(Pedixplorer::Pedigree(x$input))
          pedixplorerAppCall(pp, x$cex)
        })
        savePage(widget, stem, width, height)
      }
    ),
    drawingCase("ggp_static", "ggpedigree", "static", "ggplot2",
      prepare = function(p, width, height) {
        ggpedigreeFrame(completeParentage(p))
      },
      call = function(x, stem, width, height) {
        g <- suppressMessages(
          ggpedigree::ggPedigree(x, personID = "ID", code_male = 1L)
        )
        file <- paste0(stem, ".png")
        ggplot2::ggsave(file, g,
          width = width / 100.0, height = height / 100.0, dpi = 100.0
        )
        file
      }
    ),
    drawingCase("ggp_plotly", "ggpedigree", "browser",
      c("ggplot2", "plotly", "htmlwidgets"),
      prepare = function(p, width, height) {
        ggpedigreeFrame(completeParentage(p))
      },
      call = function(x, stem, width, height) {
        widget <- suppressMessages(
          ggpedigree::ggPedigreeInteractive(x, personID = "ID", code_male = 1L)
        )
        savePage(widget, stem, width, height)
      }
    ),
    drawingCase("npg_widget", "nprcgenekeepr", "browser",
      c("visNetwork", "htmlwidgets"),
      prepare = function(p, width, height) p,
      call = function(x, stem, width, height) {
        x$gen <- nprcgenekeepr::findGeneration(x$id, x$sire, x$dam)
        layout <- suppressWarnings(nprcgenekeepr::makePedigreeMatingLayout(x))
        widget <- nprcgenekeepr::drawPedigreeDiagram(layout)
        savePage(widget, stem, width, height)
      }
    ),
    ## Mark's ruling (S1125): Pedixplorer's parent alignment refuses the
    ## synthetic colonies and its warning suggests align_parents = FALSE, so
    ## these two draw with it off, at the default label size (a label-size
    ## trial before the clock would outlast drawOne.R's start limit at 2,000).
    drawingCase("pdx_static_unaligned", "Pedixplorer", "static", character(),
      prepare = function(p, width, height) {
        pedixplorerFrame(completeParentage(p))
      },
      call = function(x, stem, width, height) {
        pp <- suppressWarnings(Pedixplorer::Pedigree(x))
        file <- paste0(stem, ".png")
        grDevices::png(file, width, height)
        on.exit(grDevices::dev.off())
        d <- suppressWarnings(
          Pedixplorer::ped_to_plotdf(pp, align_parents = FALSE)
        )
        Pedixplorer::plot_fromdf(d$df,
          usr = d$par_usr$usr, boxw = d$par_usr$boxw, boxh = d$par_usr$boxh
        )
        file
      }
    ),
    drawingCase("pdx_plotly_unaligned", "Pedixplorer", "browser",
      c("plotly", "htmlwidgets"),
      prepare = function(p, width, height) {
        pedixplorerFrame(completeParentage(p))
      },
      call = function(x, stem, width, height) {
        widget <- withCanvas(width, height, {
          pp <- suppressWarnings(Pedixplorer::Pedigree(x))
          pedixplorerAppCall(pp, 1.0, align_parents = FALSE)
        })
        savePage(widget, stem, width, height)
      }
    )
  )
}
# nolint end
