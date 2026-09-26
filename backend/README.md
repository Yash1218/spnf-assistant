# SPNF Assistant — Backend

Node/Express API for answers grounded in the curated SPNF knowledge base. Markdown is indexed into JSON; no database or vector service is required.

## Setup

For the existing Hostinger installation, see [deployment notes](deploy/README.md).

```powershell
cd backend
npm ci
Copy-Item .env.example .env # first setup only
npm run build-index
npm run dev
```

Open http://localhost:3000 for the test page. Add the selected provider's key to `.env`. `AI_PROVIDER` accepts `groq` (default), `gemini` or `claude`. Their model overrides are `GROQ_CHAT_MODEL`, `GEMINI_MODEL` and `CLAUDE_MODEL`; use an ID available to your account. Model availability and live generation are not checked by the offline tests.

Voice transcription independently requires `GROQ_API_KEY`, even when chat uses another provider. `GROQ_TRANSCRIBE_MODEL` overrides its model. No credentials belong in the APK.

## Content eligibility

All 10 current articles are source-backed with exact references; expert review is pending. **Normal mode does not answer from or expose drafts.** A refusal does not require an API key. The development preview requires `ALLOW_DRAFT_CONTENT=1`; `NODE_ENV=production` overrides and disables that setting. Restart the server after configuration or index changes.

| Article status | Behavior |
|---|---|
| Missing status / `draft` | Excluded normally; available only in development preview |
| `source-backed` | Eligible, with an expert-review-pending warning |
| `expert-reviewed` | Eligible, with named reviewer metadata |

Warnings are included in answer text so a voice user hears them as well. A source link alone never promotes a draft.

For a source-backed article, add this frontmatter **after checking its claims**:

```yaml
review_status: source-backed
source_checked_by: "Name of person who checked the claims"
source_checked_at: "YYYY-MM-DD"
reviewed_by: PENDING
references:
  - source_type: SPNF_GOVT_TRAINING
    organization: "Publisher"
    document: "Exact document title"
    locator: "Exact page or section"
    url: "https://publisher.example/document"
```

This is a template, not a verified citation. Replace every placeholder. Expert approval additionally requires `review_status: expert-reviewed`, a named `reviewed_by`, and quoted `reviewed_at: "YYYY-MM-DD"`. The builder rejects missing provenance or approval fields and duplicate article/language keys.

Source categories come from [SPNF_Assistant_Resources.md](../docs/SPNF_Assistant_Resources.md); allowed values are in `src/content-policy.js`. References survive indexing, enter model context, and are returned with citations. The prompt distinguishes SPNF teachings from government guidance, research and case studies.

## Answer flow

1. Validate the question and up to six user/assistant history pairs.
2. Reject obvious excluded topics and retrieve only eligible articles, using keyword, alias and transliteration matching.
3. For recognised short follow-ups such as “How much should I use?”, find the most recent clear topic. Stop at unrelated questions. Ask for the subject if no clear topic exists.
4. If no article clears the relevance threshold, return a Marathi/English limitation message without a model call.
5. Otherwise send the relevant articles, provenance and bounded history to the chosen provider. The prompt requires refusal when those articles do not support the requested claim.

Keyword overlap is not proof that an answer is supported. The prompt provides the second layer of scope enforcement; live evaluation is still required. Follow-up recognition is deliberately conservative and is not a general conversation resolver.

Only first-turn answers are cached. Keys preserve question wording, negation, order and numbers, and include language, article content/review status/references, system prompt, provider, model and preview mode. Earlier cache keys are ignored. Set `CACHE_DISABLED=1` to bypass caching. Questions are logged locally by default; `QUERY_LOG=0` disables the file log.

## API

| Endpoint | Purpose |
|---|---|
| `GET /api/health` | Selected provider/model, key presence, total/eligible article counts, preview mode and cache stats |
| `GET /api/articles?lang=mr` | Eligible article metadata and references |
| `GET /api/articles/:id?lang=mr` | Eligible article body and references |
| `POST /api/search` | Retrieval without generation: `{query, lang?, limit?}` |
| `POST /api/ask` | `{question, history?, lang?, source?}` |
| `POST /api/transcribe` | Multipart `audio` recording, max 10 MB; Marathi transcription |

`question`/`query`: up to 2000 characters. `lang`: `mr` or `en`; omitted language is detected. `source`: `text` or `voice`. History alternates user/assistant, at most 12 entries, at most 12000 characters each. Search limit is 1–20.

Ask responses include `answer`, `sources`, `lang`, `outOfScope`, `needsClarification`, `cached`, `model` and `usage`. Code-level limitation/clarification responses have null model/usage. `outOfScope` indicates a code-level limitation, not an automated assessment of generated prose. No broad general-guidance fallback exists.

## Commands and validation

| Command | Purpose |
|---|---|
| `npm run build-index` | Validate Markdown and rebuild `index.json` |
| `npm test` | Offline policy, cache, provenance, validation and HTTP regression tests |
| `npm run test-retrieval` | 36 ranking cases, explicitly including drafts as test fixtures |
| `npm run dev` | Run with reload |
| `npm start` | Run normally |

After content changes, rebuild, restart the backend and copy `index.json` to `../app/assets/index.json`, then rebuild the app. Over-the-air content sync is not implemented.

Tests never verify the agricultural claims in the drafts. Source checking and expert review follow [the source register](../docs/05_Source_Register.md). Live provider quality, real phone audio and deployment remain separate validation work.
# Current answer mode

The default is now `ANSWER_MODE=farming`: general farming answers with eligible SPK articles as optional context. `ANSWER_MODE=strict` enables the historical article-only behavior described below. See [release notes](../docs/08_Farming_And_Voice.md). No live web lookup is connected. Groq transcription accepts multipart `lang=mr|en` (default mr).
