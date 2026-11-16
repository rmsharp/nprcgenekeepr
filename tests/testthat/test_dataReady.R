## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Each tab tells the page its results are ready in two halves: its UI puts
## the page in a box, and its server sends a message naming that box, which
## inst/www/js/data-ready.js marks ready. dataReadyContainer() builds the box
## and signalDataReady() sends the message, both in R/dataReady.R
## (docs/planning/data-ready-signal-plan.md, sections 3 and 5). The message
## tests run on a test session that keeps custom messages (recordingSession(),
## dataReadySignals() and dataReadyMessage() are in helper-dataReady.R).

# --- dataReadyContainer(): the box ------------------------------------------

test_that("dataReadyContainer() opens with the box's id, data-ready and data-module, the content inside", {
  html <- as.character(dataReadyContainer(shiny::NS("tab"), "pyramid",
                                          shiny::h3("x")))
  expect_true(startsWith(html, paste0(
    '<div id="tab-moduleContainer" data-ready="false" ',
    'data-module="pyramid">'
  )), info = html)
  expect_true(grepl("<h3>x</h3>", html, fixed = TRUE), info = html)
})

test_that("dataReadyContainer() renders the box the tabs built by hand, its content in order", {
  ns <- shiny::NS("tab")
  content <- list(shiny::h3("a"), shiny::p("b"), shiny::span("c"))
  built <- do.call(dataReadyContainer, c(list(ns, "pyramid"), content))
  byHand <- do.call(shiny::div, c(list(id = ns("moduleContainer"),
                                       `data-ready` = "false",
                                       `data-module` = "pyramid"),
                                  content))
  expect_identical(as.character(built), as.character(byHand))

  html <- as.character(built)
  at <- vapply(c("<h3>a</h3>", "<p>b</p>", "<span>c</span>"),
               function(x) as.integer(regexpr(x, html, fixed = TRUE)),
               integer(1L))
  expect_true(all(at > 0L), info = html)
  expect_false(is.unsorted(at), info = html)
})

test_that("dataReadyContainer() takes a nested namespace's id", {
  ns <- shiny::NS(shiny::NS("outer")("tab"))
  html <- as.character(dataReadyContainer(ns, "pyramid"))
  expect_true(startsWith(html, '<div id="outer-tab-moduleContainer" '),
              info = html)
})

test_that("dataReadyContainer() stops with R's own message when module is missing", {
  # The message is matched: an expect_error() with no pattern would also pass
  # while the function does not exist.
  expect_error(dataReadyContainer(shiny::NS("tab")),
               'argument "module" is missing', fixed = TRUE)
})

# --- signalDataReady(): the message -----------------------------------------

## A module server that does nothing, so a test can call signalDataReady()
## with a real module session.
emptyModuleServer <- function(id) {
  shiny::moduleServer(id, function(input, output, session) NULL)
}

test_that("signalDataReady() sends exactly one data-ready message, to the tab's own box", {
  rec <- recordingSession()
  out <- new.env(parent = emptyenv())

  shiny::testServer(emptyModuleServer, args = list(id = "tab"),
                    session = rec$session, {
    signalDataReady(session)
    out$expected <- dataReadyMessage(session)
  })

  expect_identical(rec$sent$messages, list(out$expected))
  expect_identical(out$expected$message$selector, "#tab-moduleContainer")
})

test_that("signalDataReady() returns NULL invisibly", {
  rec <- recordingSession()
  out <- new.env(parent = emptyenv())

  shiny::testServer(emptyModuleServer, args = list(id = "tab"),
                    session = rec$session, {
    out$result <- withVisible(signalDataReady(session))
  })

  expect_null(out$result$value)
  expect_false(out$result$visible)
})

test_that("signalDataReady() names each tab's own box", {
  ids <- c("first", "second")
  selectors <- vapply(ids, function(id) {
    rec <- recordingSession()
    shiny::testServer(emptyModuleServer, args = list(id = id),
                      session = rec$session, signalDataReady(session))
    signals <- dataReadySignals(rec$sent)
    expect_length(signals, 1L)
    signals[[1L]]$message$selector
  }, character(1L))

  expect_identical(unname(selectors),
                   c("#first-moduleContainer", "#second-moduleContainer"))
})

test_that("signalDataReady() stops with R's own message when session is NULL", {
  expect_error(signalDataReady(NULL), "attempt to apply non-function",
               fixed = TRUE)
})

test_that("the box's id is the message's selector without its #", {
  rec <- recordingSession()
  out <- new.env(parent = emptyenv())

  shiny::testServer(emptyModuleServer, args = list(id = "tab"),
                    session = rec$session, {
    out$box <- dataReadyContainer(session$ns, "pyramid")
    signalDataReady(session)
  })

  signals <- dataReadySignals(rec$sent)
  expect_length(signals, 1L)
  expect_identical(paste0("#", out$box$attribs$id),
                   signals[[1L]]$message$selector)
})

# --- The 12 tabs' pages -----------------------------------------------------

## The 12 tabs that tell the page their results are ready, each UI function
## with its data-module value. The Input tab's value is "input", though its id
## in the app is "dataInput" (R/appUI.R), so the value is given, not derived.
dataReadyTabs <- c(
  modBreedingGroupsUI = "breedingGroups",
  modCrossCenterIdentityUI = "crossCenterIdentity",
  modDeidentifiedExportUI = "deidentifiedExport",
  modGeneticDiversityUI = "geneticDiversity",
  modGeneticValueUI = "geneticValue",
  modInputUI = "input",
  modMarkerGeneticsUI = "markerGenetics",
  modMatePairUI = "matePair",
  modPedigreeUI = "pedigree",
  modPyramidUI = "pyramid",
  modSnapshotTrendsUI = "snapshotTrends",
  modSummaryStatsUI = "summaryStats"
)

test_that("every tab's page opens with its data-ready box", {
  for (ui in names(dataReadyTabs)) {
    html <- as.character(get(ui)("t"))
    expect_true(startsWith(html, sprintf(
      '<div id="t-moduleContainer" data-ready="false" data-module="%s">',
      dataReadyTabs[[ui]]
    )), info = ui)
  }
})

# --- The scan: only R/dataReady.R builds the box and the message -------------

## The three tokens that build the box or the message, as R's parser reads
## them: the strings "setDataReady" and "moduleContainer" and the argument
## name `data-ready`. Comments and longer strings such as "data-ready.js" are
## not these tokens.
dataReadyTokenNames <- c("setDataReady", "moduleContainer", "data-ready")

## For each R file in rDir that holds any of the three tokens, how many of
## each it holds.
countDataReadyTokens <- function(rDir) {
  files <- list.files(rDir, pattern = "\\.[Rr]$", full.names = TRUE)
  counts <- lapply(files, function(f) {
    pd <- utils::getParseData(parse(f, keep.source = TRUE,
                                    encoding = "UTF-8"))
    pd <- pd[pd$terminal &
               pd$token %in% c("STR_CONST", "SYMBOL_SUB", "SYMBOL"), ]
    bare <- gsub("^[\"'`]|[\"'`]$", "", pd$text)
    stats::setNames(
      vapply(dataReadyTokenNames, function(tok) sum(bare == tok), integer(1L)),
      dataReadyTokenNames
    )
  })
  names(counts) <- basename(files)
  Filter(function(x) any(x > 0L), counts)
}

## One line per file: its name and its three counts.
describeDataReadyCounts <- function(counts) {
  vapply(names(counts), function(f) {
    paste0(f, ": ", paste(names(counts[[f]]), counts[[f]], collapse = ", "))
  }, character(1L), USE.NAMES = FALSE)
}

## The files still to convert, each with its counts at 9530243d4 (plan
## section 2.6). Each phase takes its files off; Phase 4 empties the list.
dataReadyCounts <- function(setDataReady, moduleContainer, dataReady) {
  stats::setNames(c(setDataReady, moduleContainer, dataReady),
                  dataReadyTokenNames)
}
dataReadyAllowlist <- list(
  modBreedingGroups.R = dataReadyCounts(1L, 2L, 1L),
  modCrossCenterIdentity.R = dataReadyCounts(1L, 2L, 1L),
  modDeidentifiedExport.R = dataReadyCounts(1L, 2L, 1L),
  modGeneticDiversity.R = dataReadyCounts(1L, 2L, 1L),
  modMarkerGenetics.R = dataReadyCounts(1L, 2L, 1L),
  modMatePair.R = dataReadyCounts(1L, 2L, 1L),
  modPedigree.R = dataReadyCounts(1L, 2L, 1L),
  modPyramid.R = dataReadyCounts(1L, 2L, 1L),
  modSnapshotTrends.R = dataReadyCounts(1L, 2L, 1L),
  modSummaryStats.R = dataReadyCounts(1L, 2L, 1L)
)

test_that("countDataReadyTokens() counts the three tokens and skips comments and other strings", {
  d <- tempfile("rdir")
  dir.create(d)
  on.exit(unlink(d, recursive = TRUE), add = TRUE)
  writeLines(c(
    'ui <- function(ns) div(id = ns("moduleContainer"), `data-ready` = "false")',
    "srv <- function(session) {",
    '  session$sendCustomMessage("setDataReady", list(',
    "    selector = paste0(\"#\", session$ns('moduleContainer'))))",
    "}"
  ), file.path(d, "tab.R"))
  writeLines(c(
    '# session$sendCustomMessage("setDataReady", ...) in a comment',
    'js <- "data-ready.js"',
    'other <- "moduleContainers"'
  ), file.path(d, "none.R"))

  expect_identical(countDataReadyTokens(d),
                   list(tab.R = dataReadyCounts(1L, 2L, 1L)))
})

test_that("no R/ file but R/dataReady.R builds the data-ready box or message, apart from the files still to convert", {
  rDir <- testthat::test_path("..", "..", "R")
  skip_if(!rSourceAvailable(rDir),
          "R/ source not available (installed package)")
  counts <- countDataReadyTokens(rDir)
  offenders <- setdiff(names(counts),
                       c("dataReady.R", names(dataReadyAllowlist)))
  expect_identical(offenders, character(0L), info = paste0(
    "Build the box with dataReadyContainer() and send the message with ",
    "signalDataReady() (R/dataReady.R) in:\n",
    paste(describeDataReadyCounts(counts[offenders]), collapse = "\n")
  ))
})

test_that("every file still to convert holds exactly its listed counts", {
  rDir <- testthat::test_path("..", "..", "R")
  skip_if(!rSourceAvailable(rDir),
          "R/ source not available (installed package)")
  counts <- countDataReadyTokens(rDir)
  for (f in names(dataReadyAllowlist)) {
    expect_identical(counts[[f]], dataReadyAllowlist[[f]], info = paste0(
      f, " changed: once it is converted, take it off dataReadyAllowlist"
    ))
  }
})
