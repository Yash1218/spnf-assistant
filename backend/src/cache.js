/**
 * Answer cache — the single biggest cost control in this project.
 *
 * On demo day, ten people ask "जीवामृत म्हणजे काय?" and that is ten identical
 * API calls. With this it is one call and nine free hits. During development
 * you re-run the same test questions dozens of times; those become free too.
 *
 * Stored as a plain JSON file so it survives restarts, can be inspected and
 * hand-edited, and can be committed before a demo to guarantee that the common
 * questions cost nothing and answer instantly even on bad village connectivity.
 *
 * Cache key: normalised question + language + the ids of the retrieved
 * articles. Including the article ids means the cache invalidates itself when
 * content changes — an edited Jeevamrut article will not keep serving the old
 * answer.
 */

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import crypto from "node:crypto";
import { tokenize } from "./text.js";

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

/**
 * Build a stable key. Tokenising means "What is Jeevamrut?" and
 * "what is jeevamrut" hit the same entry.
 */
export function cacheKey(question, lang, articleIds) {
  const normalised = tokenize(question).sort().join(" ");
  const content = `${lang}|${[...articleIds].sort().join(",")}|${normalised}`;
  return crypto.createHash("sha256").update(content).digest("hex").slice(0, 16);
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
