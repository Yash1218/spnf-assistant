/**
 * Provider selection.
 *
 * The AI provider is the ONLY swappable part of this system. Retrieval,
 * content, the refusal logic, the cache and the whole Flutter app are
 * provider-agnostic — so switching costs one env var, not a rewrite.
 *
 * Default is Gemini, because its free tier means a student project costs
 * nothing to run. Claude is kept available so the gold question set can be
 * scored against both: "we benchmarked two providers and chose on evidence"
 * is a far stronger result than "we used the free one".
 *
 *   AI_PROVIDER=gemini   (default)
 *   AI_PROVIDER=claude
 *
 * Every provider exports the same shape:
 *   generate({ system, userContent, history }) -> { text, usage, model }
 *   isConfigured() -> boolean
 *   MODEL -> string
 */

import * as gemini from "./gemini.js";
import * as claude from "./claude.js";
import * as groq from "./groq.js";

const PROVIDERS = { gemini, claude, groq };

export function getProvider() {
  const name = (process.env.AI_PROVIDER ?? "groq").toLowerCase();
  const provider = PROVIDERS[name];
  if (!provider) {
    throw new Error(
      `Unknown AI_PROVIDER "${name}". Use one of: ${Object.keys(PROVIDERS).join(", ")}`,
    );
  }
  return provider;
}

/** Raised when a provider hits its rate limit. Handled specially upstream. */
export class RateLimitError extends Error {
  constructor(message, retryAfterSeconds) {
    super(message);
    this.name = "RateLimitError";
    this.retryAfterSeconds = retryAfterSeconds;
  }
}

/** Raised when the provider has no usable credentials. */
export class NotConfiguredError extends Error {
  constructor(message) {
    super(message);
    this.name = "NotConfiguredError";
  }
}
