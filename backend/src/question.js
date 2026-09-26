/** Bound and validate the stateless conversation before retrieval or providers. */
export class BadRequestError extends Error {}

export function validateQuestion({ question, history = [], lang, source } = {}) {
  if (typeof question !== "string" || !question.trim() || question.length > 2000) {
    throw new BadRequestError("'question' must be a non-empty string of at most 2000 characters.");
  }
  if (!Array.isArray(history) || history.length > 12 || history.length % 2 !== 0 ||
      history.some((turn, i) => !turn || turn.role !== (i % 2 === 0 ? "user" : "assistant") ||
        typeof turn.content !== "string" || !turn.content.trim() || turn.content.length > 12000)) {
    throw new BadRequestError("'history' must contain at most six user/assistant pairs with non-empty text (max 12000 characters per turn).");
  }
  if (lang !== undefined && !["mr", "en"].includes(lang)) throw new BadRequestError("'lang' must be mr or en.");
  if (source !== undefined && !["voice", "text"].includes(source)) throw new BadRequestError("'source' must be voice or text.");
  return { question: question.trim(), history: history.map(({ role, content }) => ({ role, content })), lang, source };
}
