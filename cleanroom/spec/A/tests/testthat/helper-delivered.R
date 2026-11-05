## Loads the delivered code: every .R file in /work/out/R (../../out/R from
## this folder, where the tests run). Until code is written there, there is
## nothing to load and every acceptance test fails.
delivered <- list.files(
  file.path("..", "..", "out", "R"),
  pattern = "[.]R$", full.names = TRUE
)
for (file in delivered) {
  source(file, local = TRUE) # nolint: undesirable_function_linter.
}
