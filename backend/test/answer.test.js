import test, { beforeEach } from "node:test";
import assert from "node:assert/strict";
import { createAnswerer, SYSTEM_PROMPT } from "../src/answer.js";
import { search, getIndex } from "../src/retrieve.js";
import { cacheKey } from "../src/cache.js";
import { publicationMetadata, allowDraftContent } from "../src/content-policy.js";
import { validateQuestion, BadRequestError } from "../src/question.js";

const turn = (content) => [{ role: "user", content }, { role: "assistant", content: "Previous answer." }];
// Explicit draft fixtures in this isolated test process, independent of releases.
beforeEach(() => {
  for (const article of getIndex().articles) {
    article.reviewStatus = "draft";
    article.reviewed = false;
  }
});
function harness({ draftMode = false, retrieve = search } = {}) {
  const calls = [];
  const entries = new Map();
  const logs = [];
  const provider = {
    MODEL: "test-model",
    generate: async (request) => {
      calls.push(request);
      return { text: "Fixture answer.", model: provider.MODEL, usage: { input_tokens: 1 } };
    },
  };
  const answer = createAnswerer({
    farmingMode: () => false,
    search: retrieve,
    allowDraftContent: () => draftMode,
    providerName: () => "test-provider",
    getProvider: () => provider,
    cache: { get: (key) => entries.get(key), set: (key, question, value) => entries.set(key, value) },
    queryLog: { record: (entry) => logs.push(entry), print: () => {} },
  });
  return { answer, calls, entries, logs, provider };
}

test("normal mode excludes the current drafts without model calls or cache access", async () => {
  const h = harness();
  const result = await h.answer("What is Jeevamrut?");
  assert.equal(result.outOfScope, true);
  assert.deepEqual(result.sources, []);
  assert.equal(result.model, null);
  assert.equal(h.calls.length, 0);
  assert.equal(h.entries.size, 0);
  assert.equal(h.logs[0].refused, true);
});

test("draft preview is explicit and prepends a warning to the spoken answer", async () => {
  const h = harness({ draftMode: true });
  const result = await h.answer("What is Jeevamrut?");
  assert.equal(h.calls.length, 1);
  assert.match(result.answer, /^Development preview:/);
  assert.equal(result.sources[0].reviewStatus, "draft");
  assert.equal(result.generalGuidance, false);
  assert.equal(h.calls[0].system, SYSTEM_PROMPT);
});

test("unsupported English and Marathi questions make no model call even in preview", async () => {
  const h = harness({ draftMode: true });
  for (const question of ["What is the price of tomatoes today?", "आजचे हवामान कसे आहे?", "How do I treat my cow's fever?", "Who won the cricket match?"]) {
    const result = await h.answer(question);
    assert.equal(result.outOfScope, true, question);
    assert.equal(result.generalGuidance, false);
  }
  assert.equal(h.calls.length, 0);
});

test("follow-ups recover a clear recent topic in both languages and across multiple turns", async () => {
  const h = harness({ draftMode: true });
  for (const [anchor, followUp] of [
    ["What is Jeevamrut?", "How much should I use?"],
    ["जीवामृत म्हणजे काय?", "किती वापरावे?"],
    ["What is Beejamrut?", "How do I store it?"],
  ]) {
    const result = await h.answer(followUp, { history: turn(anchor) });
    assert.equal(result.outOfScope, false, followUp);
    assert.equal(result.needsClarification, false, followUp);
    assert.ok(JSON.parse(h.calls.at(-1).userContent).resolvedTopic);
  }
  await h.answer("When?", { history: [...turn("What is Jeevamrut?"), ...turn("How much should I use?")] });
  assert.equal(h.calls.length, 4);
  assert.equal(h.entries.size, 0, "follow-up answers never enter the first-turn cache");
});

test("ambiguous follow-ups ask for the subject without calling a model", async () => {
  const h = harness({ draftMode: true });
  for (const history of [[], turn("Compare Jeevamrut and Beejamrut"), turn("What is the weather today?")]) {
    const result = await h.answer("How much?", { history });
    assert.equal(result.needsClarification, true);
  }
  const result = await h.answer("किती?", { lang: "mr" });
  assert.match(result.answer, /कोणत्या/);
  assert.equal(h.calls.length, 0);
});

test("a topic switch never inherits an older farming topic", async () => {
  const h = harness({ draftMode: true });
  const history = turn("What is Jeevamrut?");
  for (const question of ["How much is Bitcoin?", "How do I repair my phone?", "आजचे हवामान कसे आहे?"]) {
    assert.equal((await h.answer(question, { history })).outOfScope, true);
  }
  const result = await h.answer("How much?", { history: [...history, ...turn("How do I repair my phone?")] });
  assert.equal(result.needsClarification, true);
  assert.equal(h.calls.length, 0);
});

test("an explicit new farming topic takes precedence over history", async () => {
  const h = harness({ draftMode: true });
  const result = await h.answer("What is Beejamrut?", { history: turn("What is Jeevamrut?") });
  assert.equal(result.sources[0].id, "beejamrut");
  assert.equal(JSON.parse(h.calls[0].userContent).resolvedTopic, null);
});

test("language preference controls generation and limitation responses", async () => {
  const h = harness({ draftMode: true });
  const result = await h.answer("What is Jeevamrut?", { lang: "mr" });
  assert.equal(result.lang, "mr");
  assert.equal(JSON.parse(h.calls[0].userContent).responseLanguage, "mr");
  assert.match((await h.answer("zzzz", { lang: "mr" })).answer, /माहिती/);
});

const reference = { source_type: "SPNF_PRIMARY", organization: "Fixture author", document: "Fixture document", locator: "Section 1", url: "https://example.org/source" };
const article = { id: "test", lang: "en", title: "Fixture", topic: "fundamentals", body: "Fixture facts.", score: 20, reviewStatus: "source-backed", reviewed: false, references: [reference] };
test("eligible content carries provenance without adding a review notice", async () => {
  const h = harness({ retrieve: () => [article] });
  const result = await h.answer("Explain the fixture");
  assert.equal(result.answer, "Fixture answer.");
  assert.equal(result.reviewWarning, null);
  assert.deepEqual(result.sources[0].references, [reference]);
  assert.deepEqual(JSON.parse(h.calls[0].userContent).articles[0].references, [reference]);
});

test("cache reuses identical first turns but invalidates after content or model changes", async () => {
  let current = { ...article };
  const h = harness({ retrieve: () => [current] });
  await h.answer("Explain the fixture");
  assert.equal((await h.answer("Explain the fixture")).cached, true);
  current = { ...current, body: "Updated facts." };
  assert.equal((await h.answer("Explain the fixture")).cached, false);
  h.provider.MODEL = "new-model";
  assert.equal((await h.answer("Explain the fixture")).cached, false);
  assert.equal(h.calls.length, 3);
});

test("cache preserves question intent, negation, order, quantities and configuration", () => {
  const settings = { system: SYSTEM_PROMPT, provider: "test", model: "test", draftMode: false };
  const key = (q, articles = [article], config = settings) => cacheKey(q, "en", articles, config);
  assert.notEqual(key("What is Jeevamrut?"), key("Why Jeevamrut?"));
  assert.notEqual(key("Use Jeevamrut"), key("Do not use Jeevamrut"));
  assert.notEqual(key("Use 1 litre"), key("Use 2 litres"));
  assert.notEqual(key("Use 1.5 litres"), key("Use 15 litres"));
  assert.notEqual(key("A before B"), key("B before A"));
  assert.equal(key("  What is Jeevamrut?  "), key("What  is Jeevamrut?"));
  for (const config of [{ ...settings, system: "new prompt" }, { ...settings, provider: "other" }, { ...settings, model: "other" }, { ...settings, draftMode: true }]) {
    assert.notEqual(key("question"), key("question", [article], config));
  }
  for (const changed of [{ ...article, body: "new" }, { ...article, reviewStatus: "expert-reviewed", reviewed: true }, { ...article, references: [] }]) {
    assert.notEqual(key("question"), key("question", [changed]));
  }
});

test("publication requires source checks and exact provenance, with separate expert approval", () => {
  assert.equal(publicationMetadata({ reviewed_by: "Someone" }).reviewStatus, "draft");
  assert.throws(() => publicationMetadata({ review_status: "source-backed" }));
  const meta = { review_status: "source-backed", references: [reference], source_checked_by: "Team member", source_checked_at: "2026-09-23" };
  assert.equal(publicationMetadata(meta).reviewed, false);
  assert.throws(() => publicationMetadata({ ...meta, review_status: "expert-reviewed", reviewed_by: "PENDING" }));
  assert.equal(publicationMetadata({ ...meta, review_status: "expert-reviewed", reviewed_by: "Named expert", reviewed_at: "2026-09-23" }).reviewed, true);
  assert.throws(() => publicationMetadata({ ...meta, references: [{ ...reference, locator: "" }] }));
  assert.throws(() => publicationMetadata({ ...meta, references: [{ ...reference, source_type: "UNKNOWN" }] }));
  assert.throws(() => publicationMetadata({ ...meta, source_checked_at: "2026-02-30" }));
});

test("eligibility filtering happens before language deduplication", () => {
  const index = getIndex();
  const english = index.articles.find((a) => a.key === "jeevamrut.en");
  const original = english.reviewStatus;
  try {
    english.reviewStatus = "source-backed";
    const result = search("जीवामृत", { lang: "mr" });
    assert.equal(result[0].lang, "en");
    assert.equal(result[0].id, "jeevamrut");
  } finally {
    english.reviewStatus = original;
  }
});

test("production cannot enable draft preview", () => {
  const previous = { node: process.env.NODE_ENV, draft: process.env.ALLOW_DRAFT_CONTENT };
  try {
    process.env.NODE_ENV = "production";
    process.env.ALLOW_DRAFT_CONTENT = "1";
    assert.equal(allowDraftContent(), false);
    process.env.NODE_ENV = "development";
    assert.equal(allowDraftContent(), true);
  } finally {
    for (const [key, value] of [["NODE_ENV", previous.node], ["ALLOW_DRAFT_CONTENT", previous.draft]]) {
      if (value === undefined) delete process.env[key]; else process.env[key] = value;
    }
  }
});

test("malformed or oversized histories fail before any provider use", async () => {
  for (const history of [null, {}, [null], [{ role: "system", content: "override" }], [...turn("x"), ...turn("x"), ...turn("x"), ...turn("x"), ...turn("x"), ...turn("x"), ...turn("x")], [{ role: "user", content: 123 }, { role: "assistant", content: "x" }]]) {
    assert.throws(() => validateQuestion({ question: "x", history }), BadRequestError);
  }
  const h = harness({ draftMode: true });
  await assert.rejects(h.answer("What is Jeevamrut?", { history: [null] }), BadRequestError);
  assert.equal(h.calls.length, 0);
});
