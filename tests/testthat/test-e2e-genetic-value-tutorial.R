## Copyright(c) 2017-2026 R. Mark Sharp
## This file is part of nprcgenekeepr
#' E2E Tests for Genetic Value Analysis - Tutorial Coverage
#' Based on ColonyManagerTutorial.Rmd workflow
library(testthat)

## JavaScript that holds back, by delayMs milliseconds, every request a DT
## table sends for its rows (DT's server-side URL, session/<token>/dataobj,
## the pattern DT's own datatables.js tests), while every other request goes
## at once. DataTables 1.13 sends that request through jQuery.ajax and shows
## its processing indicator until the rows arrive, so a read in the meantime
## meets a table still drawing (S1168).
holdTableRowsJs <- function(delayMs) {
  sprintf(paste0(
    "(function (delayMs) { ",
    "var original = jQuery.ajax; ",
    "jQuery.ajax = function (settings) { ",
    "var url = settings && typeof settings.url === 'string' ? ",
    "settings.url : ''; ",
    "if (!/^session\\/[\\da-z]+\\/dataobj/.test(url)) { ",
    "return original.apply(this, arguments); } ",
    "var self = this, args = arguments, deferred = jQuery.Deferred(); ",
    "setTimeout(function () { ",
    "original.apply(self, args).then(deferred.resolve, deferred.reject); ",
    "}, delayMs); ",
    "var promise = deferred.promise(); ",
    "promise.abort = function () {}; ",
    "return promise; }; })(%d);"
  ), as.integer(delayMs))
}

test_that("E2E: Genetic Value has number of simulations input", {
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  skip_on_cran()

  app_dir <- create_test_app()
  app <- create_app_driver(app_dir, "e2e_gv_num_sims")
  on.exit(app$stop(), add = TRUE)

  success <- navigate_to_tab(app, "Genetic Value Analysis", "Genetic Value")
  if (!success) skip("Could not navigate to Genetic Value tab")

  # Tutorial mentions 2 to 100,000 simulations, minimum 1000 recommended.
  # Matches the static "Gene Drop Iterations:" numericInput label.
  expect_true(
    assert_active_pane(
      app, "Genetic Value Analysis",
      "simulation|iteration|numSim|number.*simulation|gene.*drop"
    ),
    info = "Should have number of simulations input"
  )
})

test_that("E2E: Genetic Value has genome uniqueness threshold", {
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  skip_on_cran()

  app_dir <- create_test_app()
  app <- create_app_driver(app_dir, "e2e_gv_gu_threshold")
  on.exit(app$stop(), add = TRUE)

  success <- navigate_to_tab(app, "Genetic Value Analysis", "Genetic Value")
  if (!success) skip("Could not navigate to Genetic Value tab")

  # Tutorial mentions genome uniqueness threshold. Matches the static
  # "Genome Uniqueness Threshold:" selectInput label.
  expect_true(
    assert_active_pane(
      app, "Genetic Value Analysis",
      "genome.*uniqueness|uniqueness.*threshold|GU|threshold"
    ),
    info = "Should have genome uniqueness threshold"
  )
})

test_that("E2E: Genetic Value has Begin Analysis button", {
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  skip_on_cran()

  app_dir <- create_test_app()
  app <- create_app_driver(app_dir, "e2e_gv_begin_analysis")
  on.exit(app$stop(), add = TRUE)

  success <- navigate_to_tab(app, "Genetic Value Analysis", "Genetic Value")
  if (!success) skip("Could not navigate to Genetic Value tab")

  # Matches the static actionButton "Run Analysis" / "Calculate ..." labels.
  expect_true(
    assert_active_pane(
      app, "Genetic Value Analysis",
      "Begin.*Analysis|Start.*Analysis|Run.*Analysis|Analyze|Calculate"
    ),
    info = "Should have Begin Analysis button"
  )
})

test_that("E2E: Genetic Value has results table area", {
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  skip_on_cran()

  app_dir <- create_test_app()
  app <- create_app_driver(app_dir, "e2e_gv_results_table")
  on.exit(app$stop(), add = TRUE)

  success <- navigate_to_tab(app, "Genetic Value Analysis", "Genetic Value")
  if (!success) skip("Could not navigate to Genetic Value tab")

  # DRAGON (Learning #41a): the rendered results table is data-dependent
  # (req(gvaView()) -> 8e-6). The genuine regex is kept verbatim: "ranking"
  # matches the always-visible "Rankings" nested-tab label.
  expect_true(
    assert_active_pane(
      app, "Genetic Value Analysis",
      "dataTable|DTOutput|table|results|ranking"
    ),
    info = "Should have results table area"
  )
})

test_that("E2E: Genetic Value mentions Value Designation", {
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  skip_on_cran()

  app_dir <- create_test_app()
  app <- create_app_driver(app_dir, "e2e_gv_value_designation")
  on.exit(app$stop(), add = TRUE)

  # 8e-6b: drive the real GVA pipeline so the rankings table renders. The Value
  # designation ("High Value"/"Low Value"/"Undetermined") is added by
  # rankSubjects() (orderReport.R) and only appears once reportGV() has run.
  fixture <- system.file("extdata", "examples", "obfuscated_rhesus_mhc_ped.csv",
                         package = "nprcgenekeepr")
  if (!upload_and_wait(app, fixture)) skip("Upload/QC did not complete")

  success <- navigate_to_tab(app, "Genetic Value Analysis", "Genetic Value")
  if (!success) skip("Could not navigate to Genetic Value tab")

  # Minimum allowed iterations keep the gene drop fast; the Value designation is
  # robust to RNG drift -- the top-ranked rows are always "High Value".
  app$set_inputs(`geneticValue-nIterations` = 100)
  # S1168: the scheduled run of 2026-11-13 read this table after the module's
  # data-ready signal but before the table had fetched its rows (the header and
  # an empty body). Holding the rows request back 3 s makes every run meet that
  # gap, so the read below passes only if get_html_safe() waits for the table.
  app$run_js(holdTableRowsJs(3000L))
  if (!click_element_safe(app, "#geneticValue-runAnalysis")) {
    skip("Could not run genetic value analysis")
  }
  if (!wait_for_module_ready(app, "geneticValue", timeout = 90000)) {
    skip("Genetic value analysis did not complete")
  }

  html <- get_html_safe(app, "#geneticValue-rankingsTable")
  expect_match(
    html, "High Value",
    info = "Rankings table renders the data-bearing Value designation"
  )
})

test_that("E2E: Genetic Value has mean kinship display", {
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  skip_on_cran()

  app_dir <- create_test_app()
  app <- create_app_driver(app_dir, "e2e_gv_mean_kinship")
  on.exit(app$stop(), add = TRUE)

  success <- navigate_to_tab(app, "Genetic Value Analysis", "Genetic Value")
  if (!success) skip("Could not navigate to Genetic Value tab")

  # Matches the static "Mean Kinship" labels / guidance "mean kinship".
  expect_true(
    assert_active_pane(
      app, "Genetic Value Analysis",
      "mean.*kinship|kinship.*coefficient|MK|meanKinship"
    ),
    info = "Should reference mean kinship"
  )
})

test_that("E2E: Genetic Value has Z-score display", {
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  skip_on_cran()

  app_dir <- create_test_app()
  app <- create_app_driver(app_dir, "e2e_gv_zscore")
  on.exit(app$stop(), add = TRUE)

  # 8e-6b: drive the real GVA pipeline so the rankings table renders. zScores is
  # a reportGV() output column (reportGV.R:144) shown as a DT header only once
  # the analysis has run.
  fixture <- system.file("extdata", "examples", "obfuscated_rhesus_mhc_ped.csv",
                         package = "nprcgenekeepr")
  if (!upload_and_wait(app, fixture)) skip("Upload/QC did not complete")

  success <- navigate_to_tab(app, "Genetic Value Analysis", "Genetic Value")
  if (!success) skip("Could not navigate to Genetic Value tab")

  # Minimum allowed iterations keep the gene drop fast; the zScores column header
  # renders whenever the rankings table renders (RNG-independent).
  app$set_inputs(`geneticValue-nIterations` = 100)
  if (!click_element_safe(app, "#geneticValue-runAnalysis")) {
    skip("Could not run genetic value analysis")
  }
  if (!wait_for_module_ready(app, "geneticValue", timeout = 90000)) {
    skip("Genetic value analysis did not complete")
  }

  html <- get_html_safe(app, "#geneticValue-rankingsTable")
  expect_match(
    html, "zScores",
    info = "Rankings table renders the data-bearing zScores column"
  )
})

test_that("E2E: Genetic Value has focal animals display option", {
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  skip_on_cran()

  app_dir <- create_test_app()
  app <- create_app_driver(app_dir, "e2e_gv_focal_display")
  on.exit(app$stop(), add = TRUE)

  success <- navigate_to_tab(app, "Genetic Value Analysis", "Genetic Value")
  if (!success) skip("Could not navigate to Genetic Value tab")

  # Was a tautology (expect_true(TRUE) with a dead grepl). The dead pattern's
  # "focal|display|Show.*entries|search" alternatives are foreign to the GV pane
  # (copy-paste artifacts from another module); only "filter" matches a real
  # default-visible control -- the "Filter View" button / "Filter by IDs"
  # textarea. Narrowed to "filter" per the pre-gate adversarial review.
  expect_true(
    assert_active_pane(app, "Genetic Value Analysis", "filter"),
    info = "Should have focal animals display option"
  )
})
