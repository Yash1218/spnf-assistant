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
import { getProvider, RateLimitError, NotConfiguredError } from "./providers/index.js";
import { transcribeMarathi } from "./transcribe.js";

const here = path.dirname(fileURLToPath(import.meta.url));
const app = express();
const PORT = process.env.PORT ?? 3000;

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
    provider: process.env.AI_PROVIDER ?? "gemini",
    model: provider.MODEL,
    configured: provider.isConfigured(),
    articles: index.articleCount,
    builtAt: index.builtAt,
    cache: cacheStats(),
  });
});

app.get("/api/articles", (req, res) => {
  const { lang } = req.query;
  const articles = getIndex()
    .articles.filter((a) => !lang || a.lang === lang)
    .map(({ id, lang, title, topic, audience, reviewed }) => ({
      id,
      lang,
      title,
      topic,
      audience,
      reviewed,
    }));
  res.json({ count: articles.length, articles });
});

app.get("/api/articles/:id", (req, res) => {
  const lang = req.query.lang ?? "en";
  const article = getIndex().articles.find(
    (a) => a.id === req.params.id && a.lang === lang,
  );
  if (!article) {
    return res.status(404).json({
      error: "not_found",
      message: `No article "${req.params.id}" in language "${lang}".`,
    });
  }
  const { id, title, topic, audience, reviewed, body } = article;
  res.json({ id, lang, title, topic, audience, reviewed, body });
});

app.post("/api/search", (req, res) => {
  const { query, lang, limit } = req.body ?? {};
  if (typeof query !== "string" || query.trim() === "") {
    return res
      .status(400)
      .json({ error: "bad_request", message: "Body must include a non-empty 'query' string." });
  }
  const results = search(query, { lang, limit: limit ?? 5 });
  res.json({ query, results: results.map(({ body, ...rest }) => rest) });
});

app.post(
  "/api/transcribe",
  upload.single("audio"),
  wrap(async (req, res) => {
    if (!req.file?.buffer) {
      return res.status(400).json({ error: "bad_request", message: "Attach a short audio recording as 'audio'." });
    }
    const result = await transcribeMarathi(req.file.buffer, req.file.originalname);
    res.json(result);
  }),
);

app.post(
  "/api/ask",
  wrap(async (req, res) => {
    const { question, history, source } = req.body ?? {};
    if (typeof question !== "string" || question.trim() === "") {
      return res.status(400).json({
        error: "bad_request",
        message: "Body must include a non-empty 'question' string.",
      });
    }
    if (history !== undefined && !Array.isArray(history)) {
      return res
        .status(400)
        .json({ error: "bad_request", message: "'history' must be an array if provided." });
    }

    const started = Date.now();
    const result = await answerQuestion(question.trim(), { history, source });
    res.json({ ...result, latencyMs: Date.now() - started });
  }),
);

// Error handler. Provider-neutral: adapters normalise their own SDK errors
// into RateLimitError / NotConfiguredError before they reach here.
app.use((error, req, res, next) => {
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

try {
  const index = loadIndex();
  const provider = getProvider();
  app.listen(PORT, () => {
    console.log(`\n  SPNF Assistant API - http://localhost:${PORT}`);
    console.log(`  Provider: ${process.env.AI_PROVIDER ?? "gemini"} (${provider.MODEL})`);
    console.log(`  Index: ${index.articleCount} articles, built ${index.builtAt}`);
    if (!provider.isConfigured()) {
      console.log("\n  [!] No API key for this provider - /api/ask will fail.");
      console.log("      Gemini (free): https://aistudio.google.com/apikey");
      console.log("      Then put GEMINI_API_KEY=... in backend/.env");
    }
    console.log("");
  });
} catch (error) {
  console.error(`\n  Startup failed: ${error.message}\n`);
  process.exit(1);
}
