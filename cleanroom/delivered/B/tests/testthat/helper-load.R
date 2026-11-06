## Loads the supplied helpers (/work/helpers) and the delivered code
## (/work/out/R), seen from /work/out/tests/testthat.
for (folder in c(file.path("..", "..", "..", "helpers"),
                 file.path("..", "..", "R"))) {
  for (file in list.files(folder, pattern = "[.]R$", full.names = TRUE)) {
    source(file, local = TRUE) # nolint: undesirable_function_linter.
  }
}
