# NPRC Outreach & Announcement Plan — nprcgenekeepr 3.0.0

> **Status banner (S1199, 2026-12-16).** The Working Group's chair, Eric Vallender (Texas Biomed), invited Mark to
> present an update on the package, and Mark accepted on 2026-12-14: he offered the group's meeting of Friday
> 2027-01-15 at 2:00 Central, talks of about 15, 30 or 45 minutes, and to work with SNPRC beforehand to connect to its
> LabKey EHR for the live demonstration. Eric answered (shown to Claude in S1199): the group discusses scheduling
> Mark at its next meeting, tentatively for **Friday 2027-02-19**; he named no length or format; and he offered to put
> Mark in touch with Texas Biomed's LabKey staff to see what integration is doable (send log, §7). S1199 prepared
> the talk as one slide deck with speaker notes for all three lengths (Appendix C), a private page for Mark, not in this
> repository; Mark fills in the date and his email address on it. The Appendix A announcement was never sent; the talk replaces it as the first Working Group contact.
> Earlier: Mark sent A2 to Texas Biomed on 2026-11-12; CRAN published **3.0.0 on 2026-11-01**,
> its `NEWS.md` the one at tag `v3.0.0`, and S1160 checked the drafts against it (every link returned 200 on 2026-11-12).
> **Before any further send:** (1) re-check the contact list, which is still "as of 2026-07-28" (owner's rulings S1112
> and S1160: re-check at send time, section 8 item 2) and confirm Jon Hennebold's address (section 6); (2) fill the
> greeting and signature lines in Appendix A2.

**Status:** DRAFT — CRAN published 3.0.0 on 2026-11-01 (Phase 0 DONE); contact roster from S413,
re-check owed at send time; text checked against 3.0.0 (S1160); Mark sent one colony-manager email
(A2) on 2026-11-12, and on 2026-12-14 accepted the Working Group chair's invitation to present (send
log, §7); the chair proposed 2027-02-19, tentatively, and named no length, so S1199 prepared all three (Appendix C)
**Owner:** R. Mark Sharp, Ph.D. (package maintainer)
**Sessions:** S413 (2026-07-28, the plan and roster); S1112 (2026-10-31, the text for 3.0.0);
S1160 (2026-11-12, the CRAN date, the check against 3.0.0, the package-use question); S1192
(2026-12-03, the Working Group's 2015 recommendations and an offer of help with direct
LabKey EHR imports, both drafts); S1196 (2026-12-14, the chair found through Dr. Ross, and
Mark's reply accepting his invitation to present); S1199 (2026-12-16, the chair's answer and
the talk's slides)
**Deliverable type:** Planning session per `SESSION_RUNNER.md` §Planning Sessions — this
document is the deliverable; sending any correspondence is a separate, owner-executed
action outside this session (see §8, item 5).

---

## 1. Purpose

Announce, advertise, and correspond about **nprcgenekeepr 3.0.0** — free, open-source
genetic tools for primate colony management — to the national primate research center
(NPRC) network, and specifically to the **Nonhuman Primate Genetics and Genomics
Working Group** (the Consortium-level forum for NPRC faculty/staff doing genetic
analysis of nonhuman primates; see
<https://www.nprcresearch.org/research/page/Nonhuman_Primate_Genetics_and_Genomics_Working_Group>).

This plan covers: who to contact, what to say to each audience, which channels are
realistically available, a contact roster with sourcing, a generic timeline (no known
target event as of this writing), and ready-to-edit draft materials.

No send is recorded in this repository, so 3.0.0 is likely to be this audience's first
announcement from the package. The drafts therefore introduce the package as a whole and
then say what 3.0.0 adds, rather than only listing changes since 2.0.0.

## 2. Why now

- **CRAN's publication of 3.0.0 on 2026-11-01 is the news hook.** The release adds marker-based analysis, MHC haplotype reporting,
  interactive pedigree diagrams, cross-center identity matching, ancestry rules,
  de-identified export and longitudinal monitoring (`NEWS.Rmd`).
- **Companion public documentation is live.** The documentation audit finished in S1027
  (`methodology/archive/CHANGELOG-through-2026-10-22.md`), and these are the "read deeper"
  links in the drafts:
  - *Colony Manager's Guide* — the practical how-to-use walkthrough
    (<https://rmsharp.github.io/nprcgenekeepr/articles/colony-manager-guide.html>)
  - *Release notes* — what changed in 3.0.0, by app tab
    (<https://rmsharp.github.io/nprcgenekeepr/news/index.html#nprcgenekeepr-300-20261030>)
  - *kinship2 comparison* — checks by code that the Diagram shows the same individuals
    and relationships as kinship2
    (<https://rmsharp.github.io/nprcgenekeepr/articles/kinship2-fidelity-validation.html>)
- **The tool already has NPRC pedigree**, literally: version 1.0 was built at ONPRC with
  support in part from NIH grants P51 RR13986 (Southwest NPRC) and P51 OD011092 (Oregon
  NPRC), and it operationalizes a peer-reviewed method already known to this exact
  audience — Vinson, A; Raboin, MJ, *"A Practical Approach for Designing Breeding
  Groups to Maximize Genetic Diversity in a Large Colony of Captive Rhesus Macaques
  (Macaca mulatta),"* *JAALAS*, 2015. This is a stronger opening than a generic
  software pitch: the
  Working Group is not being asked to trust a new vendor, only to look at a free,
  citable implementation of a method some of them may already cite.

## 3. Audiences (three tiers)

### Tier 1 — NPRC Genetics and Genomics Working Group (primary target)

The natural home audience: geneticists and genomics staff across the 7 centers doing
the kind of colony-genetics work this package automates (studbook QC, kinship/genome-
uniqueness ranking, breeding-group design).

- **Leadership status (unresolved by the S413 research; resolved S1196, at the end of this item):** Jeffrey Rogers
  (Associate Professor, Molecular and Human Genetics, Baylor College of Medicine; Core
  Scientist, Wisconsin NPRC; `jr13@bcm.edu`) chaired this group and was still affiliated
  with it as of 2025 (owner confirmation). A dedicated background research pass
  (Session S413: 8 web searches/fetches targeting this question specifically) could
  **not** confirm he is still chair in 2026 and could **not** find a named successor —
  the Working Group's own page (nprcresearch.org) names **no chair or leadership at
  all**, current or historical; the only leadership-adjacent evidence found is a 2017
  article thanking three individuals (Ferguson, Norgren, Rogers) with no titles
  attached, nine years stale. **Do not cite anyone as "current chair" in outreach.**
  Recommended first move: email the Working Group's own published contact,
  `support@nhprc.org`, and ask directly who currently chairs it, rather than addressing
  a named individual who may no longer hold the role (see §8 item 1). **Superseded
  S1192 (2026-12-03):** Mark now considers all of Rogers's contact information stale and
  will ask Corinna (Cory) Ross, Director of SNPRC, who the best person to contact is.
  **Resolved S1196 (2026-12-14):** Dr. Ross did not know who leads the group and added Eric
  Vallender (Texas Biomed), who takes part in it, to her reply. Eric wrote that he chairs the
  group, now named the **Genetics, Genomics, and New Model Development Working Group**;
  Rogers stepped down as chair a couple of years ago and is still heavily involved, and his
  address is the `jr13@bcm.edu` above. The group meets on the third Friday of each month at
  2:00 Central.
- **General fallback contact:** `support@nhprc.org` (published on the Working Group's
  own page).
- **Named individual contact identified:** **Dr. Martha Lyke**, Staff Scientist, Cole
  Lab, Texas Biomedical Research Institute (host of Southwest NPRC), `mlyke@txbiomed.org`
  — corresponding author on a 2026 study of genetic structure in the SNPRC rhesus
  colony (<https://pubmed.ncbi.nlm.nih.gov/42316366/>), i.e. demonstrably doing current,
  directly relevant genetics work on an NPRC colony. A strong first substantive contact
  independent of the chair question.

### Tier 2 — Each center's director / research-coordination contact

The formal front door at each of the 7 centers — useful both as a courtesy
(leadership awareness) and as a route to the right internal person if a center has no
individual already identified in Tier 1 or Tier 3. See the roster in §6.

### Tier 3 — Colony managers and head veterinarians per center

The actual day-to-day users: the package's QC, Potential-Parents matching, and
breeding-group functions are operational tooling for whoever manages breeding records
and animal health at each colony — a distinct audience from the Working Group's
research-genetics focus, and arguably the audience with the most immediate practical
use for the tool.

- **Status:** background research complete (Session S413) — a named head-veterinarian
  (or the closest equivalent regulatory role, e.g. "Attending Veterinarian") was found
  for all 7 centers. A named colony-manager was confirmed with reasonable confidence at
  4 of 7 (California, Emory, Oregon, Wisconsin); at the remaining 3 (Southwest, Tulane,
  Washington) the role is described on the center's own site but **no current
  incumbent is publicly named anywhere** — reported as "not found," not guessed. See
  the full per-center detail in §6.

## 4. Key messages (tailored per audience)

**For the Working Group / geneticists (Tier 1):**
- Free, open-source (MIT license), R-native implementation of the Vinson & Raboin
  (2015) *JAALAS* breeding-group-design method — CRAN-published, not a one-off script.
- Genetic Value Analysis ranks animals by mean kinship (inter-relatedness) and genome
  uniqueness (rare-allele presence).
- Species-aware gestation length and minimum breeding ages now cover **14 common
  colony NHP species** (previously only rhesus macaque) — directly extends the tool's
  relevance beyond rhesus-only colonies.
- Both a Shiny GUI and a fully exposed R API — usable interactively by non-programmers
  or scripted into an existing analysis pipeline.
- Optional LabKey EHR integration for centers already on LabKey.
- **New in 3.0.0:** marker genetics (DNA-based against pedigree-based relatedness,
  parentage exclusion, candidate-parent ranking, heterozygosity, linkage and LD blocks,
  between-center diversity, genomic ROH), MHC haplotype reporting, and cross-center
  identity matching for merging two centers' records.

**For colony managers / veterinarians (Tier 3):**
- Automated studbook QC catches parent-record errors, sex-validation problems
  (no male dams / female sires), duplicates, bad dates, and under-age parents before
  they propagate into breeding decisions.
- The **Potential Parents** tab surfaces candidate sires/dams for animals with an
  unknown parent, screened by estimated conception date and species-specific
  gestation window — directly supports closing pedigree gaps.
- Age-sex pyramid plots give an at-a-glance demographic view of the living colony.
- Breeding-group formation respects sex-ratio and harem constraints while maximizing
  genetic diversity — a direct decision-support tool for breeding-plan meetings.
- **New in 3.0.0:** an interactive pedigree diagram; a Genetic-Health Trends tab showing
  from dated colony snapshots whether genetic health is improving or eroding, which can
  also rebuild a yearly history from the studbook's birth and exit dates; and optional
  ancestry rules that block or flag mixing of ancestry groups in breeding groups.

**For center directors / leadership (Tier 2):**
- A free, no-license-cost tool built by and for the NPRC network (NIH P51-funded
  origin at ONPRC/SNPRC), CRAN-published, documented, and actively maintained —
  reduces duplicated in-house tool-building effort across centers.
- **New in 3.0.0:** de-identified export (a de-identified pedigree, a record of changes,
  and a private re-identification key) and cross-center identity matching, both of which
  support sharing data between centers.

## 5. Channels & tactics

1. **Direct correspondence to the Working Group** (Tier 1) — an email introducing the
   release, linking CRAN, GitHub, the Colony Manager's Guide and the release notes, and offering to present
   or demo the tool at an upcoming Working Group call. See Appendix A.
2. **Direct correspondence to each center's Tier 2/3 contacts** — a practitioner-focused
   variant of the same email (Appendix A2), sent once named Tier 3 contacts are
   confirmed (or to the Tier 2 director/coordination address as a fallback).
3. **Offer a live demo / short presentation** — the single highest-leverage tactic once
   a Working Group meeting slot can be arranged. Appendix C is written to support this
   directly.
4. **No centralized consortium "resource listing" or newsletter with a submission
   process was found.** The NPRC Genetics & Genomics public page
   (<https://nprc.org/areas/genetics-genomics/>) describes research highlights, not a
   community tool directory, and no submission mechanism is documented anywhere on the
   consortium site. Broader "advertising" beyond direct correspondence is therefore
   limited for now — direct correspondence is the primary available channel, not one
   option among many.
5. **Optional, out of this plan's built scope:** R-community channels (an R-bloggers
   post, rOpenSci, useR!-adjacent lists) could extend visibility to NHP-genetics-adjacent
   R users outside the NPRC consortium itself. Flagged as a possible future add-on, not
   drafted here, since the specific ask was the Working Group and the NPRC network.

## 6. Contact roster (as of 2026-07-28 — updated after background research, Session S413)

**Sourcing:** Director and research-coordination-unit contacts come from the NPRC
Consortium's own published contact page
(<https://www.nprcresearch.org/Research/Page/Contact_the_National_Primate_Research_Centers>).
Colony-manager and head-veterinarian contacts come from a dedicated background research
pass (8 parallel agents, one per center + one on Working Group leadership; 266 web
fetches/searches total) that fetched each center's own official site directly wherever
possible and explicitly refused to fabricate a name where none was publicly confirmable.
Contacts marked "owner-sourced" were supplied directly by the package owner during this
session, independent of either research pass.

**Important, confirmed this session: 4 of the 7 centers have recently dropped "Primate"
from their name** (Emory, Washington, and Tulane confirmed via each center's own site;
California's site-level rebrand to "National Biomedical Research Institute" postdates
January 2026 and has not yet propagated to federal/consortium records, which still say
"California National Primate Research Center"). Southwest, Oregon, and Wisconsin remain
unchanged. **Use each center's own currently-preferred name** in correspondence (given
below), but expect federal/consortium-level references to lag behind — see §8 item 2.

### Working Group leadership (Tier 1)

**Resolved S1196 (2026-12-14) — see §3:** Eric Vallender, Texas Biomedical Research Institute,
chairs the group, now the Genetics, Genomics, and New Model Development Working Group; Jeffrey
Rogers stepped down as chair a couple of years ago, and Eric gave `jr13@bcm.edu` as his address.
Earlier record: **Unresolved after dedicated research — see §3.** Jeffrey Rogers (`jr13@bcm.edu`) was
the last confirmed chair (2025); no 2026 source confirms or denies this. **Recommended
action: email `support@nhprc.org` and ask, rather than assume.** **S1192 (2026-12-03), Mark:**
all of Rogers's contact information is stale; Mark will ask Corinna (Cory) Ross, Director of
SNPRC (Southwest roster below), who the best person to contact is.

### California National Primate Research Center

- **Current official name:** site itself now says "National Biomedical Research
  Institute (NBRI)"; federal (NIH ORIP) and consortium records still say "California
  National Primate Research Center (CNPRC)" — the rebrand is very recent (site
  content only, not yet propagated). Use "CNPRC" for now; consider double-checking
  before sending.
- **Director:** Karen L. Bales, Ph.D. — appointed effective 2026-01-01.
- **Colony manager (closest equivalent, moderate confidence):** Diane E. Stockinger,
  DVM, DACLAM — `dstockinger@ucdavis.edu`. Title characterization relies on secondary
  sources (not a directly verified official staff page); the prior exact-title holder
  (Jennifer Short) retired ~2020 and should not be used.
- **Head veterinarian (closest equivalent):** Jeffrey A. Roberts, DVM, DACLAM —
  Associate Director, Primate Services; `jaroberts@ucdavis.edu`, 530-752-6490 (email/
  phone sourced from a 2016 article — likely still valid for a long-tenured faculty
  member, but not independently re-confirmed this year).
- **Also relevant:** Lisa A. Miller, Ph.D. (Associate Director, Research Services) —
  the clearest current leadership-tier equivalent if a more senior contact than an
  operations-level one is preferred. General contact: `cnprc-info@ucdavis.edu`.
- **Access note:** the center's own website blocked automated fetching (Cloudflare
  403) for every method tried; the above was reconstructed from independent secondary
  sources (NIH ORIP's directory, UC Davis News, UC Davis Profiles), not read directly
  off the center's own pages. Recommend a human open
  <https://nbri.ucdavis.edu/contact-us> directly to get a first-party org chart before
  relying on this for anything time-sensitive.

### Emory National Biomedical Research Center

- **Current official name:** Emory National Biomedical Research Center (ENBRC) —
  renamed from Emory National Primate Research Center (itself renamed away from
  "Yerkes National Primate Research Center" in April 2022). Confirmed via the center's
  own site redirect (enprc.emory.edu → enbrc.emory.edu).
- **Director:** R. Paul Johnson, MD.
- **Colony manager:** Daniel Coppeto, PhD — Colony Director, Division of Animal
  Resources. **No individual email/phone published anywhere on the official site** —
  route through `enbrc-hr@emory.edu` or the general line if needed; do not guess an
  address.
- **Head veterinarian:** Joyce Cohen, VMD, DACLAM — Associate Director for Animal
  Resources and Attending Veterinarian; `joyce.cohen@emory.edu` (sourced from her
  official bio page).
- **Also relevant:** Fawn Connor-Stroud, DVM, DACLAM (Assistant Division Chief) and
  Jennifer Wood, VMD, DACLAM (Chief of Clinical Operations) — alternative veterinary
  contacts if Cohen is not the right fit. General contact: `enbrc@emory.edu`,
  404-727-7712.

### Oregon National Primate Research Center

- **Current official name:** unchanged — "Oregon National Primate Research Center
  (ONPRC)."
- **Director:** Rudolf P. "Skip" Bohm, Jr., DVM, DACLAM — `bohm@ohsu.edu`; former
  Chair, NIH Nonhuman Primate Breeding Colony Management Consortium (directly
  relevant background for this outreach).
- **Colony manager (closest equivalent):** Lauren Drew Martin, DVM, DACLAM —
  Associate Director, Animal Resources & Research Support; also Director, Time-Mated
  Breeding Program; `martilau@ohsu.edu`, 503-346-5141.
- **Head veterinarian:** Jeffrey J. Stanton, DVM, MA, DACLAM — Attending Veterinarian,
  OHSU West Campus; `stantoje@ohsu.edu`, 503-346-5283 (email independently confirmed
  inside an official OHSU-hosted 2025-2026 ONPRC Outreach Overview PDF, not just a
  search-engine snippet).
- **Genetics/Tier-1 contact:** Jon Hennebold, PhD — Associate Director for Research.
  **⚠ Email discrepancy:** owner-supplied as `hennebjo@ohsu.edu`; this session's
  research independently sourced `henneboj@ohsu.edu` from
  <https://www.ohsu.edu/onprc/contact-us> (same two letters, transposed). **Confirm the
  correct address directly before sending anything to him** — do not assume either
  spelling.
- **Also relevant:** Lisa Kendig, Chief Operating Officer, `kendigl@ohsu.edu`.

### Southwest National Primate Research Center

- **Current official name:** unchanged — "Southwest National Primate Research Center
  (SNPRC)," hosted at Texas Biomedical Research Institute (a private institute, not a
  university).
- **Director:** Corinna Ross, PhD.
- **Colony manager:** **not found.** No individual holds an exact "Colony Manager"
  title on SNPRC's own Leadership Group page. Closest operational analogue: Journey
  Cole, Assistant Director of Operations (coordinates animal resources/study
  scheduling) — not a colony-management title per se, reported as a lead, not a match.
- **Head veterinarian:** Kathryn Shelton, DVM, PhD, DACLAM — Associate Director for
  Veterinary Resources & Institute Attending Veterinarian. No individual email/phone
  published anywhere; use the general line (210) 258-9400 or
  <https://snprc.org/contact-us/>.
- **Genetics/Tier-1 contact:** Dr. Martha Lyke, Staff Scientist, Cole Lab —
  `mlyke@txbiomed.org` (owner-sourced; see §3) — corresponding author on a 2026 SNPRC
  rhesus-colony genetic-structure study, independent of and complementary to the
  Tier-3 names above.
- **Computational research / LabKey contact:** Francisco Daniel Nicolalde — Director of
  Computational Research Services, Texas Biomedical Research Institute (owner-sourced,
  S1160). Mark sent him the A2 email on 2026-11-12, with an offer to help set up the
  authentication that lets nprcgenekeepr read directly from the center's LabKey EHR (send
  log, §7). No email address is recorded here.
- **General contact:** `SNPRCresearch@txbiomed.org`, (210) 258-9822.

### Tulane National Biomedical Research Center

- **Current official name:** Tulane National Biomedical Research Center (TNBRC) —
  renamed from Tulane National Primate Research Center effective 2025-10-09 (confirmed
  via a Tulane News press release and the tnprc.tulane.edu → tnbrc.tulane.edu
  redirect).
- **Director:** Jay Rappaport, PhD — Director and Chief Academic Officer.
- **Colony manager:** **not found.** TNBRC's own site describes a "breeding colony
  manager" role (part of the Breeding Colony Management Committee) but does not name
  the current incumbent anywhere checked (Leadership, Divisions, Animal Resources,
  Contact Us).
- **Head veterinarian:** Kasi Russell-Lodrigue, DVM, PhD, DACLAM — Associate Director
  and Chief Veterinary Medical Officer, Chair of the Division of Veterinary Medicine;
  `kerussel@tulane.edu`, (985) 871-6496 (sourced from her own official faculty page — a
  different, likely-stale phone number appeared in a third-party directory and was
  deliberately not used).
- **Genetics/Tier-1 contact:** Eric Vallender, PhD — Director, Genetics and Genome
  Banking Core (maintains the colony's DNA/pedigree archive); `evallender@tulane.edu`.
  Directly relevant to a genetics-focused pitch. **S1196 (2026-12-14): likely out of date.** Eric
  Vallender wrote from a Texas Biomed address as the Working Group's chair (§3); whether he
  still holds this Tulane role, and who does, was not checked. Re-check before any Tulane send.
- **Also relevant:** Pyone Pyone Aye, PhD — Director of Collaborative Research,
  `paye@tulane.edu` (matches the contact the consortium page itself listed).

### Washington National Biomedical Research Center

- **Current official name:** Washington National Biomedical Research Center (WaNBRC)
  — renamed from Washington National Primate Research Center; confirmed via the
  center's own "New Name, Same Mission" page and a Feb. 2026 student-newspaper
  article. (Do not confuse with Wisconsin's WNPRC, a different institution — an early
  search result nearly conflated the two.)
- **Director:** Deborah H. Fuller, PhD — permanent director as of 2024-11-01.
- **Colony manager:** **not found.** The official site describes a Colony Manager
  role within its staffing structure but never names the current incumbent on any
  page checked.
- **Head veterinarian (moderate confidence):** Christina L. Cruzen, DVM, DACLAM —
  listed as Interim Associate Director, Animal Resources per the NIH ORIP directory
  (206-616-6254); she separately holds the university-wide UW "Attending Veterinarian
  & Director" role. No public email found — do not guess one.
- **⚠ Discarded during research:** a web-search summary invented two fictitious
  veterinarian names ("Dr. Lane," "Dr. Barras") attributed to WaNPRC; the research
  agent found zero corroboration for either and explicitly did not report them. Flagged
  here so this fabrication doesn't resurface from a different search later.
- **General contact:** `nprcinfo@uw.edu`, (206) 543-0440 (matches what the owner found
  independently).

### Wisconsin National Primate Research Center

- **Current official name:** unchanged — "Wisconsin National Primate Research Center
  (WNPRC)."
- **Director:** Ricardo Carrion, Jr., PhD — began 2025-11-03, succeeding Jon Levine
  (stepped down 2024-12-31); Dr. Capuano (below) served as interim director between.
- **Colony manager (probable, not verbatim-confirmed):** Bonnie Friscino —
  `friscino@primate.wisc.edu`, listed as the sole named contact under "Colony
  Services" on the official contact page, distinct from five named supervisors; no
  page explicitly attaches the title "Colony Manager" to her name, but the
  organizational structure strongly implies it.
- **Head veterinarian:** Saverio "Buddy" Capuano, DVM, DACLAM — Associate Director of
  Animal Services / Attending Veterinarian; `capuano@primate.wisc.edu`, (608) 263-3571
  (confirmed via his own staff bio page — highest-confidence contact in this table).
- **Genetics/Tier-1 contact:** Dr. Jessica Phillips (Scientific Protocol
  Implementation), `jphillips@primate.wisc.edu`, (608) 209-7108 (owner-sourced; role
  is research/regulatory rather than colony-management, complementary to the Tier-3
  names above, not independently re-confirmed by this session's research pass).
- **Also relevant:** Dr. Shreya Patel Larson (Veterinary Services Head),
  `slarson@primate.wisc.edu`; Janet Walasek (Colony Records),
  `colrecords@primate.wisc.edu`.

## 7. Timeline (generic — no known target event)

No publicly documented Working Group meeting cadence was found, so this timeline is
phased by completion criteria rather than calendar dates. Anchor to a real date once
one is known (e.g. a confirmed Working Group call).

| Phase | What DONE looks like | Notes |
|---|---|---|
| **0. CRAN lists 3.0.0** | CRAN's package page shows 3.0.0, and the date and version in the drafts are filled in. | **DONE:** CRAN published 3.0.0 on 2026-11-01; the date was filled in S1160. |
| **1. Confirm the roster** | Working Group chair confirmed (or a documented best-available fallback), and a named colony-manager and/or head-veterinarian contact identified for all 7 centers, each with a source. | **DONE in S413; re-check owed at send time** (§8 item 2). WG chair: no confirmable name — documented fallback (`support@nhprc.org`) in place; S1196: Eric Vallender, found through Dr. Ross. Head-veterinarian-equivalent found for all 7 centers; colony-manager found for 4/7, honestly reported not-found for the other 3 (§6). |
| **2. Owner review & sign-off** | Owner has read and edited the draft correspondence (Appendices A/A2), confirmed exact recipients, and approved send order (Working Group first, per §5). | Owner-only step — cannot be delegated. S1160: A2 sent by Mark on 2026-11-12 with his own opening paragraph; A not sent (S1196: the talk replaces it). |
| **3. Initial outreach — Working Group** | Email sent to the confirmed Working Group contact; either a reply received or a 2–3 week follow-up date reached with no reply. | First send, per §5 item 1. **S1196:** the chair, reached through Dr. Ross, invited Mark to present an update (send log below); Appendix A was not sent. |
| **4. Per-center outreach** | Practitioner email (Appendix A2) sent to Tier 2/3 contacts at all 7 centers; replies/no-replies logged. | Per §5 item 2; can run in parallel with Phase 3 follow-up waiting, not necessarily strictly sequential. **Started 2026-11-12:** 1 of 7 centers (send log below). |
| **5. Offer & deliver a demo** | If the Working Group or any individual center responds positively, a short demo (Appendix C) is scheduled and delivered, or explicitly declined. | Highest-leverage tactic per §5 item 3. **S1196 (2026-12-14):** Mark accepted the Working Group chair's invitation and offered the meeting of 2027-01-15, talks of about 15, 30 or 45 minutes, and a LabKey connection with SNPRC beforehand for the live demonstration; the chair's answer is awaited. |
| **6. Follow-up & log** | Responses and any resulting adoption/feedback are tracked; genuine feature requests or bug reports feed into the normal GitHub-issue workflow, not a separate channel. | Closes the loop back into the project's existing process. |

Phases 2 onward are **owner-executed, real-world-calendar actions** (sending email,
waiting for replies, scheduling a call) — not further Claude Code sessions, except
where the owner wants help drafting a specific follow-up.

### Send log

Every email Mark sends, newest first. Wording Mark adds to a draft is not copied here.

| Date | Draft | Recipient | Center | What was sent | Reply |
|---|---|---|---|---|---|
| 2026-12-14 | Reply to Eric Vallender (drafted in S1196, not an appendix) | Eric Vallender, chair of the Genetics, Genomics, and New Model Development Working Group | Texas Biomedical Research Institute (host of Southwest NPRC) | Accepts the invitation to present an update on nprcgenekeepr, thanking Dr. Ross for the introduction. Offers the group's meeting of Friday 2027-01-15, 2:00 Central, as Mark's earliest date (a later month otherwise) and three versions, open to suggestions: about 15 minutes (what the package does, how it calculates the pedigree-based metrics in the 2015 recommendations, what 3.0.0 adds); about 30 (plus a live demonstration in the Shiny app on the example colony: studbook error checks, the pedigree diagram, genetic value ranking, breeding groups); about 45 (plus the marker genetics and MHC haplotype reports, Genetic-Health Trends, reading a pedigree from a LabKey EHR, and discussion). Offers to work with SNPRC before the meeting to connect nprcgenekeepr to its LabKey EHR for the live demonstration, using whatever data SNPRC is comfortable showing. Asks which length suits, what to show or skip, how the meeting is held and whether screen sharing works. Sent as drafted (Mark's edits made in S1196). | Shown to Claude in S1199 (2026-12-16), Eric: the group will discuss getting Mark scheduled when it meets on Friday (2026-12-18, the group's third Friday; the date is inferred), tentatively February 19th (2027-02-19, also a third Friday). He named no length or format. He would like to put Mark in touch with Texas Biomed's LabKey staff to get nprcgenekeepr integrated, and offered to put them all together to see what is doable: Daniel Nicolalde, Director of Computational Research Services since September, with LabKey experience at Wisconsin (Mark sent him A2 on 2026-11-12, row below), and a new colony administrator with LabKey experience who starts in the new role in the new year (name not recorded here). |
| 2026-12-03 | Note to Dr. Ross (drafted in S1192, not an appendix) | Corinna (Cory) Ross, PhD, Professor and Director of SNPRC | Texas Biomedical Research Institute (host of Southwest NPRC) | A short note: the package and its version 1.0 funding (P51 RR13986, P51 OD011092), CRAN's 3.0.0 of 2026-11-01, the wish to tell the NHP Genetics and Genomics Working Group since the package calculates all of the pedigree-based metrics in the group's 2015 recommendations, that the group's page names no chair and Jeffrey Rogers's contact information is out of date; it asks who would be the best person to contact. Reported to Claude in S1192; any wording Mark changed is not recorded. | 2026-12-12, Dr. Ross: she did not know who currently leads the group and added Eric Vallender (Texas Biomed), who takes part in it, to the thread. 2026-12-14, Eric: he chairs the group, now the Genetics, Genomics, and New Model Development Working Group; Rogers stepped down as chair a couple of years ago and is still heavily involved (address `jr13@bcm.edu`); the group meets on the third Friday of the month at 2:00 Central; he invited Mark to present an update on nprcgenekeepr. Shown to Claude in S1196. |
| 2026-11-12 | A2 | Francisco Daniel Nicolalde, Director of Computational Research Services | Texas Biomedical Research Institute (host of Southwest NPRC) | Appendix A2 with `[Center]` filled in, plus Mark's own opening paragraph offering help setting up the authentication that lets nprcgenekeepr read directly from the center's LabKey EHR; signed without an affiliation line. Reported to Claude in S1160. | none yet |

## 8. Risks / open decisions ("dragons" — not all phases are equally risky)

1. **Working Group chair unconfirmed.** If background research doesn't resolve who
   currently chairs the group, the fallback is the general `support@nhprc.org`
   address — lower-signal than a named individual. **Decision needed (owner):** send to
   the general address now, or hold for a confirmed name. **Decided S1192 (2026-12-03),
   Mark:** neither yet. Rogers's contact information is stale; Mark asks Corinna (Cory)
   Ross, Professor and Director of SNPRC at Texas Biomed, who the best person to contact
   is, and Appendix A's recipient and greeting follow her answer. (The consortium's contact
   page spells her name "Corinna", checked 2026-12-03.) Mark wrote to her on 2026-12-03 (send
   log, §7); her reply is awaited. **Resolved S1196 (2026-12-14):** Dr. Ross added Eric
   Vallender, who chairs the group (renamed the Genetics, Genomics, and New Model Development
   Working Group) and invited Mark to present; Mark accepted the same day (send log, §7). The
   general address is not needed.
2. **Contact information may be stale — now confirmed as a live pattern, not just a
   risk.** Background research (§6) confirmed 4 of 7 centers have renamed themselves
   within roughly the last year (Emory, Washington, Tulane fully; California's site
   rebrand is newer still and hasn't reached federal records yet) — active
   organizational change is happening across the network right now, and it directly
   coincided with several *director* changes turning up mid-research (Wisconsin:
   new director Nov. 2025; California: new director Jan. 2026; Washington: director
   made permanent Nov. 2024 after an interim period). Several roles below also could
   not be confirmed to the individual level at all (colony manager at Southwest,
   Tulane, and Washington) despite a dedicated research pass. **Do not treat any name
   in §6 as guaranteed current** — a light-touch verification (a quick call, or
   checking the center's current staff directory the day before sending) is
   recommended before any actual send, not just at plan-writing time.
3. **Tone and authorship.** The email should come from the owner as the package's
   current maintainer, referencing the tool's ONPRC/SNPRC origin and its peer-reviewed
   methodological basis — framed as "here's a shared resource from within the network,"
   not a cold external vendor pitch.
4. **Avoid duplicate/conflicting contacts at the same institution** — e.g. if a Tier 1
   contact and a Tier 3 contact turn out to be the same person, or a center ends up
   with two separate emails. Worth a dedup pass once both contact lists (this plan's +
   the background research results) are merged, before any sends.
5. **This plan produces drafts only.** No correspondence is sent by an agent session.
   Every send is a deliberate, explicit action taken by the owner — consistent with
   this project's general rule that actions visible to external parties require
   explicit confirmation, not standing authorization from having asked for a plan.
6. **The text assumes CRAN's acceptance.** If CRAN asks for changes, the accepted version
   may not be 3.0.0, and a feature changed in response would change the text here. Check
   the drafts against the release notes of the version CRAN actually publishes.
   **Resolved (S1160):** CRAN published 3.0.0 with the `NEWS.md` of tag `v3.0.0`, and every
   3.0.0 feature the drafts name is in it.

## 9. Planning Session Checklist (`SESSION_RUNNER.md`)

- [x] Plan document written with sourced facts (grep-based evidence from this repo's
      own `DESCRIPTION`/`NEWS.md`/`CHANGELOG.md`, plus WebSearch/WebFetch-sourced facts
      about the external NPRC network, all cited inline).
- [x] Contact roster (§6) finalized: background research pass (`wf_13dc386e-06e`, 8
      agents, 266 fetches/searches) completed and folded in. WG chair status remains
      genuinely unresolved (not a gap in research — the source itself names no one);
      head-veterinarian-equivalent found for all 7 centers; colony-manager found for
      4 of 7, honestly reported as not-found (not guessed) for the other 3. One
      unresolved contact-detail discrepancy flagged (Jon Hennebold's email, §6) for the
      owner to resolve before sending.
- [x] Each phase in §7 has explicit completion criteria (see the table) and is marked
      as an owner-executed action beyond Phase 1, not a further coding session.
- [x] Close-out: evaluate S412's handoff, self-assess, write the `HANDOFFS.md` receipt,
      record the `CHANGELOG.md` ledger entry, commit, STOP (S413).
- [x] S1112: text updated for 3.0.0 against `NEWS.Rmd`, the `speciesGestation` table (14
      rows) and the live links. The roster in §6 was deliberately not re-checked (owner's
      ruling; see the status banner).
- [x] S1160: the CRAN date filled in (2026-11-01); the drafts checked against `NEWS.md` at tag
      `v3.0.0`, which CRAN's tarball also carries; the release-notes links point at the 3.0.0
      section; a package-use question added to both drafts for the journal papers
      (`docs/planning/journal-papers-scoping.md` section 5). The roster in §6 still not
      re-checked (owner's pick, S1160: contacts at send time). Mark sent the first A2 email on
      2026-11-12; the send log at the end of §7 records it, with the recipient's name (owner's
      pick, S1160).
- [x] S1192: both drafts (A and A2) gained a paragraph, worded and placed by Mark, citing the
      Working Group's own recommendations of February 2015 (the repository's
      `inst/extdata/reference/Master_Genetic_metrics_2_14_15.pdf`; the Working Group's page
      links the identical file, SHA-256 `4d25cea3...c883cc`, checked 2026-12-03). Its claims
      were checked against the code at tag `v3.0.0`: every pedigree-based metric in the
      document is calculated; the marker measures it anticipates (segregating sites,
      nucleotide diversity, marker-based ancestry) are not, hence "pedigree-based"
      (Mark's pick). A second paragraph, Mark's request, offers his help setting up direct
      database imports and says what 3.0.0 builds in for a LabKey EHR (`getLkDirectRelatives()`
      from `study.demographics`, the app's focal-animal upload, the site configuration file,
      API-key or `.netrc` sign-in, checked at `v3.0.0`); A after the demo offer, A2 after "It runs
      either" (Mark's pick "Both emails"). Recipient: Mark asks Corinna (Cory) Ross, SNPRC's
      director, who to contact (§8 item 1); Mark sent her a short note on 2026-12-03 (send log).
      Greeting, signature and timing still open.

---

## Appendix A — Draft outreach email (Working Group version)

> **Before sending:** confirm the actual recipient (§8 item 1), and personalize the
> greeting. This is a draft for the owner to edit, not a final send-ready text.
>
> **S1196 (2026-12-14): not sent.** The group's chair invited Mark to present instead (send
> log, §7). This text may serve as a pre-read or a follow-up after the talk; first change the
> group's name to the Genetics, Genomics, and New Model Development Working Group.

**Subject:** nprcgenekeepr 3.0.0 now on CRAN — open-source pedigree QC, breeding-group
and marker-genetics tools for NPRC colonies

> Dear [Working Group chair / colleagues],
>
> I wanted to let the Genetics and Genomics Working Group know that **nprcgenekeepr**,
> an R package I maintain for genetic colony management, reached a major release
> (3.0.0), which CRAN published on 1 November 2026.
>
> The package grew out of work at the Oregon National Primate Research Center. Work on
> it up to and including version 1.0 was supported in part by NIH grants P51 RR13986
> (Southwest NPRC) and P51 OD011092 (Oregon NPRC). It's a free, open-source (MIT
> license) implementation of the
> breeding-group-design approach described in Vinson & Raboin's 2015 *JAALAS* paper
> ("A Practical Approach for Designing Breeding Groups to Maximize Genetic Diversity in
> a Large Colony of Captive Rhesus Macaques"), extended since then with:
>
> - Studbook quality control (parent-record checks, sex validation, duplicate/date
>   checks, minimum parent age)
> - Genetic Value Analysis ranking animals by mean kinship and genome uniqueness
> - Breeding-group formation honoring sex-ratio and harem constraints
> - A Potential Parents tool for matching animals with an unknown parent
> - Species-aware gestation length and minimum breeding ages covering 14 common
>   colony NHP species (not just rhesus macaque)
> - Both a Shiny application and a fully exposed R API, plus optional LabKey EHR
>   integration
>
> Version 3.0.0 adds:
>
> - Marker genetics: DNA-based against pedigree-based relatedness, flags for recorded
>   parents the DNA contradicts, ranked candidate parents, heterozygosity, linkage and
>   LD blocks, between-center diversity and genomic ROH
> - MHC haplotype reporting: how common each haplotype is, which are rare, and which
>   animals carry them
> - Interactive pedigree diagrams that follow most kinship2 drawing conventions
> - Cross-center identity matching for merging records from two centers
> - Optional ancestry rules that block or flag mixing of ancestry groups in breeding
>   groups and mate pair reports
> - De-identified export, with a private re-identification key
> - Genetic-Health Trends: dated colony snapshots showing whether genetic health is
>   improving or eroding
>
> Together, these calculate all of the pedigree-based metrics in the Working Group's own
> February 2015 recommendations, "Recommendations for the genetic management of nonhuman
> primate colonies at the National Primate Research Centers"
> (<https://www.nprcresearch.org/research/attachment/Master_Genetic_metrics_2_14_15.pdf>).
> For ranking animals: mean kinship, its z-score and genome uniqueness. For forming
> breeding groups: a kinship cutoff between candidates, not applied between two females,
> so matrilines can stay together. For reporting colony genetic health: grand mean kinship
> and genome uniqueness with their skewness and kurtosis, founder genome equivalents, and
> the gene diversity retained from the founders, which the Genetic-Health Trends tab
> follows over time. The marker tools add the marker-based measures the recommendations
> anticipate: kinship, observed and expected heterozygosity, parentage checks and
> allele-frequency differences between centers.
>
> It's free to install (`install.packages("nprcgenekeepr")`), documented at
> <https://rmsharp.github.io/nprcgenekeepr/>, and the source is on GitHub at
> <https://github.com/rmsharp/nprcgenekeepr>. Two pages there may be of particular
> interest: a practical [Colony Manager's
> Guide](https://rmsharp.github.io/nprcgenekeepr/articles/colony-manager-guide.html) and
> the [3.0.0 release notes](https://rmsharp.github.io/nprcgenekeepr/news/index.html#nprcgenekeepr-300-20261030).
>
> I'd be glad to give a short demo at an upcoming Working Group call if that would be
> useful — happy to tailor it to whatever would be most relevant to the group.
>
> I am happy to help any center set up direct imports from its database, so that
> nprcgenekeepr reads the pedigree straight from colony records rather than from an
> exported file. For centers using LabKey's Electronic Health Record (EHR), much of the
> needed infrastructure is already built in: given a list of focal animals, the Shiny app
> or an R script builds their pedigree from the EHR's demographics query, using a site
> configuration file for the server address and folder, with sign-in by API key or a
> .netrc file. I can help with the parts that differ by center: the account and API key,
> the server settings, and a first test against your center's server.
>
> I'd also like to know whether any of your centers use nprcgenekeepr now, or have used
> it before. If yours does, a sentence or two on what you use it for would help me a
> great deal; please also say whether I may mention that use in a journal article about
> the package.
>
> Best regards,
> R. Mark Sharp, Ph.D.
> [affiliation / contact info]

## Appendix A2 — Draft outreach email (colony manager / veterinarian version)

> **Before sending:** confirm the actual recipient (§6/§8 item 2) and personalize.

**Subject:** Free open-source tool for studbook QC & breeding-group planning —
nprcgenekeepr 3.0.0

> Dear [colony manager / veterinarian name],
>
> I maintain **nprcgenekeepr**, a free, open-source R package built for day-to-day
> colony genetic management, and wanted to make sure it's on your radar in case it's
> useful at [Center].
>
> In practice, it: (1) catches studbook errors automatically — bad parent records,
> impossible sexes, duplicates, bad dates, under-age parents; (2) suggests candidate
> sires/dams for animals with a missing parent (screened by species-specific gestation
> windows); (3) plots an age-by-sex pyramid of
> the living colony for a quick demographic check; and (4) proposes breeding groups
> that respect sex-ratio/harem constraints while maximizing genetic diversity.
>
> Together, these calculate all of the pedigree-based metrics in the NPRC Genetics and
> Genomics Working Group's February 2015 recommendations, "Recommendations for the genetic
> management of nonhuman primate colonies at the National Primate Research Centers"
> (<https://www.nprcresearch.org/research/attachment/Master_Genetic_metrics_2_14_15.pdf>).
> For ranking animals: mean kinship, its z-score and genome uniqueness. For forming
> breeding groups: a kinship cutoff between candidates, not applied between two females,
> so matrilines can stay together. For reporting colony genetic health: grand mean kinship
> and genome uniqueness with their skewness and kurtosis, founder genome equivalents, and
> the gene diversity retained from the founders, which the Genetic-Health Trends tab
> follows over time. The marker tools add the marker-based measures the recommendations
> anticipate: kinship, observed and expected heterozygosity, parentage checks and
> allele-frequency differences between centers.
>
> Version 3.0.0, new on CRAN, adds an interactive pedigree diagram and a Genetic-Health
> Trends tab that shows from dated colony snapshots whether genetic health is improving
> or eroding. It can rebuild a yearly history from your studbook's birth and exit dates,
> so you don't have to wait for new snapshots to see a trend. If your center has marker
> or MHC haplotype data, there are reports for those too.
>
> It runs either as a point-and-click Shiny app or from the R console, needs no
> license fee (MIT license, free on CRAN), and can optionally read directly from a
> LabKey EHR pedigree if your center uses one. A practical walkthrough is here:
> <https://rmsharp.github.io/nprcgenekeepr/articles/colony-manager-guide.html>.
>
> I am happy to help [Center] set up direct imports from its database, so that
> nprcgenekeepr reads the pedigree straight from colony records rather than from an
> exported file. For centers using LabKey's Electronic Health Record (EHR), much of the
> needed infrastructure is already built in: given a list of focal animals, the Shiny app
> or an R script builds their pedigree from the EHR's demographics query, using a site
> configuration file for the server address and folder, with sign-in by API key or a
> .netrc file. I can help with the parts that differ by center: the account and API key,
> the server settings, and a first test against your center's server.
>
> Does [Center] use nprcgenekeepr now, or has it used it before? If so, a sentence or two
> on what you use it for would help me a great deal; please also say whether I may
> mention that use in a journal article about the package.
>
> Happy to answer questions or walk through it live if that would help.
>
> Best regards,
> R. Mark Sharp, Ph.D.
> [affiliation / contact info]

## Appendix B — One-page feature summary

**nprcgenekeepr — Genetic Tools for Colony Management**
*Free · Open-source (MIT) · On CRAN · <https://rmsharp.github.io/nprcgenekeepr/>*

Initially built at the Oregon National Primate Research Center; work up to and including
version 1.0 was supported in part by NIH grants P51 RR13986 (Southwest NPRC) and
P51 OD011092 (Oregon NPRC). Implements the breeding-group-design method of Vinson &
Raboin (2015, *JAALAS*).

| Capability | What it does |
|---|---|
| **Quality control** | Validates studbooks from text/Excel files or LabKey EHR pedigrees: parent-record checks, sex validation, duplicate detection, date validation, minimum parent age (species-aware, sex-specific). |
| **Pedigree creation** | Builds pedigrees from an animal list via LabKey EHR integration. |
| **Potential Parents** | Suggests candidate sires/dams for animals with an unknown parent, using species-specific gestation windows across 14 NHP species. |
| **Age-sex pyramid plots** | Visual demographic snapshot of the living colony by age and sex. |
| **Genetic Value Analysis** | Ranks animals by mean kinship (relatedness to the colony) and genome uniqueness (rare-allele presence) — lower kinship / higher uniqueness ranks higher. |
| **Breeding group formation** | Proposes breeding groups that avoid mating close relatives, support optional sex-ratio constraints and harem configurations, and maximize genetic diversity. Optional ancestry rules block or flag mixing of ancestry groups *(new in 3.0.0)*. |
| **Pedigree Diagram** *(new in 3.0.0)* | Interactive diagram following most kinship2 drawing conventions: re-center on an animal, pan and zoom, search for an id, save an image. |
| **Marker Genetics** *(new in 3.0.0)* | Compares DNA-based with pedigree-based relatedness, flags recorded parents the DNA contradicts, ranks candidate parents, and reports heterozygosity, linkage and LD blocks, between-center diversity and genomic ROH. |
| **MHC Haplotype Reporting** *(new in 3.0.0)* | Shows how common each haplotype is, which are rare, and which animals carry them. |
| **Cross-Center Identity** *(new in 3.0.0)* | Walks a curator through matching and merging records from two centers, with a preview and a confirmation step. |
| **De-Identified Export** *(new in 3.0.0)* | Downloads a de-identified pedigree, a record of changes, and a private re-identification key. |
| **Genetic-Health Trends** *(new in 3.0.0)* | Keeps dated colony snapshots to show whether genetic health is improving or eroding; can rebuild a yearly history from the studbook's birth and exit dates. |

Available as a Shiny application (`runGeneKeepR()`) or a scriptable R API — use it
interactively or embed it in an existing pipeline.

**Get it:** `install.packages("nprcgenekeepr")` · Docs: rmsharp.github.io/nprcgenekeepr ·
Source: github.com/rmsharp/nprcgenekeepr · Contact: R. Mark Sharp (rmsharp@me.com)

## Appendix C — Presentation / demo outline (~15–20 minutes)

> **S1196 (2026-12-14):** Mark offered the Working Group's chair three lengths, about 15, 30 and
> 45 minutes (send log, §7); this outline is the 15-minute core, and the reply lists what the
> longer versions add. Mark wants the talk, not the reply, to say that the gestation and
> breeding-age table covers 14 primate species (`speciesGestation`, among them common marmoset,
> squirrel monkey and owl monkey), which fits the group's new model development. If SNPRC
> agrees, the live demonstration reads a pedigree from SNPRC's LabKey EHR, connected beforehand.

1. **Hook (2 min):** the Vinson & Raboin (2015) *JAALAS* method — likely already known
   to this audience — is now a maintained, free, CRAN-published tool, not a one-off
   script.
2. **What it replaces / augments (2 min):** manual studbook checking, ad hoc kinship
   spreadsheets, one-off breeding-group brainstorming.
3. **Live demo (8–10 min):**
   - Load a sample studbook, show the QC error report.
   - Show the new interactive pedigree diagram.
   - Show the Genetic Value Analysis ranking.
   - Show the Potential Parents tab finding a candidate parent match.
   - Show breeding-group formation with a sex-ratio constraint.
   - Show the new Genetic-Health Trends tab rebuilding a colony's history. For a
     geneticist audience, swap in the Marker Genetics tab.
4. **How to get it / how it fits your workflow (3 min):** CRAN install, Shiny app vs.
   R API, optional LabKey EHR integration, where the docs live.
5. **Ask (2 min):** feedback, feature requests (GitHub issues), and whether other
   centers would find a similar demo useful.

---

*Sources for external facts in this plan: NPRC Consortium contact page
(nprcresearch.org), NPRC Genetics and Genomics Working Group page (nprcresearch.org),
NPRC Genetics & Genomics resource page (nprc.org), Jeffrey Rogers' Baylor College of
Medicine faculty page, and facts supplied directly by the package owner during this
session (Dr. Martha Lyke, Jon Hennebold, Jessica Phillips contacts). Package facts
sourced from this repository's own `DESCRIPTION`, `NEWS.md`, `NEWS.Rmd`, `README.md`, and
`CHANGELOG.md`.*
