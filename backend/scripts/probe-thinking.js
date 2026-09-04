/**
 * One-off probe: which thinking configuration does this Gemini model accept,
 * and what does each cost in latency?
 *
 * Gemini 3.x runs internal reasoning by default. On a grounded lookup like
 * ours that reasoning adds tens of seconds for no quality gain, and blows past
 * the <5s target in docs/02_Requirements.md N-05.
 *
 *   node scripts/probe-thinking.js
 *
 * Re-run this when changing GEMINI_MODEL — the accepted parameter names differ
 * between model generations.
 */

import "dotenv/config";

const MODEL = process.env.GEMINI_MODEL ?? "gemini-3.6-flash";
const KEY = process.env.GEMINI_API_KEY;

const PROMPT =
  "List the materials needed for Jeevamrut in one short sentence.";

const CONFIGS = [
  ["default (no thinkingConfig)", undefined],
  ["thinkingLevel: minimal", { thinkingLevel: "minimal" }],
  ["thinkingLevel: low", { thinkingLevel: "low" }],
  ["thinkingBudget: 0", { thinkingBudget: 0 }],
  ["thinkingBudget: 128", { thinkingBudget: 128 }],
];

for (const [label, thinkingConfig] of CONFIGS) {
  const generationConfig = { maxOutputTokens: 2048, temperature: 0.3 };
  if (thinkingConfig) generationConfig.thinkingConfig = thinkingConfig;

  const started = Date.now();
  try {
    const response = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent?key=${KEY}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ role: "user", parts: [{ text: PROMPT }] }],
          generationConfig,
        }),
      },
    );
    const ms = Date.now() - started;
    const data = await response.json();

    if (!response.ok) {
      console.log(`  ${label.padEnd(30)} REJECTED ${response.status}: ${data?.error?.message?.slice(0, 90)}`);
      continue;
    }

    const usage = data.usageMetadata ?? {};
    const text = (data.candidates?.[0]?.content?.parts ?? [])
      .map((p) => p.text ?? "")
      .join("")
      .trim();

    console.log(
      `  ${label.padEnd(30)} ${String(ms).padStart(6)}ms  ` +
        `thinking=${String(usage.thoughtsTokenCount ?? 0).padStart(5)}  ` +
        `out=${String(usage.candidatesTokenCount ?? 0).padStart(4)}  ` +
        `${text ? `"${text.slice(0, 40)}..."` : "(EMPTY)"}`,
    );
  } catch (error) {
    console.log(`  ${label.padEnd(30)} ERROR: ${error.message}`);
  }
}
