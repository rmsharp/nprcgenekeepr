# Approval of batch B's bundle

bundle-sha256: 985c88eeb17fc7a9d2c64713545c19067e66ad842a08d4756e297cca104325a1
approved-by: Mark
date: 2026-11-05

Shown to Mark in session S1135 before approval: spec/B/SPEC.md in full, then
the three passages changed by his ruling C13 (kinship()'s parent arguments
fatherId and motherId instead of father.id and mother.id: the signature, the
input section and check 4's message; the sentence telling the implementer
to nolint the dotted names removed); budget.md's one tested target (peak
502 MB above the start on the 6,090-animal colony, 452.6 MB today on the
Mac) and its times as a guide; a summary of the acceptance tests (208
blocks: the arguments; 171 matrices identical, quietly; 4 large results by
valuesDigest(); 11 exact error messages with no warning; checks 1-5 and
their order; the memory budget; mzTwinGroups()'s 12 cases and the message
constant) and of the saved data, made by tools/cleanroom/makeAcceptanceData.R
B from today's code at 22b1967d2 (R/ last changed at 26b7f609d). spec/common/
is as
approved for batch A, plus helpers/valuesDigest.R and helpers/sexCodes.R
(the package's own sexCodes), listed in ALLOWED.md with their SHA-256, and
the tests' loader sourcing helpers/ before the delivered code. Five points
were put to Mark: the five new messages of checks 1-5 (his ruling C11) and
their order; the placeholder U for every unknown parent, stated as a rule
because today's X-chromosome results depend on it; the kept behaviors
(rounds over R's 1:m, the twin correction at the end of each round, twins of
unequal inbreeding giving a matrix that is not symmetric); only Lange
(1997) cited, kinship2 and its 2014 paper never named; the two supplied
helpers. He asked for the camelCase argument names (C13) and approved the
rest. Export check at approval: clean (no fingerprint name; raw containment
0 against every original; longest normalized run 21 of 40, test-kinship.R
against unrelated diagram code). Acceptance tests: all 208 blocks fail with
no code and pass with today's two functions plus C11's checks, on this Mac
and in the container; the container self-check reads 5 PASS with this
bundle.
