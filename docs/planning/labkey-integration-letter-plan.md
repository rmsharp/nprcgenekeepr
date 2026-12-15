# LabKey Integration Letter Plan: candidate strategies for a letter to Josh Eckels

> **Status (S1198, 2026-12-15).** LETTER SENT: Mark sent the letter to Josh Eckels (section 8), proposing S1 and S2
> with S3 and asking S5 and S6, as picked in section 6, plus a third idea Mark added, pedkindraw (section 8). Waiting
> on Josh's reply (section 7.2).

**Owner:** R. Mark Sharp, Ph.D. (package maintainer)
**Sessions:** S1196 (2026-12-14, Mark's request for the letter, planning first); S1197 (2026-12-14, this plan;
Mark's scope pick "Two sessions": the plan now, the letter next); S1198 (2026-12-14 to 15, the letter, sent)
**Deliverable type:** planning session (`methodology/SESSION_RUNNER.md` §Planning Sessions, with
`methodology/workstreams/ARCHITECTURE_WORKSTREAM.md`). No code changes.
**BACKLOG item:** "Work with LabKey (Josh Eckels) to update the LabKey integration". Its companion, "Act on the
LabKey integration research recommendations", stays delayed by Mark.
**Research base:** `docs/research/labkey-integration-options-2026-06-19.md` (the June note). It is a dated record
and is not edited here.
**Surface:** checked against this repository at `360ff8040` and against public sources read on 2026-12-14: CRAN,
and the `develop` branches of `LabKey/ehrModules` and `LabKey/onprcEHRModules` on GitHub. No LabKey server was
reached. Nothing here has been checked against a center's live server.

---

## 1. Purpose

In S1196 Mark asked for a letter asking Josh Eckels (LabKey) whether he sees an opportunity for greater integration
between nprcgenekeepr and LabKey. Mark judged that planning should come first, "so that potential integration
strategies can be proposed". This plan:

- records what each side does today (section 2);
- lists candidate strategies, each saying who would do what, what it might cost and what could go wrong (section 3);
- gives Claude's recommendation on which go into the letter (section 4);
- lists the questions to put to Josh (section 5);
- records Mark's picks (section 6);
- defines the letter session and what follows it (section 7).

It decides nothing about code. Each strategy Mark and Josh agree on later gets its own BACKLOG item and plan.

**Why now.** (1) Mark has accepted an invitation to present to the NPRC Genetics, Genomics, and New Model
Development Working Group in early 2027 (2027-01-15 offered, not yet confirmed). He has offered to connect to
SNPRC's LabKey EHR beforehand for the live demonstration (`docs/planning/nprc-outreach-announcement-plan.md`, send
log). (2) In September 2026 LabKey reworked the EHR's kinship calculation (section 2.2), work that overlaps
nprcgenekeepr's. (3) The June note's deferred items need a live or test LabKey server, and LabKey may be able to
help with one.

---

## 2. What exists today

### 2.1 nprcgenekeepr (checked at `360ff8040`)

| What | Where |
|---|---|
| One read from LabKey: `labkey.selectRows()` on `study.demographics`, seven columns, the whole table (no filter, no row limit) | `R/getDemographics.R:45` |
| Default site: ONPRC's `https://primeuat.ohsu.edu`, folder `/ONPRC/EHR`, columns `Id`, `gender`, `birth`, `death`, `lastDayAtCenter`, `Id/parents/dam`, `Id/parents/sire`. A site configuration file overrides these | `R/defaultSiteParams.R:27-31` |
| Sign-in: an API key from the variable `NPRCGENEKEEPR_LABKEY_APIKEY` or from the configuration file; otherwise a `.netrc`/`_netrc` file; otherwise an error naming all three | `R/setLabKeyDefaults.R:45-56` |
| The focal animals' relatives are found in R after the whole table is read | `R/getLkDirectRelatives.R:35`, `R/getPedigreeSource.R:103` |
| The app: a focal-animal upload builds its pedigree from LabKey, or from a pedigree file if one is also given | `R/modInput.R:404-407` |
| `Rlabkey (>= 3.2.0)` | `DESCRIPTION:58` |
| Tests use mocks only. The one live-call test skips when no server or credential is reachable | `tests/testthat/test_getDemographics.R:4-21` |
| Not done: nothing is written to LabKey, nothing is filtered on the server, and none of the EHR's kinship, inbreeding or parentage tables is read (a grep of `R/` for `insertRows`, `updateRows`, `executeSql`, `makeFilter` and `ehr.kinship` finds nothing) | `R/` |

What nprcgenekeepr computes that the EHR's own job (section 2.2) does not, all exported: `reportGV()` (mean kinship,
z-scores, genome uniqueness by gene drop, value and rank), `groupAddAssign()` (breeding groups), `qcStudbook()`
(studbook checks), `calcFE()` and `calcFG()` (founder equivalents and founder genome equivalents) and
`backfillColonySnapshots()` (past colony snapshots).

### 2.2 LabKey (public sources, read 2026-12-14)

- **Rlabkey** is at 3.5.1 on CRAN (published 2026-11-13), maintained at LabKey by Cory Nathe. Since the June note's
  3.4.6 there have been two releases: 3.5.0 (audit comments on storage calls, bigint values) and 3.5.1 (a URL fix,
  clearer debug output). The last note in its NEWS about a minimum server is 3.4.1's "requires LabKey Server v24.12
  or later". nprcgenekeepr requires 3.2.0 or later (server 24.1 or later), but a fresh install gets 3.5.1.
- **The EHR's "genetic calculations" job.** The base EHR module runs two R scripts on a schedule:
  `populateInbreeding.r`, which uses the CRAN package `pedigree`, and `populateKinship.r`. Their output fills
  `ehr.kinship` and `study.inbreeding` (`ehr/src/org/labkey/ehr/pipeline/GeneticCalculationsRTask.java:107-108`). Its
  settings panel covers the schedule, on/off, kinship validation and the folder. The list of scripts is fixed in that
  code.
- **LabKey's kinship rework.** Pull request #1198, merged 2026-09-21, computes kinship one family at a time and
  removes kinship2 from the calculation. Its description reports five production pedigrees of 2,773 to 62,757
  animals and peak memory 2.5 to 3.8 times lower. The largest colony could not finish on a 48 GB machine before and
  now takes 16 s at 11 GB. The reasons it gives: the job's memory counts against the web server's own budget, and
  different kinship2 builds gave coefficients that differed in the last digits (Issue 47002). A follow-up, #1212
  (also 2026-09-21), made minor changes to the same script.
- **The EHR's pedigree drawings.** `Pedigree.r` draws with kinship2. `PedigreeUp.r` and `PedigreeDown.r` draw with
  the CRAN package `visPedigree`. They read a `study.Pedigree` query, and for descendants they ask the server for one
  animal's offspring (`study.demographicsOffspring`, filtered by its id) (all in
  `ehr/resources/reports/schemas/study/Pedigree/`). The base module does not define `study.Pedigree`, so LabKey's own
  reports rely on a query each center writes for itself.
- **ONPRC's genetic value table.** `study.GeneticValueRanking` reads a list, `lists.GeneticValue`, with the columns
  `meanKinship`, `zscore`, `genomeUniqueness`, `totalOffspring`, `livingOffspring`, `assignments`, `condition`,
  `value` and `rank` (`onprc_ehr/resources/queries/study/GeneticValueRanking.sql`, in the repository since 2020). The
  module source does not say how the list is filled. *Inference, not checked:* by uploading a genetic value report
  like nprcgenekeepr's, which has the same quantities under other names (`indivMeanKin`, `zScores`, `gu`).
- **Pedigree queries differ by center** (June note §4.3). SNPRC and NIRC ship `study.Pedigree` with numeric sex and
  status codes, ONPRC has `study.pedigree`, and the base module has `study.demographicsParents`. How parents are
  chosen also differs: ONPRC's parents query puts genetic parentage first, SNPRC's also uses genetic calls, and NIRC's
  uses the observed parents only (June note §4.2-4.3). The 2026 file
  `EHR_App/resources/queries/study/Pedigree.sql` belongs to a module whose README says it is "intended only as a
  demo and test module ... should not be used in a production environment", so it is not a shared standard.
- **Josh Eckels's own area.** His GitHub account (`labkey-jeckels`, "Josh Eckels", LabKey) commits to the EHR
  modules. Recent work covers the demographics providers and their cache, #1209 (2026-09-17) and #1225 (2026-10-15).
  His latest commit there is #1233 (2026-11-04).
- **Test servers.** LabKey publishes a Community Edition Docker quick start (`LabKey/ce-docker`, updated
  2026-11-18). Nothing read says whether the EHR modules can run in it.

---

## 3. Candidate strategies

| # | Strategy | LabKey would | nprcgenekeepr would | Cost (a guess) | Main risk |
|---|---|---|---|---|---|
| S1 | One pedigree query, the same at every center | add one query to the base EHR module | read it by default | LabKey S; here S-M | older servers lack it for years |
| S2 | Genetic value in the EHR's nightly genetic calculations job | add a third script and an output table | supply a job-ready function | LabKey M; here M-L | memory at large colonies (needs S3) |
| S3 | nprcgenekeepr reads the EHR's kinship | nothing new, or guidance | read `ehr.kinship` instead of computing | LabKey S; here M | its numbers may differ from ours |
| S4 | Fetch only the focal animals' families | a query that takes a list of ids | use it instead of the whole table | M each | value unmeasured |
| S5 | Version and sign-in guidance | answer two questions | change the version floor and docs | S | none (questions only) |
| S6 | A test EHR server with made-up colony data | say how, or offer an image | an opt-in test against it | unknown | building the EHR modules |
| S7 | Results written back into the EHR | recommend a list design | an export to a LabKey list | M | permissions on a regulated system |

Strategies can be combined unless noted. S2 at large colonies depends on S3, and S2 and S7 are two ways to get the
same genetic value report into the EHR.

### S1. One pedigree query, the same at every center

**What.** A query in the base EHR module that returns, for each animal: id, sire, dam, sex as text (M, F or U),
birth, exit (death or last day at the center), species, and the parentage type (genetic or observed). The names and
codes would be the same at every center. nprcgenekeepr would read it by default, so a center's site configuration
would need only the server address and folder.

**Why.** Today every center differs. How parents are chosen, sex codes and where `lastDayAtCenter` comes from all
vary (section 2.2). nprcgenekeepr's default reads parents through a lookup (`Id/parents/dam`), while its shipped
example configuration uses SNPRC's direct `dam`/`sire` columns (`inst/extdata/examples/example_nprcgenekeepr_config:87`).
LabKey's own pedigree drawings have the same need: they read a `study.Pedigree` query that each center defines for
itself (section 2.2).

**Who does what.** LabKey: one query with its metadata in `ehrModules`. Mark could offer to write it as a pull
request, if LabKey takes them (Q1). nprcgenekeepr: a new default in `defaultSiteParams()` and the configuration
reader, falling back to today's columns on servers without the query. Centers: nothing beyond their usual LabKey
upgrade.

**Risks.** Centers on older LabKey releases will not have it for some time, so the fallback stays. A center may
override the query. Genetic-versus-observed parentage is a center's own policy, so the query should report the type
rather than choose it.

### S2. Genetic value in the EHR's nightly genetic calculations job

**What.** An optional third step in the job of section 2.2. It would run nprcgenekeepr's genetic value analysis
(mean kinship, z-scores, genome uniqueness, value and rank) on each species' living colony and store the result in a
table every center gets, like ONPRC's `GeneticValue` list.

**Who does what.** LabKey: a third script in `GeneticCalculationsRTask`, an output table, a setting to turn it on,
and nprcgenekeepr installed in the server's R. nprcgenekeepr: a function the job can call (pedigree file in, report
file out), settings for the gene-drop iterations and random seed, and memory kept within the job's limits.

**Why.** Every EHR center would get genetic value numbers without running the app. If ONPRC's list is filled by hand
(Q4), it would fill itself.

**Risks.**
- **Memory.** `reportGV()` computes dense kinship for the whole pedigree it is given (`R/reportGV.R:240-244`). That
  is n² × 8 bytes: 7.2 GB at 30,000 animals and 31.5 GB at 62,757 (arithmetic), against the 11 GB that #1198
  reached for the largest colony. So this step needs a pedigree trimmed to the living colony's ancestors, kinship
  computed one family at a time, or the kinship the job already computes (S3). nprcgenekeepr's time and memory at
  that size are unmeasured. Measuring them is the first piece of work if Josh is interested.
- Gene drop is random, so the nightly values move unless the seed and iteration count are fixed.
- Breeding-group formation stays in the app, because it needs a manager's choices.

### S3. nprcgenekeepr reads the EHR's kinship

**What.** nprcgenekeepr reads the kinship it needs from `ehr.kinship`, which the job fills each night, instead of
computing it.

**Who does what.** LabKey: nothing new if the table is filled and readable, plus perhaps advice on reading only some
animals' rows. nprcgenekeepr: a kinship source option behind the tabs' kinship requests (`kinshipFor()`,
`R/kinshipForAnimals.R`), and a comparison of the server's values with its own on the same pedigree.

**Why.** The EHR and nprcgenekeepr would show one set of kinship numbers, and large colonies become feasible.

**Risks.**
- The job can drop small coefficients (`minCoefficient`). Its own comment warns this "silently lowers colony-wide
  kinship averages" (`ehr/resources/pipeline/kinship/populateKinship.r`).
- The values reflect last night's pedigree.
- nprcgenekeepr may treat unknown parents and twins differently from the job. This is unmeasured: compare on one
  pedigree first.
- Each center must have turned the job on (Q3).

### S4. Fetch only the focal animals' families

**What.** Instead of reading the whole demographics table and finding relatives in R, ask the server for the focal
animals' families.

**Who does what.** LabKey: a query that takes a list of ids, or advice. The EHR's descendant drawing already asks
the server for one animal's offspring (`study.demographicsOffspring` filtered by id, `PedigreeDown.r`).
nprcgenekeepr: change `getPedigreeSource()`. The June note warns that a simple id filter does not return the
connected family that the R walk builds.

**Value.** Uncertain. Seven columns for 62,757 animals is a modest download, and nobody has timed a pull on a real
server. Claude's view: hold this until a pull has been timed.

### S5. Version and sign-in guidance (questions only)

Questions Q5 and Q6. Which LabKey versions do the primate centers run, and so which Rlabkey version should
nprcgenekeepr require? For an EHR holding protected health data, does LabKey recommend a personal API key in a
`.netrc` file for scripts, or session keys? Are API keys usually turned on at the centers? Nothing changes here until
these are answered. Then the work is small: the `DESCRIPTION` floor and the sign-in documentation.

### S6. A test EHR server with made-up colony data

**What.** A LabKey server running the EHR modules with made-up colony data, which nprcgenekeepr's tests and
demonstrations can use without touching any center's protected records.

**Who does what.** LabKey: say whether the Community Edition Docker image can run the EHR modules, or whether LabKey
has a test image or demo data. nprcgenekeepr: supply made-up pedigrees (its example pedigrees) and add an opt-in test
against the server.

**Why.** It would unblock the deferred LabKey items (BACKLOG "Act on the LabKey integration research
recommendations") without waiting on a center, and would give repeatable demonstrations.

**Risks.** Building the EHR modules may need LabKey's own build tools. The made-up data must exercise the same
lookups the real EHR uses.

### S7. Results written back into the EHR

**What.** nprcgenekeepr writes its results (the genetic value report, chosen breeding groups) into a LabKey list or
dataset, so colony managers see them in the EHR.

**Who does what.** LabKey: a recommended list design. Rlabkey already writes rows and has carried an audit comment
on writes since 3.1.0. nprcgenekeepr: an export function and an app button.

**Risks.** Writing to a regulated record system needs permissions, an audit trail and each center's agreement. It
also overlaps S2, since the server could compute the report instead. Claude's view: raise this only as a question
(Q4).

### Not proposed

- **Replacing Rlabkey with a hand-written web client.** The June note (§5, approach G) rejected it, and nothing has
  changed.
- **Hosting the Shiny app inside LabKey.** LabKey has an RStudio Docker repository (`LabKey/docker-rstudio`), but
  none of the sources read mentions hosting Shiny apps. Leave this for Josh to raise.

---

## 4. Claude's recommendation for the letter

A short letter, about one page: who Mark is and what nprcgenekeepr does; the coming Working Group talk; two concrete
ideas; two practical questions; and a request for a call.

1. **Propose S1** (one pedigree query). It is small for LabKey and useful to any outside tool, and Mark can offer to
   write it.
2. **Propose S2 together with S3** as one idea: genetic value alongside the kinship LabKey reworked in September.
   State the memory limit plainly and offer to measure first.
3. **Ask S5 and S6** as questions.
4. **Leave S4 and S7 out of the letter** and keep them for the call.

Why: S1, S2 and S3 meet LabKey's own recent work (#1198, and Josh's demographics work) and give every EHR center
something. S5 and S6 unblock the deferred items. S4's value is unmeasured, and S7 needs each center's agreement.

---

## 5. Questions for Josh

| # | Strategy | Question |
|---|---|---|
| Q1 | S1 | Would LabKey take a shared pedigree query into the base EHR module, and would it accept a pull request from Mark for it? |
| Q2 | S2 | Is the genetic calculations job the right place for a genetic value step, and would LabKey consider a third script there? |
| Q3 | S3 | Do the primate centers run that job, can an analyst's account read `ehr.kinship`, and is `minCoefficient` set? |
| Q4 | S2, S7 | How is ONPRC's `GeneticValue` list filled today? |
| Q5 | S5 | Which LabKey versions do the centers run, and which Rlabkey version should nprcgenekeepr require? |
| Q6 | S5 | What sign-in does LabKey recommend for scripts reading an EHR server? |
| Q7 | S6 | Is there a way to run the EHR modules on a test server with made-up data? |
| Q8 | all | What would LabKey change or add on its side? (The first step suggested in the BACKLOG item.) |

---

## 6. Mark's picks

S1197, 2026-12-14. Asked "Which ideas should the letter to Josh Eckels (LabKey) propose?" (several could be picked),
Mark picked the three Claude recommended:

1. **"One shared pedigree query"**: S1. Question Q1.
2. **"Genetic value in the nightly job"**: S2, using the kinship the job already computes (S3). It states the memory
   limit plainly and offers to measure first. Questions Q2-Q4.
3. **"Questions: versions, sign-in, test server"**: S5 and S6, asked as questions. Questions Q5-Q7.

Not picked, so they stay out of the letter and are kept for a call: S4 (fetch only the focal animals' families) and
S7 (results written back into the EHR). Q8, the open question about what LabKey would change on its side, was not
part of the question. It is the BACKLOG item's own suggested first step, so Claude will draft it as the letter's
closing question, and Mark can drop it.

---

## 7. Next sessions

### 7.1 The letter (S1198, DONE: sent, section 8)

- **Input:** section 6, and this plan re-read at the start.
- **Steps:** Claude drafts the letter as plain paragraphs in the chat (no quote bars or inline markers; changes are
  listed after the draft). Mark edits, then sends it himself from his own email. Claude never sends it.
- **Record:** the date sent and the strategies proposed go in section 8. No email addresses go in this file, because
  the repository is public; Mark has Josh's work address. The BACKLOG item becomes BLOCKED on Josh's reply.
- **DONE when:** Mark says the letter is sent, or that the draft is final and he will send it.
- **Surface:** Mark's email. Claude cannot see the send, so the record rests on Mark's word.
- **Session boundary:** close out after the letter. Do not start any strategy's work.

### 7.2 After Josh replies

Each strategy Mark and Josh agree on gets its own BACKLOG item and its own planning session. Strict TDD applies to
any code. If S6 yields a test server, the delayed "Act on the LabKey integration research recommendations" item may
come back, which is Mark's call.

---

## 8. Send log

| Date | What | To | Notes |
|---|---|---|---|
| 2026-12-15 | Letter (Claude's S1198 draft, edited by Mark), from Mark's own email | Josh Eckels, LabKey | Reported sent to Claude at 00:14 CST on 2026-12-15: Claude's second draft with Mark's two changes (an opening line recalling his earlier work with Josh at SNPRC, and the closing line). Asks whether Josh sees an opportunity for closer integration; mentions the Working Group's invitation (no date) and the offer to connect to SNPRC's LabKey EHR beforehand, and #1198. Describes today's LabKey use (one whole-table `selectRows()`, API key or `.netrc`, nothing written back). Three ideas, "you may have others": (1) S1, offering a pull request; (2) S2 with S3, asking how ONPRC's `GeneticValue` list is filled, the 31.5 GB stated as arithmetic, unmeasured, with an offer to measure first; (3) added by Mark: pedkindraw, a clean-room alternative to kinship2 under the MIT license, submitted to CRAN, same kinship values as kinship2 in about the same time with about two-thirds of the memory at 30,000 animals (`docs/research/pedigree-package-comparison-2026-11.md` finding 11, `docs/research/cleanroom-vs-3.0.0-comparison-2026-11.md` section 1), noting #1198 already took kinship2 out of the kinship job and offering pedkindraw's drawings for the EHR's `Pedigree.r` report, which still loads kinship2 (read on `develop` 2026-12-15). Questions Q5-Q7 and Q8; closes "contact me at your convenience" (no call proposed). S4 and S7 not mentioned. | none yet |

---

## 9. Facts checked, and what was not

| Claim | Source (read 2026-12-14) |
|---|---|
| Rlabkey 3.5.1, published 2026-11-13, maintained by Cory Nathe; imports Rcpp and bit64 | CRAN page `web/packages/Rlabkey` |
| Changes in 3.5.0 and 3.5.1; 3.4.1 requires server 24.12; 3.2.0 requires 24.1 | `NEWS` in `Rlabkey_3.5.1.tar.gz` (read as text) |
| The job runs `populateInbreeding.r` and `populateKinship.r` only | `GeneticCalculationsRTask.java:107-108` (`LabKey/ehrModules`) |
| `populateInbreeding.r` loads `pedigree`; `Pedigree.r` loads kinship2; `PedigreeUp.r` and `PedigreeDown.r` load `visPedigree` and read `study.Pedigree` (and `study.demographicsOffspring` with an id filter) | each script's `library()` and `queryName` lines |
| The base module defines no `study.Pedigree` query; only the demo module `EHR_App` has one | the `develop` tree of `LabKey/ehrModules` (1,933 paths) |
| #1198: per-family kinship, kinship2 removed, 2,773-62,757 animals, 2.5-3.8 times less memory, 16 s at 11 GB | the pull request's description; merged 2026-09-21 |
| `minCoefficient` warning | `populateKinship.r` comments |
| ONPRC's `GeneticValueRanking` reads `lists.GeneticValue` (nine columns) | `onprc_ehr/resources/queries/study/GeneticValueRanking.sql` |
| `EHR_App` is a demo and test module | `EHR_App/README.md` |
| Josh Eckels's account and recent EHR commits | GitHub user `labkey-jeckels` (name "Josh Eckels", company LabKey); commits #1209, #1225, #1233 |
| How parents are chosen at ONPRC, SNPRC and NIRC | June note §4.2-4.3 (not re-read on GitHub in S1197) |
| nprcgenekeepr's example configuration uses direct `dam`/`sire` | `inst/extdata/examples/example_nprcgenekeepr_config:87` |
| `ehrModules` merges pull requests from an account naming no company (24 merged, e.g. #1212) | GitHub search of merged pull requests by `bbimber` |
| Community Edition Docker quick start | `LabKey/ce-docker` |
| nprcgenekeepr's LabKey path, sign-in, floor, tests and what it does not do | the files and lines in section 2.1, at `360ff8040` |
| `reportGV()` computes dense kinship for its whole pedigree | `R/reportGV.R:240-244`; sizes are n² × 8 bytes |

**Not checked:** any center's LabKey version or settings; whether the centers run the genetic calculations job; how
ONPRC's list is filled; nprcgenekeepr's time and memory at 62,757 animals; whether nprcgenekeepr's kinship matches
`ehr.kinship` on the same pedigree; whether the EHR modules run in the Community Edition image; whether LabKey takes
pull requests from outside contributors in general; anything about hosting Shiny apps in LabKey.
