# Budget for batch C

## `shrinkPedigree()`

### Time (not tested here)

Times differ between this container and Mark's Mac, so no test checks them,
and no quality gate of the package measures `shrinkPedigree()`. As a guide,
today's code on the Mac takes about 6 seconds for all 45 cases of
`cases/shrinkPedigree.rds` together: about 0.15 seconds for the 3,694-animal
case `data: the help page's example`, about 1.25 seconds for each of the
280-animal `qcPed` cases, and about 2.1 seconds for the 375-animal case
`data: rhesusPedigree, a third genotyped, a tenth affected`. Most of the time
goes to the third trim's trials, one removal pass per candidate per round.
On the same 3,694 animals with only the living ones genotyped (not a case),
it takes about 36 seconds. Code that takes several times as long as that is
too slow.

### Memory

No target: the results are small (the largest case's saved result is under
50 KB).

## `.solveJointQP()`

### Time (not tested here)

No test here checks times either, but a quality gate of the package does, on
Mark's Mac: the whole pedigree diagram of the example the case
`example: the app's trimmed example, call 1` comes from must be drawn in
under 4.6 seconds, and this function's solve of that case (1,489 nodes) is
most of that time. Today's code on the Mac takes about 3.2 seconds for that
case, about 0.4 seconds for the 733-node case
`grid: the rhesus fixture, call 5`, and about 4 seconds for all 46 cases of
`cases/solveJointQP.rds` together, so your code must not be slower than
that. Two ways of being slower were measured in earlier sessions: quadprog's
`solve.QP()`, given every constraint as a whole column of length `n`, took
about 11 seconds for the example's solve, and `P'P` worked out whole rather
than with `.penaltyCrossprod()` about 1 second more.

### Memory

No target: for the example's 1,489 nodes, `P` (1,480 rows) and `D` take about
18 MB each, and the saved results are under 50 KB.
