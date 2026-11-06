# Budget for batch C

## Time (not tested here)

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

## Memory

No target: the results are small (the largest case's saved result is under
50 KB).
