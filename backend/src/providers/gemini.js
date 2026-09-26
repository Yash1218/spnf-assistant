/**
 * Google Gemini adapter — selected with AI_PROVIDER=gemini.
 *
 * Uses the REST API via Node's built-in fetch, so there is no SDK dependency
 * to install or keep current.
 *
 * ## Choosing the model
 *
 * Pinned to an explicit version rather than the `gemini-flash-latest` alias:
 * an alias silently changes model under you, which would make the gold-set
 * benchmark results in the report irreproducible.
 *
 * Do NOT assume a model id from memory or a blog post — they go stale fast.
 * `gemini-2.5-flash` was the documented default a few months ago and now
 * returns 404 for new keys. List what your key can actually reach:
 *
 *   curl "https://generativelanguage.googleapis.com/v1beta/models?key=$GEMINI_API_KEY"
 *
 * ## Free tier
 *
 * Rate limits are per-model and Google revises them (they were cut 50-80% in
 * December 2025). Flash-tier models sit in the range of ~10-15 requests/minute
 * and a few hundred per day — check the current figures at
 * https://ai.google.dev/gemini-api/docs/rate-limits
 *
 * **The per-minute limit is the demo-day risk.** Ten people asking at once
 * will hit it. Two defences, both already in place: the answer cache
 * (pre-cache the demo questions and they never reach the API) and
 * RateLimitError below, which surfaces as a "please wait a moment" message
 * rather than a crash.
 *
 * Get a key — free, no card — at https://aistudio.google.com/apikey
 */

import { RateLimitError, NotConfiguredError } from "./index.js";

// Flash-Lite is sufficient here because retrieval has already selected the
// source material; the model only turns that bounded context into a short,
// farmer-friendly reply. On the configured key it measured ~1.5 seconds,
// while the free 3.6 Flash queue was overloaded. Override via GEMINI_MODEL.
export const MODEL = process.env.GEMINI_MODEL ?? "gemini-3.5-flash-lite";

const ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models";

export function isConfigured() {
  return Boolean(process.env.GEMINI_API_KEY);
}

/**
 * POST with a short retry on transient overload.
 *
 * 503 "high demand" was hit repeatedly during development — Google's free
 * capacity is shared and genuinely saturates. It usually clears within a
 * second or two, so one quiet retry turns most of them into a slightly slower
 * answer instead of a visible failure.
 *
 * Deliberately shallow: two attempts, not five. A farmer waiting on a phone is
 * better served by an honest "try again in a moment" than by a request that
 * grinds for two minutes before failing anyway.
 */
async function fetchWithRetry(url, body, attempts = 2) {
  let lastResponse;

  for (let attempt = 1; attempt <= attempts; attempt++) {
    lastResponse = await fetch(url, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body,
    });

    // Only 503 is worth retrying. A 429 means the quota is genuinely spent,
    // and retrying it immediately just burns another request against the cap.
    if (lastResponse.status !== 503 || attempt === attempts) break;

    await new Promise((resolve) => setTimeout(resolve, 1500 * attempt));
  }

  return lastResponse;
}

/**
 * @param {object} params
 * @param {string} params.system - system instruction
 * @param {string} params.userContent - the grounded prompt for this turn
 * @param {Array<{role: string, content: string}>} [params.history]
 * @returns {Promise<{text: string, usage: object, model: string}>}
 */
export async function generate({ system, userContent, history = [] }) {
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    throw new NotConfiguredError(
      "GEMINI_API_KEY is not set. Get a free key at https://aistudio.google.com/apikey and put it in backend/.env",
    );
  }

  // Gemini names the assistant role "model", not "assistant".
  const contents = [
    ...history.map((turn) => ({
      role: turn.role === "assistant" ? "model" : "user",
      parts: [{ text: turn.content }],
    })),
    { role: "user", parts: [{ text: userContent }] },
  ];

  const body = JSON.stringify({
    systemInstruction: { parts: [{ text: system }] },
    contents,
    generationConfig: {
      // Deliberately generous. Internal reasoning draws from this same budget,
      // so a tight cap can consume the whole allowance and return empty text.
      // Answer length is steered by the system prompt instead.
      maxOutputTokens: 4096,
      // Low but not zero: factual grounded answers, with enough freedom to
      // phrase Marathi naturally rather than woodenly.
      temperature: 0.3,
      // The single most important setting in this file.
      //
      // Gemini 3.x reasons internally by default, which measured at ~35s per
      // question here against N-05's <5s target. "minimal" brings it to ~2s
      // with no loss of answer quality — unsurprising, because retrieval has
      // already found the facts and the model only has to phrase them. There
      // is nothing to reason about.
      //
      // Note `thinkingBudget` (the Gemini 2.5 parameter) is NOT the equivalent
      // here: 0 is rejected with a 400, and a small budget is accepted but
      // ignored, still costing ~34s. Re-run scripts/probe-thinking.js after
      // changing GEMINI_MODEL — accepted parameter names differ between model
      // generations.
      thinkingConfig: { thinkingLevel: "minimal" },
    },
  });

  const response = await fetchWithRetry(
    `${ENDPOINT}/${MODEL}:generateContent?key=${apiKey}`,
    body,
  );

  if (response.status === 429) {
    const retryAfter = Number(response.headers.get("retry-after")) || 30;
    throw new RateLimitError(
      `Gemini rate limit reached (${MODEL}: free tier). Retry in ~${retryAfter}s.`,
      retryAfter,
    );
  }

  // 503 means Google's shared free capacity is saturated. It is transient and
  // not the user's fault, so it must not surface as "internal error" — it gets
  // the same "please wait a moment" treatment as a rate limit.
  if (response.status === 503) {
    throw new RateLimitError(
      `Gemini is overloaded (${MODEL}). This is common on the free tier — retry shortly.`,
      15,
    );
  }

  if (!response.ok) {
    const errorBody = await response.text();
    let message = errorBody;
    try {
      message = JSON.parse(errorBody)?.error?.message ?? errorBody;
    } catch {
      // Non-JSON error body — use it raw.
    }
    throw new Error(`Gemini API error ${response.status}: ${message}`);
  }

  const data = await response.json();
  const candidate = data.candidates?.[0];

  // A response can be well-formed yet carry no text: blocked by a safety
  // filter, or the token budget was exhausted by internal reasoning. Both
  // must fail loudly rather than surface as an empty answer bubble.
  const text = (candidate?.content?.parts ?? [])
    .map((part) => part.text ?? "")
    .join("")
    .trim();

  if (!text) {
    const reason =
      candidate?.finishReason ??
      data.promptFeedback?.blockReason ??
      "unknown";
    throw new Error(
      `Gemini returned no text (finishReason: ${reason}). ` +
        (reason === "MAX_TOKENS"
          ? "The token budget was consumed before any answer was produced."
          : "The request may have been blocked by a safety filter."),
    );
  }

  const usage = data.usageMetadata ?? {};
  return {
    text,
    model: MODEL,
    usage: {
      input_tokens: usage.promptTokenCount ?? null,
      output_tokens: usage.candidatesTokenCount ?? null,
      total_tokens: usage.totalTokenCount ?? null,
      finish_reason: candidate?.finishReason ?? null,
    },
  };
}
