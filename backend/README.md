# SPNF Assistant — Backend

Node API for grounded question answering over the curated SPNF knowledge base. The Flutter app is a client of this.

## Setup

```bash
cd backend
npm install
cp .env.example .env        # then add your Anthropic API key
npm run build-index
npm run dev
```

Open <http://localhost:3000> for the test page.

> **Windows note:** use `copy .env.example .env` in `cmd`, or `Copy-Item .env.example .env` in PowerShell.

## Commands

| Command | What it does |
|---|---|
| `npm run build-index` | Rebuild `index.json` from `content/`. **Run after every content edit.** |
| `npm run test-retrieval` | Spike A — retrieval quality check. Costs nothing, no model call. |
| `npm run dev` | Start with auto-reload |
| `npm start` | Start normally |

## API

| Endpoint | Purpose |
|---|---|
| `GET /api/health` | Liveness, model, index stats |
| `GET /api/articles?lang=mr` | All article metadata — the Flutter app uses this to bundle content |
| `GET /api/articles/:id?lang=mr` | One article's full text |
| `POST /api/search` | Retrieval only. **No model call, no cost** — use this to tune ranking |
| `POST /api/ask` | Grounded answer |

```bash
curl -X POST http://localhost:3000/api/ask \
  -H "Content-Type: application/json" \
  -d '{"question":"जीवामृत कसे तयार करावे?"}'
```

`/api/ask` accepts an optional `history` array of `{role, content}` for follow-up questions. The API is stateless — the client owns the conversation.

## How it works

```
question -> tokenize (Marathi + English) -> keyword search over index.json
              |
              +-- nothing above relevance floor -> refuse in code, no API call
              |
              +-- matches -> top 3 articles as context -> Claude -> grounded answer
```

### Why there is no vector database

The full corpus at 50–70 articles is roughly 45,000 tokens. At that size a TF-IDF score with an alias boost is faster, free, debuggable, and handles Marathi transliteration (`jeevamrut` / `jivamrut` / `जीवामृत`) better than embeddings — because the alias lists are explicit rather than hoped-for. A vector DB here would be infrastructure and cost for no benefit.

Revisit this if the corpus passes ~200 articles or if `npm run test-retrieval` starts failing on real field questions that alias additions can't fix.

### Two layers of scope control

1. **In code** — if retrieval finds nothing above `RELEVANCE_FLOOR`, the server returns a scoped refusal *without calling the API*. It cannot hallucinate, because no model runs. Cheap and certain.
2. **In the system prompt** — for everything retrieval does find, the model is told to answer only from that context and to refuse what falls outside its stated scope.

Layer 1 matters most. Never rely on the prompt alone.

Some questions can only be caught by layer 2. *"How do I treat my cow's fever?"* shares "cow" and "treat" with the Beejamrut article and scores above the floor — telling livestock apart from a dung source needs meaning, not word counts. An evidence gate requiring two matched terms was tried and rejected a legitimate Marathi question, so it was reverted. **Don't overfit the ranker to these; they belong in the gold answer set.**

## Adding content

1. Create `content/<id>.<lang>.md` — see any existing article for the frontmatter shape.
2. Fill `aliases:` generously. **Every spelling a farmer might type**, in both scripts. This is the single highest-value field for retrieval.
3. `npm run build-index`
4. `npm run test-retrieval` — add cases for the new topic.

Frontmatter is validated at build time; the build fails on a missing required field.

### Content rules

- `reviewed_by: PENDING` means **not shown to farmers.** The build prints a count, the API returns a `reviewed` flag, and the test page tags unreviewed sources in amber.
- Never paste text from a copyrighted book. Write original content grounded in the sources listed in `docs/02_Requirements.md` §5.1.

> ⚠️ **All six seed articles are `PENDING` — prototype scaffolding written to exercise the pipeline, not verified SPNF guidance.** They must be checked against a primary source and expert-reviewed before anyone sees them.

## Tuning

| Knob | Where | Notes |
|---|---|---|
| `RELEVANCE_FLOOR` | `src/retrieve.js` | Lower = more answers + more hallucination risk. Higher = more false refusals |
| `WEIGHT` | `src/retrieve.js` | Tune against the gold set, not intuition. Change last |
| `EFFORT` | `src/answer.js` | `medium` default. Raise to `high` if refusal/clarification calls are weak |
| `MAX_TOKENS` | `src/answer.js` | 2000 — deliberately short. Farmer-facing answers, not essays |
| `SYSTEM_PROMPT` | `src/answer.js` | The reliability rules live here |

## Cost

~3K input + ~500 output tokens per question. On `claude-opus-5` that's roughly **$27.50 per 1,000 questions**. Out-of-scope questions cost nothing — they never reach the API.

Check `usage.cache_read_input_tokens` in the `/api/ask` response. If it stays zero across repeated requests, the system prompt is below the model's minimum cacheable length and caching isn't helping.

Once the gold set exists, benchmark `claude-sonnet-5` against it — at $11 per 1,000 it's 2.5× cheaper, and if quality holds that's the better call.

## Next

- [ ] Replace seed articles with verified content (see `docs/02_Requirements.md` §5)
- [ ] Grow `test-retrieval.js` with real questions from field visit #1
- [ ] Build the gold answer set — the model-layer scope cases live there
- [ ] Add streaming to `/api/ask` for better perceived latency
- [ ] `GET /api/articles` content sync for the Flutter app's offline bundle
