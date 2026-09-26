/**
 * SPNF Assistant API.
 *
 *   GET  /api/health          - liveness, provider, index stats, cache stats
 *   GET  /api/articles        - all article metadata (for the Flutter bundle)
 *   GET  /api/articles/:id    - one article's full text  (?lang=mr|en)
 *   POST /api/search          - retrieval only, no model call, no cost
 *   POST /api/ask             - grounded answer
 *
 * /api/search exists so retrieval can be tested and tuned for free.
 */

import "dotenv/config";
import express from "express";
import cors from "cors";
import multer from "multer";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadIndex, getIndex, search } from "./retrieve.js";
import { answerQuestion } from "./answer.js";
import { stats as cacheStats } from "./cache.js";
import { getProvider, providerName, RateLimitError, NotConfiguredError } from "./providers/index.js";
import { transcribeMarathi, isConfigured as transcriptionConfigured } from "./transcribe.js";
import { allowDraftContent, isEligible } from "./content-policy.js";
import { validateQuestion, BadRequestError } from "./question.js";

const here = path.dirname(fileURLToPath(import.meta.url));
export const app = express();
const PORT = process.env.PORT ?? 3000;
const HOST = process.env.HOST ?? "0.0.0.0";

app.use(cors());
app.use(express.json({ limit: "1mb" }));
app.use(express.static(path.join(here, "..", "public")));

// Memory-only upload: voice recordings must never be persisted alongside the
// question log. Ten MB covers a short, mono mobile recording comfortably.
const upload = multer({ storage: multer.memoryStorage(), limits: { fileSize: 10 * 1024 * 1024 } });

const wrap = (handler) => (req, res, next) =>
  Promise.resolve(handler(req, res, next)).catch(next);

app.get("/api/health", (req, res) => {
  const index = getIndex();
  const provider = getProvider();
  res.json({
    ok: true,
    provider: providerName(),
    model: provider.MODEL,
    configured: provider.isConfigured(),
    transcriptionConfigured: transcriptionConfigured(),
    answerMode: process.env.ANSWER_MODE === 'strict' ? 'strict' : 'farming',
    articles: index.articleCount,
    eligibleArticles: index.articles.filter(isEligible).length,
    draftMode: allowDraftContent(),
    builtAt: index.builtAt,
    cache: cacheStats(),
  });
});

app.get("/api/articles", (req, res) => {
  const { lang } = req.query;
  const articles = getIndex()
    .articles.filter((a) => !lang || a.lang === lang)
    .filter((a) => allowDraftContent() || isEligible(a))
    .map(({ id, lang, title, topic, audience, reviewed, reviewStatus, references }) => ({
      id,
      lang,
      title,
      topic,
      audience,
      reviewed,
      reviewStatus,
      references,
    }));
  res.json({ count: articles.length, articles });
});

app.get("/api/articles/:id", (req, res) => {
  const lang = req.query.lang ?? "en";
  const article = getIndex().articles.find(
    (a) => a.id === req.params.id && a.lang === lang && (allowDraftContent() || isEligible(a)),
  );
  if (!article) {
    return res.status(404).json({
      error: "not_found",
      message: `No article "${req.params.id}" in language "${lang}".`,
    });
  }
  const { id, title, topic, audience, reviewed, reviewStatus, references, body } = article;
  res.json({ id, lang, title, topic, audience, reviewed, reviewStatus, references, body });
});

app.post("/api/search", (req, res) => {
  const { query, lang, limit } = req.body ?? {};
  if (typeof query !== "string" || query.trim() === "") {
    return res
      .status(400)
      .json({ error: "bad_request", message: "Body must include a non-empty 'query' string." });
  }
  if (query.length > 2000 || (lang !== undefined && !["mr", "en"].includes(lang)) ||
      (limit !== undefined && (!Number.isInteger(limit) || limit < 1 || limit > 20))) {
    return res.status(400).json({ error: "bad_request", message: "Use a query up to 2000 characters, lang mr/en and limit 1–20." });
  }
  const results = search(query, { lang, limit: limit ?? 5, includeDrafts: allowDraftContent() });
  res.json({ query, results: results.map(({ body, ...rest }) => rest) });
});

app.post(
  "/api/transcribe",
  upload.single("audio"),
  wrap(async (req, res) => {
    if (!req.file?.buffer) {
      return res.status(400).json({ error: "bad_request", message: "Attach a short audio recording as 'audio'." });
    }
    const lang = req.body.lang ?? 'mr';
    if (!['mr', 'en'].includes(lang)) return res.status(400).json({message:'lang must be mr or en'});
    const result = await transcribeMarathi(req.file.buffer, req.file.originalname, lang);
    res.json(result);
  }),
);

app.post(
  "/api/ask",
  wrap(async (req, res) => {
    const { question, ...options } = validateQuestion(req.body ?? {});
    const started = Date.now();
    const result = await answerQuestion(question, options);
    res.json({ ...result, latencyMs: Date.now() - started });
  }),
);

// Error handler. Provider-neutral: adapters normalise their own SDK errors
// into RateLimitError / NotConfiguredError before they reach here.
app.use((error, req, res, next) => {
  if (error instanceof BadRequestError || error.type === "entity.parse.failed") {
    return res.status(400).json({ error: "bad_request", message: error instanceof BadRequestError ? error.message : "Invalid JSON body." });
  }
  if (error.type === "entity.too.large" || error.code === "LIMIT_FILE_SIZE") {
    return res.status(413).json({ error: "too_large", message: "Request exceeds the size limit." });
  }
  if (error instanceof NotConfiguredError) {
    console.error("Provider not configured:", error.message);
    return res.status(500).json({ error: "not_configured", message: error.message });
  }
  if (error instanceof RateLimitError) {
    // The user-facing text is bilingual: the client shows it verbatim, and a
    // rate limit is most likely to be hit during a live demo.
    return res.status(429).json({
      error: "rate_limited",
      retryAfterSeconds: error.retryAfterSeconds,
      message:
        "थोडा वेळ थांबा, आणि पुन्हा विचारा. / Too many questions right now — please wait a moment and ask again.",
    });
  }
  if (error?.name === "TypeError" && String(error.message).includes("fetch")) {
    return res.status(503).json({
      error: "upstream_unreachable",
      message: "Could not reach the AI service. Check the internet connection.",
    });
  }

  console.error("Unhandled error:", error);
  res.status(500).json({ error: "internal_error", message: error.message ?? "Something went wrong." });
});

export function startServer() {
  try {
    const index = loadIndex();
    const provider = getProvider();
    return app.listen(PORT, HOST, () => {
      console.log(`\n  SPNF Assistant API - http://${HOST}:${PORT}`);
      console.log(`  Provider: ${providerName()} (${provider.MODEL})`);
      console.log(`  Draft preview: ${allowDraftContent() ? "ON - development only" : "OFF"}`);
      console.log(`  Index: ${index.articleCount} articles, built ${index.builtAt}`);
      if (!provider.isConfigured()) {
        console.log(`\n  [!] No API key for ${providerName()} - grounded generation is unavailable.`);
        console.log("      Configure the selected provider in backend/.env; see .env.example.");
      }
      console.log("");
    });
  } catch (error) {
    console.error(`\n  Startup failed: ${error.message}\n`);
    process.exit(1);
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  startServer();
}
