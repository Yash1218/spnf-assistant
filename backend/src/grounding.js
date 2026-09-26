import { RELEVANCE_FLOOR } from "./retrieve.js";

// Deliberately full-utterance patterns. A new subject such as "How much is
// Bitcoin?" must not inherit the farming topic simply because it says "how much".
const FOLLOW_UPS = [
  /^(?:and )?(?:how much|how often|when|why)(?: should i (?:use|apply)(?: it| this| that)?| to (?:use|apply)(?: it)?| is needed| of (?:it|this|that))?$/,
  /^(?:and )?(?:how|when|where) (?:do|should|can) i (?:use|apply|prepare|make|store) (?:it|this|that)$/,
  /^(?:how long (?:does it last|can i store it)|what about (?:storage|timing|quantity)|can you explain (?:that|it)|tell me more)$/,
  /^(?:ते |हे |याचे |त्याचे |याचे प्रमाण |त्याचे प्रमाण )?(?:किती|कधी|कसे)(?: प्रमाण)?(?: वापरावे| द्यावे| लागते| लागेल| साठवावे| तयार करावे)?$/,
  /^(?:किती वेळा वापरावे|किती दिवस साठवावे|आणखी सांगा|पुन्हा सांगा)$/,
  /^(?:kiti|kadhi|kase)(?: vaprave| dyave| lagte| karave)?$/,
];
export function isFollowUp(question) {
  const text = question.normalize("NFC").toLowerCase().replace(/[?!.।]+$/u, "").trim().replace(/\s+/gu, " ");
  return FOLLOW_UPS.some((pattern) => pattern.test(text));
}

// These obvious exclusions are cheap guards, not a complete semantic classifier.
// The model must still refuse unsupported claims even when keywords match.
export function excludedQuestion(question) {
  return /\b(weather|forecast|bitcoin|stock price|market price|subsid(?:y|ies)|election|cricket|fever|veterinar\w*|medicine)\b|हवामान|बाजारभाव|अनुदान|(?:^|\s)ताप(?:\s|[?।.!]|$)|निवडणूक/iu.test(question);
}

export function selectGrounding(question, history, { search, lang, includeDrafts }) {
  const retrieve = (query) => search(query, { lang, limit: 3, includeDrafts })
    .filter((article) => article.score >= RELEVANCE_FLOOR);
  if (excludedQuestion(question)) return { articles: [], reason: "unsupported" };
  if (!isFollowUp(question)) return { articles: retrieve(question), reason: "no_knowledge" };

  // Walk backwards only across other short follow-ups. Stop at the most recent
  // independent question even if it is unsupported; never resurrect an old topic.
  for (let i = history.length - 2; i >= 0; i -= 2) {
    const anchor = history[i].content;
    if (isFollowUp(anchor)) continue;
    if (excludedQuestion(anchor)) break;
    const articles = retrieve(anchor);
    if (!articles.length) break;
    // Explicitly naming multiple topics stays ambiguous even if article edits
    // change their relative scores.
    if (articles.filter(article => article.exactAliasMatch).length > 1) break;
    if (articles[1] && articles[1].score >= articles[0].score * 0.75) break;
    return { articles: [articles[0]], reason: "follow_up", anchor };
  }
  return { articles: [], reason: "clarification" };
}
