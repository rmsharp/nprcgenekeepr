# Budget for batch B

## Memory (tested)

`kinship()` on the case `budget: synthetic colony (6,090)` in
`cases/kinshipDigest.rds` (a generated colony of 6,090 animals; its result
is 6,090 x 6,090, 283.7 MB) may use at most **502 MB** at its peak, measured
as the last test in `tests/testthat/test-kinship.R` measures it: the
"max used" megabytes `gc()` reports after the call, minus the "used"
megabytes it reports when reset just before the call. So the method may
hold, beyond its result, at most about three quarters of the result's size
at any one time.

The package's own quality gate measures the same call, and Mark's Mac reads
452.6 MB there with today's code. The gate is never loosened: if the code
cannot meet it, that is a question for `questions.md`, not a reason to stop
short of it.

## Time (not tested here)

Times differ between this container and Mark's Mac, so no test checks them;
the package's gates check them on the Mac when the code comes back. As a
guide, today's code on the Mac takes about 0.3 seconds for the 3,694-animal
case `grid: example (all 3,694)` and about 1.4 seconds for the 6,090-animal
colony, and the gate allows 0.3 seconds for a whole analysis of the
708-animal case `grid: example (app trim)`, of which `kinship()` is one
step. Code that takes several times as long as that is too slow.

## `mzTwinGroups()`

No target: its inputs are a handful of declared pairs.
