/**
 * Why is the assistant refusing? Costs nothing — retrieval only, no model call.
 *
 *   node scripts/diagnose-refusals.js
 *
 * Separates missing content, draft-only content and weak ranking matches.
 *
 *   1. NOT COVERED  - the corpus genuinely has no article on this. The fix is
 *                     writing content, not tuning the ranker.
 *   2. UNDER FLOOR  - a relevant article exists but scored below
 *                     RELEVANCE_FLOOR. The fix is aliases or the floor.
 *
 * Confusing these two wastes days. Always run this before touching weights.
 */

import { search, RELEVANCE_FLOOR } from "../src/retrieve.js";

/** Realistic phrasings, including ones the corpus does NOT cover. */
const QUESTIONS = [
  // Should work - core topics
  ["जीवामृत कसे तयार करावे?", "core"],
  ["What is Jeevamrut?", "core"],
  ["आच्छादन म्हणजे काय?", "core"],

  // Natural conversational phrasings of covered topics
  ["नैसर्गिक शेती कशी सुरू करावी?", "covered, natural phrasing"],
  ["मला नैसर्गिक शेती करायची आहे", "covered, statement not question"],
  ["शेणापासून खत कसे बनवायचे?", "covered, indirect"],
  ["how do I start farming naturally", "covered, natural phrasing"],
  ["I want to do natural farming", "covered, statement"],
  ["what should I spray on my crop", "partially covered"],
  ["जमीन सुपीक कशी करावी?", "covered-ish, soil health"],

  // Genuinely NOT in the corpus - these SHOULD refuse
  ["माझ्या पिकाला कीड लागली आहे, काय करावे?", "NOT covered - pests"],
  ["टोमॅटो कसे लावावे?", "NOT covered - tomato crop"],
  ["कापसाला किती पाणी द्यावे?", "NOT covered - cotton"],
  ["how much water does wheat need", "NOT covered - wheat"],
  ["गांडूळ खत कसे तयार करावे?", "NOT covered - vermicompost"],
  ["सोलर पंप कसा बसवावा?", "NOT covered - solar"],

  // Truly out of scope - correct to refuse
  ["आजचा बाजारभाव काय आहे?", "out of scope - prices"],
  ["सरकारी योजना कोणत्या आहेत?", "out of scope - schemes"],
];

let notCovered = 0;
let draftOnly = 0;
let underFloor = 0;
let ok = 0;

console.log(`\n  Refusal diagnosis  (RELEVANCE_FLOOR = ${RELEVANCE_FLOOR})`);
console.log("  " + "-".repeat(76) + "\n");

for (const [question, note] of QUESTIONS) {
  const results = search(question, { limit: 3 });
  const draftMatches = search(question, { limit: 3, includeDrafts: true });
  const top = results[0];
  const passes = top && top.score >= RELEVANCE_FLOOR;

  let verdict;
  if (passes) {
    verdict = "ELIGIBLE  ";
    ok++;
  } else if (draftMatches.some((a) => a.score >= RELEVANCE_FLOOR && a.reviewStatus === "draft")) {
    verdict = "DRAFT ONLY";
    draftOnly++;
  } else if (!top || top.score === 0) {
    verdict = "NOT COVERED";
    notCovered++;
  } else {
    verdict = "UNDER FLOOR";
    underFloor++;
  }

  console.log(`  ${verdict}  ${question}`);
  console.log(
    `               best: ${top ? `${top.id} @ ${top.score}` : "(nothing scored)"}   · ${note}`,
  );
  console.log("");
}

console.log("  " + "-".repeat(76));
console.log(`\n  eligible matches: ${ok}   draft only: ${draftOnly}   under floor: ${underFloor}   not covered: ${notCovered}\n`);
console.log("  DRAFT ONLY   -> source-check and review the content; do not lower the floor.");
console.log("  UNDER FLOOR  -> fix with aliases, or lower RELEVANCE_FLOOR");
console.log("  NOT COVERED  -> fix by WRITING THE ARTICLE. No amount of tuning helps.\n");
