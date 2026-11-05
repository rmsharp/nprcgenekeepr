# Approval of batch A's bundle

bundle-sha256: 3f4200f22de73a02c4e4571f1fccfff50a375a06098eef5751eacb6456d375fe
approved-by: Mark
date: 2026-11-05

Shown to Mark in session S1133 before approval: spec/A/SPEC.md in full (the
blank line after each "###" heading dropped for space), budget.md's text, and
a summary of the acceptance tests (the arguments and defaults, then one block
per case: a result identical() to the saved one, with no warning, message or
printing) and of the saved data (37 cases for dataframe2string(), 24 for
.extractKinship2Structure(), made by tools/cleanroom/makeAcceptanceData.R A
from today's code; R/ unchanged since a41d11e84). spec/common/ is as Mark
approved it for batch Z, except that the tests' loader, helper-delivered.R,
moved there unchanged. Four points were put to Mark: SPEC.md names base R's
format.data.frame() call (the same call as R/dataframe2string.R:41) and
stringi's stri_length() and stri_width() as measures; it keeps the
one-column run-together line and base R's two empty-table sentences (Mark's
rulings earlier in S1133); and it never names kinship2 or its methods apart
from the function's own name. Export check at approval: clean (no
fingerprint name; raw containment 0 against every original; longest
normalized run 18 of 40, in .lintr). Acceptance tests: all 63 blocks fail
with no code and pass with today's two functions, on this Mac and in the
container; the container self-check reads 5 PASS with this bundle.
