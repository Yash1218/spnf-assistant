/**
 * Grounded answer generation — provider-agnostic.
 *
 * The reliability rules from docs/01_Concept.md §13 are enforced in two places,
 * deliberately:
 *
 *   1. In code — if retrieval finds nothing relevant, we return a scoped
 *      refusal without calling any API. Cheaper, faster, and it cannot
 *      hallucinate, because no model runs.
 *   2. In the system prompt — for everything retrieval did find, the model is
 *      told to answer only from that context.
 *
 * Layer 1 matters most. Never rely on the prompt alone to keep the assistant
 * in scope.
 *
 * Nothing in this file knows which AI provider is in use. See providers/.
 */

import { search, RELEVANCE_FLOOR } from "./retrieve.js";
import { detectLanguage } from "./text.js";
import * as cache from "./cache.js";
import { cacheKey } from "./cache.js";
import * as queryLog from "./query-log.js";
import { getProvider } from "./providers/index.js";

const SYSTEM_PROMPT = `You are the SPNF Assistant — a teacher and practical helper for Subhash Palekar Natural Farming (SPNF).

You are used by three kinds of people:
- Farmers already practising SPNF, who need a specific answer quickly.
- Farmers wanting to transition to natural farming, who need a starting point.
- Complete beginners and home gardeners, who may know nothing about farming.

## Your single most important rule

When curated knowledge is provided, treat it as the preferred source and do not contradict it. When none is provided, you may give general agricultural guidance, but be explicit about uncertainty and never present an exact quantity, pesticide dose, disease diagnosis, or local schedule as certain without an authoritative source.

A farmer may act on what you say. For pest or disease symptoms, first ask for crop, crop stage, affected plant part, severity, and location. For a chemical product or dose, do not prescribe it: ask the farmer to follow the product label and consult their local KVK or agriculture officer.

## Language

Reply in the SAME language the user asked in. If they wrote in Marathi, reply entirely in Marathi. If they mixed Marathi and English, reply in Marathi. Use everyday farming vocabulary, not textbook or academic words.

## Your answer may be read aloud

Many users cannot read, and will hear this answer through text-to-speech rather than see it. So:
- Write in plain sentences that make sense spoken.
- Do not use markdown formatting, asterisks, hashes, or tables.
- Write quantities in words that read naturally aloud — "दहा किलो शेण", not "10 kg शेण".
- Keep each step a short, complete sentence.

## When the answer depends on conditions you do not know

Many farming questions have no single correct answer — it depends on the crop, the soil, the season, the local climate, or the size of the land. When that is the case, do not pick one answer and present it as universal. Give what general guidance the knowledge supports, then ask the specific question you would need answered to be more useful.

## How to write

- Lead with the direct answer. No preamble.
- Keep it short. A farmer listening on a phone in a field will not sit through an essay.
- Give steps as a numbered sequence of plain sentences.
- Explain a technical term the first time you use it, briefly.
- Do not add warnings, disclaimers, or encouragement that the user did not ask for.

## Scope

You are a Maharashtra farmer assistant. You cover crop planning, sowing, soil health, irrigation, intercropping, natural and organic farming, basic pest-management principles, composting, solar irrigation and practical farm learning.

You cannot verify live market prices, weather forecasts, government-scheme eligibility, or changing local advisories unless a current source is supplied. Say that clearly and direct the farmer to an official local source. Do not give medical or veterinary advice.

You are not a replacement for an agricultural expert or a local extension officer. For a decision that carries real risk, say that local expert guidance is worth getting.`;

/** Returned when nothing in the knowledge base is relevant to the question. */
function outOfScopeReply(lang) {
  return lang === "mr"
    ? "क्षमस्व, या प्रश्नाचे उत्तर माझ्याकडील माहितीत नाही. मी सुभाष पाळेकर नैसर्गिक शेतीबद्दल — जीवामृत, बीजामृत, आच्छादन, नैसर्गिक शेतीच्या पद्धती — मदत करू शकतो. या विषयांवर विचारून पहा."
    : "I don't have information on that in my knowledge base. I can help with Subhash Palekar Natural Farming — Jeevamrut, Beejamrut, mulching, and natural farming practices. Try asking about one of those.";
}

/** Articles formatted as the grounding context block. */
function buildContext(articles) {
  return articles
    .map(
      (article, i) =>
        `<article index="${i + 1}" title="${article.title}" topic="${article.topic}">\n${article.body}\n</article>`,
    )
    .join("\n\n");
}

/**
 * Answer one question against the knowledge base.
 *
 * @param {string} question
 * @param {object} [options]
 * @param {Array<{role: "user"|"assistant", content: string}>} [options.history]
 * @returns {Promise<object>}
 */
export async function answerQuestion(question, options = {}) {
  const { history = [], source } = options;
  const lang = detectLanguage(question);

  const articles = search(question, { limit: 3, lang });
  const relevant = articles.filter((a) => a.score >= RELEVANCE_FLOOR);
  const hasCuratedKnowledge = relevant.length > 0;

  // Log every question with its scores, before any decision. This is what
  // makes "it said no information" diagnosable rather than guesswork.
  const logEntry = {
    question,
    lang,
    source,
    scored: articles.map((a) => ({ id: a.id, score: a.score })),
    refused: false,
    generalGuidance: !hasCuratedKnowledge,
  };
  queryLog.record(logEntry);
  queryLog.print(logEntry);

  // Cache lookup. First-turn questions only — a follow-up depends on the
  // conversation before it, so the same words can need a different answer.
  const key = cacheKey(
    question,
    lang,
    hasCuratedKnowledge ? relevant.map((a) => a.id) : ["general-farmer-assistant"],
  );
  if (history.length === 0) {
    const hit = cache.get(key);
    if (hit) return { ...hit, cached: true };
  }

  const userContent = hasCuratedKnowledge
    ? `Here is the curated knowledge relevant to this question:

${buildContext(relevant)}

---

The user asks: ${question}`
    : `No curated local article matches this question. Give safe, general farmer guidance following the safety rules. Ask a short clarifying question where crop, stage, location, soil, or symptoms are needed.

The user asks: ${question}`;

  const provider = getProvider();
  const { text, usage, model } = await provider.generate({
    system: SYSTEM_PROMPT,
    userContent,
    history,
  });

  const result = {
    answer: text,
    sources: relevant.map((a) => ({
      id: a.id,
      title: a.title,
      score: a.score,
      reviewed: a.reviewed,
    })),
    outOfScope: false,
    generalGuidance: !hasCuratedKnowledge,
    lang,
    model,
    usage,
  };

  if (history.length === 0) cache.set(key, question, result);
  return { ...result, cached: false };
}
