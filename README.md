# 🌱 AI-Powered SPNF Assistant

**Community Engagement Project (CEP) — SSGMCE, Shegaon — 3rd Semester**

An AI-powered digital assistant for **Subhash Palekar Natural Farming (SPNF)**, helping farmers and complete beginners learn natural farming from the basics, ask questions in Marathi, and get practical guidance while they practice.

> **Start with zero knowledge. Learn. Practice. Ask when stuck. Get help. Keep learning.**

---

## Current Status

**End-to-end prototype working.** Backend and Android app both run.

- Retrieval passes **22/22** on transliteration, code-mixed, and inflected-Marathi cases
- Grounded answers with source citations; out-of-scope questions refused in code before any API call
- Flutter app: chat online, browse and search offline, Marathi/English toggle
- **10/10** app tests passing

Next: verified content, then field visit #1 with the APK in hand.

> ⚠️ The six seed articles are **unverified prototype content**. They exercise the pipeline; they are not SPNF guidance. The app marks them amber everywhere they appear. Do not show them to farmers before expert review.

## Layout

| Path | Purpose |
|---|---|
| [`app/`](app/) | Flutter Android client. See its [README](app/README.md) |
| [`backend/`](backend/) | Node API — retrieval + grounded answers. See its [README](backend/README.md) |
| [`docs/01_Concept.md`](docs/01_Concept.md) | What we're building and why — scope, users, principles, MVP |
| [`docs/02_Requirements.md`](docs/02_Requirements.md) | How we get there — schedule, decision register, risks |
| [`docs/03_Cost_And_Billing.md`](docs/03_Cost_And_Billing.md) | What the API costs, what's free, and the free alternative |
| [`docs/archive/`](docs/archive/) | Superseded drafts, kept for reference |

Start with `01_Concept.md`. Day-to-day work is driven by `02_Requirements.md`.

## Stack

Flutter (Android) → Node/Express API → Claude. Content is Markdown in the repo; **no database, no vector DB** — at ~45K tokens the whole corpus fits in an in-memory keyword index.

Offline: content and search work offline; the AI needs a connection. The app stays useful with chat unavailable.

```bash
# Terminal 1
cd backend && npm install && npm run build-index && npm run dev

# Terminal 2
cd app && flutter pub get && flutter run
```

`/api/ask` needs an Anthropic API key in `backend/.env`. Everything else — including the full retrieval test suite and the whole app — runs without one. See [`docs/03_Cost_And_Billing.md`](docs/03_Cost_And_Billing.md).

## The Short Version

- **Core:** an AI assistant grounded in a curated, verified SPNF knowledge base — not a general farming chatbot.
- **Language:** Marathi first, English alongside.
- **Users:** practicing SPNF farmers, farmers wanting to transition, and complete beginners / home growers.
- **Principle:** trustworthiness over flashy AI. Agricultural advice affects real crops and livelihoods, so the assistant cites sources, admits uncertainty, and declines what it doesn't know.
- **Optional extras** (solar irrigation, vermicomposting, disease detection, IoT simulation) are included only where they fit naturally — never to inflate the feature count.

## Immediate Priorities

1. Anchor the schedule in `02_Requirements.md` §3 to the real submission deadline.
2. Secure a domain expert reviewer (KVK officer, agriculture faculty, or experienced SPNF farmer).
3. Classify knowledge sources for copyright before writing any corpus content.
4. Fix the date for field visit #1 — it blocks the evaluation set.
5. Begin knowledge-base authoring. **It is the long pole, not the AI.**
