# Batch C: shrinking a pedigree, and placing a pedigree diagram's nodes

This batch has two functions of an R package for managing the genetics of
animal colonies. `shrinkPedigree()` trims a pedigree down to the animals
that keep it informative for a genetic analysis within a budget, given which
animals are genotyped and, optionally, which are affected by a trait.
`.solveJointQP()` gives the nodes of the package's pedigree diagram their
horizontal positions, row by row, by solving one quadratic program. Your
code must give the results described, because the package's own tests, its
documentation and its users depend on them.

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
- `solveJointQP`: the call must give no warning, no message and nothing
  printed; the result's columns `id` and `gen`, with its class and row
  names, must be `identical()` to the expected ones, and each value of `x`
  must be within 1e-4 of the expected one. Every result must also keep the
  order and the gaps of "The separation rules" below, to within 1e-6.

`test-shrinkPedigree.R` also writes out the inputs that checks 2 and 6 to 10
below stop, with their messages, and two cases of the tie rule of the third
trim. `test-solveJointQP.R` also writes out the arguments, a check that the
narrowest gaps are reached, two checks of the duplicate rows, the call to
the solver, and the gaps when the solver is given the unknowns in another
order.

The expected results were made in R 4.6.2 with its default options, in an
English UTF-8 session, on a Mac whose R uses R's own math library (BLAS).
With another math library, such as this container's, the positions differ
in their last digits, by up to about 2e-6 on these cases; the tolerance of
1e-4 allows for that.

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

## `.solveJointQP()`

### Purpose

The package draws a pedigree as a diagram in rows, one row per generation.
Each animal is drawn as a node. Each mating, a sire and a dam with offspring
together, gets a small node of its own between the two parents, its **union
node**, from which lines run down to its offspring. An animal that has to
appear in more than one place is drawn again at each extra place, as a
**duplicate node**. Before this function runs, another part of the package
gives every node a first position, which fixes the left-to-right order of
the nodes in each row. This function gives every node its final horizontal
position: it keeps each row's order and a minimum gap between neighbours,
and among the positions that do, it takes those that best keep two mates
next to each other, each union node halfway between its parents, each
offspring under its parents, and a duplicate node near its animal's own
node. "Best" is the minimum of one quadratic function under linear
constraints, a quadratic program, which the package `quadprog` solves. The
exact rules are those of the sections below, which decide every result.

### Signature

`.solveJointQP(provisionalPos, matingUnits, duplicates, childEdges,
wSpouse = 2.0, alignChild = 1.5, wUnion = 2.0, wDup = 1.0, minSep = 1.0)`,
with exactly these nine arguments in this order: the first four have no
default and the other five default to the doubles shown. The name starts
with a dot, but the code goes in `out/R/solveJointQP.R`, without the dot,
because the tests' loader and `lintr` skip files whose names start with a
dot.

### Input

The four data frames describe the nodes of one diagram, or of part of one,
as the package builds them. Their id columns hold text, never factors.

- `provisionalPos`: one row per node, with the columns `id` (the node's id;
  all different), `x` (a number: the node's first position) and `gen` (a
  whole number, integer or double: the node's row). Let `n`, at least 1, be
  its number of rows.
- `matingUnits`: one row per mating, with at least the columns `id` (the id
  of its union node), `anchor` and `nonAnchor`. `anchor` is the id of the
  node of one of the two parents, or `NA` when the mating has none;
  `nonAnchor` is the id of the other parent, who may have no node of its
  own at this mating (see "Terms"). Its other columns are not used.
- `duplicates`: one row per duplicate node, with the columns `id` (the id of
  the duplicate node), `realId` (the id of the animal it stands for) and
  `matingUnitId` (the id of the union node of the mating at which it is
  drawn). It may have no rows.
- `childEdges`: one row per line down to an offspring, with the columns
  `from` (the id of a union node, or of an animal drawn as the single known
  parent of an offspring) and `to` (the offspring's id). It may have no rows.
- `wSpouse`, `wUnion` and `wDup`: weights, each one number, 0 or more;
  `alignChild`: one number, the power of "The objective"'s offspring rows;
  `minSep`: one positive number, integer or double, the gap of "The
  separation rules".

Every `id` of `matingUnits` and of `duplicates`, and every `anchor` that is
not `NA`, is the id of a node. Inputs outside these rules (for example a
missing or infinite number, a weight or a gap given as text, no rows in
`provisionalPos`, or a repeated id) are outside this specification: no case
has one, and no test calls one.

### Terms

- A node is a **union node** when its id is one of the `id`s of
  `matingUnits`, and an **animal node** otherwise; duplicate nodes are
  animal nodes.
- The unknowns are the final positions `x[1]`, ..., `x[n]`, numbered in the
  row order of `provisionalPos`: `x[i]` is the position of the node of row
  `i`. This numbering is part of the specification, because it decides the
  last digits of the result.
- At a mating whose `anchor` is not `NA`, the node of its **other parent**
  is the `id` of the first row of `duplicates` whose `realId` is the
  mating's `nonAnchor` and whose `matingUnitId` is the mating's `id`, when
  there is such a row, and otherwise the `nonAnchor` itself. The mating is
  **placed** when that is the id of a node. A mating whose `anchor` is `NA`
  is not placed.
- The **offspring** of a placed mating are the `to` values, in the row order
  of `childEdges`, of the rows whose `from` is the mating's `id` and whose
  `to` is the id of a node; `k` is how many there are (a `to` listed twice
  counts twice).
- A row of `duplicates` is **pulled** when its `realId` is the id of a node
  and is neither a `to` value of `childEdges` nor one of its `from` values
  that is not the id of a union node. So the duplicate node of an animal
  that is drawn with its own parents, or as the single known parent of an
  offspring, is not pulled toward the animal's node.

### The separation rules

Take the rows in increasing order of `gen`. In each row, put its nodes in
order of their first position `x`, nodes with the same `x` in the byte order
of their `id` (as `order(x, id, method = "radix")` orders them). For each
two neighbours in that order, `a` on the left and `b` on the right, there is
one constraint

    x[b] - x[a] >= g

where the gap `g` is `minSep` when both are animal nodes, `minSep / 2` when
one of them is a union node, and `minSep / 4` when both are. A row with one
node has none. The constraints are numbered in this order: row by row in
increasing `gen`, and within a row from left to right.

### The objective

The result is the `x` that minimises `x'Dx` subject to the constraints,
where `D = P'P + 1e-8 I`, `I` is the identity matrix of size `n`, and `P` is
a matrix with `n` columns, column `i` for the unknown `x[i]`, and the rows
below, in this order (every entry not named is 0):

1. For each placed mating, in the row order of `matingUnits`, with `u` the
   column of its union node, `a` the column of its `anchor` and `s` the
   column of its other parent's node:
   - a **mates row**: `sqrt(wSpouse)` in column `a` and `-sqrt(wSpouse)` in
     column `s`;
   - a **union row**: `sqrt(wUnion)` in column `u`, and `-sqrt(wUnion) / 2`
     in columns `a` and `s`;
   - then, for each of its `k` offspring in order, an **offspring row**: `w`
     in the offspring's column, and `-w / 2` in columns `a` and `s`, where
     `w = sqrt(k^(-alignChild))`, the square root of `k` to the power
     `-alignChild`.
2. For each pulled row of `duplicates`, in their order, a **duplicate row**:
   `sqrt(wDup)` in the column of its `id` and `-sqrt(wDup)` in the column of
   its `realId`.
3. Last, one **anchoring row**: `1e-5` in the column of the reference node.
   The reference node is the leftmost node, in the order of "The separation
   rules", of the row with the most nodes (of the one with the smallest
   `gen` when several rows have the most).

So the mates rows pull two mates together, the union rows keep a union node
halfway between its parents, the offspring rows pull a sibship under its
parents (less hard for each offspring of a large sibship), and the duplicate
rows pull a duplicate node toward its animal's node. Moving every node by
the same amount would change none of those rows' values; the anchoring row
and the `1e-8` make the result unique.

Compute `P'P` with the supplied `.penaltyCrossprod(P)` (`ALLOWED.md`), which
gives `t(P) %*% P` to the last bit, and quickly; then add `1e-8` to each of
its diagonal entries.

### The solve

Call `quadprog::solve.QP.compact()` once, with exactly the arguments `Dmat`,
`dvec`, `Amat`, `Aind`, `bvec` and `meq` of its help page: `Dmat` is `D`;
`dvec` is `n` zeros; `meq` is 0; and for the constraint numbered `j`,
`x[b] - x[a] >= g`, `bvec[j]` is `g`, and column `j` of `Aind` and of `Amat`
holds its two entries, in increasing order of their unknowns' numbers:
`Aind[, j]` is the integer 2 followed by the two numbers, and `Amat[, j]`
holds `-1` for `x[a]` and `1` for `x[b]`, in that same order. With no
constraint, `Aind` is an integer matrix with 3 rows and no column, `Amat` a
matrix with 2 rows and no column, and `bvec` has length 0. The solver's
`solution` is the result's `x`.

### Output

A data frame with exactly the columns `id`, `x` and `gen`, in this order,
and `n` rows in the row order of `provisionalPos`, with automatic row names
(`1` to `n`): `id` and `gen` are those of `provisionalPos`, unchanged (so
`gen` keeps its type), and `x` is the solution, a double vector.

### Example

One mating, with union node `U`, of the parents `A` (its `anchor`) and `B`
(its `nonAnchor`), both in row 0, with two offspring `C` and `D` in row 1,
and no duplicates: `provisionalPos` lists `A`, `U`, `B`, `C` and `D` with
the first positions 0, 0.5, 1, 0 and 1 and the rows 0, 0, 0, 1 and 1, and
`childEdges` has the rows `U` to `C` and `U` to `D`. The constraints are
`x[U] - x[A] >= 0.5`, `x[B] - x[U] >= 0.5` and `x[D] - x[C] >= 1`. `P` has
five rows: the mates row, the union row, two offspring rows with
`w = 2^(-0.75)`, and the anchoring row, on `A`, since row 0 has the most
nodes. The result's `x` is about -0.4990, 0.0010, 0.5010, -0.4990 and
0.5010: the mates as close as the gaps allow, `U` halfway between them, and
the offspring centred under them. With the first positions of `C` and `D`
swapped, `D` comes first in its row, and the two offspring swap places.

### Edge cases the cases pin

- One node (no constraint, and no row but the anchoring row: its `x` is 0),
  and every node in its own row (no constraint).
- A mating whose `anchor` is `NA`, a mating whose other parent has no node,
  and a duplicate whose `realId` has no node: none of them adds a row.
- Duplicates that are pulled and duplicates that are not; nodes with the
  same first position in a row; rows tied for the most nodes; several
  families in one call.
- Weights from 0.01 to 100, `wDup = 0`, and other weights with `minSep = 2`;
  `minSep` given as the integer `1L`; `gen` as integers or as doubles.

### What it does not do

It adds and removes no node, moves no node to another row, and lets no node
pass its neighbour; it uses no column but those named; it does not check its
input.
