# Tests for modGeneticValue.R - Genetic Value Analysis Shiny Module

# Slow shiny-module integration tests (many shiny::testServer() calls); skip on
# CRAN to keep check elapsed time within limits. They still run on CI and
# locally. The analytical functions exercised here have their own unit tests.
testthat::skip_on_cran()

# Helper function to create valid test pedigrees
# This ensures proper sex assignments (sires are male, dams are female)
# and that all parent references are valid
makeValidTestPed <- function(nFounders = 4, nOffspring = 6) {
  # Create founders: first half male, second half female
  nMaleFounders <- nFounders %/% 2
  nFemaleFounders <- nFounders - nMaleFounders

  founders <- data.frame(
    id = paste0("F", seq_len(nFounders)),
    sire = NA_character_,
    dam = NA_character_,
    sex = c(rep("M", nMaleFounders), rep("F", nFemaleFounders)),
    stringsAsFactors = FALSE
  )

  # Create offspring with valid sire/dam references
  if (nOffspring > 0) {
    maleFounders <- founders$id[founders$sex == "M"]
    femaleFounders <- founders$id[founders$sex == "F"]

    offspring <- data.frame(
      id = paste0("O", seq_len(nOffspring)),
      sire = rep(maleFounders, length.out = nOffspring),
      dam = rep(femaleFounders, length.out = nOffspring),
      sex = rep(c("M", "F"), length.out = nOffspring),
      stringsAsFactors = FALSE
    )

    ped <- rbind(founders, offspring)
  } else {
    ped <- founders
  }

  ped
}

test_that("modGeneticValueUI returns a shiny.tag object", {
  ui <- modGeneticValueUI("test")
  expect_true(inherits(ui, "shiny.tag"))
})

test_that("modGeneticValueUI contains expected elements", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  # Check for main heading
  expect_true(grepl("Genetic Value Analysis", ui_html))

  # Check for analysis options
  expect_true(grepl("Analysis Options", ui_html))
  expect_true(grepl("nIterations", ui_html))

  # Check for action button
  expect_true(grepl("runAnalysis", ui_html))

  # Check for tabs
  expect_true(grepl("Rankings", ui_html))
  expect_true(grepl("Visualizations", ui_html))
  expect_true(grepl("Summary", ui_html))
})

test_that("modGeneticValueUI uses correct namespace", {
  ui <- modGeneticValueUI("gvNamespace")
  ui_html <- as.character(ui)

  # Input IDs should be namespaced
  expect_true(grepl("gvNamespace-nIterations", ui_html))
  expect_true(grepl("gvNamespace-runAnalysis", ui_html))
  expect_true(grepl("gvNamespace-topN", ui_html))
})

test_that("modGeneticValueUI has download button", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("downloadRankings", ui_html))
})

test_that("modGeneticValueUI includes informational panel", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  # Check for info panel content
  expect_true(grepl("Mean Kinship", ui_html))
  expect_true(grepl("Genome Uniqueness", ui_html))
})

test_that("modGeneticValueServer returns expected reactive list", {
  skip_if_not_installed("shiny")

  test_ped <- data.frame(
    id = c("A", "B", "C", "D", "E"),
    sire = c(NA, NA, "A", "A", "B"),
    dam = c(NA, NA, "B", NA, NA),
    sex = c("M", "F", "F", "M", "F"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      # Check return value structure
      result <- session$getReturned()
      expect_true(is.list(result))
      expect_true("geneticValues" %in% names(result))
      expect_true("topAnimals" %in% names(result))
      expect_true("nAnalyzed" %in% names(result))

      # Each component should be reactive
      expect_true(is.function(result$geneticValues))
      expect_true(is.function(result$topAnimals))
      expect_true(is.function(result$nAnalyzed))
    }
  )
})

test_that("modGeneticValueServer handles input changes", {
  skip_if_not_installed("shiny")

  test_ped <- data.frame(
    id = paste0("Animal", 1:20),
    sire = c(rep(NA, 10), paste0("Animal", 1:10)),
    dam = c(rep(NA, 10), paste0("Animal", 11:20)),
    sex = rep(c("M", "F"), 10),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      # Set various inputs
      session$setInputs(nIterations = 1000)
      expect_equal(input$nIterations, 1000)

      session$setInputs(topN = 15)
      expect_equal(input$topN, 15)
    }
  )
})

# ============================================================================
# Server Tests - gvResults eventReactive
# ============================================================================

test_that("modGeneticValueServer gvResults triggers on runAnalysis", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(topN = 10)

      # Trigger the analysis
      session$setInputs(runAnalysis = 1)

      # Check that results were created
      results <- gvResults()
      expect_true(is.data.frame(results))
      expect_true(nrow(results) > 0)
    }
  )
})

test_that("modGeneticValueServer gvResults contains expected columns", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 9)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      expect_true("id" %in% names(results))
      # reportGV returns indivMeanKin, not meanKinship
      expect_true("indivMeanKin" %in% names(results))
      # reportGV returns gu, not genomeUniqueness
      expect_true("gu" %in% names(results))
      expect_true("rank" %in% names(results))
    }
  )
})

test_that("modGeneticValueServer gvResults rank is sequential", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 10, nOffspring = 20)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      expect_equal(results$rank, seq_len(nrow(results)))
    }
  )
})

# ============================================================================
# Server Tests - rankScheme (issue #125 Slice 1)
# ============================================================================

test_that("modGeneticValueServer rankScheme = 'categorical' displays orderReport's native tiered order, not the combined score (#125 Slice 1)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 16)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(rankScheme = "categorical")
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      native <- fullResults()$report

      expect_identical(as.character(results$id), as.character(native$id))
      expect_identical(results$rank, native$rank)
      expect_identical(results$value, native$value)
    }
  )
})

## S1167: the tab's default Combined order comes from the exported
## rankCombined(), so a script and the app give the same table. The stand-in
## below answers differently from the real rule (reversed order, a marker
## column), so the tab can only return its answer by calling it.
test_that("modGeneticValueServer's default Combined scheme returns rankCombined()'s answer for reportGV()'s report (S1167)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 16)
  recorder <- new.env(parent = emptyenv())
  recorder$calls <- 0L
  recorder$input <- NULL
  local_mocked_bindings(
    rankCombined = function(report) {
      recorder$calls <- recorder$calls + 1L
      recorder$input <- report
      out <- report[rev(seq_len(nrow(report))), ]
      out$rank <- seq_len(nrow(out))
      out$standIn <- TRUE
      out
    }
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      native <- fullResults()$report

      expect_identical(recorder$calls, 1L)
      expect_identical(recorder$input, native)
      expect_true(isTRUE(all(results$standIn)))
      expect_identical(as.character(results$id),
                       rev(as.character(native$id)))
    }
  )
})

test_that("modGeneticValueServer's Categorical scheme never calls rankCombined() (S1167)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 16)
  recorder <- new.env(parent = emptyenv())
  recorder$calls <- 0L
  local_mocked_bindings(
    rankCombined = function(report) {
      recorder$calls <- recorder$calls + 1L
      report
    }
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(rankScheme = "categorical")
      session$setInputs(runAnalysis = 1)

      gvResults()
      expect_identical(recorder$calls, 0L)
    }
  )
})

## An unset Ranking Scheme still gives the Combined order (backward compat,
## #125 Slice 1); since S1167 the rule itself is pinned in
## test_rankCombined.R, so this block holds the tab to rankCombined().
test_that("modGeneticValueServer's default rankScheme (unset) gives the Combined table, rankCombined() of reportGV()'s report (#125 Slice 1, S1167)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 16)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      expect_identical(gvResults(), rankCombined(fullResults()$report))
    }
  )
})

# ============================================================================
# Server Tests - the "data ready" signal (S1170)
# ============================================================================

## The tab tells the page its results are ready with
## session$sendCustomMessage("setDataReady", ...), which the browser tests wait
## on (inst/www/js/data-ready.js). Shiny's own test session drops custom
## messages (sendCustomMessage is a no-op there), so these blocks run on a test
## session that keeps them.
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

test_that("modGeneticValueServer sends the data-ready signal after a Categorical run (S1170)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 16)
  rec <- recordingSession()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    session = rec$session,
    {
      session$setInputs(nIterations = 100)
      session$setInputs(rankScheme = "categorical")
      session$setInputs(runAnalysis = 1)
      gvResults()

      expect_identical(
        dataReadySignals(rec$sent),
        list(list(
          type = "setDataReady",
          message = list(selector = paste0("#", session$ns("moduleContainer")),
                         ready = TRUE)
        ))
      )
    }
  )
})

test_that("modGeneticValueServer sends the data-ready signal after a Combined run (S1170)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 16)
  rec <- recordingSession()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    session = rec$session,
    {
      session$setInputs(nIterations = 100)
      session$setInputs(rankScheme = "combined")
      session$setInputs(runAnalysis = 1)
      gvResults()

      expect_identical(
        dataReadySignals(rec$sent),
        list(list(
          type = "setDataReady",
          message = list(selector = paste0("#", session$ns("moduleContainer")),
                         ready = TRUE)
        ))
      )
    }
  )
})

test_that("modGeneticValueServer sends no data-ready signal before Run Analysis (S1170)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 16)
  rec <- recordingSession()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    session = rec$session,
    {
      session$setInputs(nIterations = 100)
      session$setInputs(rankScheme = "categorical")

      expect_length(dataReadySignals(rec$sent), 0L)
    }
  )
})

test_that("modGeneticValueServer sends the data-ready signal after every run, whichever scheme (S1170)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 16)
  rec <- recordingSession()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    session = rec$session,
    {
      session$setInputs(nIterations = 100)
      schemes <- c("categorical", "combined", "categorical")
      for (run in seq_along(schemes)) {
        session$setInputs(rankScheme = schemes[[run]])
        session$setInputs(runAnalysis = run)
        gvResults()
      }

      signals <- dataReadySignals(rec$sent)
      expect_length(signals, length(schemes))
      for (signal in signals) {
        expect_true(isTRUE(signal$message$ready))
      }
    }
  )
})

# ============================================================================
# Server Tests - Return values after analysis
# ============================================================================

test_that("modGeneticValueServer geneticValues returns all results", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 17)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      result <- session$getReturned()
      gv <- result$geneticValues()
      expect_true(is.data.frame(gv))
      expect_true(nrow(gv) > 0)
      # geneticValues() returns gvResults() directly (issue #122 Phase 3) --
      # same number of rows, checked here rather than object identity.
      expect_equal(nrow(gv), nrow(gvResults()))
    }
  )
})

test_that("modGeneticValueServer topAnimals returns top 10", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 15, nOffspring = 35)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      result <- session$getReturned()
      top <- result$topAnimals()
      expect_true(is.data.frame(top))
      expect_true(nrow(top) <= 10)
      expect_true(all(top$rank <= 10))
    }
  )
})

test_that("modGeneticValueServer nAnalyzed returns correct count", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 10, nOffspring = 20)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      result <- session$getReturned()
      n <- result$nAnalyzed()
      expect_true(is.numeric(n))
      expect_equal(n, nrow(gvResults()))
    }
  )
})

# ============================================================================
# Server Tests - Output rendering
# ============================================================================

test_that("modGeneticValueServer rankingsTable renders after analysis", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(topN = 10)
      session$setInputs(runAnalysis = 1)

      # Output should render without error
      expect_no_error(output$rankingsTable)
    }
  )
})

# ----------------------------------------------------------------------------
# rankingsTable shows the report's own columns (S946, BACKLOG.md:57)
# ----------------------------------------------------------------------------
# DT shows a data frame's row names as an unlabeled first column unless told
# not to. The report is reordered (Undetermined animals last, then rank), so
# those row names are leftover positions from the unsorted list (the real
# app's first ten read 4, 5, 6, 9, 10, ...), not a rank; the real rank column
# is the last one. The Export buttons already write no row names. The table
# comes back from testServer() as serialized widget JSON whose container holds
# the column headings (the rows themselves stay on the server), which
# dtHeadings() (helper-pageText.R) reads.

# Runs the module on a 20-animal pedigree with the given inputs set before
# Run Analysis, and returns the table's headings, the columns of the view the
# table shows, and that view's row count.
gvTableAfterRun <- function(inputs) {
  testPed <- makeValidTestPed(nFounders = 6, nOffspring = 14)
  seen <- new.env()
  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ testPed })
    ),
    {
      session$setInputs(nIterations = 100)
      do.call(session$setInputs, inputs)
      session$setInputs(runAnalysis = 1)
      seen$headings <- dtHeadings(output$rankingsTable)
      seen$shown <- names(gvaView())
      seen$nShown <- nrow(gvaView())
    }
  )
  seen
}

expectHeadingsAreReportColumns <- function(seen) {
  expect_false("" %in% seen$headings)
  expect_equal(seen$headings, seen$shown)
}

test_that("rankingsTable headings are the report's columns, top N equal to the animal count (the default view)", {
  skip_if_not_installed("shiny")

  seen <- gvTableAfterRun(list(topN = 20))

  expect_equal(seen$nShown, 20L)
  expectHeadingsAreReportColumns(seen)
  expect_equal(seen$headings[[1L]], "id")
})

test_that("rankingsTable headings are the report's columns, top N below the animal count", {
  skip_if_not_installed("shiny")

  seen <- gvTableAfterRun(list(topN = 5))

  expectHeadingsAreReportColumns(seen)
})

test_that("rankingsTable headings are the report's columns, top N above the animal count", {
  skip_if_not_installed("shiny")

  seen <- gvTableAfterRun(list(topN = 100))

  expectHeadingsAreReportColumns(seen)
})

test_that("rankingsTable headings are the report's columns after Filter View on two IDs", {
  skip_if_not_installed("shiny")

  seen <- gvTableAfterRun(list(topN = 100, viewIds = "F1, O1", view = 1))

  expect_equal(seen$nShown, 2L)
  expectHeadingsAreReportColumns(seen)
})

test_that("rankingsTable headings are the report's columns under the Categorical ranking scheme", {
  skip_if_not_installed("shiny")

  seen <- gvTableAfterRun(list(topN = 10, rankScheme = "categorical"))

  expectHeadingsAreReportColumns(seen)
})

test_that("rankingsTable still ends with the rank column (control)", {
  skip_if_not_installed("shiny")

  seen <- gvTableAfterRun(list(topN = 10))

  expect_equal(utils::tail(seen$headings, 1L), "rank")
  expect_true("id" %in% seen$headings)
})

test_that("modGeneticValueServer gvSummary renders after analysis", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      # Output should render without error
      expect_no_error(output$gvSummary)
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #118 Slice 1 (E1): the GV-tab summary table carries a "Gene Diversity
# (GD)" Metric/Value row beside the Founder Genome Equiv. (FG) row,
# GD = 1 - 1/(2*FG), for parity with the live Summary-Statistics founder table.
# ---------------------------------------------------------------------------
test_that("modGeneticValueServer gvSummary shows a Gene Diversity row (issue #118 Slice 1)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      html <- as.character(output$gvSummary)
      expect_true(any(grepl("Gene Diversity", html)))
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #118 Slice 2 (E2): the GV-tab summary carries the demographic sex-ratio
# effective size (Ne_sr) as a labeled row naming its population -- the living
# breeders -- for parity with the Summary-Statistics "Effective Population Size"
# block. It is distinct from FE/FG/GD, which are over the analysis set. The
# analysis on this fixture has both breeding sexes, so a real Ne_sr is shown.
# ---------------------------------------------------------------------------
test_that("modGeneticValueServer gvSummary shows a sex-ratio Ne row for living breeders (issue #118 Slice 2)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      html <- as.character(output$gvSummary)
      expect_true(any(grepl("Sex-Ratio Ne", html)))
      expect_true(any(grepl("living breeders", html)))
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #118 Slice 3 (E3): the GV-tab summary carries the variance effective
# size (Ne_v) as a labeled row naming its population -- the living breeders --
# for parity with the Summary-Statistics "Effective Population Size" block. It
# is distinct from FE/FG/GD (analysis set) and from Sex-Ratio Ne.
# ---------------------------------------------------------------------------
test_that("modGeneticValueServer gvSummary shows a variance Ne row for living breeders (issue #118 Slice 3)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      html <- as.character(output$gvSummary)
      expect_true(any(grepl("Variance Ne", html)))
      expect_true(any(grepl("living breeders", html)))
    }
  )
})

test_that("modGeneticValueServer gvScatterPlot renders after analysis", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      # Output should render without error
      expect_no_error(output$gvScatterPlot)
    }
  )
})

# ============================================================================
# Server Tests - topN filtering
# ============================================================================

test_that("modGeneticValueServer respects topN setting", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 20, nOffspring = 40)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(topN = 5)
      session$setInputs(runAnalysis = 1)

      # Rankings should be filtered to top 5
      expect_equal(input$topN, 5)
    }
  )
})

test_that("modGeneticValueServer topN can be changed after analysis", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 10, nOffspring = 30)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(topN = 20)
      session$setInputs(runAnalysis = 1)

      expect_equal(input$topN, 20)

      # Change topN after analysis
      session$setInputs(topN = 10)
      expect_equal(input$topN, 10)

      session$setInputs(topN = 30)
      expect_equal(input$topN, 30)
    }
  )
})

# ============================================================================
# Server Tests - Edge cases
# ============================================================================

test_that("modGeneticValueServer handles small pedigree", {
  skip_if_not_installed("shiny")

  # Valid small pedigree: A & B are founders, C & D are offspring
  # Note: calcFEFG requires at least 2 descendants in population,
  # so we need at least 2 offspring for reportGV to work
  test_ped <- data.frame(
    id = c("A", "B", "C", "D"),
    sire = c(NA, NA, "A", "A"),
    dam = c(NA, NA, "B", "B"),
    sex = c("M", "F", "M", "F"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      expect_true(is.data.frame(results))
      expect_true(nrow(results) <= 4)
    }
  )
})

test_that("modGeneticValueServer handles large pedigree", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 20, nOffspring = 80)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      expect_true(is.data.frame(results))
      # Check that results are returned
      expect_true(nrow(results) > 0)
    }
  )
})

test_that("modGeneticValueServer handles founders only pedigree", {
  skip_if_not_installed("shiny")

  # Use a pedigree with at least one offspring to avoid edge case issues
  # with kinship matrix calculations on founders-only pedigrees
  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 2)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      expect_true(is.data.frame(results))
      expect_equal(nrow(results), 10)
    }
  )
})

# ============================================================================
# Server Tests - Input parameter variations
# ============================================================================

test_that("modGeneticValueServer handles minimum nIterations", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 4, nOffspring = 6)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      expect_equal(input$nIterations, 100)
      results <- gvResults()
      expect_true(is.data.frame(results))
    }
  )
})

test_that("modGeneticValueServer handles maximum nIterations", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 4, nOffspring = 6)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      # Use 1000 iterations instead of 10000 to keep test fast
      session$setInputs(nIterations = 1000)
      session$setInputs(runAnalysis = 1)

      expect_equal(input$nIterations, 1000)
      results <- gvResults()
      expect_true(is.data.frame(results))
    }
  )
})

# ============================================================================
# Server Tests - Multiple analysis runs
# ============================================================================

test_that("modGeneticValueServer handles multiple runAnalysis clicks", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)

      # First run
      session$setInputs(runAnalysis = 1)
      results1 <- gvResults()
      expect_true(is.data.frame(results1))

      # Second run
      session$setInputs(runAnalysis = 2)
      results2 <- gvResults()
      expect_true(is.data.frame(results2))

      # Third run
      session$setInputs(runAnalysis = 3)
      results3 <- gvResults()
      expect_true(is.data.frame(results3))
    }
  )
})

# ============================================================================
# Server Tests - Return values require analysis
# ============================================================================

test_that("modGeneticValueServer geneticValues requires analysis", {
  skip_if_not_installed("shiny")

  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "M"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      result <- session$getReturned()
      # Before analysis is run, geneticValues should error
      expect_error(result$geneticValues())
    }
  )
})

test_that("modGeneticValueServer topAnimals requires analysis", {
  skip_if_not_installed("shiny")

  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "M"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      result <- session$getReturned()
      # Before analysis is run, topAnimals should error
      expect_error(result$topAnimals())
    }
  )
})

test_that("modGeneticValueServer nAnalyzed requires analysis", {
  skip_if_not_installed("shiny")

  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "M"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      result <- session$getReturned()
      # Before analysis is run, nAnalyzed should error
      expect_error(result$nAnalyzed())
    }
  )
})

# ============================================================================
# Server Tests - Results data validation
# ============================================================================

test_that("modGeneticValueServer meanKinship values are valid", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 10, nOffspring = 20)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      # indivMeanKin (from reportGV) should be between 0 and 1
      expect_true(all(results$indivMeanKin >= 0))
      expect_true(all(results$indivMeanKin <= 1))
    }
  )
})

test_that("modGeneticValueServer genomeUniqueness values are valid", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 10, nOffspring = 20)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      # gu (genome uniqueness from reportGV) should be non-negative numeric values
      # Note: gu can exceed 1 as it represents unique allele contributions
      expect_true(all(results$gu >= 0))
      expect_true(all(is.numeric(results$gu)))
    }
  )
})

test_that("modGeneticValueServer report carries sire and dam columns (#9 S3)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 10, nOffspring = 20)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      result <- session$getReturned()

      # S3 (#9): Sire and Dam columns must reach the analysis results so users
      # can see which top-ranked animals have unknown (U-id) parents. The
      # columns must survive every consumer: the raw results, the renamed
      # geneticValues() returned to other modules, and the filtered gvaView()
      # that feeds the table and the GVA-subset CSV download.
      expect_true(all(c("sire", "dam") %in% names(gvResults())))
      expect_true(all(c("sire", "dam") %in% names(result$geneticValues())))
      expect_true(all(c("sire", "dam") %in% names(gvaView())))
    }
  )
})

test_that("modGeneticValueServer demotes both-unknown founders to the bottom (#9 Slice 3)", {
  skip_if_not_installed("shiny")

  # makeValidTestPed founders have NA/NA parents (both unknown) AND offspring,
  # and there is no origin column -> they are the no-origin both-unknown founders
  # that Slice 3 must classify and rank last. The offspring are fully known.
  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 12)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      founders <- test_ped$id[is.na(test_ped$sire) & is.na(test_ped$dam)]

      # the classification column reaches the displayed results
      expect_true("parentage" %in% names(results))
      expect_true(all(results$parentage[results$id %in% founders] ==
        "both unknown"))

      # D7: both-unknown founders (no origin) are ranked LAST, not in the top
      # block, so they no longer falsely top-rank the displayed table.
      nF <- length(founders)
      topBlock <- results$id[results$rank <= (nrow(results) - nF)]
      expect_false(any(founders %in% topBlock))
      # every founder sits in the bottom nF ranks
      expect_true(all(results$rank[results$id %in% founders] >
        (nrow(results) - nF)))

      # Issue #76 (Reading A): these Undetermined founders (both-unknown, no
      # recorded origin) have their displayed genome uniqueness de-inflated to
      # 0 -- their apparent uniqueness is an artifact of unknown parentage.
      expect_true(all(results$gu[results$id %in% founders] == 0))
    }
  )
})

test_that("modGeneticValueServer results have unique IDs", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 17)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      # IDs should be unique
      expect_equal(length(results$id), length(unique(results$id)))
    }
  )
})

# ============================================================================
# UI Tests - Additional coverage
# ============================================================================

test_that("modGeneticValueUI has wellPanel styling", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("wellPanel|well", ui_html, ignore.case = TRUE))
})

test_that("modGeneticValueUI has numeric input constraints", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  # nIterations should have min/max
  expect_true(grepl("nIterations", ui_html))
  # default value (Phase 3: monolith parity, was 5000). Key on the rendered
  # value attribute so "1000" cannot match the max="10000" substring.
  expect_true(grepl("value=\"1000\"", ui_html))
  expect_false(grepl("value=\"5000\"", ui_html))
})

test_that("modGeneticValueUI has plot output", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("gvScatterPlot", ui_html))
  expect_true(grepl("plotOutput|shiny-plot-output", ui_html))
})

test_that("modGeneticValueUI has table output", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("gvSummary", ui_html))
  expect_true(grepl("rankingsTable", ui_html))
})

test_that("modGeneticValueUI has action button with correct class", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("btn-primary", ui_html))
  expect_true(grepl("btn-block", ui_html))
})

test_that("modGeneticValueUI has icons", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("fa-dna|dna", ui_html))
  expect_true(grepl("fa-play|play", ui_html))
})

test_that("modGeneticValueUI generates unique IDs for different namespaces", {
  ui1 <- modGeneticValueUI("ns1")
  ui2 <- modGeneticValueUI("ns2")

  ui_html1 <- as.character(ui1)
  ui_html2 <- as.character(ui2)

  expect_true(grepl("ns1-nIterations", ui_html1))
  expect_true(grepl("ns2-nIterations", ui_html2))
  expect_false(grepl("ns2", ui_html1))
  expect_false(grepl("ns1", ui_html2))
})

# ============================================================================
# Server Tests - Pedigree with specific characteristics
# ============================================================================

test_that("modGeneticValueServer handles single generation pedigree", {
  skip_if_not_installed("shiny")

  # Founders-only pedigree (all NA parents)
  test_ped <- makeValidTestPed(nFounders = 15, nOffspring = 0)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      expect_true(is.data.frame(results))
      expect_equal(nrow(results), 15)
    }
  )
})

test_that("modGeneticValueServer handles multi-generation pedigree", {
  skip_if_not_installed("shiny")

  # Create a valid 3-generation pedigree
  # Gen 1: F1 (M), F2 (F), F3 (M), F4 (F) - founders
  # Gen 2: G2_1 (M), G2_2 (F), G2_3 (M), G2_4 (F) - children
  # Gen 3: G3_1 (M), G3_2 (F), G3_3 (M), G3_4 (F) - grandchildren
  test_ped <- data.frame(
    id = c("F1", "F2", "F3", "F4",
           "G2_1", "G2_2", "G2_3", "G2_4",
           "G3_1", "G3_2", "G3_3", "G3_4"),
    sire = c(NA, NA, NA, NA,
             "F1", "F1", "F3", "F3",
             "G2_1", "G2_1", "G2_3", "G2_3"),
    dam = c(NA, NA, NA, NA,
            "F2", "F2", "F4", "F4",
            "G2_2", "G2_2", "G2_4", "G2_4"),
    sex = c("M", "F", "M", "F",
            "M", "F", "M", "F",
            "M", "F", "M", "F"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      expect_true(is.data.frame(results))
      expect_equal(nrow(results), 12)
    }
  )
})

test_that("modGeneticValueServer handles pedigree with special character IDs", {
  skip_if_not_installed("shiny")

  # Valid pedigree with (still-allowed) special characters in IDs.
  # A-001 (M), B_002 (F) are founders; C-003 is their offspring.
  # NB: a period ('.') is disallowed in IDs (NEW-45), so the previous 'C.003'
  # is now 'C-003'; dash/underscore/space/slash remain allowed.
  test_ped <- data.frame(
    id = c("A-001", "B_002", "C-003", "D 004", "E/005"),
    sire = c(NA, NA, "A-001", "A-001", "A-001"),
    dam = c(NA, NA, "B_002", "B_002", "B_002"),
    sex = c("M", "F", "M", "F", "M"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)

      results <- gvResults()
      expect_true(is.data.frame(results))
      expect_true("A-001" %in% results$id)
    }
  )
})

test_that("modGeneticValueServer rejects IDs containing a period (NEW-45)", {
  skip_if_not_installed("shiny")

  # A period in an ID is disallowed (input_format.html "no symbols"). This
  # module path reaches geneDrop without passing through qcStudbook, so the
  # geneDrop guard must reject the period rather than silently corrupt the
  # gene-drop output.
  test_ped <- data.frame(
    id = c("A-001", "B_002", "C.003"),
    sire = c(NA, NA, "A-001"),
    dam = c(NA, NA, "B_002"),
    sex = c("M", "F", "M"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)
      expect_error(gvResults(), "must not contain a period")
    }
  )
})

# ============================================================================
# TDD Tests - reportGV Integration (these should fail until implemented)
# Tests to ensure modGeneticValueServer uses real reportGV() function
# ============================================================================

# Helper function to get a valid pedigree subset with both founders and offspring
# Ensures there are at least 5 living offspring (no exit date) for calcFEFG
getValidPedigreeSubset <- function() {
  ped <- nprcgenekeepr::examplePedigree
  # Find animals with both parents (offspring) that are living (no exit date)
  has_both <- !is.na(ped$sire) & !is.na(ped$dam)
  is_living <- is.na(ped$exit)
  living_offspring_ids <- ped$id[has_both & is_living][1:10]
  # Get their parents
  sires <- unique(ped$sire[ped$id %in% living_offspring_ids])
  dams <- unique(ped$dam[ped$id %in% living_offspring_ids])
  # Build subset with parents and living offspring
  subset_ids <- unique(c(sires, dams, living_offspring_ids))
  subset_ped <- ped[ped$id %in% subset_ids, ]
  nprcgenekeepr::qcStudbook(subset_ped, minParentAge = 2,
                            reportChanges = FALSE, reportErrors = FALSE)
}

test_that("modGeneticValueServer returns full reportGV structure", {
  skip_if_not_installed("shiny")

  # Create a proper pedigree for reportGV (must include founders and offspring)
  test_ped <- getValidPedigreeSubset()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 50)  # Low iterations for test speed
      session$setInputs(runAnalysis = 1)

      # First, ensure gvResults completes
      results <- gvResults()
      expect_true(is.data.frame(results))

      result <- session$getReturned()

      # Should return full results including kinshipMatrix and founderStats
      expect_true("kinshipMatrix" %in% names(result))
      expect_true("founderStats" %in% names(result))
    }
  )
})

test_that("modGeneticValueServer returns kinship matrix", {
  skip_if_not_installed("shiny")

  test_ped <- getValidPedigreeSubset()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 50)
      session$setInputs(runAnalysis = 1)

      # First, ensure gvResults completes
      results <- gvResults()
      expect_true(is.data.frame(results))

      result <- session$getReturned()
      kmat <- result$kinshipMatrix()

      # kinshipMatrix should be a matrix
      expect_true(is.matrix(kmat))
      # Should be symmetric
      expect_equal(nrow(kmat), ncol(kmat))
    }
  )
})

test_that("modGeneticValueServer returns founder statistics", {
  skip_if_not_installed("shiny")

  test_ped <- getValidPedigreeSubset()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 50)
      session$setInputs(runAnalysis = 1)

      # First, ensure gvResults completes
      results <- gvResults()
      expect_true(is.data.frame(results))

      result <- session$getReturned()
      fStats <- result$founderStats()

      # founderStats should include FE and FG
      expect_true("fe" %in% names(fStats))
      expect_true("fg" %in% names(fStats))
      expect_true("total" %in% names(fStats))
      expect_true("nMaleFounders" %in% names(fStats))
      expect_true("nFemaleFounders" %in% names(fStats))
    }
  )
})

test_that("modGeneticValueServer returns male and female founders", {
  skip_if_not_installed("shiny")

  test_ped <- getValidPedigreeSubset()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 50)
      session$setInputs(runAnalysis = 1)

      # First, ensure gvResults completes
      results <- gvResults()
      expect_true(is.data.frame(results))

      result <- session$getReturned()

      expect_true("maleFounders" %in% names(result))
      expect_true("femaleFounders" %in% names(result))

      mf <- result$maleFounders()
      ff <- result$femaleFounders()

      expect_true(is.data.frame(mf))
      expect_true(is.data.frame(ff))
    }
  )
})

test_that("modGeneticValueServer geneticValues has expected columns", {
  skip_if_not_installed("shiny")

  test_ped <- getValidPedigreeSubset()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 50)
      session$setInputs(runAnalysis = 1)

      # First, ensure gvResults completes
      results <- gvResults()
      expect_true(is.data.frame(results))

      result <- session$getReturned()
      gv <- result$geneticValues()

      # geneticValues() returns gvResults() directly -- canonical names,
      # no renaming (issue #122 Phase 3 vocabulary collapse).
      expect_true("indivMeanKin" %in% names(gv))
      expect_true("zScores" %in% names(gv))
      expect_true("gu" %in% names(gv))
    }
  )
})

test_that("modGeneticValueServer uses real kinship calculation", {
  skip_if_not_installed("shiny")

  test_ped <- getValidPedigreeSubset()

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 50)
      session$setInputs(runAnalysis = 1)

      # First, ensure gvResults completes
      results <- gvResults()
      expect_true(is.data.frame(results))

      result <- session$getReturned()
      gv <- result$geneticValues()

      # indivMeanKin should NOT be random (check consistency)
      # Run analysis again
      session$setInputs(runAnalysis = 2)
      gv2 <- result$geneticValues()

      # With real kinship, values should be deterministic
      # (unlike random placeholder values)
      # Check that the ids match and kinship values are consistent
      expect_equal(sort(gv$id), sort(gv2$id))
      # indivMeanKin should be the same between runs
      # (kinship is deterministic, unlike random placeholder)
      gv_sorted <- gv[order(gv$id), ]
      gv2_sorted <- gv2[order(gv2$id), ]
      expect_equal(gv_sorted$indivMeanKin, gv2_sorted$indivMeanKin)
    }
  )
})

# ============================================================================
# Phase 3 - GVA parity: genome-uniqueness threshold control (default 4)
# ============================================================================
# RED: the modular module hardcodes guThresh = 1L (R/modGeneticValue.R:165) with
# no user control; the monolith exposes a selectInput threaded as
# guThresh = as.integer(input$threshold), default = integer 4
# (uitpGeneticValueAnalysis.R:38-49, selected = 4L). "Default 4" is the THREADED
# INTEGER, not a selectInput label (Learning #15/#20: no existing test pins the
# threshold, so they all pass on the buggy 1L). Empirically guThresh 1 vs 4
# changes every gu row, so the discriminating hook is the threaded integer,
# surfaced via an internal reactive `guThreshold`.

test_that("modGeneticValueServer threads genome-uniqueness threshold default 4", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 4, nOffspring = 6)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      # Default threaded integer is 4 (monolith parity), NOT the hardcoded 1L
      expect_equal(guThreshold(), 4L)

      # And it tracks the control
      session$setInputs(threshold = 2L)
      expect_equal(guThreshold(), 2L)
    }
  )
})

test_that("modGeneticValueUI has genome-uniqueness threshold control", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  # Namespaced threshold selectInput present
  expect_true(grepl("test-threshold", ui_html))
})

# ============================================================================
# Phase 3 - GVA parity: subset/filter view + Export Subset download
# ============================================================================
# RED: the monolith filters the report by user-entered IDs (gvaView/filterReport,
# server.r:462-477) and exports the current subset (downloadGVASubset,
# server.r:504-511). Neither exists in the modular module.

test_that("modGeneticValueServer gvaView filters report by viewIds", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(topN = 100)
      session$setInputs(runAnalysis = 1)

      full <- gvResults()
      wanted <- full$id[1:2]

      # Filter View pressed with two IDs -> only those rows
      session$setInputs(viewIds = paste(wanted, collapse = ", "), view = 1)
      fv <- gvaView()
      expect_setequal(fv$id, wanted)
      expect_equal(nrow(fv), 2L)

      # Empty filter -> full report
      session$setInputs(viewIds = "", view = 2)
      expect_equal(nrow(gvaView()), nrow(full))
    }
  )
})

test_that("modGeneticValueServer downloadGVASubset writes filtered subset", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(topN = 100)
      session$setInputs(runAnalysis = 1)

      full <- gvResults()
      wanted <- full$id[1:3]
      session$setInputs(viewIds = paste(wanted, collapse = ", "), view = 1)

      # downloadHandler content runs and returns the written file path
      path <- output$downloadGVASubset
      df <- utils::read.csv(path, stringsAsFactors = FALSE)
      expect_setequal(as.character(df$id), wanted)
    }
  )
})

test_that("modGeneticValueUI has subset filter and export controls", {
  ui <- modGeneticValueUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("test-viewIds", ui_html))
  expect_true(grepl("test-downloadGVASubset", ui_html))
})

# ============================================================================
# 8e-5: env/option-gated set_seed() determinism hook (issue #40)
# Browser-free (testServer) specification of the Option-A gate placed at the
# top of the gvResults eventReactive:
#   seed <- getOption("nprcgenekeepr.gva_seed",
#                     as.integer(Sys.getenv("NPRC_GVA_SEED", NA)))
#   if (!is.na(seed)) set_seed(seed)
# Gate unset => no-op => default analytical path unchanged.
# ============================================================================

test_that("modGeneticValueServer: gva_seed option makes gvResults deterministic", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 10, nOffspring = 20)
  old_opts <- options(nprcgenekeepr.gva_seed = 42L)
  on.exit(options(old_opts), add = TRUE)
  Sys.unsetenv("NPRC_GVA_SEED")

  guA <- NULL
  guB <- NULL
  shiny::testServer(
    modGeneticValueServer,
    args = list(pedigree = shiny::reactive({ test_ped })),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)
      res <- gvResults()
      guA <<- res[order(res$id), "gu"]
    }
  )
  shiny::testServer(
    modGeneticValueServer,
    args = list(pedigree = shiny::reactive({ test_ped })),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)
      res <- gvResults()
      guB <<- res[order(res$id), "gu"]
    }
  )

  # Capture must be non-vacuous (a true comparison, not NULL == NULL).
  expect_true(length(guA) > 0L)
  expect_identical(guA, guB)
})

test_that("modGeneticValueServer: gva_seed option triggers set_seed with that seed", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 9)
  recorder <- new.env(parent = emptyenv())
  recorder$called <- FALSE
  recorder$seed <- NULL
  local_mocked_bindings(
    set_seed = function(seed = 1L) {
      recorder$called <- TRUE
      recorder$seed <- seed
      invisible(NULL)
    }
  )
  old_opts <- options(nprcgenekeepr.gva_seed = 42L)
  on.exit(options(old_opts), add = TRUE)
  Sys.unsetenv("NPRC_GVA_SEED")

  shiny::testServer(
    modGeneticValueServer,
    args = list(pedigree = shiny::reactive({ test_ped })),
    {
      session$setInputs(nIterations = 50)
      session$setInputs(runAnalysis = 1)
      gvResults()
    }
  )

  expect_true(recorder$called)
  expect_equal(recorder$seed, 42L)
})

test_that("modGeneticValueServer: no seed set => set_seed is NOT called (default path)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 9)
  recorder <- new.env(parent = emptyenv())
  recorder$called <- FALSE
  local_mocked_bindings(
    set_seed = function(seed = 1L) {
      recorder$called <- TRUE
      invisible(NULL)
    }
  )
  old_opts <- options(nprcgenekeepr.gva_seed = NULL)
  on.exit(options(old_opts), add = TRUE)
  Sys.unsetenv("NPRC_GVA_SEED")

  shiny::testServer(
    modGeneticValueServer,
    args = list(pedigree = shiny::reactive({ test_ped })),
    {
      session$setInputs(nIterations = 50)
      session$setInputs(runAnalysis = 1)
      gvResults()
    }
  )

  expect_false(recorder$called)
})

test_that("modGeneticValueServer: NPRC_GVA_SEED env var is read when option absent", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 9)
  recorder <- new.env(parent = emptyenv())
  recorder$called <- FALSE
  recorder$seed <- NULL
  local_mocked_bindings(
    set_seed = function(seed = 1L) {
      recorder$called <- TRUE
      recorder$seed <- seed
      invisible(NULL)
    }
  )
  old_opts <- options(nprcgenekeepr.gva_seed = NULL)
  on.exit(options(old_opts), add = TRUE)
  Sys.setenv(NPRC_GVA_SEED = "7")
  on.exit(Sys.unsetenv("NPRC_GVA_SEED"), add = TRUE)

  shiny::testServer(
    modGeneticValueServer,
    args = list(pedigree = shiny::reactive({ test_ped })),
    {
      session$setInputs(nIterations = 50)
      session$setInputs(runAnalysis = 1)
      gvResults()
    }
  )

  expect_true(recorder$called)
  expect_equal(recorder$seed, 7L)
})

# ============================================================================
# Issue #73 Part 2 Slice 1: modGeneticValueServer receives the species
# overrides (loaded at boot from the config file) as a reactive and threads
# them into reportGV. With no overrides (the default), reportGV is called with
# all-NULL override args -> bundled behavior, identical to today.
# ============================================================================

# A minimal nprcgenekeeprGV-shaped stub so the gvResults eventReactive body can
# complete after a mocked reportGV (it needs report$id/indivMeanKin/gu/value).
fakeGvReport <- function() {
  list(
    report = data.frame(
      id = c("A", "B"),
      indivMeanKin = c(0.10, 0.20),
      gu = c(0.50, 0.40),
      value = c("a", "b"),
      stringsAsFactors = FALSE
    ),
    kinship = matrix(0, 2L, 2L),
    gu = data.frame(),
    fe = 1, fg = 1, total = 2L,
    nMaleFounders = 1L, nFemaleFounders = 1L,
    maleFounders = data.frame(), femaleFounders = data.frame()
  )
}

test_that("modGeneticValueServer threads speciesOverrides into reportGV (#73 Part 2)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)
  captured <- new.env(parent = emptyenv())
  local_mocked_bindings(
    reportGV = function(ped, guIter = 1000L, guThresh = 1L, pop = NULL,
                        byID = TRUE, updateProgress = NULL,
                        breedingTable = NULL, gestationTable = NULL,
                        breedingAgeDefault = NULL, gestationDefault = NULL,
                        kinshipOverrides = NULL, twinRelations = NULL,
                        guCutoff = NULL, zScoreCutoff = NULL,
                        axisPriority = NULL) {
      captured$breedingTable <- breedingTable
      captured$gestationTable <- gestationTable
      captured$breedingAgeDefault <- breedingAgeDefault
      captured$gestationDefault <- gestationDefault
      fakeGvReport()
    }
  )

  overrides <- list(
    breedingTable = data.frame(
      species = "RHESUS", gestation = 210L,
      minMaleBreedingAge = 7.0, minFemaleBreedingAge = 7.0,
      stringsAsFactors = FALSE
    ),
    gestationTable = data.frame(
      species = "RHESUS", gestation = 199L, stringsAsFactors = FALSE
    ),
    breedingAgeDefault = 5,
    gestationDefault = 99L
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped }),
      speciesOverrides = shiny::reactive({ overrides })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)
      gvResults()

      expect_equal(captured$breedingAgeDefault, 5)
      expect_equal(captured$gestationDefault, 99L)
      expect_identical(captured$breedingTable, overrides$breedingTable)
      expect_identical(captured$gestationTable, overrides$gestationTable)
    }
  )
})

test_that("modGeneticValueServer defaults to no overrides (backward compat, #73 Part 2)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)
  captured <- new.env(parent = emptyenv())
  local_mocked_bindings(
    reportGV = function(ped, guIter = 1000L, guThresh = 1L, pop = NULL,
                        byID = TRUE, updateProgress = NULL,
                        breedingTable = NULL, gestationTable = NULL,
                        breedingAgeDefault = NULL, gestationDefault = NULL,
                        kinshipOverrides = NULL, twinRelations = NULL,
                        guCutoff = NULL, zScoreCutoff = NULL,
                        axisPriority = NULL) {
      captured$args <- list(breedingTable, gestationTable,
                            breedingAgeDefault, gestationDefault)
      fakeGvReport()
    }
  )

  shiny::testServer(
    modGeneticValueServer,
    args = list(pedigree = shiny::reactive({ test_ped })),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)
      gvResults()
      expect_true(all(vapply(captured$args, is.null, logical(1L))))
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #2 Slice 1: the GVA Summary panel reports the worst-case (maximum)
# per-animal genome-uniqueness sampling standard error, so the user sees how
# precise the gene-drop gu estimate is for the run they computed.
# ---------------------------------------------------------------------------
test_that("modGeneticValueServer gvSummary reports max genome uniqueness SE (issue #2 Slice 1)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 6, nOffspring = 14)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      session$setInputs(nIterations = 100)
      session$setInputs(runAnalysis = 1)
      tbl <- output$gvSummary
      expect_true(grepl("Genome Uniqueness SE", tbl))
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #2 Slice 1 (D5): the in-app GVA guidance panel must explain, where the
# estimate is shown, what the reported +/- means -- that genome uniqueness is a
# Monte Carlo (gene-drop) estimate whose sampling standard error shrinks as the
# number of iterations grows.
# ---------------------------------------------------------------------------
test_that("genetic_value.html guidance explains the gu standard error (issue #2 Slice 1)", {
  path <- system.file("extdata", "ui_guidance", "genetic_value.html",
                      package = "nprcgenekeepr")
  expect_true(nzchar(path))
  html <- paste(readLines(path, warn = FALSE), collapse = "\n")
  expect_match(html, "standard error", ignore.case = TRUE)
  expect_match(html, "iterations", ignore.case = TRUE)
})

# ---------------------------------------------------------------------------
# Issue #82 Slice 3: the GVA Summary panel shows founder genome equivalents
# inline as "FG +/- SE" (its colony-level sampling standard error), and the
# module re-exports the scalar fgSE in founderStats() so the Summary-Statistics
# tab and the founder HTML table can show the same number.
# ---------------------------------------------------------------------------
test_that("modGeneticValueServer surfaces fgSE inline and re-exports it (issue #82 Slice 3)", {
  skip_if_not_installed("shiny")

  test_ped <- makeValidTestPed(nFounders = 8, nOffspring = 20)

  shiny::testServer(
    modGeneticValueServer,
    args = list(
      pedigree = shiny::reactive({ test_ped })
    ),
    {
      set.seed(42L)
      session$setInputs(nIterations = 1000)
      session$setInputs(runAnalysis = 1)

      ## founderStats() re-exports the scalar fgSE threaded from reportGV()
      fs <- session$getReturned()$founderStats()
      expect_true("fgSE" %in% names(fs))
      expect_true(is.numeric(fs$fgSE))
      expect_length(fs$fgSE, 1L)

      ## the GV-tab summary table shows FG inline as "FG +/- SE"
      tbl <- output$gvSummary
      expect_true(grepl("\\+/-", tbl))
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #82 Slice 3 (D6): the in-app GVA guidance must also explain, where the
# estimate is shown, the founder genome equivalents (FG) sampling standard error
# -- a gene-drop estimate whose +/- shrinks as the iteration count grows.
# ---------------------------------------------------------------------------
test_that("genetic_value.html guidance explains the FG standard error (issue #82 Slice 3)", {
  path <- system.file("extdata", "ui_guidance", "genetic_value.html",
                      package = "nprcgenekeepr")
  expect_true(nzchar(path))
  html <- paste(readLines(path, warn = FALSE), collapse = "\n")
  expect_match(html, "founder genome", ignore.case = TRUE)
})
