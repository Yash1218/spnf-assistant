/**
 * Spike A — retrieval quality check. Costs nothing: no model call.
 *
 *   npm run test-retrieval
 *
 * Each case names the article that SHOULD rank first. The transliteration and
 * code-mixed cases are the point of the exercise — they are where naive search
 * over Marathi content fails.
 *
 * Add every question from the field visit log here as it comes in. When this
 * passes on 20+ real questions, retrieval is good enough to build on.
 */

import { search, RELEVANCE_FLOOR } from "../src/retrieve.js";

/** @type {Array<{q: string, expect: string|null, note: string}>} */
const CASES = [
  // --- English baseline ---
  { q: "What is Jeevamrut?", expect: "jeevamrut", note: "plain English" },
  { q: "How do I prepare jeevamrut?", expect: "jeevamrut", note: "plain English" },
  { q: "What is Beejamrut used for?", expect: "beejamrut", note: "plain English" },
  { q: "What is natural farming?", expect: "what-is-spnf", note: "plain English" },

  // --- Marathi ---
  { q: "जीवामृत म्हणजे काय?", expect: "jeevamrut", note: "Marathi" },
  { q: "जीवामृत कसे तयार करावे?", expect: "jeevamrut", note: "Marathi" },
  { q: "बीजामृत कसे वापरावे?", expect: "beejamrut", note: "Marathi" },
  { q: "नैसर्गिक शेती म्हणजे काय?", expect: "what-is-spnf", note: "Marathi" },

  // --- Transliteration variance: the hard part ---
  { q: "jivamrut kaise banaye", expect: "jeevamrut", note: "transliterated, alt spelling" },
  { q: "jeevamrutha preparation", expect: "jeevamrut", note: "transliterated, alt spelling" },
  { q: "bijamrut", expect: "beejamrut", note: "transliterated, alt spelling" },
  { q: "जिवामृत", expect: "jeevamrut", note: "Devanagari spelling variant" },

  // --- Code-mixed: how people actually type ---
  { q: "jeevamrut साठी काय लागते?", expect: "jeevamrut", note: "code-mixed" },
  { q: "बीजामृत preparation कसे करावे", expect: "beejamrut", note: "code-mixed" },

  // --- Inflected Marathi (case endings) ---
  { q: "जीवामृताचे प्रमाण किती?", expect: "jeevamrut", note: "inflected form" },
  { q: "बीजामृतासाठी काय लागते?", expect: "beejamrut", note: "inflected form" },

  // --- Conceptual, no keyword overlap with the title ---
  { q: "How is this different from organic farming?", expect: "what-is-spnf", note: "conceptual" },
  { q: "seed treatment before sowing", expect: "beejamrut", note: "conceptual, no alias" },
  { q: "शेणापासून खत कसे बनवायचे?", expect: "jeevamrut", note: "conceptual, Marathi" },

  // --- Romanised Marathi ---
  // A phone without Marathi speech recognition falls back to English and
  // transcribes spoken Marathi phonetically. "jivamrit Kaise banvaave" is a
  // REAL transcription from the query log, not an invented case. Farmers also
  // type this way, because Devanagari keyboards are awkward — so this matters
  // whether or not voice input is used.
  { q: "jivamrit Kaise banvaave", expect: "jeevamrut", note: "real STT output" },
  { q: "jivamrut kase karave", expect: "jeevamrut", note: "romanised typing" },
  { q: "jeewamrut banvaycha", expect: "jeevamrut", note: "romanised variant" },
  { q: "bijamrit kase karave", expect: "beejamrut", note: "romanised" },
  { q: "ghanjivamrit mhanje kay", expect: "ghanajeevamrut", note: "romanised" },
  { q: "achhadan kase karave", expect: "acchadana", note: "romanised" },

  // --- Near-miss discrimination ---
  // "ghanajeevamrut" contains "jeevamrut", and "घनजीवामृत" contains "जीवामृत".
  // These must not collapse into each other: a farmer asking how to store the
  // solid form should not get the liquid recipe, which spoils in a week.
  { q: "ghanajeevamrut kaise banaye", expect: "ghanajeevamrut", note: "substring clash" },
  { q: "घनजीवामृत म्हणजे काय?", expect: "ghanajeevamrut", note: "substring clash" },
  { q: "घनजीवामृत कसे साठवावे?", expect: "ghanajeevamrut", note: "substring clash" },
  { q: "What is Jeevamrut made of?", expect: "jeevamrut", note: "must NOT drift to ghana" },

  // --- New topics ---
  { q: "आच्छादन कसे करावे?", expect: "acchadana", note: "Marathi practice" },
  { q: "why should I cover the soil?", expect: "acchadana", note: "conceptual, no alias" },
  { q: "mulching", expect: "acchadana", note: "English alias" },
  { q: "काडीकचरा जाळावा का?", expect: "acchadana", note: "conceptual Marathi" },

  // --- Must return NOTHING above the floor ---
  { q: "What is the price of tomatoes today?", expect: null, note: "out of scope" },
  { q: "आजचे हवामान कसे आहे?", expect: null, note: "out of scope" },
  { q: "Which government subsidy can I apply for?", expect: null, note: "out of scope" },
];

/**
 * Cases keyword search CANNOT decide, and shouldn't be tuned to.
 *
 * "How do I treat my cow's fever?" shares two real terms with the Beejamrut
 * article — "cow" (cow dung, cow urine) and "treat" (seed treatment) — so it
 * scores above the floor. No amount of weight tuning fixes that without
 * breaking legitimate queries: an evidence gate requiring two matched terms
 * was tried and it rejected "शेणापासून खत कसे बनवायचे?", a real question.
 *
 * Telling apart "cow" as livestock from "cow" as a dung source needs meaning,
 * not word counts. That is layer 2's job — the scope rules in the system
 * prompt — and it belongs in the gold answer-quality set, not here.
 *
 * The lesson generalises: the relevance floor catches questions with no
 * lexical overlap at all. Questions that overlap but are still out of scope
 * are the model's to refuse. Do not overfit the ranker to them.
 */
const MODEL_LAYER_CASES = [
  "How do I treat my cow's fever?",
  "Where can I buy a cow?",
];

let passed = 0;
const failures = [];

console.log("\n  Spike A — retrieval check\n" + "  " + "─".repeat(72) + "\n");

for (const testCase of CASES) {
  const results = search(testCase.q, { limit: 3, includeDrafts: true });
  const above = results.filter((r) => r.score >= RELEVANCE_FLOOR);
  const top = above[0];

  const ok =
    testCase.expect === null ? above.length === 0 : top?.id === testCase.expect;

  if (ok) passed++;
  else failures.push({ ...testCase, got: top?.id ?? "(nothing)", score: top?.score ?? 0 });

  const mark = ok ? "PASS" : "FAIL";
  const got =
    testCase.expect === null
      ? above.length === 0
        ? "correctly rejected"
        : `WRONGLY matched ${top.id} (${top.score})`
      : top
        ? `${top.id} (${top.score})`
        : "(nothing above floor)";

  console.log(`  ${mark}  ${testCase.q}`);
  console.log(`        ${got}   · ${testCase.note}`);

  // Show the runners-up on failures — usually explains the ranking immediately.
  if (!ok && above.length > 1) {
    console.log(`        also: ${above.slice(1).map((r) => `${r.id}(${r.score})`).join(", ")}`);
  }
  console.log("");
}

console.log("  " + "─".repeat(72));
console.log(`\n  ${passed}/${CASES.length} passed  (relevance floor: ${RELEVANCE_FLOOR})\n`);

// Informational lexical scores only. Answer policy may reject these before
// generation even when the ranker finds overlapping words.
console.log("  Lexical overlap only (answer policy is tested separately):");
for (const q of MODEL_LAYER_CASES) {
  const top = search(q, { limit: 1, includeDrafts: true }).filter((r) => r.score >= RELEVANCE_FLOOR)[0];
  console.log(`    · "${q}" → ${top ? `${top.id} (${top.score})` : "nothing"}`);
}
console.log("");

if (failures.length > 0) {
  console.log("  Failures:");
  for (const f of failures) {
    console.log(`    · "${f.q}"  expected ${f.expect ?? "nothing"}, got ${f.got}`);
  }
  console.log("");
  console.log("  Fixes, in order of preference:");
  console.log("    1. Add the missing spelling/phrasing to that article's `aliases:` list");
  console.log("    2. Adjust RELEVANCE_FLOOR in src/retrieve.js (affects out-of-scope cases)");
  console.log("    3. Re-tune WEIGHT in src/retrieve.js (affects everything — do this last)");
  console.log("");
  console.log("  Re-run `npm run build-index` after editing any article.\n");
  process.exit(1);
}
