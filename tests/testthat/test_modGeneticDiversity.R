## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr

library(testthat)
library(nprcgenekeepr)

## Tests for modGeneticDiversity (issue #112 Slice S4): the Shiny module that
## assembles live breeding-group / genetic-value / kinship reactives, calls the
## S3 assembler getGeneticDiversityStats(), and renders the S1 heat map. The
## server takes plain reactives plus a currentDate (default Sys.Date()) so the
## tests can pin the date and reuse the S3 assembler's deterministic fixture
## (currentDate 2020-07-01 -> production birth window 2018-2019).

currentDate <- as.Date("2020-07-01")

## Same kinship-matrix idiom as the S2/S3 fixtures: off-diagonal pairs start
## "related" (0.25 > 0.015625), the diagonal is 0.5, and each `unrelated` pair
## is set symmetrically to 0.
makeKmat <- function(ids, unrelated = list()) {
  kmat <- matrix(0.25, nrow = length(ids), ncol = length(ids),
                 dimnames = list(ids, ids))
  diag(kmat) <- 0.5
  for (pair in unrelated) {
    kmat[pair[1L], pair[2L]] <- 0
    kmat[pair[2L], pair[1L]] <- 0
  }
  kmat
}

ped <- data.frame(
  id = c("f1", "f2", "m1", "o1", "o2",
         "c1", "c2", "c3", "cm", "co",
         "h1", "h2", "ho"),
  sire = NA_character_,
  dam = NA_character_,
  sex = c("F", "F", "M", "M", "F",
          "F", "F", "F", "M", "M",
          "F", "F", "M"),
  birth = as.Date(c(
    "2008-01-01", "2009-01-01", "2005-01-01", "2018-06-01", "2019-02-01",
    "2008-01-01", "2009-01-01", "2010-01-01", "2004-01-01", "2018-06-01",
    "2008-01-01", "2009-01-01", "2018-06-01")),
  exit = as.Date(c(
    NA, NA, NA, "2019-06-01", "2019-12-01",
    NA, NA, NA, NA, "2019-06-01",
    NA, NA, "2019-06-01")),
  ancestry = c(
    "INDIAN", "INDIAN", "INDIAN", "INDIAN", "INDIAN",
    "CHINESE", "INDIAN", "INDIAN", "INDIAN", "INDIAN",
    "INDIAN", "INDIAN", "INDIAN"),
  stringsAsFactors = FALSE
)

gv <- data.frame(
  id = ped$id,
  value = c(
    "High Value", "High Value", "High Value", "High Value", "High Value",
    "Low Value", "Low Value", "Low Value", "High Value", "High Value",
    "High Value", "High Value", "High Value"),
  stringsAsFactors = FALSE
)

## Only the green group's two females are unrelated to its single adult male.
kmat <- makeKmat(ped$id, list(c("f1", "m1"), c("f2", "m1")))

g1 <- c("f1", "f2", "m1", "o1", "o2")   # all-green group
g2 <- c("c1", "c2", "c3", "cm", "co")   # all-red group
gH <- c("h1", "h2", "ho")               # 2 dams, 1 offspring -> production 0.5

## ---- UI ----------------------------------------------------------------

test_that("modGeneticDiversityUI returns a shiny.tag object", {
  ui <- modGeneticDiversityUI("test")
  expect_true(inherits(ui, "shiny.tag"))
})

test_that("modGeneticDiversityUI shows the Genetic Diversity heading", {
  ui_html <- as.character(modGeneticDiversityUI("test"))
  expect_true(grepl("Genetic Diversity", ui_html))
})

test_that("modGeneticDiversityUI exposes namespaced heatmap/housing/guidance", {
  ui_html <- as.character(modGeneticDiversityUI("gdNS"))
  expect_true(grepl("gdNS-heatmap", ui_html))
  expect_true(grepl("gdNS-housing", ui_html))
  expect_true(grepl("gdNS-guidance", ui_html))
})

test_that("modGeneticDiversityUI marks the container for E2E readiness", {
  ui_html <- as.character(modGeneticDiversityUI("test"))
  expect_true(grepl("test-moduleContainer", ui_html))
  expect_true(grepl("data-module", ui_html))
  expect_true(grepl("geneticDiversity", ui_html))
  expect_true(grepl("data-ready", ui_html))
})

test_that("modGeneticDiversityUI housing selector offers both housing types", {
  ui_html <- as.character(modGeneticDiversityUI("test"))
  expect_true(grepl("shelter_pens", ui_html))
  expect_true(grepl("corral", ui_html))
})

## ---- Server: return contract ------------------------------------------

test_that("modGeneticDiversityServer returns reactive stats + heatmap", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      expect_true(is.list(result))
      expect_true("stats" %in% names(result))
      expect_true("heatmap" %in% names(result))
      expect_true(is.function(result$stats))
      expect_true(is.function(result$heatmap))
    }
  )
})

## ---- Server: the "data ready" signal (S1175) ----------------------------
## These blocks run on a test session that keeps custom messages
## (recordingSession(), dataReadySignals() and dataReadyMessage() are in
## helper-dataReady.R). The tab sends the signal from an observer, which runs
## only on a flush, so the driver flushes before the groups arrive too: "no
## signal" then means the tab held it back, not that the observer never ran.

## Starts the tab with the pedigree, genetic values and kinship loaded but no
## breeding groups, and flushes; when arrive is TRUE the two groups then
## arrive and it flushes again. Returns the "data ready" messages sent and
## the one message the tab should send, to its own container.
diversityDataReady <- function(arrive) {
  groups <- shiny::reactiveVal(NULL)
  rec <- recordingSession()
  out <- new.env(parent = emptyenv())

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = groups,
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    session = rec$session,
    {
      session$flushReact()
      if (arrive) {
        groups(list(g1, g2))
        session$flushReact()
      }
      out$expected <- dataReadyMessage(session)
    }
  )

  list(signals = dataReadySignals(rec$sent), expected = out$expected)
}

test_that("modGeneticDiversityServer sends the data-ready signal once breeding groups arrive (S1175)", {
  skip_if_not_installed("shiny")

  seen <- diversityDataReady(arrive = TRUE)
  expect_identical(seen$signals, list(seen$expected))
})

test_that("modGeneticDiversityServer sends no data-ready signal before breeding groups arrive (S1175)", {
  skip_if_not_installed("shiny")

  seen <- diversityDataReady(arrive = FALSE)
  expect_length(seen$signals, 0L)
})

## ---- Server: happy path -----------------------------------------------

test_that("modGeneticDiversityServer assembles a colorIndex stats frame", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      session$setInputs(housing = "shelter_pens")
      stats <- result$stats()
      expect_s3_class(stats, "data.frame")
      expect_identical(nrow(stats), 2L)
      expect_true("group" %in% names(stats))
      expect_true(all(unlist(stats[-1L]) %in% c(1L, 2L, 3L)))
    }
  )
})

test_that("modGeneticDiversityServer heatmap is a ggplot geom_tile", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("ggplot2")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      session$setInputs(housing = "shelter_pens")
      p <- result$heatmap()
      expect_s3_class(p, "ggplot")
      layer_classes <- sapply(p$layers, function(l) class(l$geom)[1L])
      expect_true("GeomTile" %in% layer_classes)
    }
  )
})

## The heat map the app draws must carry the readable labels: the column names
## were slanted and cut off by the top edge of the drawing, and both sets of
## names were tiny (S934).
test_that("modGeneticDiversityServer heatmap has level, bold, readable names", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("ggplot2")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      session$setInputs(housing = "shelter_pens")
      p <- result$heatmap()
      col <- ggplot2::calc_element("axis.text.x.top", p$theme)
      row <- ggplot2::calc_element("axis.text.y", p$theme)
      expect_equal(col$angle, 0)
      expect_equal(col$hjust, 0.5)
      expect_identical(col$face, "bold")
      expect_gte(col$size, 22)
      expect_gte(row$size, 22)
    }
  )
})

## ---- Server: housing input --------------------------------------------

test_that("modGeneticDiversityServer defaults housing when input is unset", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      ## No session$setInputs(housing = ...): input$housing is NULL and the
      ## module must fall back to "shelter_pens" rather than error.
      result <- session$getReturned()
      expect_no_error(result$stats())
      expect_false(is.null(result$stats()))
    }
  )
})

test_that("modGeneticDiversityServer threads the housing input through", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(gH) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      ## gH production = 0.5: shelter_pens -> red (1), corral -> yellow (2).
      result <- session$getReturned()
      session$setInputs(housing = "shelter_pens")
      expect_identical(result$stats()$Production, 1L)
      session$setInputs(housing = "corral")
      expect_identical(result$stats()$Production, 2L)
    }
  )
})

## ---- Server: graceful degradation -------------------------------------

test_that("modGeneticDiversityServer shows guidance when no groups formed", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ NULL }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      expect_null(result$stats())
      expect_null(result$heatmap())
      html <- as.character(output$guidance)
      expect_true(any(grepl("Form breeding groups", html)))
    }
  )
})

test_that("modGeneticDiversityServer treats an empty group list as no data", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list() }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      expect_null(result$stats())
    }
  )
})

test_that("modGeneticDiversityServer shows guidance before analysis is run", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ NULL }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      expect_null(result$stats())
      html <- as.character(output$guidance)
      expect_true(any(grepl("Form breeding groups", html)))
    }
  )
})

test_that("modGeneticDiversityServer waits for the kinship matrix", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ NULL }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      expect_null(result$stats())
    }
  )
})

test_that("modGeneticDiversityServer hides guidance once data is present", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      result <- session$getReturned()
      session$setInputs(housing = "shelter_pens")
      html <- as.character(output$guidance)
      expect_false(any(grepl("Form breeding groups", html)))
    }
  )
})

## The module also works out the heat map in the background, only to tell the
## end-to-end tests that it is ready. An error there is an unhandled observer
## error, which ends a real user's whole session (found S928). Output errors do
## not: shiny shows them in the output and carries on, and the test session
## mirrors that (output errors are signalled with close = FALSE).
test_that("modGeneticDiversityServer: a failing heat-map calculation does not end the session", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      ## A member that is not in the pedigree makes the calculation stop.
      groups = shiny::reactive({ list(c("f1", "not-in-pedigree")) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      session$flushReact()
      expect_false(session$isClosed())
      ## The problem is not hidden: reading the stats still reports it.
      expect_error(session$getReturned()$stats(), "ped has no rows")
    }
  )
})

## ---- One message when the groups do not match the pedigree (S995) ---------
## Groups formed on one pedigree stay in Breeding Groups after a new file is
## read or the view is trimmed, so a group can hold an animal the loaded
## pedigree no longer has. The heat map and the guidance both read the same
## calculation, so the page printed the same red error twice (the owner's
## report, S994; both real-app cases measured S995). The page now says one
## plain sentence for that case, and any other calculation error shows once.

groupsOutsidePedigreeNote <- paste(
  "Some animals in the breeding groups are not in the pedigree now loaded",
  "(a new file or a trimmed view). Form the groups again to see the heat map."
)

## What each of the two places on the page shows, as text: an output that
## raises an error shows that error's message (a silent error shows nothing).
slotText <- function(expr) {
  tryCatch(paste(as.character(expr), collapse = " "),
           error = function(e) conditionMessage(e))
}
slotsOf <- function(output) {
  list(guidance = slotText(output$guidance), heatmap = slotText(output$heatmap))
}
timesIn <- function(pattern, slots) {
  sum(grepl(pattern, unlist(slots), fixed = TRUE))
}

test_that("groups that do not match the pedigree show the plain sentence once", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(c("f1", "not-in-pedigree")) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      session$setInputs(housing = "shelter_pens")
      slots <- slotsOf(output)
      expect_equal(timesIn(groupsOutsidePedigreeNote, slots), 1L)
      expect_match(slots$guidance, groupsOutsidePedigreeNote, fixed = TRUE)
    }
  )
})

test_that("with groups outside the pedigree the heat map area shows no error", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(c("f1", "not-in-pedigree")) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      session$setInputs(housing = "shelter_pens")
      slots <- slotsOf(output)
      expect_identical(slots$heatmap, "")
      expect_equal(timesIn("ped has no rows", slots), 0L)
    }
  )
})

test_that("any other calculation error shows once, not in both places", {
  skip_if_not_installed("shiny")

  ## Every group member is in the pedigree, but one is missing from the
  ## kinship matrix, so the calculation stops with a different message.
  kmatShort <- kmat[setdiff(ped$id, "f2"), setdiff(ped$id, "f2")]

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmatShort }),
      currentDate = currentDate
    ),
    {
      session$setInputs(housing = "shelter_pens")
      slots <- slotsOf(output)
      expect_equal(timesIn("kmat is missing kinship for group member(s): f2",
                           slots), 1L)
      expect_equal(timesIn(groupsOutsidePedigreeNote, slots), 0L)
    }
  )
})

## Green by design: the case the note must leave alone.
test_that("a pedigree that holds every group member shows the heat map and no note", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      session$setInputs(housing = "shelter_pens")
      slots <- slotsOf(output)
      expect_equal(timesIn(groupsOutsidePedigreeNote, slots), 0L)
      expect_match(slots$heatmap, "^data:image/png;base64,")
    }
  )
})

## ---- Note about animals with no birth date (S931) -------------------------
## The app gave no sign that animals lack a birth date. When any animal in the
## breeding groups has none, the tab says how many, and how the Production
## column treats the females among them: a female with no birth date counts
## as a breeding-age mother only if the pedigree lists an offspring for her.

test_that("modGeneticDiversityUI has a place for the birth date note", {
  ui_html <- as.character(modGeneticDiversityUI("gdNS"))
  expect_true(grepl("gdNS-birthDateNote", ui_html))
})

## f1, f2 (females) and m1 (male) have no birth date; f1 is the dam of o1.
pedNoBirthNote <- ped
pedNoBirthNote$birth[pedNoBirthNote$id %in% c("f1", "f2", "m1")] <- as.Date(NA)
pedNoBirthNote$dam[pedNoBirthNote$id == "o1"] <- "f1"

test_that("the note says how many animals have no birth date and how Production treats the females", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ pedNoBirthNote }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      session$setInputs(housing = "shelter_pens")
      html <- paste(as.character(output$birthDateNote), collapse = " ")
      expect_true(grepl("3 of the 10 animals in these groups have no birth date",
                        html, fixed = TRUE))
      expect_true(grepl("1 counted", html, fixed = TRUE))
      expect_true(grepl("1 left out", html, fixed = TRUE))
    }
  )
})

test_that("the note uses the singular when one animal has no birth date", {
  skip_if_not_installed("shiny")
  pedOne <- ped
  pedOne$birth[pedOne$id == "m1"] <- as.Date(NA)

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ pedOne }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      session$setInputs(housing = "shelter_pens")
      html <- paste(as.character(output$birthDateNote), collapse = " ")
      expect_true(grepl("1 of the 10 animals in these groups has no birth date",
                        html, fixed = TRUE))
    }
  )
})

test_that("there is no note when every animal in the groups has a birth date", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ ped }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      session$setInputs(housing = "shelter_pens")
      html <- paste(as.character(output$birthDateNote), collapse = " ")
      expect_false(grepl("birth date", html, fixed = TRUE))
    }
  )
})

test_that("there is no note before the heat map is ready", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ NULL }),
      pedigree = shiny::reactive({ pedNoBirthNote }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      html <- paste(as.character(output$birthDateNote), collapse = " ")
      expect_false(grepl("birth date", html, fixed = TRUE))
    }
  )
})

test_that("the note on the tab names both columns that follow the offspring rule", {
  skip_if_not_installed("shiny")

  shiny::testServer(
    modGeneticDiversityServer,
    args = list(
      groups = shiny::reactive({ list(g1, g2) }),
      pedigree = shiny::reactive({ pedNoBirthNote }),
      geneticValues = shiny::reactive({ gv }),
      kinshipMatrix = shiny::reactive({ kmat }),
      currentDate = currentDate
    ),
    {
      session$setInputs(housing = "shelter_pens")
      html <- paste(as.character(output$birthDateNote), collapse = " ")
      expect_true(grepl("Production and Inbreeding columns", html, fixed = TRUE))
    }
  )
})
