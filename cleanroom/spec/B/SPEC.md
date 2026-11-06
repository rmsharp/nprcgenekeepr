# Batch B: kinship, and grouping identical twins

This batch has two functions of an R package for managing the genetics of
animal colonies. `kinship()` computes the kinship coefficient of every pair
of animals in a pedigree; `mzTwinGroups()` groups animals declared to be
identical twins. Your code must give exactly the results described, because
the package's own tests, its other functions and its users depend on them.

## How the acceptance tests check your code

For each case set, `cases/<set>.rds` holds a named list of inputs, each a
list of arguments, and `expected/<set>.rds` holds the results, under the
same names. The tests in `tests/testthat/` call your function on every
input:

- `kinship`: the result must be `identical()` to the expected matrix, with
  no warning, no message and nothing printed.
- `kinshipDigest`: the four results too large to store whole. The result's
  `valuesDigest()` (supplied in `helpers/valuesDigest.R`, see `ALLOWED.md`)
  must be `identical()` to the expected one: the same type, the same
  attributes and the same values bit for bit.
- `kinshipError`: the call must stop, with no warning, and the error's
  message (`conditionMessage()`) must be the expected text exactly. The
  call recorded with the error is not compared.
- `mzTwinGroups`: as `kinship`.

`test-kinship.R` also writes out the inputs that the input checks below
stop, with their messages, and measures the memory budget (`budget.md`).
`test-mzTwinGroups.R` also checks the message constant described with
`mzTwinGroups()`.

The expected results were made in R 4.6.2 with its default options, in an
English UTF-8 session, and with `Matrix` 1.7-6.

## `kinship()`

### Purpose

Gives the matrix of kinship coefficients of a set of animals: the kinship
of two animals is the probability that a gene drawn at random from one and
a gene drawn at random from the other, at the same place in the genome, are
copies of the same ancestral gene. An animal's kinship with itself is
`(1 + F) / 2`, where `F` is its inbreeding coefficient. The method is the
classical recursion over the generations described by K. Lange (1997),
*Mathematical and Statistical Methods for Genetic Analysis*, Springer, pages
71-72, extended below to the X chromosome and to identical twins. The exact
rules, including what happens with unusual input, are those of the section
"The method", which decides every result.

### Signature

`kinship(id, father.id, mother.id, pdepth, sparse = FALSE,
twinRelations = NULL, chrtype = "autosome", sex = NULL)`, with exactly these
eight arguments in this order: the first four have no default, `sparse`
defaults to `FALSE`, `twinRelations` to `NULL`, `chrtype` to `"autosome"`
and `sex` to `NULL`. It goes in `out/R/kinship.R`. Two argument names hold
a dot and are fixed: put `# nolint: object_name_linter.` on the line that
names them, so that `lintr` accepts them.

### Input

Let `n` be the number of animals, `length(id)`.

- `id`: the animals, a vector of length `n`: text, numbers or a factor. It
  may carry names, and a value may be missing (`NA`).
- `father.id`, `mother.id`: vectors of length `n`. For animal `i`, its
  father is the animal of `id` that `father.id[i]` matches, matched as
  base R's `match(father.id, id)` matches (a factor by its labels, a number
  against a number, and a missing value against a missing value in `id`, if
  `id` has one). When it matches nothing, the father is unknown. The same
  for `mother.id`. Parents' sexes are not checked, and an animal may even
  be named as its own parent.
- `pdepth`: an atomic vector of length `n`, with no missing value: the
  animals' generation numbers. Usually they are whole numbers, 0 for an
  animal with no known parent and each animal's number above its parents',
  but any values are accepted and read as "The rounds" below says; this
  function does not compute them and does not check that order.
- `sparse`: `TRUE` or `FALSE`, as `isTRUE()` and `isFALSE()` see them.
- `twinRelations`: `NULL`, or a data frame with the columns `id1`, `id2` and
  `code` (text or factors; other columns are ignored), one row per declared
  pair of twins. Only the rows whose `code` equals `"MZ twin"` (identical
  twins) count; any other code, such as `"DZ twin"`, changes nothing. The
  table is trusted as already checked by the package; this function checks
  only what check 9 below says. A table with no rows changes nothing.
- `chrtype`: `"autosome"` or `"x"`. The value is turned to lower case with
  `casefold()` and then matched as `match.arg(<that value>,
  c("autosome", "x"))` matches it: an unambiguous start such as `"a"` or
  `"AUTO"` means `"autosome"`, `"X"` means `"x"`, and the two-element vector
  `c("autosome", "x")` means `"autosome"`.
- `sex`: `NULL` or a vector of length `n`, read only when `chrtype` is
  `"x"` (then it may also have another length or be `NULL`, which check 8
  stops). An element equal to `sexCodes[["male"]]` is a male and one equal
  to `sexCodes[["female"]]` a female (a factor is compared by its labels);
  any other value, `NA`, `sexCodes[["unknown"]]` and lower-case letters
  included, is an unknown sex. `sexCodes` is the package's own, supplied in
  `helpers/sexCodes.R`: refer to its elements, never write the letters.

### Checks

The input is checked in this order, and the first check that fails stops
the call with exactly this message:

1. `sparse` is not exactly `TRUE` or `FALSE` (`NA`, `0`, text or two
   values): `sparse must be TRUE or FALSE`
2. `id` is empty: `id must hold at least one animal`
3. `pdepth` is not an atomic vector (`NULL`, a list, a function):
   `pdepth must be a vector of generation numbers`
4. `father.id`, `mother.id` or `pdepth` is not as long as `id`:
   `father.id, mother.id and pdepth must each be as long as id`
5. `pdepth` has a missing value: `pdepth must not be missing for any animal`
6. `id` holds a value twice (two missing values count as a repeat):
   `All id values must be unique`
7. `chrtype` matches neither choice (for example `"y"` or `"x "`): the error
   `match.arg()` gives, which in an English UTF-8 session is
   `'arg' should be one of “autosome”, “x”`, with those curly quotes
8. `chrtype` is `"x"` and `sex` is `NULL` or not as long as `id`:
   `invalid sex vector`
9. a row of `twinRelations` with the code `"MZ twin"` has an `id1` or `id2`
   that matches no element of `id` (matched as `match()` matches, so a
   missing one matches only a missing value in `id`): the text of
   `mzTwinIdsAbsentMessage` (see `mzTwinGroups()` below),
   `All twinRelations id1/id2 values must be present in id.`

No input that passes these checks gives a warning.

### Output

With `sparse = FALSE`: a numeric (double) matrix with `n` rows and `n`
columns, in the order of `id`. Its row and column names are `id` as
`dimnames<-` stores `list(id, id)`: a factor becomes its labels, numbers
become text as `as.character()` writes them, and names carried by `id` are
kept on the names. It has no other attributes.

With `sparse = TRUE`: a matrix of the `Matrix` package with the same values
and the same row and column names:

- a `ddiMatrix` (a diagonal matrix whose `diag` slot is `"N"`, its diagonal
  values stored in `x` as doubles, even when they are all 1) when every
  value off the diagonal is exactly 0 and no animal's kinship with the
  unknown parent (`u` in "The method") is missing;
- otherwise a `dgCMatrix` that stores exactly the cells whose value is not
  0, a missing value counting as not 0, column by column and, within a
  column, by row, and nothing else (its `factors` slot is an empty list).

### The method

Write `K(a, b)` for the kinship of animals `a` and `b` (row `a`, column
`b`). Every unknown parent stands for one and the same placeholder
individual, `U`, which is not in the result. For each animal `a` the method
keeps `u(a)`, the kinship of `a` with `U`; and `K(U, U)` is 0.

**Start.** Every `K(a, b)` with `a` and `b` different is 0, and every
`u(a)` is 0. On the diagonal, `K(a, a)` is 1/2 when `chrtype` is
`"autosome"`. When it is `"x"`, `K(a, a)` is 1 for a male (who has one X
chromosome), 1/2 for a female and `NA` for an animal of unknown sex.

**The rounds.** Let `m` be `max(pdepth)` as R computes it. The rounds are
the values of R's sequence `1:m`, in order: 1, 2, ..., `m` when `m` is 1 or
more, and 1, 0, -1, ..., down to `m` when `m` is below 1 (so when every
generation number is 0, round 1 and then round 0 are run). In round `d` the
animals `i` for which `pdepth[i] == d` is `TRUE` (R's `==`, so the text
`"2"` is in round 2) are processed one at a time, in the order of `id`. An
animal in no round, such as one whose number is 0 while `m` is 1 or more, or
0.5, is never processed: its own values stay as they started, except where
processing another animal changes them.

**Processing animal `i`.** Let `f` be its father and `g` its mother, either
of them `U` when unknown. Wherever `K(U, b)` or `K(b, U)` is needed below,
it is `u(b)` for an animal `b`, and `K(U, U)` is 0. Every value on the right
of a step is the current one, read before that step changes anything; the
steps come in this order.

- When `chrtype` is `"autosome"`, or `"x"` and `i` is female:
  1. For every animal `j`, `i` included: `K(i, j)` and `K(j, i)` both become
     `(K(f, j) + K(g, j)) / 2`.
  2. `u(i)` becomes `(u'(f) + u'(g)) / 2`, where `u'(U)` is 0 and `u'(a)`
     is `u(a)` for an animal `a`.
  3. `K(i, i)` becomes `(1 + K(f, g)) / 2`. `K(f, g)` is read after steps 1
     and 2, which matters only when `i` is its own parent.
- When `chrtype` is `"x"` and `i` is male (his X comes from his mother):
  1. For every animal `j`, `i` included: `K(i, j)` and `K(j, i)` both become
     `K(g, j)`.
  2. `u(i)` becomes `u'(g)`.
  3. `K(i, i)` becomes 1.
- When `chrtype` is `"x"` and the sex of `i` is unknown: `K(i, j)` and
  `K(j, i)` become `NA` for every animal `j`, `i` included, and `u(i)`
  becomes `NA`.

Animals processed later in the same round use the values earlier ones left,
so two siblings in one round see each other's new values.

**Identical twins.** The rows of `twinRelations` with the code `"MZ twin"`
link their `id1` and `id2`. Two animals are in one twin group when a chain
of such links joins them (A-B and B-C put A, B and C in one group), as
`mzTwinGroups()` groups positions. At the end of every round, after its last
animal, and also at the end of a round in which no animal was processed:
for every twin group and every ordered pair `(a, b)` of two different
animals in it, `K(a, b)` becomes `K(a, a)`. `u` is not changed. So the
animals processed in later rounds see the twins as identical, through
either twin, but animals processed in the same round as the correction, or
before it, do not. When `K(a, a)` and `K(b, b)` differ, `K(a, b)` and `K(b, a)`
differ: the matrix is then not symmetric, and that is required.

**Result.** The matrix of `K(a, b)` over the animals, with the row and
column names and the class described under "Output".

### Examples

The animals `P1`, `P2`, `A`, `B`, `C`, where `A`, `B` and `C` have father
`P1` and mother `P2`, with generation numbers 0, 0, 1, 1, 1: every animal's
kinship with itself is 0.5; `P1` and `P2` 0; each parent with each child
0.25; the three children with each other 0.25. With `twinRelations`
declaring `A`-`B` and `B`-`C` identical twins, the children's kinship with
each other becomes 0.5, `A` with `C` included.

On the X chromosome, with a male `M` and a female `F` (generation 0), their
son `S` and their daughter `D` (generation 1): `K(S, F)` is 0.5,
`K(S, M)` is 0, `K(S, S)` is 1; `K(D, M)` is 0.5, `K(D, F)` is 0.25,
`K(D, D)` is 0.5, and `K(S, D)` is 0.25.

### Edge cases the cases pin

- An animal whose `id` is missing is the parent of every animal whose
  father or mother is given as missing (that is how `match()` matches).
- Generation numbers shuffled, doubled or raised by 0.5, all 0, all 1, all
  -1, or written as text: each follows "The rounds" exactly.
- On the X chromosome, processing an animal of unknown sex makes its row,
  its column and its `u` `NA`, and through `U` that `NA` reaches animals
  processed later: a son takes his mother's `u`, and an animal with an
  unknown parent takes `u(b)` into its kinship with each animal `b`. An
  animal of unknown sex that is never processed (one with generation 0
  while `m` is 1 or more) has `NA` only on its own diagonal; when every
  generation number is 0 it is processed, in round 0.
- An animal named as its own father.
- Identical twins of different inbreeding, identical twins among the
  founders, a pair declared twice or in both directions, two separate
  groups, and a twin table whose columns are factors.

### What it does not do

It does not compute generation numbers, check that parents come before
their offspring, check parents' sexes, or check `twinRelations` beyond check
9. Generation numbers for which R cannot form `1:m` (an infinite value, text
that is not a number, a factor) are outside this specification.

## `mzTwinGroups()`

### Purpose

Groups positions linked by declared pairs, such as the positions of animals
declared identical twins: two positions are in one group when a chain of
pairs joins them. `kinship()` groups its twins this way, and the package
also calls this function from elsewhere.

### Signature

`mzTwinGroups(first, second, n)`, with exactly these three arguments in
this order and no defaults. It goes in `out/R/mzTwinGroups.R`.

That file also defines, outside the function, the message that check 9 of
`kinship()` stops with, which the package uses in other places too:
`mzTwinIdsAbsentMessage`, a character vector of length 1 holding exactly
`All twinRelations id1/id2 values must be present in id.`

### Input

- `first`, `second`: vectors of one length `k` (0 or more) of whole numbers,
  integer or double: the two positions of each pair. Every value is from 1
  to `n`; none is missing.
- `n`: a whole number, 0 or more, not below any position: the number of
  positions.

### Output

An integer vector of length `n` without names. Element `p` is the smallest
position in the group of position `p`; a position in no pair is a group of
its own, so its element is `p`. A position paired with itself is also a
group of its own. The order in which the pairs are given does not change
the result.

### Examples

`mzTwinGroups(c(3, 1, 2), c(4, 2, 3), 5)` gives `1 1 1 1 5`.
`mzTwinGroups(c(4, 1, 2), c(5, 3, 5), 6)` gives `1 2 1 2 2 6`.
With no pairs and `n = 3` it gives `1 2 3`; with `n = 0`, `integer(0)`.

### Errors and warnings

None of its own. On the inputs above it gives no warning and no message.

### What it does not do

It does not check its input: positions outside 1 to `n`, missing values or
`first` and `second` of different lengths are outside this specification.
