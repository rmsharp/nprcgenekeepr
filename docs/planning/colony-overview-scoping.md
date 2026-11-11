# Colony overview (issue #138): scoping

**Session:** S1151, 2026-11-10. **Status:** scoping done. Mark ruled: design a colony overview.
The design is done (S1152): `docs/planning/colony-overview-design.md`, which settles section 5 below.

## 1. Mark's ruling

| Question | Ruling | What follows |
|---|---|---|
| What should #138 lead to? | "Design a colony overview" (Claude's recommendation) | A design session (section 6): one node per maternal line, sized by animal count, linked where a line's sire fathered young in another line. Clicking a line draws it with today's diagram. It will be built later, test-first, as an exported function the app also calls |

The options that were not picked are listed in section 4.

## 2. The problem

The Pedigree Browser's Diagram tab draws at most 750 animals with Direct edges and 400 with
Rectilinear edges, which is the default (`R/modPedigree.R:454,466`). Above the cap it shows a message
instead of the diagram (`R/modPedigree.R:565-597`): "Narrow the focal-animal selection". Each animal
takes about two drawn nodes (1.973 per animal on the 375-animal fixture, S461), so the cap holds the
drawing near 1,500 nodes. Both colonies that ship with the package are over the cap as loaded. The
user guide says so (`vignettes/articles/colony-manager-guide.qmd:413-415`).

Issue #138 (from `docs/audits/ISSUE_129_KINSHIP2_FEATURE_COMPARISON_2026-07-30.md`, Finding #7)
asks to see a whole colony at once. That audit advised no action, and if the need became real, a
summary view rather than a higher cap.

## 3. Measurements (S1151)

**Data.** The example colony is `examplePedigree` after `qcStudbook(minSireAge = 0, minDamAge = 0)`.
The jmac colony is `inst/extdata/examples/deidentified_jmac_ped.csv`, read with
`na.strings = c("", "NA")` and put through the same `qcStudbook()` call.

**Definitions.**
- A *family* is a set of animals joined by any sire or dam link (connected component).
- A *maternal line* is all animals that trace through dams to the same earliest known dam.
- The generated unknown-parent stand-ins (`isGeneratedUnknownId()`) are left out of the lines. An
  animal whose dam is a stand-in, or missing, starts its own line.
- No column in either colony names a matriline or social group, so lines have to be derived.

| | Example colony | jmac colony |
|---|---:|---:|
| Rows the Diagram tab gets with Display Unknown IDs on (the default) | 3,694 | 4,055 |
| of which generated unknown-parent stand-ins | 1,372 | 1,463 |
| Real animals | 2,322 | 2,592 |
| Living animals (`isLivingAnimal()`) | 332 | 339 |
| Families | 271 | 288 |
| Largest family, all rows (stand-ins hidden) | 2,922 (1,800) | 3,262 (2,051) |
| Next-largest family | 105 | 105 |
| Animals with no parent, mate or offspring in the data | 255 | 270 |
| Maternal lines | 298 | 316 |
| Lines of 10 or more animals | 28 | 28 |
| Real animals in those 28 lines | 2,028 (87%) | 2,278 (88%) |
| Real animals in the smaller lines (lines of exactly 1 animal) | 294 (260) | 314 (276) |
| Living animals in the 28 lines | 328 of 332 | 338 of 339 |
| Largest line, without and with its sires | 226, 422 | 255, 473 |
| Lines (with sires) over the 750 Direct cap / over the 400 Rectilinear cap | 0 / 2 | 0 / 2 |
| Offspring with a known sire (a real animal) | 656 | 819 |
| of which the sire belongs to another line | 632 | 787 |
| Distinct line-to-line links (smaller lines merged into one group) | 189 (185) | 212 (208) |

**Two checks on the example colony's three largest lines:**
- **Focal trim.** Entering a line's earliest dam as the only focal animal, with trimming on, keeps
  her ancestors and all her descendants: 377, 376 and 464 animals. All three are under the 750
  Direct cap and over the 400 Rectilinear cap, so the tab can already draw any line whose
  founding dam the user knows.
- **Drawing.** The largest line with its sires (422 animals) was drawn with
  `makePedigreeMatingLayout(edgeStyle = "direct")` and `drawPedigreeDiagram()`: 696 drawn nodes,
  730 edges, 0.62 s in R. That was one run with the machine under load (load average 8.8), so it
  is not a timing figure. Fitted to a 1,600 x 1,000 window, the drawing is a strip of symbols with
  no readable IDs, and finding an animal needs zooming in or the "Select by id" box. The picture
  and the measuring scripts were made in the session's scratch folder and not kept. The
  definitions above are enough to remake them.

**From earlier work (S1125, `docs/research/pedigree-package-comparison-2026-11.md` section 9).**
- No package tested drew a 2,000-animal synthetic colony within 120 s. The best, nprcgenekeepr's
  included, stop at 1,000, which took 16.3 s.
- The time is the layout in R; the browser takes under a second.
- Mark judged nprcgenekeepr's drawing readable up to 1,000 animals once zoomed in. Its fitted view
  of those pedigrees shows no IDs.

## 4. Options weighed

| Option | Why it was not picked |
|---|---|
| A founder pick list that fills the focal-animal box | It makes every line reachable without typing IDs, but it never shows the colony at once, which is what #138 asks for |
| Close #138 and change nothing | The audit's advice, and no user has asked. It leaves #138's goal unmet |
| A faster layout to draw the whole colony | Every package tested stops at 1,000 animals. The time is the R layout, and a whole-colony drawing would be unreadable without zooming. A research-sized effort with an uncertain result |

## 5. What the design session must settle

Each point gives the measured input from section 3. The decisions are the design's, and the
open ones are put to Mark there.

1. **The unit.** Maternal lines are derived (no column names them), and an animal with an unknown
   or stand-in dam starts its own line. 28 lines hold 87-88% of the real animals. Of the smaller
   lines, 260 and 276 are single animals. Choose the size at which a line gets its own node, and
   how the rest are grouped.
2. **The links.** About 29 nodes would carry 185 (example) and 208 (jmac) line-to-line links, out of
   812 possible ordered pairs. *Inference, not measured:* drawn one line per link, that is likely
   too dense to read. A line-by-line table or matrix, weighted links, or showing only the strongest
   links may read better. Measure the link weights before choosing.
3. **Which animals count.** All animals, or living ones only (332 and 339, nearly all in the 28 lines).
   The app's other tabs analyze living animals by default.
4. **The drill-down set.** Clicking a line could draw either:
   - the line's own animals plus their sires: 422 animals for the example's largest line; or
   - the founding dam's ancestors and descendants: 377, which is today's focal trim.

   Two lines per colony are over the 400 Rectilinear cap either way, so the design says what the
   tab does then (switch to Direct, or show today's message).
5. **Where it sits in the app.** In the Diagram tab in place of, or beside, the over-limit
   message, or as a tab of its own.
6. **The scripted path.** An exported function the app also calls (Mark's S1030 ruling for the
   diagram), so a script gets the same overview. Names are camelCase with no dots.
7. **Documentation.** Mark's direction on #138 (S436 issue comment): a build must update
   `vignettes/articles/colony-manager-guide.qmd` and/or
   `vignettes/manual_components/_pedigree_browser.Rmd`, not just code, tests and NEWS.
8. **pedkindraw.** Not asked. The overview is a colony-management view and this repository has
   the app, so the design assumes it is built here. Whether pedkindraw copies it later is Mark's
   call.

## 6. Next steps

1. **Design session** (one session, `methodology/workstreams/DESIGN_WORKSTREAM.md`). Write the
   design to `docs/planning/`, settle section 5 (Mark's questions included), and split the build
   into test-first slices, each with its completion criteria and the surface it is checked on (a
   real-app run and pictures for the visual parts). It writes no code.
2. **Build sessions**, one slice each, under strict TDD.
3. **#138** stays open until the overview ships.
