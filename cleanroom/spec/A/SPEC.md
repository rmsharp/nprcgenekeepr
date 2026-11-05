# Batch A: two small functions

This batch has two functions of an R package for managing the genetics of
animal colonies. Each section below says what one function must do. Your
code must give exactly the results described, because the package's own
tests and users depend on them.

## How the acceptance tests check your code

For each function, `cases/<name>.rds` holds a named list of inputs, each a
list of arguments, and `expected/<name>.rds` holds the results, under the
same names (`<name>` is the function's name without a leading dot). The
tests in `tests/testthat/` call your function on every input and require a
result `identical()` to the expected one, with no warning, no message and
nothing printed. They also check the arguments and their defaults.

The expected results were made in R 4.6.2 with its default options, in an
English UTF-8 session, and with `stringi` 1.8.9.

## `dataframe2string()`

### Purpose

Turns a data frame into one text string that shows it as a table: a line of
column names, then one line per row, each column padded with spaces so that
its cells line up. It returns the text; it prints nothing.

### Signature

`dataframe2string(object, ..., digits = NULL, addRowNames = TRUE)`, with
exactly these four arguments in this order: `object` has no default,
`digits` defaults to `NULL` and `addRowNames` to `TRUE`. It goes in
`out/R/dataframe2string.R`.

### Input

- `object`: a data frame. Its class may name other classes before
  `"data.frame"`. Its columns may be of any kind that base R's `format()`
  handles for a data frame: numbers, text, factors, logical values, dates,
  matrix columns, list columns.
- `...`: accepted and ignored. Extra arguments, named or not, change
  nothing.
- `digits`: `NULL` or a whole number. It is used only for formatting the
  cells (below).
- `addRowNames`: the row names are shown only when this is a single `TRUE`,
  that is when `isTRUE(addRowNames)` holds. Any other value, such as
  `FALSE`, `NA`, `c(TRUE, TRUE)` or the text `"yes"`, leaves them out.

### Output

Always a character vector of length 1, without names. Three cases, checked
in this order:

1. **No columns.** When `object` has no columns, the result is
   `data frame with 0 columns and N rows`, where `N` is its number of rows
   (the number of its row names), written as a whole number. When `N` is 1
   the last word is `row` instead of `rows`. This case comes first, so a data
   frame with neither columns nor rows gives
   `data frame with 0 columns and 0 rows`.
2. **Columns but no rows.** The result is
   `<0 rows> (or 0-length row names)`.
3. **A table.** Otherwise the result is built as follows.

**The cell texts.** Each cell's text comes from base R's `format()` method
for data frames, `format.data.frame()`, called directly (so another class
on `object` does not change the text), with `digits = digits` and
`na.encode = TRUE`, and turned into a character matrix with `as.matrix()`.
The column names of that matrix are the column headers. A matrix column of
`object` therefore becomes several columns, with headers such as `mat.1`
and `mat.2`.

**The grid.** The first line holds the headers and each later line one row,
in order. When the row names are shown, they form an extra first column
whose header is empty (`""`): the row names of `object`, which are `"1"`,
`"2"`, ... when it has automatic ones.

**Widths.** Each column of the grid, the row-name column included, has a
width: the largest number of characters, counted as `stringi::stri_length()`
counts them, among its cells, the header included. Missing cells (below) do
not count.

**Padding.** Each cell gets spaces on both sides until its display width,
measured as `stringi::stri_width()` measures it, reaches its column's width.
When the number of spaces needed is odd, the extra space goes on the right:
a cell 1 short gets one space on the right, a cell 3 short one on the left
and two on the right. A cell as wide as its column or wider is left
unchanged. Because the width counts characters but the padding measures
display width, a cell with wide characters can be wider than its column
and gets no padding: in a column whose widest cell is `été` (3 characters),
the cell `日本` (2 characters, display width 4) stays as it is and the cell
`a` becomes ` a `.

**Missing cells.** A cell that the character matrix holds as missing
(`NA`), such as a missing date or a missing column name, is not padded and
appears as the two letters `NA`. (Missing numbers, text and factor levels
are already written as the text `NA` by the formatting, so they are ordinary
cells.)

**Joining.** The cells of each line are joined with nothing between them,
and the lines are joined with a newline character, `"\n"`. There is no
newline at the end.

**One column without row names.** When the grid has exactly one column, that
is `object` has a single column (not a matrix column of several) and the row
names are not shown, every cell is still padded as above, but all of them,
the header first, are joined into a single line with nothing between them
and no newline. `data.frame(a = 1:3)` with `addRowNames = FALSE` gives
`a123`. This is the present behavior and is required.

### Examples

`data.frame(a = 1:2, b = c("x", "y"))` gives `" ab\n11x\n22y"`.

`data.frame(abcd = c("a", "ab", "abc"), z = 1:3)` with
`addRowNames = FALSE` gives `"abcdz\n a  1\n ab 2\nabc 3"`.

### Errors and warnings

None of its own. On the inputs above it gives no warning and no message.

### Edge cases

- The two fixed sentences are in English, whatever the session's language.
- The formatting follows the session's options, as `format()` does (for
  example `getOption("digits")` when `digits` is `NULL`).
- Text cells are not quoted. Long tables are not wrapped at the console
  width.

### What it does not do

It does not print, does not wrap lines, does not put spaces between columns
and does not check its input: an `object` that is not a data frame is
outside this specification.

## `.extractKinship2Structure()`

### Purpose

Reads a pedigree given as parent positions and lists who is whose parent,
which pairs of parents had offspring together and how many, and the set of
individuals to report. The package uses it to compare two drawings of the
same pedigree by their structure.

### Signature

`.extractKinship2Structure(pedLike, displayedIds = pedLike$id)`, with
exactly these two arguments in this order: `pedLike` has no default, and the
default of `displayedIds` is exactly the expression `pedLike$id`, evaluated
only when `displayedIds` is not given. The function's name starts with a
dot. It goes in `out/R/extractKinship2Structure.R` (the file name has no
dot, so that the tests' loader and `lintr` both see it).

### Input

- `pedLike`: a list (a data frame works too), read with `$`, holding at
  least:
  - `id`: the individuals, a vector of length `n`: text, numbers or a
    factor, without names;
  - `findex`: a vector of length `n` of whole numbers (integer or double):
    for individual `i`, the position in `id` of its father, or `0` when its
    father is unknown;
  - `mindex`: the same for the mother.

  Every position is `0` or a number from 1 to `n`; none is missing. Other
  elements of `pedLike` are ignored.
- `displayedIds`: any vector, `NULL` included.

### Output

A list of exactly three elements, named and in this order:

1. `parentChildEdges`: a data frame with the columns `child`, `parent` and
   `role`, in this order, and automatic row names (`1`, `2`, ...). First
   come the rows for fathers: one row for each individual whose father is
   known, in the order of `id`, with `child` that individual's id, `parent`
   its father's id and `role` the text `"father"`. Then the rows for
   mothers, the same way, with `role` `"mother"`.
2. `matePairs`: a data frame with the columns `parent1`, `parent2` and
   `nChildren`, in this order, and automatic row names. A pair is a
   (father position, mother position) pair of an individual whose father and
   mother are both known. There is one row for each distinct pair, in the
   order in which each pair first occurs among those individuals, in the
   order of `id`: `parent1` is the father's id, `parent2` the mother's id
   and `nChildren` the number of individuals with that father and that
   mother, as an integer. Pairs are ordered: when the same two individuals
   are father and mother of one child and mother and father of another,
   those are two rows.
3. `individuals`: `displayedIds` turned into text as `as.character()` turns
   it (a factor gives its labels; the number `100000` gives `"1e+05"`;
   `NULL` gives `character(0)`).

**Types.** `child`, `parent`, `parent1` and `parent2` have the type of
`id`: text stays text (never a factor), numbers stay numbers, and a factor
`id` gives factor columns with all of `id`'s levels. `role` is text and
`nChildren` integer. The vectors carry no names.

**Empty parts.** When no individual has a known father, there are no father
rows, and the same for mothers; when no individual has both, `matePairs` has
no rows. A data frame with no rows still has its three columns, of the types
above. An empty `id` gives two data frames with no rows.

### Examples

For `id = c("P1", "P2", "P3", "C1", "C2", "C3", "C4")`,
`findex = c(0, 0, 0, 1, 1, 1, 1)` and `mindex = c(0, 0, 0, 2, 2, 3, 2)`:
`parentChildEdges` has 8 rows, `C1`, `C2`, `C3` and `C4` with father `P1`,
then `C1`, `C2` with mother `P2`, `C3` with mother `P3` and `C4` with mother
`P2`; `matePairs` has 2 rows, `P1`, `P2`, 3 and then `P1`, `P3`, 1; and
`individuals` is the seven ids.

### Errors and warnings

None of its own. On the inputs above it gives no warning and no message.

### What it does not do

It does not check its input, does not sort, does not remove repeated rows
from `parentChildEdges`, does not read any element of `pedLike` other than
the three named, and does not decide which individuals are reported: the
caller does that through `displayedIds`.
