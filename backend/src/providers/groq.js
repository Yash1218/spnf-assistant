/** Groq chat adapter for the broad farmer-assistant mode. */

import { NotConfiguredError, RateLimitError } from "./index.js";

export const MODEL = process.env.GROQ_CHAT_MODEL ?? "qwen/qwen3.8-27b";
const ENDPOINT = "https://api.groq.com/openai/v1/chat/completions";

export function isConfigured() {
  return Boolean(process.env.GROQ_API_KEY);
}

export async function generate({ system, userContent, history = [] }) {
  if (!isConfigured()) throw new NotConfiguredError("GROQ_API_KEY is not set.");

  const response = await fetch(ENDPOINT, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${process.env.GROQ_API_KEY}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model: MODEL,
      temperature: 0.2,
      max_tokens: 900,
      messages: [
        { role: "system", content: system },
        ...history.map((turn) => ({ role: turn.role, content: turn.content })),
        { role: "user", content: userContent },
      ],
    }),
  });

  if (response.status === 429) {
    throw new RateLimitError("Farmer assistant is busy. Please try again shortly.", 15);
  }
  if (!response.ok) throw new Error(`Groq chat error ${response.status}: ${await response.text()}`);

  const data = await response.json();
  const text = String(data.choices?.[0]?.message?.content ?? "").trim();
  if (!text) throw new Error("The assistant returned no answer.");
  return { text, model: MODEL, usage: data.usage ?? {} };
}
