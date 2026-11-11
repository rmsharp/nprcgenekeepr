## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
##
## Readers of the Diagram tab's HTML (output$pedigreeDiagramUI$html in a
## modPedigreeServer testServer() session) and the over-limit messages it
## should hold. Shared by test_modPedigree_directReachable.R (S1077) and
## test_modPedigree_colonyOverview.R (issue #138 slice 3), which each held a
## copy until S1155's refactor (Mark's pick).

# The text of the over-limit message (the warning box) in `html`, with runs
# of white space made single spaces; NA when there is no such box.
limitMessage <- function(html) {
  box <- regmatches(
    html,
    regexpr('(?s)<div class="alert alert-warning">.*?</div>', html,
            perl = TRUE)
  )
  if (length(box) == 0L) return(NA_character_)
  trimws(gsub("\\s+", " ", gsub("<[^>]+>", "", box)))
}

# The edge-style radio buttons in `html`: a named logical, one element per
# button in page order, named by its value, TRUE for the selected one.
styleButtons <- function(html) {
  tags <- regmatches(html, gregexpr("<input[^>]*>", html))[[1L]]
  tags <- tags[grepl('name="[^"]*-pedigreeEdgeStyle"', tags)]
  values <- sub('.*value="([^"]*)".*', "\\1", tags)
  stats::setNames(grepl("checked", tags, fixed = TRUE), values)
}

# The S1077 message (owner ruling "Buttons and wording") for `n` animals
# between the two limits, 401 to 750, in the Rectilinear style.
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

# The message as it was before S1077, which stays above 750 animals (and
# above the Direct limit): `n` animals over the limit `cap`.
plainLimitMessage <- function(n, cap) {
  sprintf(
    paste(
      "Diagram not shown: %d animals exceeds the %d-animal display limit.",
      "Narrow the focal-animal selection to view a diagram."
    ),
    n, cap
  )
}
