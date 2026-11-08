## Loads the supplied helpers (/work/helpers) and then the delivered code
## (/work/out/R), as the acceptance tests' loader does.
for (folder in c(file.path("..", "..", "..", "helpers"),
                 file.path("..", "..", "R"))) {
  for (file in list.files(folder, pattern = "[.]R$", full.names = TRUE)) {
    source(file, local = TRUE) # nolint: undesirable_function_linter.
  }
}
