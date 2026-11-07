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
| `penaltyCrossprod.R` | `.penaltyCrossprod(pmat)`: `t(pmat) %*% pmat` for a numeric matrix, the same to the last bit, worked out by blocks where that is exact, which is much faster on a wide table holding few numbers per row; batch C's `.solveJointQP()` uses it. The file also defines the small functions and values it calls, each named with a leading dot | `80d27848819a971fa5d57b05f3f8ebe95074af1e679466dda9b460f79384630e` |
| `sexCodes.R` | `sexCodes`, the package's named sex codes (`male`, `female`, `hermaphrodite`, `unknown`); code that compares an animal's sex uses its elements, never the letters themselves | `5f67c38ba8b97e92fb12ae274b78d0b43931b56f40ca2eeaace2411203dddb3c` |
| `valuesDigest.R` | `valuesDigest(x)`: the type, the attributes and an MD5 of the values of a result too large to store whole; the acceptance tests compare such results by it | `bce6f40fbef386c69d97547100f0e5ddc7d470fee6ba8258a84a182c2b4aa9db` |
