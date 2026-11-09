## Prints the version comparison's side-by-side table (S1141) from
## runVersionTiming.R's files, as a Markdown table: each case and input, both
## versions' median seconds and call memory (peak resident memory above the
## start, MiB), the ratios and the output verdict. Run from the project root:
##   Rscript tools/pedigreeComparison/summarizeVersionTiming.R [--out=<dir>]
# nolint start: undesirable_function_linter.
source(file.path("tools", "pedigreeComparison", "timingHarness.R"))
source(file.path("tools", "pedigreeComparison", "versionTiming.R"))
# nolint end
## The helpers come from the files sourced above, which lintr cannot see.
# nolint start: object_usage_linter.
outDir <- scriptOption(
  commandArgs(trailingOnly = TRUE), "out",
  file.path("tools", "pedigreeComparison", "results", "version")
)
cells <- utils::read.csv(file.path(outDir, "versionCells.csv"),
  stringsAsFactors = FALSE
)
outputsFile <- file.path(outDir, "versionOutputs.csv")
outputs <- if (file.exists(outputsFile)) {
  utils::read.csv(outputsFile, stringsAsFactors = FALSE)
}
t <- versionComparisonTable(cells, outputs)
figure <- function(x, digits) {
  ifelse(is.na(x), "--", formatC(x, format = "f", digits = digits,
                                 big.mark = ","))
}
seconds <- function(x, status) ifelse(status == "ok", figure(x, 3L), status)
shown <- data.frame(
  Case = t$case, Input = sub("^synthetic_", "", t$input),
  `3.0.0 s` = seconds(t$oldSeconds, t$oldStatus),
  `new s` = seconds(t$newSeconds, t$newStatus),
  `Speed (3.0.0 / new)` = figure(t$speedRatio, 2L),
  `3.0.0 MiB` = figure(t$oldCallMb, 0L), `new MiB` = figure(t$newCallMb, 0L),
  `Memory (new / 3.0.0)` = figure(t$memoryRatio, 2L),
  Output = ifelse(is.na(t$output), "--", t$output),
  check.names = FALSE
)
cat(knitr::kable(shown, format = "pipe", align = "llrrrrrrl"), sep = "\n")
# nolint end
