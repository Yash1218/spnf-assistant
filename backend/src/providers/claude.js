/**
 * Anthropic Claude adapter.
 *
 * Not the default — Gemini's free tier is. This is kept so the gold question
 * set can be scored against a stronger model, which turns "we used the free
 * one" into "we benchmarked two providers and chose on evidence".
 *
 * Running the 50-question gold set through Claude costs roughly $1.50, which
 * is a reasonable one-off spend for a report section.
 *
 *   AI_PROVIDER=claude ANTHROPIC_API_KEY=sk-ant-... npm run dev
 */

import Anthropic from "@anthropic-ai/sdk";
import { RateLimitError, NotConfiguredError } from "./index.js";

export const MODEL = process.env.CLAUDE_MODEL ?? "claude-opus-5";

const EFFORT = "medium";
const MAX_TOKENS = 2000;

let client = null;
function getClient() {
  client ??= new Anthropic();
  return client;
}

export function isConfigured() {
  return Boolean(process.env.ANTHROPIC_API_KEY);
}

export async function generate({ system, userContent, history = [] }) {
  if (!isConfigured()) {
    throw new NotConfiguredError(
      "ANTHROPIC_API_KEY is not set. Add it to backend/.env, or use AI_PROVIDER=gemini.",
    );
  }

  try {
    const response = await getClient().messages.create({
      model: MODEL,
      max_tokens: MAX_TOKENS,
      output_config: { effort: EFFORT },
      system: [
        {
          type: "text",
          text: system,
          // Stable prefix, so it is the natural cache breakpoint.
          cache_control: { type: "ephemeral" },
        },
      ],
      messages: [
        ...history.map((turn) => ({ role: turn.role, content: turn.content })),
        { role: "user", content: userContent },
      ],
    });

    // response.content is a discriminated union — narrow before reading .text.
    const text = response.content
      .filter((block) => block.type === "text")
      .map((block) => block.text)
      .join("\n")
      .trim();

    return {
      text,
      model: MODEL,
      usage: {
        input_tokens: response.usage.input_tokens,
        output_tokens: response.usage.output_tokens,
        cache_read_input_tokens: response.usage.cache_read_input_tokens,
        finish_reason: response.stop_reason,
      },
    };
  } catch (error) {
    if (error instanceof Anthropic.RateLimitError) {
      throw new RateLimitError("Claude rate limit reached.", 30);
    }
    if (error instanceof Anthropic.AuthenticationError) {
      throw new NotConfiguredError("ANTHROPIC_API_KEY is invalid.");
    }
    throw error;
  }
}
