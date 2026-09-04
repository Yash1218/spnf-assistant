# Requirements & Domain Research Phase

**Project:** AI-Powered SPNF Assistant
**Phase:** Requirements & Domain Research
**Status:** Active — started 2026-09-01
**Prerequisite reading:** [`01_Concept.md`](01_Concept.md)

---

## 1. Purpose of This Document

The concept is settled. This document turns it into an executable plan.

It exists to answer one question: **what must be true before we write the first line of application code?**

It covers what to research, what to build in parallel, which decisions have deadlines, and how we will know the result is good enough. It is a **living document** — update it as answers arrive rather than writing a second document.

---

## 2. The Critical Path

> ⚠️ **The single most important insight in this document.**

The concept document defers every technical decision until requirements are clear. That is a reasonable instinct, but it hides a scheduling trap:

**The knowledge base — not the AI — is the long pole of this project.**

| Work item | Realistic effort | Can it be parallelized? |
|---|---|---|
| AI/chat plumbing (retrieval + model + UI) | ~2 weeks | Yes, once stack is chosen |
| Curated, verified, Marathi SPNF corpus | **6–8 weeks of manual work** | Yes — and it must start now |
| User research & community engagement | Spread across the semester | Yes |

An excellent retrieval pipeline over an empty or unverified corpus produces a worse product than a mediocre pipeline over 60 well-written, verified articles.

**Therefore:** knowledge-base work begins **immediately**, in parallel with research — not after the stack is chosen. Everything else in this document is organized around protecting that.

---

## 3. Phase Plan

Weeks are relative. Anchor Week 1 to the current week and check the end date against the actual semester deadline before committing.

> **Revised 2026-09-01.** The original plan put 3–4 weeks of research before any code. That was too conservative: Spike A ("does Marathi retrieval work?") cannot be answered by reading, only by building, and a working prototype is a far better field-interview instrument than a questionnaire. Build and research now run in parallel.

| Week | Focus | Key output |
|---|---|---|
| **1** | ✅ Backend prototype — retrieval + grounded answers | ✅ **Done.** Spike A passes 22/22. See `backend/` |
| **1** | ✅ Flutter client — chat, offline browse and search | ✅ **Done.** 10/10 tests. See `app/` |
| **1** | Kickoff, source hunt, licensing check, roles assigned | Source shortlist with licence status; roles table filled |
| **1** | **Secure expert reviewer (D-13)** | Named reviewer, briefed. Blocks everything downstream |
| **1** | **Marathi UI string review** (`app/lib/strings.dart`) | Native-speaker pass. Blocks field visit #1 |
| **1–2** | SPNF curriculum definition | Topic tree — the definitive list of what the app teaches |
| **2–3** | Field visit #1 — farmer & beginner interviews, **prototype in hand** | Raw question log (target: 60+ real questions) |
| **2–7** | **Knowledge base authoring** (continuous) | 50–70 verified articles, Marathi + English |
| **3–4** | Gold evaluation set built from real questions | 50-question eval set with verified answers |
| **4–9** | Feature build-out: learning paths, offline bundle, FAQs | Working MVP |
| **9–10** | Evaluation against gold set; benchmark Sonnet 5 (D-05) | Measured accuracy + cost report |
| **10–11** | Field visit #2 — demo & usability feedback | Feedback log; language corrections |
| **11–12** | Refinement, documentation, report, presentation | Final deliverables |
| **Buffer** | 1–2 weeks | Absorbs slippage — do not plan into this |

**Rule:** if the schedule slips, cut optional features (§9.3) — never cut knowledge-base verification or the field visits. The field visits *are* the CEP component.

---

## 4. Domain Research — Defining the Curriculum

**Goal:** produce a definitive topic tree of what the application must teach. Everything else depends on this.

### 4.1 Questions to answer

1. What are the core principles of SPNF, stated precisely?
2. Which concepts are genuinely essential vs. peripheral?
3. What is the correct preparation method for each natural input — with quantities?
4. What terminology must be defined? (Jeevamrut, Beejamrut, Acchadana, Waaphasa, and others)
5. How do the practices relate to and depend on one another?
6. Which crops are most relevant to the Shegaon / Vidarbha region?
7. Where does authoritative guidance genuinely disagree or vary by region?

### 4.2 Deliverable — the topic tree

A hierarchical list, each leaf being one future knowledge-base article:

```text
SPNF Fundamentals
├── What is SPNF
├── Core principles
├── SPNF vs conventional farming
├── SPNF vs organic farming        ← the distinction the concept doc insists on
└── Key terminology
Natural Inputs
├── Jeevamrut ── what / materials / preparation / timing / application / storage
├── Beejamrut ── what / materials / preparation / seed treatment / timing
└── Other inputs
Practices
├── Acchadana (mulching)
├── Waaphasa (soil moisture & aeration)
└── Intercropping / soil health / water management
Crop Guidance
└── [per selected crop] stages × applicable practices
Beginner & Home Farming
└── Getting started / minimum resources / small-scale / common mistakes
Supporting CEP Topics
├── Vermicomposting
└── Solar-powered irrigation
```

**Definition of done:** every leaf is named, assigned an owner, and marked *must-have* or *nice-to-have* for v1.

> ⚠️ **Scope guard:** target **50–70 articles for v1**. It is far better to ship 50 excellent verified articles than 200 thin ones. Anything beyond the must-have set goes to a v2 backlog.

---

## 5. Knowledge Base Plan

### 5.1 Sourcing and legality — resolve this in Week 1

> ⚠️ **This is a real risk, not a formality.**

Much of the authoritative SPNF material is **published books by Subhash Palekar, under copyright**. We cannot ingest copyrighted books into a knowledge base and redistribute their contents through an app — not even for an academic project, and certainly not for a public demo.

Classify every candidate source before use:

| Tier | Source type | Usable? |
|---|---|---|
| ✅ **Safe** | Government agricultural resources (ICAR, state agriculture dept, KVK), agricultural university publications, official natural-farming portals (e.g. national natural-farming mission material) | Yes — usually freely usable with attribution; confirm per source |
| ⚠️ **Check** | NGO and training material, agricultural publications, expert-reviewed articles | Only with permission or clear open licensing |
| ⚠️ **Check** | Educational videos | Link out and embed — never transcribe wholesale into the corpus |
| ❌ **Avoid** | Copyrighted books reproduced as corpus content, scraped blog content of unknown provenance | No |
| ✅ **Best** | **Original articles written by the team**, synthesized from safe sources and reviewed by a domain expert | Yes — and this is the recommended backbone |

**Recommended approach:** the team writes original explanatory content, grounded in tier-1 sources, each article citing its sources. This is legally clean, pedagogically better (written for our actual users, in Marathi), and defensible to evaluators.

**Action:** maintain a source register — source name, type, URL, licence/permission status, date checked, tier.

### 5.2 Expert review

Team-written agricultural content needs a domain check. Identify at least one reviewer in Week 1:

- A Krishi Vigyan Kendra (KVK) officer
- An agriculture faculty member at a nearby agricultural college
- A practicing SPNF farmer with substantial experience
- A local agriculture extension officer

Every *must-have* article should carry a review status. Unreviewed content ships marked as unreviewed, or does not ship.

### 5.3 Article format

Every article uses a consistent structure so retrieval behaves predictably:

```yaml
---
id: jeevamrut-preparation
title_en: Preparing Jeevamrut
title_mr: जीवामृत तयार करणे
topic: natural-inputs
audience: [beginner, farmer]
sources: [<source-register ids>]
reviewed_by: <name or PENDING>
reviewed_on: <date>
last_updated: <date>
---

## Summary            # 2–3 sentences, plain language
## Materials required # quantities, tables where applicable
## Steps              # numbered, unambiguous
## When to use        # timing, crop stage
## How to apply       # method, dilution, coverage
## Common mistakes
## Notes & regional variation
## Sources
```

**Decisions to confirm:**
- Marathi and English as **parallel files** (`jeevamrut-preparation.mr.md` / `.en.md`) — recommended, keeps retrieval per-language clean — or as one bilingual file.
- Article length target: **300–800 words**, which chunks well for retrieval.

### 5.4 Verification workflow

```text
Draft (author) → Source-check (second student) → Expert review → Published
```

No article reaches "published" without passing all three. Track status in a simple sheet.

---

## 6. User & Community Research

This satisfies the CEP community-engagement requirement **and** produces the requirements. Treat it as core work, not an add-on.

### 6.1 Visit 1 — discovery (Weeks 2–3)

**Who:** target 12–15 people spanning all three user groups from `01_Concept.md` §4 — practicing SPNF farmers, farmers curious about transitioning, and complete beginners / home growers.

**Where:** nearby villages, a local KVK, a weekly market, agricultural college contacts.

**What to capture — record the questions verbatim, in Marathi:**

1. What do you want to know about natural farming that you can't easily find out?
2. Where do you currently get farming information? Whom do you trust?
3. What confused you most when starting? *(transitioning/beginner users)*
4. What goes wrong in practice? *(practicing users)*
5. What would you actually ask an app like this?
6. Do you use a smartphone? Which apps? Do you use voice input? Is data connectivity reliable?
7. Do you read comfortably in Marathi? Would you prefer voice?

**Deliverables:**
- **Raw question log** — 60+ real questions, verbatim, with user group tagged. This is the single most valuable artifact of the phase; it feeds the curriculum, the FAQs, and the evaluation set.
- **Device & connectivity findings** — settles the app-format decision with evidence rather than assumption.
- **Language findings** — actual vocabulary users use, which may differ from textbook terminology.

### 6.2 Visit 2 — demo & usability (Weeks 10–11)

Demonstrate the working app. Capture: could they use it unaided? Were the answers understandable? Was the Marathi natural? What was missing or wrong? Log every correction.

### 6.3 Logistics

Fix dates in Week 1. Prepare consent for photos/recordings, an interview script, and offline capture (paper or phone notes — do not depend on connectivity). Photograph sessions for the CEP report.

---

## 7. Evaluation Plan

> The concept document defines success narratively (`01_Concept.md` §20) but untestably. This section makes it measurable.

### 7.1 The gold question set

Build a **50-question evaluation set** in Weeks 3–4, drawn from the Visit 1 question log — real user questions, not invented ones.

For each entry record: the question (Marathi and English), the expected correct answer, the article(s) that should be retrieved, and a difficulty tag.

**Composition:**

| Category | Count | Purpose |
|---|---|---|
| Core factual (definitions, preparation) | 15 | Baseline accuracy |
| Practical / how-to | 10 | Real usage |
| Beginner "where do I start" | 8 | Group C |
| Code-mixed Marathi–English | 7 | Realistic input |
| **Out-of-scope** (other crops, weather, market prices, schemes) | 5 | Must decline gracefully — not hallucinate |
| **Context-dependent** (needs soil/climate/crop specifics) | 5 | Must ask a clarifying question — not guess |

The last two categories are as important as the first four. They test the reliability principle in `01_Concept.md` §13, which is the project's main quality claim.

### 7.2 Targets for v1

| Metric | Target |
|---|---|
| Correct retrieval (right article in top 3) | ≥ 85% |
| Factually correct answers (expert-judged) | ≥ 90% on in-scope questions |
| Out-of-scope questions correctly declined | 100% — **no hallucinated answers** |
| Context-dependent questions asking for clarification | ≥ 80% |
| Marathi answer quality (native-speaker rating 1–5) | ≥ 4.0 average |

Run the full set before Visit 2 and again before submission. Record both runs — the improvement is excellent report material.

---

## 8. Technical Spikes

Short, timeboxed investigations that resolve real unknowns. Run them in Week 2, before the stack is locked.

### Spike A — Marathi retrieval quality *(highest priority, 2 days)*

Retrieval over Marathi is meaningfully harder than over English, and the concept document assumes it works.

**Test:** take 10 sample articles and 20 real questions from the field log, then measure:

1. Do multilingual embedding models retrieve correctly for Marathi queries?
2. Does a code-mixed query work — e.g. *"Solar irrigation system सुरू करण्यासाठी काय लागेल?"*
3. Do transliteration variants match? `jeevamrut` / `जीवामृत` / `jivamrut` / `जीवामृत` must all reach the same article.
4. Is it better to embed Marathi directly, or to translate the query to English and retrieve over English content?

**Output:** a recommendation on embedding model and retrieval strategy. **Mitigation if quality is poor:** maintain an explicit keyword/alias list per article (all spellings and transliterations) and combine keyword search with vector search — a hybrid approach that is more robust here than pure semantic search.

### Spike B — AI provider & cost *(1 day)*

Compare available options on Marathi generation quality, free-tier limits, cost per 1,000 queries, and latency on a slow mobile connection. **Constraint: a student budget.** Establish what a demo day of traffic actually costs and whether a free tier covers it.

### Spike C — Offline & connectivity *(1 day)*

If Visit 1 confirms poor connectivity, determine what must work offline. Static learning content can be cached; the AI cannot. Decide the degraded-mode behavior.

---

## 9. Requirements

Draft — confirm against Visit 1 findings before locking.

### 9.1 Functional (must-have)

| ID | Requirement |
|---|---|
| F-01 | User can ask a free-text question in Marathi or English and receive a grounded answer |
| F-02 | The AI is available immediately on app open, with no mandatory onboarding (`01_Concept.md` §5) |
| F-03 | Answers are generated from the curated knowledge base, not model memory alone |
| F-04 | Answers cite or link to the source article |
| F-05 | The assistant declines or flags out-of-scope questions instead of guessing |
| F-06 | The assistant asks for context when the answer depends on crop/soil/climate |
| F-07 | User can browse structured learning content by topic |
| F-08 | User can follow a beginner learning path from zero knowledge |
| F-09 | User can search the knowledge base directly |
| F-10 | Conversation supports follow-up questions with retained context |
| F-11 | User can switch interface and answer language (Marathi ⇄ English) |
| F-12 | FAQ section organized by topic |

### 9.2 Non-functional

| ID | Requirement |
|---|---|
| N-01 | Usable on a low-end Android phone (the dominant device in the target community) |
| N-02 | Usable on a slow or intermittent connection; graceful failure when offline |
| N-03 | Full Devanagari rendering, adequate font size, high contrast — many users are older |
| N-04 | Interface understandable without technical or English literacy |
| N-05 | Answer latency under ~5 seconds on a 3G connection |
| N-06 | Running cost within a student budget; no paid infrastructure required for the demo |
| N-07 | Knowledge base updatable without redeploying the application |
| N-08 | No mandatory login to ask a question |

### 9.3 Cut list

If time runs short, drop in this order: IoT simulation → disease detection → voice interaction → solar irrigation decision tools → video content. **Never cut:** knowledge verification, the field visits, or the evaluation run.

---

## 10. Decision Register

Decisions with owners and deadlines. Recommendations are provided — confirm or override, then mark LOCKED.

| # | Decision | Choice | Rationale | Deadline | Status |
|---|---|---|---|---|---|
| D-01 | Application format | **Flutter (Android)** | Team call, 2026-09-01. Offline content storage is more reliable than a PWA's service worker on low-end Android, an APK can be shared farmer-to-farmer over Bluetooth/ShareIt without data, and a real installable app is more credible in a village demo and to evaluators. | — | **LOCKED** |
| D-02 | Primary language of content | Marathi first, English parallel | Community context; English aids team review and evaluation | Week 2 | **LOCKED** |
| D-03 | Knowledge base format | Markdown + YAML frontmatter, in the repo | Reviewable, diffable, no database, validated at build time. Implemented in `backend/content/` | — | **LOCKED** |
| D-04 | Retrieval strategy | Keyword/alias TF-IDF, on-device | Spike A passes 22/22 including transliteration and code-mixed cases. Alias lists beat embeddings for Marathi spelling variance because they are explicit. Revisit past ~200 articles | — | **LOCKED** |
| D-05 | AI model | `claude-opus-5`, benchmark Sonnet 5 later | Best Marathi generation and refusal behaviour. ~$27.50/1,000 questions; Sonnet 5 at ~$11 is the fallback if the gold set shows quality holds | Week 9 | Provisional |
| D-06 | Vector database | **None** | Corpus is ~45K tokens total. An in-memory keyword index is faster, free, and debuggable. A vector DB would be pure over-engineering | — | **LOCKED** |
| D-07 | Backend stack | **Node + Express (ESM, plain JS)** | Team call. Plain JS over TypeScript to reduce cognitive load while also learning Dart | — | **LOCKED** |
| D-08 | Hosting | Free tier | Budget constraint N-06 | Week 4 | Open |
| D-09 | Authentication | None for v1 | N-08; adds friction and scope for no MVP benefit | — | **LOCKED** |
| D-10 | Crop list for v1 | 3–5 regionally relevant crops | Depth over breadth; confirm from Visit 1 | Week 3 | Open |
| D-11 | Disease detection | Defer decision to Week 8 | Only if core is complete and data is available | Week 8 | Open |
| D-12 | Voice interaction | Defer to Week 8 | Confirm demand at Visit 1 first | Week 8 | Open |
| D-13 | Expert reviewer secured | — | **Blocks knowledge-base verification. Highest-priority open item.** | Week 1 | Open |
| D-14 | Offline scope | Content + search offline; AI online only | No on-device LLM is realistic on low-end Android. The app must stay useful with chat greyed out — a design constraint, not just a technical one | — | **LOCKED** |

---

## 11. Roles

Fill this in at kickoff. Unowned work does not get done.

| Area | Owner | Notes |
|---|---|---|
| Domain research & curriculum | | Defines the topic tree |
| Knowledge base authoring (Marathi) | | Largest single workload — consider 2 people |
| Knowledge base authoring (English) | | Can be the same people |
| Source verification & licence register | | Must be someone other than the author |
| Field visits & community engagement | | Owns interviews, logistics, consent, photos |
| Technical spikes & architecture | | |
| Application development | | |
| Evaluation set & testing | | |
| Documentation & CEP report | | Start early; do not leave to the last week |

---

## 12. Risk Register

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| Knowledge base is not ready when the app is | **Critical** | High | Start authoring Week 1; cap v1 at 50–70 articles; track weekly |
| Copyrighted source material used | **Critical** | Medium | Source register + tier classification (§5.1); prefer team-written content |
| Marathi retrieval performs poorly | High | Medium | Spike A in Week 2; hybrid keyword+vector fallback |
| AI hallucinates confident wrong farming advice | **Critical** | Medium | Grounding + refusal behavior (F-05/F-06); evaluation set enforces it |
| No expert reviewer secured | High | Medium | Identify in Week 1; multiple candidate types listed in §5.2 |
| Field visits slip to the end of semester | High | Medium | Two fixed dates set in Week 1; Visit 1 is a blocker for the eval set |
| Scope creep from optional CEP features | Medium | High | `01_Concept.md` §17 is the standing defence; cut list in §9.3 |
| Team stack unfamiliarity slows the build | Medium | Medium | D-07 favours known tools over ideal tools |
| AI API cost exceeds student budget | Medium | Low | Spike B measures cost before committing |

---

## 13. Exit Criteria

The requirements phase is complete when **all** of the following are true:

- [ ] Topic tree finalized; every leaf owned and prioritized
- [ ] Source register complete, with every source licence-classified
- [ ] Expert reviewer secured and briefed
- [ ] Visit 1 completed; raw question log with 60+ real questions
- [ ] Device, connectivity, and language findings documented
- [ ] Spikes A, B, C complete with written recommendations
- [ ] All Week 1–4 decisions in §10 marked LOCKED
- [ ] Gold evaluation set of 50 questions built with expected answers
- [ ] Functional and non-functional requirements confirmed against field findings
- [ ] Roles assigned; field visit dates fixed
- [ ] Knowledge base authoring underway, with at least 15 articles drafted

Only then does application development begin.

---

## 14. Open Questions for the Team

1. What is the **actual submission deadline**? The entire plan in §3 must be anchored to it.
2. How many people are on the team, and what are their existing skills?
3. Does anyone on the team or in their family practice farming? Direct access to a practicing farmer is worth weeks of research.
4. Is there a faculty guide with agricultural contacts who can accelerate §5.2?
5. Is there any budget at all, or must everything run on free tiers?
6. Is a physical demo/presentation to the community required for CEP marks, and if so, when?
