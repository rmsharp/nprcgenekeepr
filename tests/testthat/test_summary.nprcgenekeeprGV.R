## Copyright(c) 2017-2026 R. Mark Sharp
# This file is part of nprcgenekeepr
library(testthat)

test_that("summary.nprcgenekeeprGV provides expected output", {
  skip_on_cran()
  set_seed(10L)
  ped <- nprcgenekeepr::pedOne
  ped$birth_date[ped$ego_id == "d2"] <- "2000-04-13"
  ped$birth_date[ped$ego_id == "o4"] <- "2016-04-13"
  ped <- suppressWarnings(qcStudbook(ped, reportErrors = FALSE))
  gvReport <- reportGV(ped, guIter = 10L)
  summaryGV <- summary(gvReport)
  expect_identical(summaryGV[1L], "The genetic value report")
  expect_length(summaryGV, 8L)
})

# Issue #82 Slice 3: the text summary shows the founder-genome-equivalent
# sampling SE inline ("Founder Genome Equivalents: FG +/- SE") when the object
# carries fgSE, and degrades to the bare FG (no dangling "+/-") for objects that
# lack it or carry NA. As of S210 the bundled GV reports are regenerated and
# carry fgSE, so qcPedGvReport surfaces the SE inline; the absent-fgSE
# backward-compat path (a user's pre-2.0.0 saved report) is exercised by
# stripping fgSE from a copy.
test_that("summary.nprcgenekeeprGV shows FG +/- SE inline when fgSE present (issue #82 Slice 3)", {
  gv <- nprcgenekeepr::qcPedGvReport
  gv$fgSE <- 0.05
  out <- summary(gv)
  fgLine <- out[grepl("Founder Genome Equivalents:", out)]
  expect_length(fgLine, 1L)
  expect_match(fgLine, "Founder Genome Equivalents: 52.76 \\+/- 0.05")
})

test_that("summary.nprcgenekeeprGV surfaces the regenerated bundled fgSE inline (issue #82, S210)", {
  ## the regenerated bundled object carries its own fgSE -> shown inline,
  ## value-agnostic (the exact SE is golden data, pinned by test_reportGV.R)
  out <- summary(nprcgenekeepr::qcPedGvReport)
  fgLine <- out[grepl("Founder Genome Equivalents:", out)]
  expect_length(fgLine, 1L)
  expect_match(fgLine, "^Founder Genome Equivalents: 52\\.76 \\+/- [0-9]+\\.[0-9]{2}$")
})

test_that("summary.nprcgenekeeprGV degrades to bare FG when fgSE absent or NA (issue #82 Slice 3)", {
  ## absent (a user's pre-2.0.0 saved report, predating fgSE) -> bare FG,
  ## nothing trailing. Construct it by stripping fgSE from a copy so the
  ## backward-compat path is tested independent of the bundled object.
  gvabs <- nprcgenekeepr::qcPedGvReport
  gvabs$fgSE <- NULL
  out <- summary(gvabs)
  fgLine <- out[grepl("Founder Genome Equivalents:", out)]
  expect_match(fgLine, "Founder Genome Equivalents: 52\\.76$")
  expect_false(grepl("\\+/-", fgLine))

  ## NA fgSE -> still bare FG, no dangling "+/- NA"
  gvna <- nprcgenekeepr::qcPedGvReport
  gvna$fgSE <- NA_real_
  outna <- summary(gvna)
  fgLineNa <- outna[grepl("Founder Genome Equivalents:", outna)]
  expect_false(grepl("\\+/-", fgLineNa))
})

## S920: nothing else pins the two value counts the summary prints (the first
## test only checks the number of lines). The bundled report holds 35 High Value,
## 121 Low Value and 124 Undetermined animals; only the first two are printed.
test_that("summary.nprcgenekeeprGV prints the High Value and Low Value counts", {
  out <- unclass(summary(nprcgenekeepr::qcPedGvReport))
  expect_identical(
    out[grepl("Value Individuals:", out)],
    c("High Value Individuals: 35", "Low Value Individuals: 121")
  )
})

## Mark's rulings S1178 (D2): the "Live Offspring" line counts each living
## offspring of the analyzed animals once (reportGV()'s nLivingOffspring). A
## result made before that total existed prints no such line, since its report
## alone cannot count each offspring once.
test_that("summary.nprcgenekeeprGV counts each living offspring once", {
  gv <- withr::with_seed(1L, reportGV(livingOffspringStudbook(), guIter = 50L))
  out <- unclass(summary(gv))
  ## helper-livingOffspring.R: 5 different living offspring; the per-animal
  ## counts add up to 9, and today's line prints 4.
  expect_identical(out[grepl("Live Offspring", out)], "Live Offspring: 5")
})

test_that("summary.nprcgenekeeprGV prints no Live Offspring line without the total", {
  gv <- nprcgenekeepr::qcPedGvReport
  gv$nLivingOffspring <- NULL
  out <- unclass(summary(gv))
  expect_false(any(grepl("Live Offspring", out)))
  expect_length(out, 7L)
})

test_that("summary.nprcgenekeeprGV prints the shipped qcPedGvReport's 44", {
  out <- unclass(summary(nprcgenekeepr::qcPedGvReport))
  expect_identical(out[grepl("Live Offspring", out)], "Live Offspring: 44")
})
