/**
 * Provider selection.
 *
 * The AI provider is the ONLY swappable part of this system. Retrieval,
 * content, the refusal logic, the cache and the whole Flutter app are
 * provider-agnostic — so switching costs one env var, not a rewrite.
 *
 * Groq is the default; Gemini and Claude are optional evaluation providers.
 * Set AI_PROVIDER=groq|gemini|claude to choose.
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

export function providerName() {
  return (process.env.AI_PROVIDER ?? "groq").trim().toLowerCase();
}

export function getProvider() {
  const name = providerName();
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
