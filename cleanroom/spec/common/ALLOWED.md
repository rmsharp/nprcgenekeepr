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

These arrive in `/work/helpers/`. The tests' loader sources each of them
before your code, so your code and your tests may call what they define.
Do not copy them into `out/R/`, and do not change them.

| File | What it is | SHA-256 |
|---|---|---|
| `valuesDigest.R` | `valuesDigest(x)`: the type, the attributes and an MD5 of the values of a result too large to store whole; the acceptance tests compare such results by it | `78f2971163295053d57c0e02c3f5d0e053f47232dcde04ced8620b5ffc876380` |
