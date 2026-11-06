## Loads the supplied helper files, every .R file in /work/helpers
## (../../helpers from this folder, where the tests run; ALLOWED.md lists
## them), and then the delivered code: every .R file in /work/out/R
## (../../out/R). Until code is written there, there is nothing to load and
## every acceptance test fails.
for (folder in c("helpers", file.path("out", "R"))) {
  delivered <- list.files(
    file.path("..", "..", folder),
    pattern = "[.]R$", full.names = TRUE
  )
  for (file in delivered) {
    source(file, local = TRUE) # nolint: undesirable_function_linter.
  }
}
