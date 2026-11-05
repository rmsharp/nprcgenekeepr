# Allowed packages and supplied files

## R packages

Your code in `out/R/` may use base R (`base`, `stats`, `utils`, `methods`) and:

- `Matrix`, for sparse matrices;
- `quadprog`, for quadratic programming;
- `stringi`, for text.

Your tests in `out/tests/testthat/` may also use `testthat` and `withr`, and
`lintr` checks the style. These six are the only packages installed beyond R
itself; no other package may be installed or used.

## Supplied helper files

No helper files are supplied yet. A batch that needs one lists it here with
its SHA-256, and it arrives in `/work/helpers/`.
