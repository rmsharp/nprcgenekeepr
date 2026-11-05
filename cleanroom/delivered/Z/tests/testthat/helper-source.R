## Loads the code under test from ../../R (out/R), where the tests run.
for (file in list.files(file.path("..", "..", "R"), pattern = "[.]R$",
                        full.names = TRUE)) {
  source(file, local = TRUE) # nolint: undesirable_function_linter.
}
