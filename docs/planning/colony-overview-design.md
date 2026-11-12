# Colony overview (issue #138): design

**Session:** S1152, 2026-11-10. **Status:** design done. Mark ruled the four open choices (section 1).
The build is four test-first slices, one session each (section 6). **Slice 1 built S1153**
(`R/makeColonyOverview.R`, `R/drawColonyOverview.R`; ruling D9 and the constants in section 5.3);
**slice 2 built S1154** (`R/getMaternalLinePedigree.R`; ruling D6 and what was measured in section
5.4); **slice 3 built S1155** (`R/modPedigree.R`; ruling D10 and the notes in section 5.5); **slice 4
built S1156** (the guide, the Pedigree Diagram article's "Colonies too large to draw" with one picture,
and the manual; Mark approved the texts unchanged), and #138 is closed. Scoping, with the earlier measurements and the options not picked:
`docs/planning/colony-overview-scoping.md`.

## 1. Rulings

| # | Question | Ruling | Who |
|---|---|---|---|
| S1151 | What should #138 lead to? | A colony overview: one circle per maternal line, sized by animal count, linked where a line's sires fathered young in another line; a click draws the line with today's diagram; an exported function the app also calls | Mark (Claude's recommendation) |
| D1 | How are the links drawn? | **Every link, with the lines on a circle**: thicker for more young; pointing at a line fades the other lines' links (picture C, section 4) | Mark, S1152 (Claude's recommendation) |
| D2 | What does clicking a line do? | **Draw it, change nothing else**: the Diagram tab draws the line's animals plus their sires, with a "Back to the colony overview" button. Focal animals, the Table tab and the other tabs do not change | Mark, S1152 (Claude's recommendation) |
| D3 | Where does the overview appear? | **Where the limit message is**: when the pedigree is too big to draw, the Diagram tab shows the overview below today's "Diagram not shown" message. Under the limit the tab is unchanged; no new tab | Mark, S1152 (Claude's recommendation) |
| D4 | Which lines get a circle? | **Lines of 10 or more animals**; lines with no living animal are grey; a note counts the animals in smaller lines | Mark, S1152 (Claude's recommendation) |
| D5 | The scripted path | Two calls give a script the overview, as the diagram's two do today: `makeColonyOverview()` builds the table of lines and links, `drawColonyOverview()` draws it. The app calls the same two | Claude, stated to Mark before D1-D4; no objection |
| D6 | Drawing one line from a script | `getMaternalLinePedigree()` returns the rows a click draws, so a script draws a line exactly as the tab does (the S1030 parity ruling) | Mark, S1154 (Claude's recommendation), at slice 2's scope question |
| D7 | Documentation | The build updates the guide and the help pages (Mark's S436 direction on #138) | Claude, stated to Mark |
| D8 | Where it is built | In nprcgenekeepr. Whether pedkindraw copies it later is Mark's call | Claude, stated to Mark |
| D9 | Does a script's hover text say "Click to draw this line"? | **Only in the app**: the line is added only when `onClick` is given, since a click does nothing in a script or a saved page | Mark, S1153 (Claude's recommendation) |
| D10 | The tab's four sentences (section 5.5) | **As proposed**, spelled "gray", with the no-line note cut to one sentence (its second repeated the limit message above it) | Mark, S1155 (Claude's recommendation) |

## 2. Who uses it and what for

- **Who:** a colony manager or geneticist at a primate center, loading the whole studbook. Both
  shipped colonies are over the Diagram tab's limit as loaded (3,694 and 4,055 rows), so today the
  tab's first view of a real colony is a warning message.
- **What they want from this view:** the colony's structure at a glance (which maternal lines
  exist, how big, which still have living animals, and which lines share sires), then one line
  drawn in detail. Maternal lines are how rhesus colonies are usually described and grouped for
  breeding (domain knowledge, not measured here).
- **Tempo:** slow and occasional, at the start of an analysis or for a report. Not a live
  monitoring view.
- **What they do not need here:** analysis numbers (the other tabs give them), editing, a
  different colony definition (families are useless as a unit: one family holds 2,922 of 3,694
  rows, S1151).

## 3. What exists (read from the code, S1152)

| Part | Where | What it does now | What the design uses |
|---|---|---|---|
| Limits | `R/modPedigree.R:454`, `:466` | 750 animals Direct, 400 Rectilinear (the default style) | Unchanged |
| Limit messages | `R/modPedigree.R:565-597` | Rectilinear 401-750: style buttons, then "Choose Direct above" (owner ruling S1077, "Buttons and wording"); otherwise a plain warning | Kept word for word; the overview goes below them |
| Diagram build | `R/modPedigree.R:715-738` (`diagramLayout`) | `makePedigreeMatingLayout()` on `pedigreeData()`, gated by the limit | Builds from the drawn line's rows when a line is chosen |
| Diagram drawing | `R/drawPedigreeDiagram.R` | One exported function the app and scripts share (S1030) | Unchanged; a line is drawn with it |
| Click on an animal | `R/modPedigree.R:769-779` | Sets the focal animals to the clicked animal | Unchanged. Through `R/modPedigree.R:371-375` and `R/setPopulation.R`, the focal animals become the population the other tabs analyze, which is why D2 does not use this path |
| Focal trim | `R/modPedigree.R:390-407` | Ancestors and descendants of the focal animals, when "Trim" is ticked | Unchanged; the overview is built from whatever `pedigreeData()` holds, trimmed or not |
| Living | `R/isLivingAnimal.R` | `status == "ALIVE"`, else no `exit` date, else everyone | Counts living animals per line |
| Stand-ins | `isGeneratedUnknownId()`, `R/autoIdFormat.R:147` | Finds the generated unknown-parent ids | Stand-ins belong to no line and are not counted |
| Generations | `R/makePedigreeDiagramData.R:106`, `:858` | The layout places rows by the `gen` column | A line keeps its `gen` values, as the focal trim does today |
| Test fixture | `tests/testthat/helper-pedigreeOfSize.R:6` | `pedigreeOfSize(n)`: one trio plus isolated animals | Its largest maternal line is 2 animals, so it draws no overview circles |

## 4. Measurements (S1152, both shipped colonies)

Data and definitions as in the scoping doc, section 3 (the example colony is `examplePedigree`, the
jmac colony `inst/extdata/examples/deidentified_jmac_ped.csv`, both through `qcStudbook(minSireAge =
0, minDamAge = 0)`; a maternal line follows dams back to the earliest real dam). The scripts were
scratch and not kept; the definitions remake them.

| | Example | jmac |
|---|---:|---:|
| Lines of 10+ animals (circles under D4) | 28 | 28 |
| Real animals in them / living animals in them | 2,028 of 2,322 / 328 of 332 | 2,278 of 2,592 / 338 of 339 |
| Lines of 10+ with no living animal (grey) | 9 | 10 |
| Lines of 10+ linked to no other line (all of them grey) | 8 | 8 |
| Most lines one line is linked to | 17 | 17 |
| Lines of 5+ / 20+ / 50+ animals (other cut points) | 31 / 21 / 12 | 31 / 23 / 13 |
| Animals in smaller lines / of them with no recorded parent or offspring / living | 294 / 255 / 4 | 314 / 270 / 1 |
| Linked pairs among the 28 lines (of 378 possible) | 115 | 126 |
| Pairs with 5+ young / 10+ young | 42 / 21 | 54 / 28 |
| Young sired across lines (smaller lines counted as one group) | 631 | 786 |
| Share carried by pairs of 5+ young / 10+ young | 73% / 50% | 78% / 57% |
| Lines with no link of 10+ young | 16 of 28 | 16 of 28 |
| Sires with young / sires with young in 3+ lines / most lines for one sire (smaller lines as one group) | 115 / 63 / 13 | 137 / 81 / 13 |
| Cross-line young whose sire is in a smaller line (no circle, so no link) | 10 | 10 |
| One line plus its sires: largest, next, median | 423, 422, 68 | 473, 456, 70 |
| Lines whose drawing is over 400 (Rectilinear) / over 750 (Direct) | 2 / 0 | 2 / 0 |

S1151 counted 632 young sired across lines in the example colony; with the smaller lines merged into
one group, one of them has its sire and itself in that group, which gives 631.

**Probe pictures (example colony, scratch, not kept).** A: every link with a force layout, the 20
linked lines pile into one clump and the 8 unlinked grey ones float apart, unreadable. B: only the 21
links of 10+ young, clean, but 16 lines look unlinked. C: every link with the lines on a circle in
alphabetical order of founding dam, every line readable, busy in the middle (Mark's pick, D1). D:
the circle ordered by size, the large circles overlap at the top, so size order is rejected. E:
picture D with one line selected (NU5H65), the line is linked to 15 others, so the highlight still
shows many links.

## 5. The design

### 5.1 Definitions

- **Maternal line:** every real animal whose dams, followed back, reach the same earliest real dam,
  the **founding dam**. The line is named by her id. An animal whose dam is missing, is a
  generated stand-in, or is not in the pedigree founds its own line.
- **Drawn line:** a line of at least `minLineSize` real animals (10, D4). It gets a circle.
- **Smaller lines:** the rest; no circle, counted in a note.
- **Link:** an unordered pair of drawn lines with at least one real animal in one whose sire is a
  real animal in the other. Its weight is the number of such young, both directions together.
- Stand-ins are in no line and are counted nowhere. Turning Display Unknown IDs off removes
  them from `pedigreeData()`; their children then have a dam not in the pedigree and found their
  own lines, the same result as with them on.

### 5.2 `makeColonyOverview(ped, minLineSize = 10L)` (exported, slice 1)

- **Input:** a pedigree data frame with `id`, `sire` and `dam` (`status` or `exit` used for living,
  as `isLivingAnimal()` reads them). `minLineSize`: one whole number, 1 or more.
- **Returns** a list:
  - `lines`: one row per drawn line, sorted by founding dam id (the circle order of picture C,
    with `sort(method = "radix")` so the order does not depend on the locale): `line` (founding
    dam id), `animals`, `living`, `linkedLines` (how many other drawn lines it is linked to).
  - `links`: one row per link: `line1`, `line2` (`line1` sorts first), `young` (total),
    `young1in2` (young in `line2` whose sires are in `line1`), `young2in1`.
  - `animals`: one row per pedigree row: `id`, `line` (`NA` for a stand-in). Lets a script find any
    animal's line.
  - `smallerLines`: one row: `lines`, `animals`, `noRelatives` (no recorded parent or offspring),
    `living`.
  - `minLineSize`.
- **Stops** with a message naming the problem when `ped` is not a data frame or lacks `id`, `sire`
  or `dam`; when `minLineSize` is not one whole number of at least 1; when following dams loops
  (an animal its own maternal ancestor: the walk stops after `nrow(ped)` steps and names an animal
  in the loop).
- **Zero drawn lines** is a valid result: `lines` and `links` have no rows.
- **Speed:** the line walk alone takes 0.003 s on the jmac colony (S1152 scratch, median of 3); the
  whole function is unmeasured. Slice 1 times it on the jmac colony (median of 3) and records the figure.

### 5.3 `drawColonyOverview(overview, onClick = NULL)` (exported, slice 1)

A `visNetwork` widget, built the way `drawPedigreeDiagram()` builds the diagram:

- **Positions fixed in R** (physics off): the drawn lines on a circle in `lines` order, the first at
  the top, clockwise. The radius grows with the number of lines so neighbors do not overlap; slice 1
  sets the constants from pictures of both colonies.
- **Circles:** size from `animals`; blue when `living` is above 0, grey when it is 0. Label in three
  lines: founding dam id, "N animals", "N living".
- **Hover text on a circle:** "Maternal line of <id>", "N animals, N living", "Linked to N lines",
  "Click to draw this line". Ids escaped as the diagram escapes them.
- **Links:** one straight line per link, width from `young`, semi-transparent grey. Hover text:
  "<line1> sires fathered <young1in2> young in <line2>; <line2> sires fathered <young2in1> in
  <line1>".
- **Pointing at a circle** fades every circle and link not touching it (visNetwork
  `highlightNearest`, hover, one step).
- **Export Overview (PNG)** button, as the diagram has.
- **onClick:** as in `drawPedigreeDiagram()`: `NULL`, or one JavaScript function as a string.
- **Stops** when `overview` is not what `makeColonyOverview()` returns, or has no drawn line (the
  message says no maternal line has `minLineSize` or more animals).
- The key line and the smaller-lines note are the app's text (section 5.5); a script reads the
  same facts from the overview's `lines` and `smallerLines`.
- **Constants set at slice 1 (S1153, from Chrome pictures of both colonies, which Mark saw):**
  circle radius `4 + 1.2 * sqrt(animals)`; label font 18 (at vis's default 14 the fitted labels
  measured 8 px, at 18 they measure 10 px, read with `network.getScale()`); widget 800 px tall;
  neighbors on the ring sit apart by the larger of two of the largest circles plus a three-line
  label, or the widest label line, plus 0.6 of the font size; colors `#0072B2` (living) and
  `#999999` (none living), links `rgba(120, 120, 120, 0.35)`, width `sqrt(young)`. Timing on the
  jmac colony, idle machine, median of 3: `makeColonyOverview()` 0.003 s, `drawColonyOverview()`
  0.002 s. The colony-count tests are in `tests/testthat/test_colonyOverviewColonies.R`, which a
  CRAN check leaves out (`slowTestFiles.txt`, 0.51 s); the hand-built tests run there.

### 5.4 `getMaternalLinePedigree(ped, line)` (exported, slice 2)

- **Returns** the rows of `ped` a click on `line` draws: every animal of the line plus the sires of
  those animals (stand-in sires included when `ped` holds them), in `ped`'s row order.
- A `sire` or `dam` that is not among the returned rows becomes `NA`, so the rows stand alone
  (`findGeneration()` warns on a pedigree whose parents are absent, S1151 gotcha). Every other
  column, `gen` included, is kept as it is, as the focal trim keeps it.
- **Stops** when `line` is not one id or is not a founding dam's id in `ped` (the message says
  so); same `ped` checks as section 5.2.
- Sizes on both colonies: section 4 (largest 423 and 473; every line under 750).
- **Built S1154:** any line's founding dam may be given, not only a drawn line's, and `line` may be
  a factor. The rows are numbered afresh. A dam loop's message names the function (the walk is
  shared with `makeColonyOverview()`). Measured S1154, recounted from the raw files: section 4's
  sizes exactly (the example's largest drawing is VXTG4H's, 423, and the next VE6WXY's, 422, though
  VE6WXY has the most animals); all 56 lines laid out and drawn with Direct edges took 5.9 s in all,
  the slowest 0.61 s, with no warning (one run, machine 76% idle: not an idle-machine timing).
  With Rectilinear edges the four drawings over 400 warn of 16 to 37 edge collisions the layout
  could not clear; the tab never draws Rectilinear over 400, so slice 3 shows them the S1077
  message, as section 5.5 says.

### 5.5 The Diagram tab (slice 3)

Top to bottom, by state:

| State | What the tab shows |
|---|---|
| Pedigree within the chosen style's limit | Today's diagram and controls, unchanged |
| Over the limit, Rectilinear, 750 or fewer | Today's style buttons and S1077 message, unchanged; then the overview block |
| Over the limit otherwise | Today's plain message, unchanged; then the overview block |
| Overview block, some drawn line | One key line, the overview, the smaller-lines note |
| Overview block, no drawn line | One note in place of the overview |
| A line chosen | A "Back to the colony overview" button and a heading line, then what today's tab shows for a pedigree of that line's size: the diagram with its controls, or the S1077 message when Rectilinear is over 400 (2 lines in each colony; Direct draws every line in both colonies) |

- **Click on a circle** chooses that line (`Shiny.setInputValue`, the diagram's own pattern). An
  empty click (the background) does nothing.
- **Back** clears the chosen line.
- **The chosen line is cleared when the animals in the pedigree change** (focal trim, Display
  Unknown IDs, a new file), but not when only the population marking changes. So clicking an
  animal inside a drawn line, with Trim off, keeps the line on screen (today's click sets the focal
  animal and population, as now); with Trim on, the pedigree narrows to that animal's
  relatives and the tab shows that, as now.
- **Focal animals, the Table tab and the other tabs** never change because a line was chosen (D2).
- **Proposed text** (Mark approves the wording at slice 3's scope question; Claude does not ship
  it unasked):
  - key line: "Each circle is a maternal line, sized by its number of animals; grey lines have no
    living animal. A link joins two lines when one line's sires fathered young in the other;
    thicker links mean more young. Click a circle to draw that line."
  - smaller-lines note: "294 animals in 270 smaller maternal lines (fewer than 10 animals each) are
    not shown; 255 of them have no recorded parent or offspring. Find them in the Table tab."
  - no drawn line: "No maternal line has 10 or more animals, so there is no overview to draw.
    Narrow the focal-animal selection to view a diagram."
  - heading for a chosen line: "Maternal line of VE6WXY: 226 animals and the sires of their
    young (422 animals in all)."
- The module's help (`R/modPedigree.R:8-14`, `:197-213`) and its return value are unchanged in
  meaning; the description gains one sentence on the overview.
- **Built S1155** (`R/modPedigree.R`; tests `tests/testthat/test_modPedigree_colonyOverview.R`,
  24 blocks, 5.4 s, named in `slowTestFiles.txt`): Mark approved the four sentences (ruling D10),
  with "gray" as the help pages spell it, and the no-line note cut to its first sentence, since
  the limit message directly above already says to narrow the selection. Counts of 1 take the
  singular ("1 animal ... is not shown"); the smaller-lines note is left out when there is no
  smaller line. The circle click sends its line with `{priority: 'event'}`: the browser drops a
  value equal to the last one sent, so without it a line clicked, left with Back and clicked
  again would not be drawn (`testServer()` cannot see this; the real-app run clicked twice).
  Only a drawn line's id is chosen. The chosen line is cleared by a priority-1 observer on the
  sorted set of shown ids. The help sentence: "Above that, the tab shows the colony's maternal
  lines as an overview, and clicking a line draws it." Real app, example colony, Chrome: the
  overview below the plain message (3,694 animals; note 294, 270, 255 as above); VF5TA6 drew
  "Maternal line of VF5TA6: 49 animals and the sires of their young (96 animals in all)."; Back
  and a second click worked; hover faded the unlinked lines. Mark: "Reads fine, go on".

### 5.6 Left out, and why

| Left out | Why |
|---|---|
| A "Select by id" box on the overview | 28 labeled circles; finding one by eye is quick. The drawn line keeps the diagram's own box |
| Arrows for direction | They double the clutter; the hover text gives both directions |
| A table of lines under the picture | Mark picked drawn links over a table (D1); the hover text holds a line's figures |
| A force (moving) layout | Picture A: the linked lines pile up; positions also change between runs, which tests cannot pin |
| Size order around the circle | Picture D: the large circles overlap |
| A living-only switch | Mark ruled lines of 10+ with grey for no living animal (D4) |
| A line-size control in the app | 10 is the ruled size; scripts can pass `minLineSize` |
| Family (connected-group) circles | One family holds about 80% of the rows (S1151) |
| A founder pick list | Not picked at scoping (S1151, scoping doc section 4) |

## 6. Build slices

Each slice is one session under strict TDD (the gates in `CLAUDE.md`), and each closes with lint on
the touched files, the clean regression read, `devtools::check()`, and the quality gates only when
a measured file changed. Each slice starts by re-reading this section and `git log` since S1152.

### Slice 1: a script gets the overview (`makeColonyOverview()`, `drawColonyOverview()`)

- **Done when:** both functions are exported with help pages and examples; on both shipped colonies
  `makeColonyOverview()` gives 28 lines, 115 and 126 links, and the section 4 counts for living,
  grey lines and smaller lines; a small hand-built pedigree pins every column; every stop in
  sections 5.2 and 5.3 has a test; the widget's node and edge tables hold the specified positions,
  sizes, colors, labels and hover text; `_pkgdown.yml` lists both; one `NEWS.Rmd` entry under the
  Pedigree Browser section, a general description (format rules, `docs/conventions/CLOSEOUT_CHECKLISTS.md`).
- **Checks:** `testthat::test_file("tests/testthat/test_makeColonyOverview.R")` and
  `test_drawColonyOverview.R`; the clean regression read; `devtools::check()`.
- **Surface:** this Mac. The tests are plain R, so CI runs them too. They cannot judge
  readability: before the full suite, Claude saves both colonies' overviews as pages, takes
  pictures in Chrome and opens them for Mark; the circle radius constants are set from those
  pictures. Hover fading is a widget option; only a browser shows it working, and slice 3's real-app
  run checks it.
- **Files:** new `R/makeColonyOverview.R`, `R/drawColonyOverview.R`, two test files, `NAMESPACE`,
  two `man/` pages, `_pkgdown.yml`, `NEWS.Rmd` and `NEWS.md`. More than 5, so commit at each TDD
  phase.

### Slice 2: a script draws one line (`getMaternalLinePedigree()`)

- **Scope question first:** whether this is a third exported function (D6) or the overview
  carries it; Mark's call.
- **Done when:** the function is exported with help; a hand-built pedigree pins the rows, the
  `NA` parents and the kept columns; both colonies give the section 4 sizes (largest 423 and 473,
  median 68 and 70, 2 over 400, 0 over 750); the two largest lines of each colony go through
  `makePedigreeMatingLayout()` and `drawPedigreeDiagram()` without error or warning; `_pkgdown.yml`
  lists it; the slice 1 NEWS entry names it.
- **Checks:** its test file, the clean regression read, `devtools::check()`. Time the layout of
  all 56 lines once; if the test of all of them takes more than a few seconds, list the file in
  `tests/testthat/slowTestFiles.txt`.
- **Surface:** this Mac and CI (plain R). A picture of the largest line, opened for Mark, shows the
  drawing reads as a line.

### Slice 3: the Diagram tab (section 5.5)

- **Scope question first:** the four proposed sentences (show each, recommendation first).
- **Done when:** every row of the section 5.5 table and every bullet under it has a `testServer()`
  test using a fixture with lines of 10+ (the example colony or a smaller built one; `pedigreeOfSize()`
  has none); the S1077 tests still pass unchanged in wording.
- **Known test edits (counted S1152):** eight checks read `grepl("visNetwork", html)` as "a diagram
  is shown" and expect none (`tests/testthat/test_modPedigree.R:1113`, `:1768`, `:1804`, `:2119`,
  `:2497`, `:2532`; `tests/testthat/test_modPedigree_directReachable.R:84`, `:132`). Over the limit
  the overview is also a visNetwork. The sites that use `pedigreeOfSize()` stay true, since it has
  no line of 10+. Slice 3 checks each site's fixture at RED and points any that break at the
  diagram's own output id, `-pedigreeDiagram"`.
- **Checks:** `test_modPedigree*.R`, the clean regression read, `devtools::check()`, lint.
- **Surface:** `testServer()` runs no JavaScript, so the click path is checked in the real app: a
  scratch install (`R CMD INSTALL --no-docs --library=<scratch> .`, then `R_LIBS`, `NOT_CRAN=true`,
  `RENV_CONFIG_AUTOLOADER_ENABLED=false`), the example colony loaded, Chrome driven by `chromote`.
  Claude clicks a circle at its screen position (S1152's probe found it: `HTMLWidgets.find(<selector>)
  .network`, `getPositions()`, `canvasToDOM()`, then `Input.dispatchMouseEvent`), and takes element
  pictures of the overview, a drawn line and the state after Back, which Mark sees before the full
  suite. CI's Chrome paints on the CPU (S1067); no pixel test is planned. An E2E test file is
  optional; if added, it needs a line in `.github/workflows/shinytest2.yaml` `groups`.
- **Files:** `R/modPedigree.R`, the test files above, possibly one new test file. Up to 5 per commit.

### Slice 4: the guide and help pages, then #138 closes

- **Done when:** the three places that send a user to "narrow the focal-animal selection" describe
  the overview instead (`vignettes/articles/colony-manager-guide.qmd:413-415`,
  `vignettes/articles/pedigree-diagram.qmd:42-48`, `vignettes/manual_components/_pedigree_browser.Rmd:64-67`);
  the Pedigree Diagram article gains a short section with one picture made by
  `vignettes/articles/pedigree-diagram-screenshots.R`; the NEWS entry describes the tab, not just the
  functions; the `BACKLOG.md` item comes off and #138 is closed with the ledger entry cited.
- **Checks:** render the changed articles with quarto; `test_wordlist_coverage.R` after the last
  text commit; `devtools::check()`.
- **Surface:** this Mac (quarto and Chrome are local; CI skips the browser and quarto tests when the
  tool is missing, S1117). Mark reads the rendered section.
- **Follow-up, not this slice:** a demonstration in `vignettes/a2interactive.Rmd` waits for the
  dedicated pass that checklist defers to.

## 7. Risks and what is not measured

- **Readability on a bigger colony:** both shipped colonies have 28 drawn lines. A colony with many
  more (60, say) has not been drawn; slice 1's radius rule must hold there, and is unmeasured.
- **The busy middle:** most sires fathered young in 3 or more lines, so one line's links are many
  (picture E: 15; at most 17 in either colony). Mark accepted this with D1.
- **Speed:** the scratch line walk took 0.002 s (example) and 0.003 s (jmac), median of 3; the
  link count and the whole of `makeColonyOverview()` are unmeasured.
- **Lines and real families:** a line is derived from recorded dams. A colony with many unknown dams
  gives many single-animal lines, which the note counts; the overview then shows little. Both
  shipped colonies have 260 and 276 single-animal lines, 255 and 270 of them animals with no
  recorded relatives.
