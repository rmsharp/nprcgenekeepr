# Approval of batch C's bundle

bundle-sha256: b55e54d7659b2b41f93c283915dacd115596196bbb9a88c9357bc8cdfcaa1ac2
approved-by: Mark
date: 2026-11-07

Batch C holds two specifications under Mark's ruling C14: spec C,
shrinkPedigree(), written and accepted in session S1137 (2026-11-06), and
spec D, .solveJointQP(), written in S1138 and approved with it in this one
bundle.

Shown to Mark in S1137 before he accepted spec C: spec/C/SPEC.md in full,
the wording of its ten checks (his ruling C15) and the tie rule (C16),
budget.md and the acceptance tests (67 blocks). That acceptance, with each
file's SHA-256 at the time, is recorded in
docs/planning/cleanroom-rewrite-plan.md, Phase 9.

Shown to Mark in S1138 before approval: SPEC.md's new opening and its
acceptance section, which now cover both functions, and its .solveJointQP()
section in full; budget.md's spec D part (times as a guide: the example's
solve about 3.2 s on the Mac, the package's 4.6 s diagram gate; no memory
target); a summary of the acceptance tests (53 blocks for spec D, 120 in
all: the arguments; 46 cases, quietly, with id, gen, class and row names
identical, x within 1e-4 and every gap within 1e-6; SPEC.md's example; the
narrowest gap; the two duplicate checks; solve.QP.compact() called once on
every case; the gaps with the unknowns shuffled) and of the saved data, made
by tools/cleanroom/makeAcceptanceData.R C from today's code at e2f71129b
(R/makePedigreeDiagramData.R last changed at 499280c15); and the changes to
spec C's accepted files (SPEC.md's opening and acceptance section;
budget.md's headings; test-shrinkPedigree.R's case reader and quiet runner
moved to the new tests/testthat/helper-cases.R, no test changed). spec/common/
is as approved for batch B, plus helpers/penaltyCrossprod.R, the package's
own R/penaltyCrossprod.R byte for byte (C19), listed in ALLOWED.md with its
SHA-256.

Before spec D was written, Mark ruled C18 (positions within 1e-4 raw units
of the saved ones, with the order of the unknowns, the constraints and the
rows of the objective fixed), C19 (only R/penaltyCrossprod.R supplied;
SPEC.md states the solve and the rule for the other parent's node) and C20
(inputs the diagram never makes are outside the specification). Five points
were put to him at the review: the orders written into SPEC.md (C18); the
solve stated, not supplied (C19); the other parent's node stated by pair,
where today's code joins the two ids into one text key (the same on all
1,308 matings with an anchor in the cases); no source cited, kinship2 never
named, and none of alignped4()'s variable names used except quadprog's own
documented arguments; and the supplied helper's argument name pmat, which
is also alignped4()'s name for its penalty matrix, inherited through this
package's old solver. Mark kept the helper word for word (C21) and asked for
no changes to the text.

Export check at approval: clean (no fingerprint name; raw containment 0 on
all 1,176 pairs of bundle file and original; longest normalized run 25 of
40, test-solveJointQP.R against the cache's helper-perfReference.R).
Acceptance tests: all 120 blocks fail with no code and pass with today's two
functions plus C15's checks and C16's tie rule, on this Mac and in the
container (image nprc-cleanroom:test); the container self-check reads 5 PASS
with this bundle.
