## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## RED (S985; BACKLOG.md:156): once groupAddAssign() stops for harem = TRUE with
## a non-zero sexRatio (test_haremSexRatioStop.R), three places say so: the help
## of the harem argument, the help of the sexRatio argument (each in the man
## page and in the roxygen block), and the Breeding Group Formation article.
## None says it at HEAD; the article only says the two "are alternative
## strategies".
##
## The sentences are the ones the owner approved at the RED to GREEN gate
## (S985), so each block pins its sentence word for word. Emphasis marks, code
## quotes and line breaks do not count as a difference (plainSource(),
## roxygenText(), manText()).
##
## The pages sit outside a built package (man/ and R/ are not installed), so
## each block skips where its page is absent and runs from the source tree.

haremHelpSentence <- paste(
  "It cannot be combined with a non-zero sexRatio; the call stops with a",
  "message naming both settings."
)
sexRatioHelpSentence <- paste(
  "A non-zero sexRatio cannot be combined with harem = TRUE; the call stops",
  "with a message."
)
articleSentence <- paste(
  "harem and sexRatio are alternative strategies -- use one or the other;",
  "passing both to groupAddAssign() stops with a message."
)

groupAddAssignHelp <- helpPlaces("groupAddAssign", "groupAddAssign.R")

test_that("the readers find the help and the article", {
  skipUnlessHelpInSourceTree(groupAddAssignHelp)
  for (place in names(groupAddAssignHelp)) {
    expect_match(groupAddAssignHelp[[place]](), "harem", fixed = TRUE,
                 info = place)
  }
  expect_match(
    plainSource("vignettes", "articles", "breeding-group-formation.qmd"),
    "alternative strategies",
    fixed = TRUE
  )
})

test_that("the groupAddAssign help says a harem cannot take a sex ratio", {
  skipUnlessHelpInSourceTree(groupAddAssignHelp)
  for (place in names(groupAddAssignHelp)) {
    text <- groupAddAssignHelp[[place]]()
    expect_equal(occurrences(text, haremHelpSentence), 1L,
                 info = paste(place, "- harem argument"))
    expect_equal(occurrences(text, sexRatioHelpSentence), 1L,
                 info = paste(place, "- sexRatio argument"))
  }
})

test_that("the article says passing both harem and sexRatio stops", {
  text <- plainSource("vignettes", "articles", "breeding-group-formation.qmd")
  expect_equal(occurrences(text, articleSentence), 1L)
})
