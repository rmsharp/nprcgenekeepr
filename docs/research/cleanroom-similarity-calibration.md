# Clean-room similarity check: calibration and fingerprint list

**Date:** 2026-11-04 · **Session:** S1131 · **Plan:** `docs/planning/cleanroom-rewrite-plan.md`, Phase 1 (design in
section 4.4). **Measured at:** `c21388997`; `R/`, `tests/` and `DESCRIPTION` are unchanged since `8d4b116b9`, where the
plan took its line numbers. R 4.6.2 on this Mac.
**Ruling:** Mark's C4 (S1131), section 5. **Claude gives no legal opinion.** The check measures text only.

---

## 1. What was measured

The check (`tools/cleanroom/similarity.R`; tests `tools/cleanroom/test_similarity.R`) reads code as tokens from R's
parser, comments dropped, and compares a file with an original three ways:

- **Raw containment:** the share of the new code's winnowed k-gram fingerprints (Schleimer, Wilkerson and Aiken (2003),
  "Winnowing: local algorithms for document fingerprinting", SIGMOD) found among the original's, tokens as written.
- **Normalized containment:** the same with every name masked to one placeholder and quoted text to another.
- **Longest run:** the longest stretch of normalized tokens the two share (independent of k).

Fingerprints use k = 15 tokens and a window of 10, so any shared stretch of 24 or more tokens always shares a
fingerprint. Section 3 repeats the run at k = 10 and k = 25.

**Originals:** 77 files in the git-ignored `cleanroom/originals/`, filled by `tools/cleanroom/fetchOriginals.R`:
33 R files of kinship2 1.9.6.2 and 41 of kinship 1.1.3 (CRAN tarballs, SHA-256 pinned in the script; kinship2's MD5
matched CRAN's `PACKAGES`), Therneau's 2003 `kinship()` as first committed here (`6a05eeffd`), and base R's
`print.data.frame()` and `format.data.frame()` deparsed from R 4.6.2. R's parser read all 77.

**Positive controls:** today's derived parts, scoping doc rows 1-6 and 8 (`docs/planning/nprcgenekeepr-license-scoping.md`
section 4), each cut out of its file by `extractFunctionCode()`.

**Negative controls:** for each positive, the two nprcgenekeepr functions nearest it in token count, each used once,
from `R/` files that are not derived files and never name kinship2 or Therneau (`selectNegativeControls()`; 14 in all).

**Reproduce** (from the project root; the fetch needs the network, about 5 s; the calibration about 2 minutes 40 s),
as run at S1131:

```
Rscript tools/cleanroom/fetchOriginals.R
Rscript tools/cleanroom/runCalibration.R
```

**The runner stops since S1136 and is retired (S1148, Mark's pick).** It reads its positive controls from today's `R/`,
where batches A and B put the clean-room code (`kinshipGeneral()` left `R/kinship.R` at `234f20fd3`). Never run the
fetch above at `HEAD`: it would add the clean-room code to the cache as a second old copy. The cache's
`cleanroom/originals/nprcgenekeepr-6652419a7/` holds the six `R/` files as they were here, byte for byte
(`fetchOriginals()` names the commit with `nprcCommit`). S1148 remade both results byte for byte with a copy of the
runner that reads those six files from that folder instead of `R/`.

The runner writes the full table, one row per k, control and original (4,851 rows), to the git-ignored
`tools/cleanroom/results/calibration.tsv`, and the fingerprint list to `tools/cleanroom/results/fingerprints.txt`
(committed). The tables below give each control's highest value over the 77 originals and the file it came from.

---

## 2. Results at k = 15

### Positive controls (today's derived code)

| Control | Tokens | Raw containment (file) | Normalized containment (file) | Longest run (file) | Shared quoted text |
|---|---:|---|---|---|---:|
| `kinship()` | 839 | 0.066 (`kinship2-1.9.6.2/kinship.R`) | 0.075 (`kinship2-1.9.6.2/kinship.R`) | 83 (`kinship2-1.9.6.2/kinship.R`) | 5 |
| `kinshipGeneral()` | 757 | 0.085 (`kinship2-1.9.6.2/kinship.R`) | 0.082 (`kinship2-1.9.6.2/kinship.R`) | 84 (`kinship2-1.9.6.2/kinship.R`) | 5 |
| `mzTwinGroups()` | 85 | 0.000 | 0.000 | 17 (`kinship-1.1.3/kinship.R`) | 0 |
| `shrinkPedigree()` and its 7 helpers | 1,580 | 0.003 (`kinship2-1.9.6.2/pedigree.shrink.R`) | 0.019 (`kinship-1.1.3/coxme.fit.R`) | 28 (`kinship2-1.9.6.2/pedigree.shrink.R`) | 1 |
| `.solveJointQP()` | 805 | 0.000 | 0.007 (`kinship-1.1.3/alignped3.R`) | 20 (`kinship-1.1.3/alignped3.R`) | 0 |
| `.extractKinship2Structure()` | 225 | 0.000 | 0.000 | 18 (`kinship-1.1.3/pedigree.R`) | 0 |
| `dataframe2string()` | 208 | 0.000 | 0.061 (`baseR-4.6.2/print.data.frame.R`) | 26 (`baseR-4.6.2/print.data.frame.R`) | 4 |

Against the original each part is documented as coming from, the values are no higher: `mzTwinGroups()` against
kinship2's `kinship.R` 0, 0, run 9; `.solveJointQP()` against `alignped4.R` 0, 0, run 13; `.extractKinship2Structure()`
against `align.pedigree.R` 0, 0, run 11; `kinship()` against Therneau's 2003 function 0.007, 0.021, run 28.

### Negative controls (nprcgenekeepr code with no kinship2 origin)

| Control | Paired with | Tokens | Raw containment | Normalized containment (file) | Longest run (file) | Shared quoted text |
|---|---|---:|---|---|---|---:|
| `reportGV()` | `kinship()` | 808 | 0.000 | 0.049 (`kinship-1.1.3/coxme.fit.R`) | 30 (`kinship2-1.9.6.2/findUnavailable.R`) | 4 |
| `backfillColonySnapshots()` | `kinship()` | 805 | 0.000 | 0.022 (`kinship-1.1.3/coxme.R`) | 22 (`kinship-1.1.3/coxme.R`) | 1 |
| `plotSnapshotTrends()` | `kinshipGeneral()` | 772 | 0.000 | 0.016 (`kinship-1.1.3/coxme.fit.R`) | 26 (`kinship2-1.9.6.2/ped2df.R`) | 1 |
| `modMarkerGeneticsUI()` | `kinshipGeneral()` | 740 | 0.000 | 0.000 | 14 (`kinship2-1.9.6.2/kinship.R`) | 0 |
| `insertChangedColsTab()` | `mzTwinGroups()` | 85 | 0.000 | 0.083 (`kinship-1.1.3/coxme.fit.R`) | 20 (`kinship-1.1.3/coxme.fit.R`) | 2 |
| `mintAvailableIds()` | `mzTwinGroups()` | 85 | 0.000 | 0.000 | 14 (`kinship2-1.9.6.2/findUnavailable.R`) | 0 |
| `modGeneticValueServer()` | `shrinkPedigree()` | 1,650 | 0.000 | 0.008 (`kinship-1.1.3/coxme.fit.R`) | 28 (`kinship-1.1.3/lmekin.R`) | 1 |
| `modMatePairServer()` | `shrinkPedigree()` | 1,386 | 0.000 | 0.009 (`kinship-1.1.3/coxme.fit.R`) | 29 (`kinship2-1.9.6.2/pedigree.shrink.R`) | 1 |
| `.emTwoLocusPhaseFreq()` | `.solveJointQP()` | 782 | 0.000 | 0.009 (`baseR-4.6.2/format.data.frame.R`) | 25 (`kinship-1.1.3/strata2.R`) | 2 |
| `modBreedingGroupsUI()` | `.solveJointQP()` | 778 | 0.000 | 0.000 | 14 (`kinship2-1.9.6.2/kinship.R`) | 1 |
| `.aggregateLdBlockStat()` | `.extractKinship2Structure()` | 225 | 0.000 | 0.029 (`kinship-1.1.3/alignped1.R`) | 22 (`kinship-1.1.3/makefamid.R`) | 0 |
| `summarizeKinshipValues()` | `.extractKinship2Structure()` | 224 | 0.000 | 0.024 (`kinship2-1.9.6.2/pedigree.shrink.R`) | 20 (`kinship2-1.9.6.2/pedigree.shrink.R`) | 1 |
| `checkMarkerGenotypeFile()` | `dataframe2string()` | 209 | 0.000 | 0.025 (`kinship-1.1.3/coxme.varcheck.R`) | 17 (`kinship-1.1.3/print.coxme.R`) | 1 |
| `.blockCrossprod()` | `dataframe2string()` | 212 | 0.000 | 0.026 (`baseR-4.6.2/format.data.frame.R`) | 17 (`kinship-1.1.3/lmekin.R`) | 0 |

The same 14 functions against today's 7 derived functions (the other originals the plan lists, section 4.4): 98 pairs,
raw containment 0 on all, longest run at most 25 (`reportGV()` against `shrinkPedigree()`).

---

## 3. Other k-gram sizes

| | k = 10 | k = 15 | k = 25 |
|---|---|---|---|
| Raw containment, highest negative | 0.000 | 0.000 | 0.000 |
| Raw containment, `kinship()` / `kinshipGeneral()` | 0.074 / 0.093 | 0.066 / 0.085 | 0.061 / 0.076 |
| Raw containment, `shrinkPedigree()` | 0.010 | 0.003 | 0.000 |
| Raw containment, the other four positives | 0.000 | 0.000 | 0.000 |
| Normalized containment, highest positive | 0.157 | 0.082 | 0.065 |
| Normalized containment, highest negative | 0.231 | 0.083 | 0.010 |

The longest run does not depend on k: positives 17 to 84, negatives 14 to 30.

---

## 4. Findings

1. **Raw containment separates code that kept copied text from code that did not.** All 14 negatives score 0 at every
   k; `kinship()`, `kinshipGeneral()` and `shrinkPedigree()` score above 0 at k = 15.
2. **The longest run separates the two kinship functions** (83 and 84 tokens) from every negative (at most 30), and
   nothing else.
3. **Normalized containment separates nothing usable.** At k = 10 and 15 a negative scores as high as any positive;
   at k = 25 it separates the two kinship functions only, which raw containment already does.
4. **Four of the seven derived parts cannot be told from unrelated code on any measure at any k:** `mzTwinGroups()`,
   `.solveJointQP()`, `.extractKinship2Structure()` and `dataframe2string()`. They were re-expressed (scoping doc
   rows 3-6, 8), and their text shares no more with the originals than nprcgenekeepr's other functions do. The plan's
   section 4.4 expected the positives to "score high"; for these four that expectation does not hold. The check finds
   text that was copied; it cannot show that code was written independently. The specification rules, the container
   (C1) and the transcripts carry that, as section 4.4 already says.
5. **Shared quoted text is not a separating signal either:** positives share 0 to 5 strings with an original,
   negatives 0 to 4. Error and warning text is ruled per part at each spec review (plan section 2).

---

## 5. Mark's ruling C4 (S1131): the pass rule

A delivered file **fails** when, against any file in the originals cache (the GPL originals, base R's two functions and
nprcgenekeepr's derived functions at the batch's spec commit):

- its **raw containment at k = 15 (window 10) is above 0**, that is, it shares any fingerprinted 15-token stretch as
  written; or
- its **longest run of normalized tokens is over 40** (10 tokens above the highest negative, 30; the copied kinship
  code reached 83-84).

A fail goes to Mark. He may clear a stretch he judges trivial; each cleared stretch is listed with the batch's evidence.
Measured on today's code the rule fails `kinship()`, `kinshipGeneral()` and `shrinkPedigree()` and passes the other
four derived parts and all 14 negatives (and all 98 negative-against-derived pairs). Picked over a stricter rule (raw
at k = 10, run at most 30: the same three fails, no margin, one negative exactly at 30) and over reporting the numbers
without a rule.

---

## 6. The fingerprint list (plan section 4.3, self-check line 3; section 4.2's spec rules)

Computed by `runCalibration.R` into `tools/cleanroom/results/fingerprints.txt`: the names of the functions the GPL
originals define (list A) and the internal names of the derived parts that go away with the rewrite (list B), less
nprcgenekeepr's 236 exports, the 17,742 names defined by the 64 packages the container will hold (base and recommended
R, the allowlist of plan section 4.3 and their dependencies, as installed on this Mac), and one plain word: kinship2's
`pedigree()` constructor shares its name with the word every specification uses, so a search for it would always fire.
A search should match whole names.

**List A, 75 names:** `%*%.bdsmatrix`, `%*%.gchol.bdsmatrix`, `[.pedigree`, `[.pedigreeList`, `align.pedigree`,
`alignped1`, `alignped2`, `alignped3`, `alignped4`, `as.data.frame.pedigree`, `as.matrix.bdsmatrix`, `as.matrix.gchol`,
`as.matrix.gchol.bdsmatrix`, `as.vector.bdsmatrix`, `autohint`, `bdsBlock`, `bdsI`, `bdsmatrix`, `bdsmatrix.ibd`,
`bdsmatrix.reconcile`, `besthint`, `bitSize`, `check.hint`, `coxme`, `coxme.control`, `coxme.fit`, `coxme.varcheck`,
`descendant.pedigree`, `excludeStrayMarryin`, `excludeUnavailFounders`, `familycheck`, `findAvailAffected`,
`findAvailNonInform`, `findUnavailable`, `fixParents`, `fscore.pedigree`, `gchol.bdsmatrix`, `getCovariateFormula2`,
`getCrossedTerms`, `getGroupsFormula2`, `ibdMatrix`, `is.bdsmatrix`, `is.disconnected`, `is.founder`,
`is.gchol.bdsmatrix`, `is.list.bdsmatrix`, `is.list.gchol.bdsmatrix`, `is.matrix.bdsmatrix`, `is.matrix.gchol.bdsmatrix`,
`is.parent`, `kindepth`, `kinship.default`, `kinship.pedigree`, `kinship.pedigreeList`, `legendPlot`, `lmekin`,
`makefamid`, `makekinship`, `ped2df`, `pedigree.legend`, `pedigree.shrink`, `pedigree.trim`, `pedigree.unrelated`,
`plot.pedigree`, `plot.pedigree.shrink`, `print.bdsmatrix`, `print.coxme`, `print.lmekin`, `print.pedigree`,
`print.pedigree.shrink`, `print.pedigreeList`, `solve.bdsmatrix`, `solve.gchol`, `solve.gchol.bdsmatrix`, `strata2`.

**List B, 10 names:** `.bitSizeOf`, `.excludeUnavailFounders`, `.findAvailAffected`, `.findAvailNonInform`,
`.findUnavailable`, `.isParentOf`, `.strayMarryinIds`, `denseKinshipFits`, `kinshipGeneral`, `sparseKinship`.

The interface names the rewrite keeps (`kinship`, `shrinkPedigree`, `dataframe2string`, `.solveJointQP`,
`.extractKinship2Structure`, and `mzTwinGroups` if spec B keeps its name and signature, plan section 3.2) are not on
the list: a specification has to name them. Whether the
container's own files contain any listed name is measured in Phase 2 (self-check line 3); a name that hits there is
dropped or reworded then, and recorded.

---

## 7. What this does not show

- A pass means the delivered text was not copied, within the limits above. It does not mean the code was written
  independently, and it does not show that the method was not followed, which a method rewrite is allowed to do.
- The negatives are 14 functions by this package's authors; other code styles were not measured.
- The held-package exclusion used this Mac's installed packages; the container's exact list is fixed in Phase 2.
- Claude's training may have included the originals (plan section 1.2); no text measure can rule that out.
