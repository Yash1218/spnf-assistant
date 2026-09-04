/**
 * Records every question and why it was answered or refused.
 *
 * Written because "it says information not available" is impossible to debug
 * without seeing the exact text that arrived. That matters most for voice
 * input: if the phone lacks Marathi recognition it falls back to English and
 * turns "जीवामृत कसे तयार करावे" into phonetic nonsense. Retrieval then fails
 * correctly on text the user never actually said, and from the outside it just
 * looks like the app is broken.
 *
 * Appends JSON lines to backend/query-log.jsonl. Also the raw material for the
 * gold question set — real questions beat invented ones.
 *
 * Set QUERY_LOG=0 to disable.
 */

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const LOG_FILE = path.join(here, "..", "query-log.jsonl");

const ENABLED = process.env.QUERY_LOG !== "0";

/**
 * @param {object} entry
 * @param {string} entry.question - exactly as received, before any processing
 * @param {string} entry.lang - detected language
 * @param {Array} entry.scored - top candidates with scores, pre-floor
 * @param {boolean} entry.refused
 * @param {string} [entry.source] - "voice" or "text", when the client says
 */
export function record(entry) {
  if (!ENABLED) return;
  try {
    const line = JSON.stringify({ at: new Date().toISOString(), ...entry });
    fs.appendFileSync(LOG_FILE, line + "\n", "utf8");
  } catch (error) {
    // Logging must never break a request.
    console.warn("query log write failed:", error.message);
  }
}

/** Console line so problems are visible while running `npm run dev`. */
export function print(entry) {
  const mark = entry.refused ? "REFUSED" : "answered";
  const best = entry.scored?.[0];
  const via = entry.source ? ` [${entry.source}]` : "";
  console.log(
    `  ${mark}${via} (${entry.lang}) "${entry.question}"` +
      (best ? `  -> ${best.id} @ ${best.score}` : "  -> nothing scored"),
  );
}
