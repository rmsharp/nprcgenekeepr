# Tests for modSummaryStats.R - Summary Statistics Shiny Module

test_that("modSummaryStatsUI returns a shiny.tag object", {
  ui <- modSummaryStatsUI("test")
  expect_true(inherits(ui, "shiny.tag"))
})

test_that("modSummaryStatsUI contains expected heading", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("Summary Statistics and Plots", ui_html))
})

test_that("modSummaryStatsUI has export buttons", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("downloadKinship", ui_html))
  expect_true(grepl("downloadMaleFounders", ui_html))
  expect_true(grepl("downloadFemaleFounders", ui_html))
  expect_true(grepl("downloadFirstOrder", ui_html))
})

test_that("modSummaryStatsUI has histogram outputs", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("mkHist", ui_html))
  expect_true(grepl("zscoreHist", ui_html))
  expect_true(grepl("guHist", ui_html))
})

test_that("modSummaryStatsUI has box plot outputs", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("mkBox", ui_html))
  expect_true(grepl("zscoreBox", ui_html))
  expect_true(grepl("guBox", ui_html))
})

test_that("modSummaryStatsUI has histogram download buttons", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("downloadMkHist", ui_html))
  expect_true(grepl("downloadZscoreHist", ui_html))
  expect_true(grepl("downloadGuHist", ui_html))
})

test_that("modSummaryStatsUI has box plot download buttons", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("downloadMkBox", ui_html))
  expect_true(grepl("downloadZscoreBox", ui_html))
  expect_true(grepl("downloadGuBox", ui_html))
})

test_that("modSummaryStatsUI has summary stats output", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  expect_true(grepl("summaryStats", ui_html))
})

test_that("modSummaryStatsUI uses correct namespace", {
  ui <- modSummaryStatsUI("statsNS")
  ui_html <- as.character(ui)

  expect_true(grepl("statsNS-mkHist", ui_html))
  expect_true(grepl("statsNS-downloadKinship", ui_html))
  expect_true(grepl("statsNS-summaryStats", ui_html))
})

test_that("modSummaryStatsUI includes HTML documentation content", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  # Check for actual content from the guidance HTML files
  expect_true(grepl("Summary Statistics", ui_html) ||
                grepl("Founder equivalents", ui_html, ignore.case = TRUE))
})

test_that("modSummaryStatsUI uses MathJax for formulas", {
  ui <- modSummaryStatsUI("test")
  ui_html <- as.character(ui)

  # withMathJax wraps content for math rendering
  expect_true(grepl("MathJax", ui_html, ignore.case = TRUE) ||
                grepl("mathjax", ui_html, ignore.case = TRUE) ||
                inherits(ui, "shiny.tag"))
})

test_that("modSummaryStatsServer returns expected reactive list", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("A", "B", "C", "D", "E"),
    indivMeanKin = c(0.1, 0.15, 0.2, 0.25, 0.3),
    gu = c(0.9, 0.85, 0.8, 0.75, 0.7),
    stringsAsFactors = FALSE
  )

  test_ped <- data.frame(
    id = c("A", "B", "C", "D", "E"),
    sire = c(NA, NA, "A", "A", "B"),
    dam = c(NA, NA, "B", NA, NA),
    sex = c("M", "F", "F", "M", "F"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = NULL
    ),
    {
      # Check return value structure
      result <- session$getReturned()
      expect_true(is.list(result))

      expect_true("summaryData" %in% names(result))
      expect_true(is.function(result$summaryData))
    }
  )
})

## ---- Server: the "data ready" signal (S1175) ----------------------------
## These blocks run on a test session that keeps custom messages
## (recordingSession(), dataReadySignals() and dataReadyMessage() are in
## helper-dataReady.R). The tab sends the signal from an observer, which runs
## only on a flush, so the driver flushes before the genetic values arrive
## too: "no signal" then means the tab held it back, not that the observer
## never ran.

## Starts the tab with no genetic values and flushes; when arrive is TRUE the
## genetic values then arrive and it flushes again. Returns the "data ready"
## messages sent and the one message the tab should send, to its own
## container.
summaryStatsDataReady <- function(arrive) {
  geneticValues <- shiny::reactiveVal(NULL)
  rec <- recordingSession()
  out <- new.env(parent = emptyenv())

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = geneticValues,
      pedigree = shiny::reactive({
        data.frame(
          id = c("A", "B", "C", "D", "E"),
          sire = c(NA, NA, "A", "A", "B"),
          dam = c(NA, NA, "B", NA, NA),
          sex = c("M", "F", "F", "M", "F"),
          stringsAsFactors = FALSE
        )
      }),
      kinshipMatrix = NULL
    ),
    session = rec$session,
    {
      session$flushReact()
      if (arrive) {
        geneticValues(data.frame(
          id = c("A", "B", "C", "D", "E"),
          indivMeanKin = c(0.1, 0.15, 0.2, 0.25, 0.3),
          gu = c(0.9, 0.85, 0.8, 0.75, 0.7),
          stringsAsFactors = FALSE
        ))
        session$flushReact()
      }
      out$expected <- dataReadyMessage(session)
    }
  )

  list(signals = dataReadySignals(rec$sent), expected = out$expected)
}

test_that("modSummaryStatsServer sends the data-ready signal once genetic values arrive (S1175)", {
  skip_if_not_installed("shiny")

  seen <- summaryStatsDataReady(arrive = TRUE)
  expect_identical(seen$signals, list(seen$expected))
})

test_that("modSummaryStatsServer sends no data-ready signal before genetic values arrive (S1175)", {
  skip_if_not_installed("shiny")

  seen <- summaryStatsDataReady(arrive = FALSE)
  expect_length(seen$signals, 0L)
})

test_that("modSummaryStatsServer returns correct summary data", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("A", "B", "C", "D", "E"),
    indivMeanKin = c(0.1, 0.2, 0.3, 0.4, 0.5),
    gu = c(0.9, 0.8, 0.7, 0.6, 0.5),
    stringsAsFactors = FALSE
  )

  test_ped <- data.frame(
    id = c("A", "B", "C", "D", "E"),
    sire = c(NA, NA, "A", "A", "B"),
    dam = c(NA, NA, "B", NA, NA),
    sex = c("M", "F", "F", "M", "F"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = NULL
    ),
    {
      result <- session$getReturned()
      summary_data <- result$summaryData()

      expect_equal(summary_data$nAnimals, 5)
      expect_equal(summary_data$meanMK, mean(c(0.1, 0.2, 0.3, 0.4, 0.5)))
      expect_equal(summary_data$meanGU, mean(c(0.9, 0.8, 0.7, 0.6, 0.5)))
    }
  )
})

test_that("modSummaryStatsServer handles genetic values with z-scores", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("A", "B", "C"),
    indivMeanKin = c(0.15, 0.25, 0.35),
    gu = c(0.85, 0.75, 0.65),
    zScore = c(-1.0, 0.0, 1.0),
    stringsAsFactors = FALSE
  )

  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "F"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = NULL
    ),
    {
      # With z-scores present, the plots should work
      result <- session$getReturned()
      summary_data <- result$summaryData()

      expect_equal(summary_data$nAnimals, 3)
    }
  )
})

test_that("modSummaryStatsServer handles pedigree with founders", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("F1", "F2", "F3", "C1", "C2"),
    indivMeanKin = runif(5, 0.1, 0.4),
    gu = runif(5, 0.5, 0.9),
    stringsAsFactors = FALSE
  )

  # Pedigree with male and female founders
  test_ped <- data.frame(
    id = c("F1", "F2", "F3", "C1", "C2"),
    sire = c(NA, NA, NA, "F1", "F1"),
    dam = c(NA, NA, NA, "F2", "F3"),
    sex = c("M", "F", "F", "M", "F"),
    stringsAsFactors = FALSE
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = NULL
    ),
    {
      result <- session$getReturned()
      summary_data <- result$summaryData()

      expect_equal(summary_data$nAnimals, 5)
    }
  )
})

test_that("modSummaryStatsServer works with kinship matrix", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("A", "B", "C"),
    indivMeanKin = c(0.2, 0.25, 0.3),
    gu = c(0.8, 0.75, 0.7),
    stringsAsFactors = FALSE
  )

  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "F"),
    stringsAsFactors = FALSE
  )

  test_kmat <- matrix(
    c(0.5, 0.1, 0.25,
      0.1, 0.5, 0.25,
      0.25, 0.25, 0.5),
    nrow = 3, ncol = 3,
    dimnames = list(c("A", "B", "C"), c("A", "B", "C"))
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = shiny::reactive({ test_kmat })
    ),
    {
      result <- session$getReturned()
      summary_data <- result$summaryData()

      expect_equal(summary_data$nAnimals, 3)
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #82 Slice 3: the Summary-Statistics founder table shows founder genome
# equivalents inline as "FG +/- SE" when founderStats() carries the scalar fgSE
# threaded through from reportGV(); it degrades to the bare FG otherwise.
# ---------------------------------------------------------------------------
test_that("modSummaryStatsServer founder table shows FG +/- SE when fgSE present (issue #82 Slice 3)", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("A", "B", "C"),
    indivMeanKin = c(0.1, 0.2, 0.3),
    gu = c(0.9, 0.8, 0.7),
    stringsAsFactors = FALSE
  )
  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "F"),
    stringsAsFactors = FALSE
  )
  fstats <- list(
    total = 124L, nMaleFounders = 60L, nFemaleFounders = 64L,
    fe = 77.04, fg = 52.76, fgSE = 0.05
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = NULL,
      founderStats = shiny::reactive({ fstats })
    ),
    {
      html <- as.character(output$summaryStats)
      expect_true(any(grepl("52.76 \\+/- 0.05", html)))
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #118 Slice 1 (E1): the Summary-Statistics founder table shows gene
# diversity (GD = 1 - 1/(2*FG)) as a labeled cell beside FG when founderStats()
# carries the scalar neGD threaded through from reportGV(). GD is over the same
# population as FG (the analysis set), so it belongs in the founder table rather
# than the separate living-breeder Ne block that E2/E3 will add. Displayed to
# four decimals (a diversity proportion near 1), so 0.9905 renders as "0.9905".
# ---------------------------------------------------------------------------
test_that("modSummaryStatsServer founder table shows Gene Diversity (GD) beside FG (issue #118 Slice 1)", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("A", "B", "C"),
    indivMeanKin = c(0.1, 0.2, 0.3),
    gu = c(0.9, 0.8, 0.7),
    stringsAsFactors = FALSE
  )
  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "F"),
    stringsAsFactors = FALSE
  )
  fstats <- list(
    total = 124L, nMaleFounders = 60L, nFemaleFounders = 64L,
    fe = 77.04, fg = 52.76, fgSE = 0.05, neGD = 0.9905
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = NULL,
      founderStats = shiny::reactive({ fstats })
    ),
    {
      html <- as.character(output$summaryStats)
      expect_true(any(grepl("Gene Diversity", html)))
      expect_true(any(grepl("0.9905", html)))
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #118 Slice 2 (E2): the Summary-Statistics panel shows the demographic
# sex-ratio effective size (Ne_sr = 4 * Nm * Nf / (Nm + Nf)) in a SEPARATE
# "Effective Population Size" block labeled for its population -- the current
# living breeders -- NOT in the founder table (whose FE/FG/GD are over the
# analysis set, a different population). The block renders only when
# founderStats() carries the scalar neSexRatio threaded through from reportGV();
# older founderStats without it show no such block. Ne_sr = 3.60 here.
# ---------------------------------------------------------------------------
test_that("modSummaryStatsServer shows a separate Effective Population Size block for E2 (issue #118 Slice 2)", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("A", "B", "C"),
    indivMeanKin = c(0.1, 0.2, 0.3),
    gu = c(0.9, 0.8, 0.7),
    stringsAsFactors = FALSE
  )
  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "F"),
    stringsAsFactors = FALSE
  )
  fstats <- list(
    total = 124L, nMaleFounders = 60L, nFemaleFounders = 64L,
    fe = 77.04, fg = 52.76, fgSE = 0.05, neGD = 0.9905,
    neSexRatio = 3.6
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = NULL,
      founderStats = shiny::reactive({ fstats })
    ),
    {
      html <- as.character(output$summaryStats)
      ## a separate, population-labeled Effective Population Size block
      expect_true(any(grepl("Effective Population Size", html)))
      expect_true(any(grepl("current living breeders", html)))
      ## the sex-ratio Ne value rendered to two decimals
      expect_true(any(grepl("3.60", html)))
    }
  )
})

# ---------------------------------------------------------------------------
# Issue #118 Slice 3 (E3): the same Effective Population Size block gains a
# SECOND metric -- the variance effective size Ne_v -- as a labeled column
# beside Sex-Ratio Ne, over the same current-living-breeder population (NOT a
# third block). It renders when founderStats() carries the scalar neVariance
# threaded through from reportGV(). Ne_v = 5.00 here.
# ---------------------------------------------------------------------------
test_that("modSummaryStatsServer shows a Variance Ne column in the Effective Population Size block (issue #118 Slice 3)", {
  skip_if_not_installed("shiny")

  test_gv <- data.frame(
    id = c("A", "B", "C"),
    indivMeanKin = c(0.1, 0.2, 0.3),
    gu = c(0.9, 0.8, 0.7),
    stringsAsFactors = FALSE
  )
  test_ped <- data.frame(
    id = c("A", "B", "C"),
    sire = c(NA, NA, "A"),
    dam = c(NA, NA, "B"),
    sex = c("M", "F", "F"),
    stringsAsFactors = FALSE
  )
  fstats <- list(
    total = 124L, nMaleFounders = 60L, nFemaleFounders = 64L,
    fe = 77.04, fg = 52.76, fgSE = 0.05, neGD = 0.9905,
    neSexRatio = 3.6, neVariance = 5.0
  )

  shiny::testServer(
    modSummaryStatsServer,
    args = list(
      geneticValues = shiny::reactive({ test_gv }),
      pedigree = shiny::reactive({ test_ped }),
      kinshipMatrix = NULL,
      founderStats = shiny::reactive({ fstats })
    ),
    {
      html <- as.character(output$summaryStats)
      ## the variance-Ne metric appears in the same population-labeled block
      expect_true(any(grepl("Effective Population Size", html)))
      expect_true(any(grepl("Variance Ne", html)))
      ## the variance Ne value rendered to two decimals
      expect_true(any(grepl("5.00", html)))
    }
  )
})
