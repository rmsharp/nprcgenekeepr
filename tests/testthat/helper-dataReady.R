## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## A tab tells the page its results are ready with the "setDataReady" custom
## message, which the browser tests wait on (inst/www/js/data-ready.js).
## signalDataReady() (R/dataReady.R) sends it; until the data-ready plan's
## Phase 4, a tab not yet converted sends the same message by hand
## (docs/planning/data-ready-signal-plan.md). Shiny's own test session drops
## custom messages (sendCustomMessage is a no-op there), so a server test of
## the signal runs on a test session that keeps them (S1170, S1171).

## A Shiny test session that keeps every custom message it is sent. Pass
## $session to shiny::testServer(session = ); $sent$messages holds the
## messages, oldest first.
recordingSession <- function() {
  session <- shiny::MockShinySession$new()
  sent <- new.env(parent = emptyenv())
  sent$messages <- list()
  unlockBinding("sendCustomMessage", session)
  session$sendCustomMessage <- function(type, message) {
    sent$messages[[length(sent$messages) + 1L]] <-
      list(type = type, message = message)
    invisible()
  }
  lockBinding("sendCustomMessage", session)
  list(session = session, sent = sent)
}

## The "data ready" messages a recording session has kept, oldest first.
dataReadySignals <- function(sent) {
  Filter(function(m) identical(m$type, "setDataReady"), sent$messages)
}

## The one message a tab sends when its results are ready: "data ready" to
## its own container. Call it inside testServer(), where session is the tab's.
## Built by hand on purpose, never by calling signalDataReady(): the tests
## would then compare that function with itself (plan section 2.4).
dataReadyMessage <- function(session) {
  list(
    type = "setDataReady",
    message = list(selector = paste0("#", session$ns("moduleContainer")),
                   ready = TRUE)
  )
}

## Runs a tab that sends the signal from an observer once its data is there
## (S1175). The tab starts on a recording session with args[[dataArg]] a
## reactive holding NULL, and the session flushes; when value is not NULL,
## value then arrives in that reactive and the session flushes again. An
## observer runs only on a flush, so flushing before the data arrives makes
## "no signal" mean the tab held it back, not that the observer never ran.
## setup(session), when given, runs first (inputs the tab reads). Returns the
## "data ready" messages sent and the one message the tab should send, to its
## own container.
dataReadyOnArrival <- function(server, args, dataArg, value = NULL,
                               setup = NULL) {
  data <- shiny::reactiveVal(NULL)
  args[[dataArg]] <- data
  rec <- recordingSession()
  out <- new.env(parent = emptyenv())

  shiny::testServer(server, args = args, session = rec$session, {
    if (!is.null(setup)) setup(session)
    session$flushReact()
    if (!is.null(value)) {
      data(value)
      session$flushReact()
    }
    out$expected <- dataReadyMessage(session)
  })

  list(signals = dataReadySignals(rec$sent), expected = out$expected)
}

## Runs a tab that sends the signal once an input arrives: a file upload or a
## button press (S1176). The tab starts on a recording session; setup(session),
## when given, sets the inputs the tab reads, and the session flushes, so the
## tab's observers have run before the trigger. When inputs is not NULL, that
## named list of inputs then arrives (session$setInputs() flushes). Returns
## the "data ready" messages sent and the one message the tab should send, to
## its own container.
dataReadyOnInput <- function(server, args, inputs = NULL, setup = NULL) {
  rec <- recordingSession()
  out <- new.env(parent = emptyenv())

  shiny::testServer(server, args = args, session = rec$session, {
    if (!is.null(setup)) setup(session)
    session$flushReact()
    if (!is.null(inputs)) do.call(session$setInputs, inputs)
    out$expected <- dataReadyMessage(session)
  })

  list(signals = dataReadySignals(rec$sent), expected = out$expected)
}
