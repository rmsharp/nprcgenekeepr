# Batch Z: a dry run of the clean room

This batch has one small function, unrelated to the project's real work. It
exists to test the route: the bundle, the container, the self-check, the test
gates and the way the code comes back out.

## `clampValues()`

### Purpose

Limits each number in a vector to a range: a value below the lower limit
becomes the lower limit, a value above the upper limit becomes the upper
limit, and every other value is left as it is.

### Signature

`clampValues(x, lower = -Inf, upper = Inf)`, with exactly these three
arguments in this order and these defaults. It goes in `out/R/clampValues.R`.

### Input

- `x`: a numeric vector (double or integer), of any length, zero included. It
  may hold missing values (`NA` or `NaN`) and infinite values.
- `lower`, `upper`: each a single number that is not missing. Integers and
  doubles are both accepted; `-Inf` and `Inf` are allowed.

### Output

A double vector of the same length as `x`, with the same names as `x` (no
names when `x` has none). Each element is:

- `lower` where the element of `x` is below `lower`;
- `upper` where the element of `x` is above `upper`;
- otherwise the element of `x`, as a double. A missing value stays missing,
  and stays the kind of missing value it was (`NA` stays `NA`, `NaN` stays
  `NaN`).

No other attribute of `x` is kept. When `lower` equals `upper`, every
element that is not missing becomes that number.

### Errors

Each error is signalled with exactly this message and no call:

| Condition | Message |
|---|---|
| `x` is not numeric (text, logical, a list, ...) | `x must be numeric` |
| `lower` or `upper` is not numeric, has a length other than 1, or is missing | `lower and upper must each be one number` |
| `lower` is greater than `upper` | `lower must not exceed upper` |

The checks run in that order, so `clampValues("a", lower = 2, upper = 1)`
gives the first message.

### Edge cases

- A zero-length `x` gives a zero-length double vector.
- An integer `x` gives doubles of the same values where nothing is clamped.
- With the defaults, nothing is clamped: the result is `x` as doubles.

### What it does not do

It does not round, it does not reorder, and it does not drop missing values.
