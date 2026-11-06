# Batch C: shrinking a pedigree

This batch has one function of an R package for managing the genetics of
animal colonies. `shrinkPedigree()` trims a pedigree down to the animals
that keep it informative for a genetic analysis within a budget, given which
animals are genotyped and, optionally, which are affected by a trait. Your
code must give exactly the results described, because the package's own
tests, its documentation and its users depend on them.

## How the acceptance tests check your code

For each case set, `cases/<set>.rds` holds a named list of inputs, each a
list of arguments, and `expected/<set>.rds` holds the results, under the
same names. The tests in `tests/testthat/` call your function on every
input:

- `shrinkPedigree`: the result must be `identical()` to the expected list,
  with no warning, no message and nothing printed.
- `shrinkPedigreeError`: the call must stop, with no warning, and the
  error's message (`conditionMessage()`) must be the expected text exactly.
  The call recorded with the error is not compared.

`test-shrinkPedigree.R` also writes out the inputs that checks 2 and 6 to 10
below stop, with their messages, and two cases of the tie rule of the third
trim.

The expected results were made in R 4.6.2 with its default options, in an
English UTF-8 session.

## `shrinkPedigree()`

### Purpose

A genetic analysis of a pedigree (for example, of the genes shared by
descent) costs more the larger the pedigree, and the cost is often measured
by the pedigree's **bit size**: for a pedigree of `f` founders (animals with
no known parent) and `n` other animals, `2n - f`. This function removes the
animals that add little information, given which animals are genotyped:
ungenotyped animals with no offspring, then genotyped offspring whose
genotyped parents already carry their information, and then, while the bit
size is still above `maxBits`, one genotyped animal at a time, the one whose
removal lowers the bit size most. The exact rules are those of the section
"The method", which decides every result.

### Signature

`shrinkPedigree(ped, genotyped, affected = NULL, maxBits = 16L)`, with
exactly these four arguments in this order: `ped` and `genotyped` have no
default, `affected` defaults to `NULL` and `maxBits` to the integer `16L`.
It goes in `out/R/shrinkPedigree.R`.

### Input

Let `n` be the number of rows of `ped`.

- `ped`: a data frame with the columns `id`, `sire` and `dam`, in any order
  and among any others, one row per animal. The three columns may hold
  text, numbers or factors; each is read as text, as `as.character()` writes
  it (a factor by its labels, the number `100000` as `"1e+05"`), and a
  missing value (`NA`) in `sire` or `dam` means that parent is unknown. A
  sire may be known without the dam, or the dam without the sire. An animal
  may be named as its own parent, and parents may form a cycle (`A` the sire
  of `B` and `B` the sire of `A`). The other columns are carried along
  unchanged.
- `genotyped`: a vector of length `n`, in the row order of `ped`: `TRUE`
  where the animal is genotyped (has a sample), `FALSE` where it is not. It
  is read as `as.logical()` reads it, so `1` and `0`, the text `"TRUE"` and
  `"FALSE"`, a factor with those labels and a list of `TRUE` and `FALSE`
  values all work. Any names it carries are ignored: only its order counts.
- `affected`: `NULL`, or a vector of length `n` in the row order of `ped`,
  read as `as.logical()` reads it: `TRUE` affected, `FALSE` unaffected, and
  `NA` unknown, which includes every value `as.logical()` cannot read (for
  example the text `"a"`). When it is `NULL`, the column `affected` of `ped`
  is used in its place, read the same way, if `ped` has one; otherwise every
  animal is unaffected (`FALSE`).
- `maxBits`: one number, integer or double; `Inf` and `-Inf` are allowed.

### Checks

The input is checked in this order, and the first check that fails stops
the call with exactly this message. Checks 1 and 3 to 5 are the function's
own checks today; checks 2 and 6 to 10 are new.

1. `ped` lacks one or more of the columns `id`, `sire` and `dam`, by its
   `names()` (a matrix or `NULL` has none): `Pedigree is missing ` followed
   by the missing ones, in the order `id`, `sire`, `dam`, joined by `", "`
   (as `toString()` joins them), for example `Pedigree is missing sire, dam`
2. `ped` is not a data frame (for example a plain list holding those three
   elements): `ped must be a data frame`
3. `genotyped` is not of length `n` (`NULL` has length 0):
   `genotyped must be the same length as nrow(ped) (<n>)`, where `<n>` is
   the number of rows written as `paste()` writes it, for example
   `genotyped must be the same length as nrow(ped) (3)`
4. `genotyped`, read as above, has a missing value (so `"yes"` stops here):
   `NA values not allowed in genotyped vector.`
5. `affected`, or the column used in its place, is not of length `n`:
   `affected must be the same length as nrow(ped) (<n>)`, `<n>` as in check 3
6. `maxBits` is not one number: it is not numeric (integer or double; so
   `TRUE`, the text `"16"`, a factor and `NULL` stop), or not of length 1,
   or it is `NA`: `maxBits must be one number`
7. an `id`, read as text, is missing or empty (`""`):
   `No id may be missing or empty`
8. two rows have the same `id`, read as text: `No id may appear twice`
9. a `sire` or `dam` that is not `NA` is not one of the ids, compared as
   text (so the empty text `""` stops here):
   `Every sire and dam must be NA or an id in ped`
10. an id appears both in `sire` and in `dam`, in any rows (an animal that is
    both parents of one animal included):
    `An animal cannot be both a sire and a dam`

No input that passes these checks gives a warning or a message.

### Output

A list of exactly these eight elements, in this order:

- `ped`: the trimmed pedigree. It equals `p[keep, , drop = FALSE]`, where `p`
  is `ped` with its `id`, `sire` and `dam` columns turned to text as above
  (its other columns, its column order and its row names as given) and
  `keep` holds the positions of the kept animals in their original order;
  except that an animal promoted to founder (the couple rule below) has `NA`
  as its `sire` and its `dam`. So the kept rows keep their row names, and
  when no row is removed the row names are exactly those of `ped`. With
  every animal removed it is a data frame with no rows and the same columns.
- `idTrimmed`: a character vector without names of every id removed, in the
  order of removal (`character(0)` when none was).
- `idList`: a list of three character vectors without names, named
  `unavail`, `noninform` and `affected` in this order: the ids removed by the
  first, the second and the third trim, each in the order of removal, and
  `character(0)` when the trim removed none. `idTrimmed` is these three
  joined in this order.
- `bitSize`: an integer vector: the bit size of the given pedigree, then the
  bit size after the first two trims, then one more value after each round
  of the third trim.
- `genotyped`: a logical vector: the `genotyped` value, as read, of each kept
  animal, in the order of `ped`'s kept rows, named by their ids. With no
  animal kept, it is a logical vector of length 0 that still has a `names`
  attribute, `character(0)`.
- `pedSizeOriginal`, `pedSizeIntermed`, `pedSizeFinal`: integer vectors of
  length 1: the number of rows of the given pedigree, after the first two
  trims, and at the end.

So `pedSizeOriginal - pedSizeFinal` always equals `length(idTrimmed)`.

### The method

**Terms.** On a pedigree, the rows still present:

- a **founder** is an animal whose sire and dam are both `NA`; every other
  animal (one with a single known parent included) is a **non-founder**;
- an animal is a **parent** when its id is the sire or the dam of an animal
  of the pedigree (itself included), and a **leaf** otherwise;
- the **bit size** is 2 times the number of non-founders minus the number of
  founders, as an integer (0 for a pedigree with no rows);
- an animal is **available** when its `genotyped` value is `TRUE`.

**The removal pass.** Given a pedigree and, for each animal, whether it is to
count as available (the trims below choose this), the removal pass makes
these three steps, in this order, and gives the reduced pedigree and the ids
it removed, in the order removed:

1. **Leaves.** Remove at once every leaf that is not available, listing
   their ids in row order. Then do the same on the reduced pedigree, and
   again, until no leaf is unavailable.
2. **Couples.** List the couples: the distinct pairs of a sire and a dam over
   the animals with both parents known, in the order in which each pair
   first appears down the rows. A couple qualifies when exactly one animal
   has those two as its parents, its sire is the sire in no other listed
   couple, and its dam is the dam in no other listed couple (animals with a
   single known parent are not part of this listing). The list and the
   qualifying are decided once, from the pedigree as step 1 left it. Then,
   for each qualifying couple in that order: when its sire and its dam are
   both founders, judged on the pedigree as the couples before it left it,
   and neither is available, the couple's one offspring is promoted to
   founder (its sire and dam become `NA`) and the sire and the dam are
   removed; list the sire's id and then the dam's. Their ids stay wherever
   else they appear, in the row of an animal with a single known parent;
   that animal is still a non-founder. A promotion can make a later couple
   in the list qualify as founders.
3. **Childless founders.** Remove every founder that is a leaf, whether it is
   available or not, listing their ids in row order. This step is made once.

**The first trim.** Make the removal pass on the given pedigree, every animal
counting as available as `genotyped` says. Its ids are `idList$unavail`.

**The second trim.** It works in rounds, and only while the pedigree has
rows. In a round, an animal is to count as unavailable, for this round only,
when it is a leaf, it is available, it is not affected (`FALSE` or `NA`), and
its sire and its dam are both known and both available; every other animal
counts as `genotyped` says. Make the removal pass with that, and add its ids
to `idList$noninform`. The trim ends after a round that removed nothing, or
when the pedigree has no rows. After the trim, and in the third trim and the
result, every kept animal has its own `genotyped` value again.

**The third trim.** It works in rounds, while the bit size is above `maxBits`
(as R's `>` compares them) and the pedigree has rows; it also ends at a round
that finds no candidate. In a round:

1. The **candidates** are the animals that are leaves and available, taken
   by their affected status: those whose status is `NA` if there are any;
   otherwise those whose status is `FALSE`; otherwise those whose status is
   `TRUE`. When there is none at all, the trim ends.
2. For each candidate, a **trial**: the removal pass on the pedigree, that
   candidate counting as unavailable and every other animal as `genotyped`
   says.
3. The chosen candidate is the one whose trial leaves the smallest bit size.
   Among candidates tied for it, the chosen one is the one whose id comes
   first in **byte order**: ids are compared as the bytes of their UTF-8
   text, as `sort(method = "radix")` orders text, whatever the computer's
   language setting. So `"10"` comes before `"9"`, `"B"` before `"a"`, and
   `"A-1"` before `"A1"`.
4. The chosen trial's pedigree becomes the pedigree, its ids are added to
   `idList$affected`, and its bit size is added to `bitSize`.

A round can raise the bit size, since removing a founder lowers the number of
founders; the trim goes on as long as the bit size is above `maxBits`.

**Result.** `idTrimmed` is the ids of the three trims in order; `bitSize`,
`genotyped`, the three sizes and `ped` are as "Output" says.

### Examples

Founders `F1` and `F2` and their offspring `C1` and `C2`, all genotyped,
`affected` not given (so every animal is unaffected): the bit size is 2. The
first trim removes nothing. In the second trim's first round, `C1` and `C2`
are leaves, genotyped, unaffected and have both parents genotyped, so they
count as unavailable and step 1 removes them; `F1` and `F2` are then
childless founders, and step 3 removes them. The result has no rows,
`idTrimmed` is `C1 C2 F1 F2`, all in `noninform`, and `bitSize` is `2 0`.

Founders `F1` (genotyped) and `F2` (not genotyped) with offspring `9` and
`10`, both genotyped and unaffected, and `maxBits = 1`: the first two trims
remove nothing (`F2` is not genotyped), and the bit size is 2. In the third
trim the candidates are `9` and `10` (status `FALSE`); each trial leaves a
bit size of 0, and `"10"` comes first in byte order, so `10` is removed:
`bitSize` is `2 2 0`. With the ids `a` and `B` in place of `9` and `10`, `B`
is removed.

### Edge cases the cases pin

- An animal named as its own sire; two animals that are each other's sire.
- A couple removed while its sire is also the known parent of an animal
  whose dam is unknown: that animal keeps the sire's id.
- Couples in a chain: two founder couples whose promoted offspring are
  themselves the couple of a third animal.
- Ids given as numbers or factors; `genotyped` given as numbers, text, a
  factor, a list, or with names in another order; `affected` given as other
  text or numbers, or taken from the column; a text column and a factor
  column carried along.
- `maxBits` of `Inf`, `-Inf` or `1.5`; a pedigree with no rows; row names
  that are text.

### What it does not do

It does not check sexes, the order of the rows, or generations; it does not
reorder or rename anything; it uses no column but `id`, `sire`, `dam` and
`affected`. A data frame of a further class (such as a tibble) is outside
this specification.
