## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Issue #138, slice 3: the colony overview on the Diagram tab
## (docs/planning/colony-overview-design.md section 5.5). Mark's rulings: D2
## (a click draws the line plus its sires and changes nothing else), D3 (the
## overview sits below the limit message; under the limit the tab is
## unchanged), D4 (lines of 10 or more animals get a circle), D6 (the drawn
## line is what getMaternalLinePedigree() returns, so a script draws it
## exactly as the tab does) and D9. The four sentences are Mark's S1155
## approval, with "gray" (S1155) and the no-line note in one sentence.
##
## The overview's click sends {priority: 'event'}: without it the browser
## drops a value equal to the last one sent, so a line clicked, left with
## Back and clicked again would not be drawn. testServer() runs no
## JavaScript, so the click code is pinned here and the real-app check
## clicks twice.

## A colony of n animals (n of 27 or more) with two maternal lines of 10 or
## more animals:
##  - L1: 12 animals (L1 and her young L1a to L1k), all living.
##  - L2: 11 animals (L2 and her young L2a to L2j), none living (each has an
##    exit date), so its circle is gray.
##  - L1a, L1's son, sired 5 of L2's young; L2a, L2's son, sired 6 of L1's.
##    The two lines are linked by 11 young.
##  - S2, a sire with no recorded dam, sired the rest and is a line of one.
##  - L3 is a line of 3 (L3, L3a, L3b).
##  - The other n - 27 animals (P0001 on) have no recorded relatives.
## With standIn = TRUE the last of those is UZZZZ, a generated unknown-parent
## id, which the Display Unknown IDs box hides.
colonyOfLines <- function(n, standIn = FALSE) {
  animals <- function(id, sire, dam, sex, exit = NA_character_) {
    data.frame(id = id, sire = sire, dam = dam, sex = sex, exit = exit,
               stringsAsFactors = FALSE)
  }
  l2Young <- paste0("L2", letters[1:10])
  l1Young <- paste0("L1", letters[1:11])
  core <- rbind(
    animals("S2", NA, NA, "M"),
    animals("L2", NA, NA, "F", "2020-01-01"),
    animals(l2Young, ifelse(seq_along(l2Young) %in% 2:6, "L1a", "S2"), "L2",
            c("M", rep("F", 9L)), "2020-01-01"),
    animals("L1", NA, NA, "F"),
    animals(l1Young, ifelse(seq_along(l1Young) %in% 2:7, "L2a", "S2"), "L1",
            c("M", rep("F", 10L))),
    animals("L3", NA, NA, "F"),
    animals(c("L3a", "L3b"), "S2", "L3", "F")
  )
  padIds <- sprintf("P%04d", seq_len(n - nrow(core)))
  if (standIn) padIds[length(padIds)] <- "UZZZZ"
  rbind(core, animals(padIds, NA, NA,
                      rep(c("M", "F"), length.out = length(padIds))))
}

## One maternal line of 403 animals: BIG, her son BS, and the 401 young BS
## sired by her. With sireInLine = FALSE, BS has no recorded dam, so he is a
## line of one and BIG's line has 402 animals.
oneLineColony <- function(sireInLine = TRUE) {
  young <- sprintf("B%03d", 1:401)
  data.frame(
    id = c("BIG", "BS", young),
    sire = c(NA, NA, rep("BS", 401L)),
    dam = c(NA, if (sireInLine) "BIG" else NA, rep("BIG", 401L)),
    sex = c("F", "M", rep(c("M", "F"), length.out = 401L)),
    stringsAsFactors = FALSE
  )
}

## Runs `code` in a modPedigreeServer session on `studbook` (a data frame,
## or a reactive returning one), with the whole pedigree in view unless
## trim = TRUE, and `style` chosen first when it is not NULL. `code` sees the
## session's `input`, `output` and `session`, as in shiny::testServer().
## clearFocalAnimals is set because Update Focal Animals reads it.
withColonyTab <- function(studbook, code, style = NULL, trim = FALSE) {
  first <- c(list(displayUnknownIds = TRUE, trimPedigree = trim,
                  clearFocalAnimals = FALSE),
             if (!is.null(style)) list(pedigreeEdgeStyle = style))
  shiny::testServer(
    modPedigreeServer,
    {
      do.call(session$setInputs, first)
      {{ code }}
    },
    args = list(studbook = if (is.function(studbook)) {
      studbook
    } else {
      shiny::reactive({ studbook })
    })
  )
}

## The tab's text: tags removed, runs of white space made single spaces.
tabText <- function(html) {
  trimws(gsub("\\s+", " ", gsub("<[^>]+>", " ", html)))
}

## TRUE when every pattern is found in `html`, in the order given.
inOrder <- function(html, patterns) {
  at <- vapply(patterns, function(p) regexpr(p, html, fixed = TRUE)[[1L]],
               integer(1L))
  all(at > 0L) && !is.unsorted(at, strictly = TRUE)
}

## The text of the over-limit message (the warning box), as in
## test_modPedigree_directReachable.R; NA when there is no such box.
limitMessage <- function(html) {
  box <- regmatches(
    html,
    regexpr('(?s)<div class="alert alert-warning">.*?</div>', html,
            perl = TRUE)
  )
  if (length(box) == 0L) return(NA_character_)
  trimws(gsub("\\s+", " ", gsub("<[^>]+>", "", box)))
}

## The edge-style radio buttons: named by value, TRUE for the selected one.
styleButtons <- function(html) {
  tags <- regmatches(html, gregexpr("<input[^>]*>", html))[[1L]]
  tags <- tags[grepl('name="[^"]*-pedigreeEdgeStyle"', tags)]
  values <- sub('.*value="([^"]*)".*', "\\1", tags)
  stats::setNames(grepl("checked", tags, fixed = TRUE), values)
}

## The S1077 message for `n` animals between the two limits.
directOfferMessage <- function(n) {
  sprintf(
    paste(
      "Diagram not shown: %d animals exceeds the 400-animal limit of the",
      "Rectilinear style. Choose Direct above to draw up to 750 animals, or",
      "narrow the focal-animal selection."
    ),
    n
  )
}

## The plain message above 750 animals (or above the Direct limit).
plainLimitMessage <- function(n, cap) {
  sprintf(
    paste(
      "Diagram not shown: %d animals exceeds the %d-animal display limit.",
      "Narrow the focal-animal selection to view a diagram."
    ),
    n, cap
  )
}

## The four sentences Mark approved (S1155).
keyLine <- paste(
  "Each circle is a maternal line, sized by its number of animals; gray",
  "lines have no living animal. A link joins two lines when one line's",
  "sires fathered young in the other; thicker links mean more young. Click",
  "a circle to draw that line."
)
noLineNote <- paste(
  "No maternal line has 10 or more animals, so there is no overview to",
  "draw."
)
smallerLinesNote420 <- paste(
  "397 animals in 395 smaller maternal lines (fewer than 10 animals each)",
  "are not shown; 393 of them have no recorded parent or offspring. Find",
  "them in the Table tab."
)
headingL1 <- paste(
  "Maternal line of L1: 12 animals and the sires of their young (14",
  "animals in all)."
)

## The click code the tab gives each widget.
overviewClick <- function(session) {
  sprintf(
    "function(nodes) { Shiny.setInputValue('%s', nodes.nodes, %s); }",
    session$ns("colonyOverview_click"), "{priority: 'event'}"
  )
}
diagramClick <- function(session) {
  sprintf("function(nodes) { Shiny.setInputValue('%s', nodes.nodes); }",
          session$ns("pedigreeDiagram_click"))
}

## Whether the tab shows the overview widget, the diagram widget, or a drawn
## line (its Back button).
showsOverview <- function(html) grepl('-colonyOverview"', html, fixed = TRUE)
showsDiagram <- function(html) grepl('-pedigreeDiagram"', html, fixed = TRUE)
showsLine <- function(html) {
  grepl('-backToColonyOverview"', html, fixed = TRUE)
}

## The states of design section 5.5's table.

test_that(
  "within the limit, a colony with lines of 10 or more shows today's
   diagram and no overview", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  ## A guard: this slice must not change the tab under the limit.
  withColonyTab(colonyOfLines(400L), {
    html <- output$pedigreeDiagramUI$html
    expect_true(showsDiagram(html))
    expect_false(showsOverview(html))
    expect_false(showsLine(html))
    expect_false(grepl("maternal line", html, fixed = TRUE))
  })
})

test_that(
  "over the Rectilinear limit up to 750 animals: the S1077 buttons and
   message unchanged, then the key line, the overview and the note", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    html <- output$pedigreeDiagramUI$html
    expect_identical(styleButtons(html),
                     c(direct = FALSE, rectilinear = TRUE))
    expect_identical(limitMessage(html), directOfferMessage(420L))
    expect_true(inOrder(html, c('-pedigreeEdgeStyle"', "Diagram not shown",
                                "Each circle is a maternal line",
                                '-colonyOverview"',
                                "smaller maternal lines")))
    expect_false(showsDiagram(html))
    expect_false(showsLine(html))
  })
})

test_that(
  "over 750 animals in Rectilinear: the plain message unchanged, no style
   buttons, then the key line, the overview and the note", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(751L), {
    html <- output$pedigreeDiagramUI$html
    expect_identical(limitMessage(html), plainLimitMessage(751L, 400L))
    expect_length(styleButtons(html), 0L)
    expect_true(inOrder(html, c("Diagram not shown",
                                "Each circle is a maternal line",
                                '-colonyOverview"',
                                "smaller maternal lines")))
    expect_false(showsDiagram(html))
  })
})

test_that(
  "over 750 animals in Direct: the plain message unchanged, then the
   overview block; a click on L2 draws L2", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(751L), style = "direct", {
    html <- output$pedigreeDiagramUI$html
    expect_identical(limitMessage(html), plainLimitMessage(751L, 750L))
    expect_length(styleButtons(html), 0L)
    expect_true(inOrder(html, c("Diagram not shown",
                                "Each circle is a maternal line",
                                '-colonyOverview"',
                                "smaller maternal lines")))

    session$setInputs(colonyOverview_click = "L2")
    html <- output$pedigreeDiagramUI$html
    expect_true(grepl(
      paste("Maternal line of L2: 11 animals and the sires of their young",
            "(13 animals in all)."),
      tabText(html), fixed = TRUE
    ))
    expect_true(showsDiagram(html))
    expect_false(showsOverview(html))
    expect_identical(styleButtons(html),
                     c(direct = TRUE, rectilinear = FALSE))
  })
})

for (n in c(401L, 751L)) {
  test_that(
    sprintf(
      "a pedigree of %d animals with no line of 10 or more: the limit
       message, then one note in place of the overview", n
    ), {
    skip_if_not_installed("shiny")
    skip_if_not_installed("visNetwork")

    withColonyTab(pedigreeOfSize(n), {
      html <- output$pedigreeDiagramUI$html
      expect_identical(
        limitMessage(html),
        if (n <= 750L) directOfferMessage(n) else plainLimitMessage(n, 400L)
      )
      expect_true(grepl(noLineNote, tabText(html), fixed = TRUE))
      expect_true(inOrder(html, c("Diagram not shown", "No maternal line")))
      expect_false(showsOverview(html))
      expect_false(grepl("Each circle is", html, fixed = TRUE))
      expect_false(grepl("smaller maternal line", html, fixed = TRUE))
      expect_false(grepl("visNetwork", html, fixed = TRUE))
    })
  })
}

## The approved sentences, word for word.

test_that("the key line is the approved sentence", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    expect_true(grepl(keyLine, tabText(output$pedigreeDiagramUI$html),
                      fixed = TRUE))
  })
})

test_that("the smaller-lines note counts the animals in smaller lines", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  ## S2 (1 animal), L3 (3) and the 393 animals with no recorded relatives.
  withColonyTab(colonyOfLines(420L), {
    expect_true(grepl(smallerLinesNote420,
                      tabText(output$pedigreeDiagramUI$html), fixed = TRUE))
  })
})

test_that("the smaller-lines note uses singular forms for a count of 1", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  ## BS, with no recorded dam, is the one smaller line; he sired 401 young.
  withColonyTab(oneLineColony(sireInLine = FALSE), {
    expect_true(grepl(
      paste("1 animal in 1 smaller maternal line (fewer than 10 animals",
            "each) is not shown; 0 of them have no recorded parent or",
            "offspring. Find them in the Table tab."),
      tabText(output$pedigreeDiagramUI$html), fixed = TRUE
    ))
  })
})

test_that("the smaller-lines note is left out when there is no smaller line", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(oneLineColony(), {
    html <- output$pedigreeDiagramUI$html
    expect_true(showsOverview(html))
    expect_false(grepl("smaller maternal line", html, fixed = TRUE))
  })
})

## The overview widget.

test_that(
  "the overview is drawColonyOverview() of makeColonyOverview(), 800 px
   tall, with the tab's click code", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    html <- output$pedigreeDiagramUI$html
    box <- regmatches(html, regexpr('<div[^>]*-colonyOverview"[^>]*>', html))
    expect_length(box, 1L)
    expect_true(grepl("height:800px", box, fixed = TRUE))

    output$scripted <- visNetwork::renderVisNetwork(
      drawColonyOverview(makeColonyOverview(session$returned$pedigree()),
                         onClick = overviewClick(session))
    )
    expect_identical(as.character(output$colonyOverview),
                     as.character(output$scripted))
    expect_true(grepl('"id":["L1","L2"]', output$colonyOverview,
                      fixed = TRUE))
    expect_true(grepl("Click to draw this line", output$colonyOverview,
                      fixed = TRUE))
  })
})

## Choosing a line.

test_that(
  "a click on a circle draws that line: the Back button and the heading,
   then the diagram and its controls; no overview, no limit message", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    session$setInputs(colonyOverview_click = "L1")
    html <- output$pedigreeDiagramUI$html
    text <- tabText(html)
    expect_true(grepl("Back to the colony overview", text, fixed = TRUE))
    expect_true(grepl(headingL1, text, fixed = TRUE))
    expect_true(inOrder(html, c('-backToColonyOverview"',
                                "Maternal line of L1:",
                                '-pedigreeEdgeStyle"', '-pedigreeShowNames"',
                                '-pedigreeDiagram"')))
    expect_false(showsOverview(html))
    expect_false(grepl("Diagram not shown", html, fixed = TRUE))
    expect_false(grepl("Each circle is", html, fixed = TRUE))
  })
})

for (line in c("L1", "L2")) {
  test_that(
    sprintf(
      "the drawn line %s is the script's drawing of getMaternalLinePedigree()",
      line
    ), {
    skip_if_not_installed("shiny")
    skip_if_not_installed("visNetwork")

    withColonyTab(colonyOfLines(420L), {
      session$setInputs(colonyOverview_click = line)
      output$scripted <- visNetwork::renderVisNetwork(
        drawPedigreeDiagram(
          makePedigreeMatingLayout(
            getMaternalLinePedigree(session$returned$pedigree(), line),
            edgeStyle = "rectilinear"
          ),
          edgeStyle = "rectilinear", onClick = diagramClick(session)
        )
      )
      expect_identical(as.character(output$pedigreeDiagram),
                       as.character(output$scripted))
    })
  })
}

test_that(
  "from the overview, an empty click or a click naming no drawn line does
   nothing", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  ## L3 is a line, but of 3 animals, so it has no circle.
  withColonyTab(colonyOfLines(420L), {
    before <- output$pedigreeDiagramUI$html
    expect_true(showsOverview(before))
    for (click in list(character(0L), "L3", "NOTANID")) {
      session$setInputs(colonyOverview_click = click)
      expect_identical(output$pedigreeDiagramUI$html, before)
    }
  })
})

test_that("Back clears the chosen line and shows the overview again", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    before <- output$pedigreeDiagramUI$html
    session$setInputs(colonyOverview_click = "L1")
    expect_true(showsLine(output$pedigreeDiagramUI$html))
    session$setInputs(backToColonyOverview = 1L)
    expect_identical(output$pedigreeDiagramUI$html, before)
  })
})

test_that(
  "choosing a line changes no focal animal, population, Table or returned
   pedigree (D2)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    returned <- session$returned
    state <- function() {
      list(returned$focalAnimals(), returned$pedigree(),
           returned$analysisPedigree(), returned$populationCount(),
           returned$nAnimals(), output$pedigreeTable)
    }
    before <- state()
    session$setInputs(colonyOverview_click = "L1")
    expect_true(grepl("Maternal line of L1:", output$pedigreeDiagramUI$html,
                      fixed = TRUE))
    expect_identical(state(), before)
  })
})

## When the chosen line is cleared, and when it is kept.

test_that(
  "the chosen line is cleared when Display Unknown IDs changes the animals,
   and not drawn again when the box is ticked again", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L, standIn = TRUE), {
    session$setInputs(colonyOverview_click = "L1")
    expect_true(showsLine(output$pedigreeDiagramUI$html))

    session$setInputs(displayUnknownIds = FALSE)
    html <- output$pedigreeDiagramUI$html
    expect_false(showsLine(html))
    expect_true(showsOverview(html))
    expect_identical(limitMessage(html), directOfferMessage(419L))

    session$setInputs(displayUnknownIds = TRUE)
    expect_false(showsLine(output$pedigreeDiagramUI$html))
  })
})

test_that(
  "the chosen line is cleared when the focal trim changes the animals", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    session$setInputs(colonyOverview_click = "L1")
    expect_true(showsLine(output$pedigreeDiagramUI$html))

    ## Trim with no focal animal trims nothing, so the line stays.
    session$setInputs(trimPedigree = TRUE)
    expect_true(showsLine(output$pedigreeDiagramUI$html))

    ## L1b's ancestors: L1, L2a, and L2a's parents S2 and L2.
    session$setInputs(focalAnimalIds = "L1b")
    session$setInputs(updateFocalAnimals = 1L)
    html <- output$pedigreeDiagramUI$html
    expect_identical(session$returned$nAnimals(), 5L)
    expect_false(showsLine(html))
    expect_true(showsDiagram(html))
  })
})

test_that("the chosen line is cleared when a new studbook is loaded", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  studbook <- shiny::reactiveVal(colonyOfLines(420L))
  withColonyTab(studbook, {
    session$setInputs(colonyOverview_click = "L1")
    expect_true(showsLine(output$pedigreeDiagramUI$html))

    studbook(colonyOfLines(430L))
    session$flushReact()
    html <- output$pedigreeDiagramUI$html
    expect_false(showsLine(html))
    expect_true(showsOverview(html))
    expect_identical(limitMessage(html), directOfferMessage(430L))
  })
})

test_that(
  "the chosen line is kept when only the population changes (Trim off)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    session$setInputs(colonyOverview_click = "L1")
    expect_true(showsLine(output$pedigreeDiagramUI$html))

    session$setInputs(focalAnimalIds = "L1b")
    session$setInputs(updateFocalAnimals = 1L)
    expect_equal(session$returned$populationCount(), 1L)
    html <- output$pedigreeDiagramUI$html
    expect_true(showsLine(html))
    expect_true(grepl(headingL1, tabText(html), fixed = TRUE))
  })
})

test_that(
  "with Trim off, clicking an animal in the drawn line sets it as the focal
   animal and keeps the line", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), {
    session$setInputs(colonyOverview_click = "L1")
    session$setInputs(pedigreeDiagram_click = "L1b")
    expect_identical(session$returned$focalAnimals(), "L1b")
    expect_true(showsLine(output$pedigreeDiagramUI$html))
  })
})

test_that(
  "with Trim on, clicking an animal in the drawn line narrows the pedigree
   to its relatives and clears the line", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(colonyOfLines(420L), trim = TRUE, {
    session$setInputs(colonyOverview_click = "L1")
    expect_true(showsLine(output$pedigreeDiagramUI$html))

    session$setInputs(pedigreeDiagram_click = "L1b")
    html <- output$pedigreeDiagramUI$html
    expect_identical(session$returned$focalAnimals(), "L1b")
    expect_identical(session$returned$nAnimals(), 5L)
    expect_false(showsLine(html))
    expect_true(showsDiagram(html))
  })
})

test_that(
  "a chosen line over the Rectilinear limit shows the Back button, the
   heading and the S1077 buttons and message; Direct then draws it", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("visNetwork")

  withColonyTab(oneLineColony(), {
    session$setInputs(colonyOverview_click = "BIG")
    html <- output$pedigreeDiagramUI$html
    expect_true(grepl(
      paste("Maternal line of BIG: 403 animals and the sires of their young",
            "(403 animals in all)."),
      tabText(html), fixed = TRUE
    ))
    expect_identical(styleButtons(html),
                     c(direct = FALSE, rectilinear = TRUE))
    expect_identical(limitMessage(html), directOfferMessage(403L))
    expect_true(inOrder(html, c('-backToColonyOverview"',
                                "Maternal line of BIG:",
                                '-pedigreeEdgeStyle"', "Diagram not shown")))
    expect_false(showsOverview(html))
    expect_false(grepl("Each circle is", html, fixed = TRUE))

    session$setInputs(pedigreeEdgeStyle = "direct")
    html <- output$pedigreeDiagramUI$html
    expect_true(showsDiagram(html))
    expect_true(showsLine(html))
    expect_false(grepl("Diagram not shown", html, fixed = TRUE))
    expect_identical(styleButtons(html),
                     c(direct = TRUE, rectilinear = FALSE))
  })
})
