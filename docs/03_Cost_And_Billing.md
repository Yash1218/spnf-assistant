# Cost & Billing

**Status:** Active reference
**Last updated:** 2026-09-03

Written because "will this cost me money?" is a fair question for a semester mini-project, and the answer needs to be on paper before anyone is surprised by it.

---

## 1. The short answer

**The Anthropic API is paid. There is no free tier.**

You buy credit at [console.anthropic.com](https://console.anthropic.com) (minimum top-up is small, around $5) and calls draw it down. Nothing is charged until you make a call, and an exhausted balance fails the call rather than billing you — there is no surprise invoice, and no subscription.

---

## 2. What this project will actually cost

Roughly 3,000 input tokens (system prompt + 3 retrieved articles) and 500 output tokens per question.

| Model | Per 1,000 questions | Semester total (~2,000 questions) |
|---|---|---|
| `claude-opus-5` *(current)* | $27.50 | ~$55 (~₹4,800) |
| `claude-sonnet-5` | $11.00 | ~$22 (~₹1,900) |
| `claude-haiku-4-5` | $5.50 | ~$11 (~₹960) |

"~2,000 questions" assumes development testing, two field visits, and demo day. Track the real number — `/api/health` reports cache statistics, and the Console shows actual spend.

---

## 3. What costs nothing

This is the important part. **Most of the remaining work never touches the API.**

| Free forever | Why |
|---|---|
| `POST /api/search` | Retrieval only — no model call. All ranking work and all 22 Spike A tests |
| `npm run test-retrieval` | Same |
| Out-of-scope questions | Refused in code before the API is reached (`RELEVANCE_FLOOR` in `retrieve.js`) |
| Repeat questions | Served from the answer cache |
| The entire Flutter app | Offline browsing, on-device search, all UI work |
| Writing and reviewing content | Plain markdown |

Realistically **80% of the work left costs ₹0.** Only `/api/ask` with a genuinely new question spends anything.

---

## 4. Cost controls already built in

### Answer cache — `backend/src/cache.js`

Identical questions hit a local JSON cache instead of the API. Keyed on the normalised question plus the ids of the retrieved articles, so editing an article automatically invalidates its cached answers.

This matters most on demo day: ten people asking *"जीवामृत म्हणजे काय?"* is **one** API call, not ten. It also makes those answers instant, which matters on village connectivity.

> **Before a demo:** run through the questions you expect, confirm the answers are good, and commit `backend/answer-cache.json`. Those questions then cost nothing and cannot fail on a bad connection.

Disable while tuning prompts, so you see fresh output:

```bash
CACHE_DISABLED=1 npm run dev
```

### Refusal before the API

Out-of-scope questions return in ~0 ms with `usage: null`. Free, and impossible to hallucinate.

### Short answers

`MAX_TOKENS = 2000` in `answer.js`. Output tokens cost 5× input, so answer length is the main lever on per-question cost — and short answers are better for farmers anyway.

### Bounded conversation history

The Flutter client keeps the last 12 turns. Unbounded history would re-send the whole conversation on every question and grow cost turn over turn.

---

## 5. Practical advice

1. **Start with $5–10 of credit.** Enough for well over a thousand development questions. Top up when needed.
2. **Set a spend limit in the Console** so a bug in a retry loop cannot drain the balance.
3. **Never commit `.env`.** It is gitignored. A leaked key gets used by someone else at your expense.
4. **Do retrieval work first.** It is free and it is where answer quality is actually decided.
5. **Benchmark before you commit to a model** (D-05). Once the gold set exists, run it against Sonnet 5. If quality holds, that is 2.5× cheaper for the rest of the project — and "we benchmarked and chose on evidence" is a strong result to present.

---

## 5a. The real cost of the free tier is latency, not money

> **Measured 2026-09-03, `gemini-3.6-flash`, identical request and config, minutes apart:**
>
> | Attempt | Latency |
> |---|---|
> | 1 | 2,005 ms |
> | 2 | 35,609 ms |
> | 3 | 59,088 ms |
>
> Same prompt, same parameters, `thinking=0` on all three. This is queueing on
> Google's shared free capacity — nothing in our code causes it or can fix it.

**Consequences, and what was done about each:**

| Consequence | Response |
|---|---|
| N-05 (<5s answers) **cannot be guaranteed** on the free tier | Documented as a known limitation; not a bug to chase |
| The app's 30s HTTP timeout silently failed valid requests | Raised to 90s (`api_service.dart`) |
| A bare spinner for 59s looks like a frozen app | After 6s the UI says "still working" and shows elapsed seconds |
| A live demo could stall in front of evaluators | **Pre-cache demo questions.** This is now the primary mitigation, not an optimisation |
| `503 "high demand"` hit repeatedly — Google's free capacity genuinely saturates | One quiet retry after 1.5s, then a friendly "please wait" — never a raw "internal error" |

Measured after these changes: a **cached** question returns in **2 ms**; a fresh one took 16.4 s on the same run. That gap is the whole argument for pre-caching a demo.

### Thinking level — a 17× latency lever

Gemini 3.x reasons internally by default. On a grounded lookup that adds nothing: retrieval has already found the facts, and the model only has to phrase them.

| Config | Latency | Thinking tokens |
|---|---|---|
| default | 35,235 ms | 425 |
| **`thinkingLevel: "minimal"`** | **2,005 ms** | **0** |
| `thinkingBudget: 0` | rejected (400) | — |
| `thinkingBudget: 128` | 33,730 ms | 297 (ignored) |

`thinkingBudget` is the **Gemini 2.5** parameter and does not work on 3.x. Re-run `node scripts/probe-thinking.js` after changing `GEMINI_MODEL` — accepted parameter names differ between model generations.

> **Model ids go stale fast.** `gemini-2.5-flash` was the documented default a few months ago and now returns 404 for new keys. Do not copy a model id from a blog post; list what your key can actually reach:
>
> ```bash
> curl "https://generativelanguage.googleapis.com/v1beta/models?key=$GEMINI_API_KEY"
> ```

---

## 6. The free alternative

**Google Gemini has a genuinely free API tier** (rate-limited, no card required). For a student project with no budget it is a real option, and it would not be honest to leave it out.

The trade-offs:

| | Claude (`claude-opus-5`) | Gemini free tier |
|---|---|---|
| Cost | ~$55 for the semester | ₹0 |
| Marathi quality | Strong | Plausible; **unmeasured by us** |
| Rate limits | High | Low — may throttle during a live demo |
| Refusal / clarification behaviour | Strong, and central to our reliability claim | Unmeasured |

### This decision is cheap to change

`backend/src/answer.js` is **the only file in the project that touches an AI provider.** Retrieval, content, the API surface, and the entire Flutter app are provider-agnostic. Swapping providers means rewriting one function — not the project.

So the sensible order is:

1. Build and test retrieval, which is free and decides most of the quality.
2. Build the gold question set from real field questions.
3. **Run the gold set against both.** Whichever gives acceptable Marathi and correct refusals at acceptable cost wins.

That turns a budget worry into a measured decision — and the comparison itself becomes a section in the report.

> **Do not switch providers on price alone before measuring.** The reliability claim in `01_Concept.md` §13 is this project's main quality argument. A model that answers confidently when it should decline undermines the whole thing, and that is worth more than ₹4,800.

---

## 7. If money becomes a hard blocker

In descending order of preference:

1. **Switch to `claude-haiku-4-5`** — ~$11 for the semester. Measure on the gold set first.
2. **Pre-cache the demo.** Commit `answer-cache.json` with verified answers to the expected questions; demo day then costs nothing.
3. **Switch to Gemini's free tier** — one file, per §6.
4. **Ask your department.** Some institutions will fund a small API budget for a project like this. $10 is an easy ask, and it is worth making before compromising the design.
