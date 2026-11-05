## Loads the code under test: every .R file in out/R (../../R from here).
delivered <- list.files(
  file.path("..", "..", "R"),
  pattern = "[.]R$", full.names = TRUE
)
for (file in delivered) {
  source(file, local = TRUE) # nolint: undesirable_function_linter.
}
