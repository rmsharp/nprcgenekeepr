## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

#' The box a tab's page sits in, for the "data ready" signal
#'
#' Wraps a tab's page in the \code{div} whose \code{data-ready} attribute the
#' browser sets to \code{"true"} when \code{signalDataReady()} reports the
#' tab's results ready (\code{inst/www/js/data-ready.js}); the browser tests
#' wait on that attribute. Internal helper: the tabs build their box here, so
#' its id and the selector \code{signalDataReady()} sends cannot drift apart.
#'
#' @param ns the tab's namespace function, \code{shiny::NS(id)}.
#' @param module character vector of length 1, the tab's \code{data-module}
#' value.
#' @param ... the tab's page, passed to \code{div()} in order.
#' @return A \code{shiny.tag}, a \code{div} with \code{id}
#' \code{ns("moduleContainer")}, \code{data-ready="false"} and
#' \code{data-module} set to \code{module}.
#' @importFrom shiny div
#' @noRd
dataReadyContainer <- function(ns, module, ...) {
  div(
    id = ns("moduleContainer"),
    `data-ready` = "false",
    `data-module` = module,
    ...
  )
}

#' Tell the page a tab's results are ready
#'
#' Sends the \code{setDataReady} message that sets \code{data-ready="true"}
#' on the tab's box, the one \code{dataReadyContainer()} builds
#' (\code{inst/www/js/data-ready.js}). Internal helper.
#'
#' @param session the tab's \code{session} inside \code{moduleServer()}.
#' @return \code{NULL}, invisibly; called for the message it sends.
#' @noRd
signalDataReady <- function(session) {
  session$sendCustomMessage("setDataReady", list(
    selector = paste0("#", session$ns("moduleContainer")),
    ready = TRUE
  ))
  invisible(NULL)
}
