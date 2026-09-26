/**
 * Keyword retrieval over the built index.
 *
 * This is deliberately *not* vector search. At 50–70 articles a TF-IDF score
 * with an alias boost is fast, free, debuggable, and — critically for Marathi —
 * handles transliteration variance ("jeevamrut" / "jivamrut" / "जीवामृत")
 * through explicit alias lists rather than hoping an embedding model bridges it.
 *
 * Spike A compares this against embedding retrieval on the same questions.
 * Keep the same `search(query, options) -> ScoredArticle[]` signature for the
 * embedding version so the two are swappable behind one interface.
 */

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { tokenize, consonantSkeleton } from "./text.js";
import { isEligible } from "./content-policy.js";

const here = path.dirname(fileURLToPath(import.meta.url));
const INDEX_FILE = path.join(here, "..", "index.json");

let index = null;

/** Load index.json into memory. Called once at server startup. */
export function loadIndex() {
  if (!fs.existsSync(INDEX_FILE)) {
    throw new Error(
      `index.json not found. Run "npm run build-index" first.`,
    );
  }
  index = JSON.parse(fs.readFileSync(INDEX_FILE, "utf8"));
  return index;
}

export function getIndex() {
  if (!index) loadIndex();
  return index;
}

// Scoring weights. Tune these against the gold question set, not by intuition.
const WEIGHT = {
  aliasPhrase: 12, // whole alias appears in the query — the strongest signal
  aliasToken: 4,
  title: 3,
  body: 1,
  // Romanisation fallback. Lower than a real alias hit because the skeleton
  // is deliberately lossy, but high enough to clear RELEVANCE_FLOOR on its
  // own — a speech recogniser writing "jivamrit" for जीवामृत produces no
  // other signal at all, and without this the question is refused outright.
  skeleton: 5,
  sameLanguage: 1.35, // multiplier, not an additive bonus
};

/**
 * Score every article against a query and return the best matches.
 *
 * @param {string} query - the user's raw question
 * @param {object} [options]
 * @param {number} [options.limit=3] - how many articles to return
 * @param {boolean} [options.includeDrafts=false] - development/test preview only
 * @param {"en"|"mr"} [options.lang] - preferred answer language; same-language
 *   articles are boosted but the other language is never excluded, since the
 *   corpus may only cover a topic in one of them.
 * @returns {Array<{key: string, id: string, lang: string, title: string, topic: string, body: string, score: number, matched: string[]}>}
 */
export function search(query, options = {}) {
  const { limit = 3, lang, includeDrafts = false } = options;
  const idx = getIndex();
  const queryTokens = tokenize(query);

  if (queryTokens.length === 0) return [];

  const normalisedQuery = queryTokens.join(" ");
  const totalDocs = idx.articles.length;
  const results = [];

  for (const article of idx.articles) {
    if (!includeDrafts && !isEligible(article)) continue;
    let score = 0;
    const matched = new Set();

    // 1. Whole-alias phrase match. "how do I prepare jeevamrut" contains the
    //    alias "jeevamrut", so the Jeevamrut article jumps to the top.
    for (const phrase of article.aliasPhrases) {
      if (phrase && normalisedQuery.includes(phrase)) {
        score += WEIGHT.aliasPhrase;
        matched.add(phrase);
      }
    }

    // 2. Romanisation fallback, before per-token scoring. Only fires when the
    //    token did not already match an alias exactly, so correctly-spelled
    //    queries are unaffected.
    if (article.skeletons?.length) {
      for (const token of queryTokens) {
        if (article.aliasTokens.includes(token)) continue;
        const skeleton = consonantSkeleton(token);
        if (skeleton && article.skeletons.includes(skeleton)) {
          score += WEIGHT.skeleton;
          matched.add(`~${token}`); // ~ marks a fuzzy hit in diagnostics
        }
      }
    }

    // 3. Per-token scoring, weighted by where the token appears.
    for (const token of queryTokens) {
      // IDF: rare terms discriminate, common ones don't.
      const df = idx.docFreq[token] ?? 0;
      const idf = Math.log(1 + totalDocs / (1 + df));

      if (article.aliasTokens.includes(token)) {
        score += WEIGHT.aliasToken * idf;
        matched.add(token);
      }
      if (article.titleTokens.includes(token)) {
        score += WEIGHT.title * idf;
        matched.add(token);
      }
      const tf = article.termFreq[token];
      if (tf) {
        // Sub-linear TF: the 10th mention of a word means far less than the 1st.
        score += WEIGHT.body * idf * (1 + Math.log(tf));
        matched.add(token);
      }
    }

    if (score <= 0) continue;

    // Normalise by length so a long article doesn't win on sheer word count.
    score = score / (1 + Math.log(1 + article.length / 100));

    if (lang && article.lang === lang) score *= WEIGHT.sameLanguage;

    results.push({
      key: article.key,
      id: article.id,
      lang: article.lang,
      title: article.title,
      topic: article.topic,
      body: article.body,
      reviewed: article.reviewed,
      reviewStatus: article.reviewStatus ?? "draft",
      references: article.references ?? [],
      exactAliasMatch: article.aliasPhrases.some(phrase =>
        phrase && ` ${normalisedQuery} `.includes(` ${phrase} `)),
      score: Number(score.toFixed(3)),
      matched: [...matched],
    });
  }

  results.sort((a, b) => b.score - a.score);

  // Deduplicate by article id: if both the Marathi and English versions of the
  // same article match, the model only needs one of them as context.
  const seen = new Set();
  const deduped = [];
  for (const result of results) {
    if (seen.has(result.id)) continue;
    seen.add(result.id);
    deduped.push(result);
    if (deduped.length >= limit) break;
  }

  return deduped;
}

/**
 * Below this, treat the question as out of scope rather than answering from
 * weak context. Calibrate against the gold set's out-of-scope questions —
 * too low and the assistant hallucinates, too high and it refuses real ones.
 */
export const RELEVANCE_FLOOR = 2.0;
