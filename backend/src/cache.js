/**
 * Answer cache — the single biggest cost control in this project.
 *
 * On demo day, ten people ask "जीवामृत म्हणजे काय?" and that is ten identical
 * API calls. With this it is one call and nine free hits. During development
 * you re-run the same test questions dozens of times; those become free too.
 *
 * Stored locally as a gitignored JSON file so it survives restarts. A cache
 * hit avoids an upstream provider request; the app still needs the backend.
 *
 * Keys include the full question, language, ordered article content and review
 * metadata, system prompt, provider, model and preview mode. Old key formats
 * are not read, so earlier entries cannot bypass the publication policy.
 */

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import crypto from "node:crypto";

const here = path.dirname(fileURLToPath(import.meta.url));
const CACHE_FILE = path.join(here, "..", "answer-cache.json");

/** Set CACHE_DISABLED=1 to bypass entirely (use when tuning the prompt). */
const DISABLED = process.env.CACHE_DISABLED === "1";

let store = null;

function load() {
  if (store) return store;
  try {
    store = JSON.parse(fs.readFileSync(CACHE_FILE, "utf8"));
  } catch {
    store = {}; // missing or corrupt file is not an error - start empty
  }
  return store;
}

function persist() {
  try {
    fs.writeFileSync(CACHE_FILE, JSON.stringify(store, null, 2), "utf8");
  } catch (error) {
    // A cache write failure must never break a request.
    console.warn("Could not write answer cache:", error.message);
  }
}

/** Build a versioned key without discarding question meaning. */
export function cacheKey(question, lang, articles, { system, provider, model, draftMode }) {
  // Preserve word order, negation, punctuation and quantities. Only equivalent
  // Unicode and whitespace are normalised; retrieval tokens are not cache keys.
  const normalised = question.normalize("NFC").trim().replace(/\s+/gu, " ");
  const content = JSON.stringify({
    version: 2, question: normalised, lang, system, provider, model, draftMode,
    articles: articles.map(({ id, lang, title, topic, body, reviewStatus, reviewed, references }) =>
      ({ id, lang, title, topic, body, reviewStatus, reviewed, references })),
  });
  return crypto.createHash("sha256").update(content).digest("hex");
}

/** @returns {object|null} the cached payload, or null on a miss */
export function get(key) {
  if (DISABLED) return null;
  const entry = load()[key];
  if (!entry) return null;
  entry.hits = (entry.hits ?? 0) + 1;
  entry.lastHit = new Date().toISOString();
  persist();
  return entry.payload;
}

export function set(key, question, payload) {
  if (DISABLED) return;
  load()[key] = {
    // Stored for readability when someone opens the file to audit it.
    question,
    cachedAt: new Date().toISOString(),
    hits: 0,
    payload,
  };
  persist();
}

/** Stats for /api/health, so savings are visible rather than assumed. */
export function stats() {
  const entries = Object.values(load());
  const hits = entries.reduce((sum, e) => sum + (e.hits ?? 0), 0);
  return {
    enabled: !DISABLED,
    entries: entries.length,
    hits,
    // Each hit is one API call not made.
    estimatedCallsSaved: hits,
  };
}
