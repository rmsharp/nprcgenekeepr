# Code style

Your code joins an R package whose lint settings are in `.lintr` (in `/work`).
`Rscript -e 'lintr::lint_dir("out/R")'` must report nothing. In short:

- Names are camelCase (`clampValues`, `lowerBound`); file names match the
  function they hold (`out/R/clampValues.R`).
- Lines are at most 80 characters; indent with two spaces; assign with `<-`.
- Write whole numbers that must be integers as `1L`; write `TRUE` and `FALSE`
  in full.
- Signal errors with `stop("message", call. = FALSE)`, using exactly the
  message text `SPEC.md` gives.
- Put a short comment above each function saying what it returns. Roxygen
  blocks are not needed; the project writes its own help pages.
- Use only base R and the packages `ALLOWED.md` lists, called as
  `package::function()` (for example `Matrix::sparseMatrix()`), never through
  `library()` in package code.
