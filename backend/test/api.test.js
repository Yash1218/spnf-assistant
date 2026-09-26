import test, { after, before } from "node:test";
import assert from "node:assert/strict";

// Never call a live provider or write a question log in this HTTP smoke test.
process.env.NODE_ENV = "production";
process.env.ANSWER_MODE = "strict";
process.env.QUERY_LOG = "0";
process.env.CACHE_DISABLED = "1";
process.env.AI_PROVIDER = "groq";
const { app } = await import("../src/server.js");
const { getIndex } = await import("../src/retrieve.js");
// Exercise the actual no-setting default, not an explicitly configured name.
delete process.env.AI_PROVIDER;
let server;
let base;
before(async () => {
  server = app.listen(0, "127.0.0.1");
  await new Promise((resolve, reject) => {
    server.once("listening", resolve);
    server.once("error", reject);
  });
  base = `http://127.0.0.1:${server.address().port}`;
});
after(async () => { await new Promise((resolve) => server.close(resolve)); });
const post = (path, data) => fetch(base + path, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(data) });

test("health reports the actual selected provider and publication availability", async () => {
  const health = await (await fetch(base + "/api/health")).json();
  assert.equal(health.provider, "groq");
  assert.equal(health.eligibleArticles, 10);
  assert.equal(health.draftMode, false);
});
test("public article and search routes exclude drafts", async () => {
  assert.equal((await (await fetch(base + "/api/articles")).json()).count, 10);
  assert.equal((await fetch(base + "/api/articles/jeevamrut?lang=en")).status, 200);
  const originals = getIndex().articles.map(a => a.reviewStatus);
  try {
    for (const article of getIndex().articles) article.reviewStatus = "draft";
    assert.equal((await (await fetch(base + "/api/articles")).json()).count, 0);
    assert.equal((await fetch(base + "/api/articles/jeevamrut?lang=en")).status, 404);
    assert.deepEqual((await (await post("/api/search", { query: "jeevamrut" })).json()).results, []);
  } finally {
    getIndex().articles.forEach((a, i) => { a.reviewStatus = originals[i]; });
  }
});
test("ask returns a Marathi limitation without requiring a provider", async () => {
  const response = await post("/api/ask", { question: "Who won the cricket match?", lang: "mr" });
  assert.equal(response.status, 200);
  const body = await response.json();
  assert.equal(body.outOfScope, true);
  assert.equal(body.model, null);
  assert.match(body.answer, /माहिती/);
});
test("bad history, language, search limits and malformed JSON return 400", async () => {
  for (const input of [{ question: "x", history: [null] }, { question: "x", lang: "invalid" }, { question: "x".repeat(2001) }]) {
    assert.equal((await post("/api/ask", input)).status, 400);
  }
  assert.equal((await post("/api/search", { query: "x", limit: -1 })).status, 400);
  assert.equal((await fetch(base + "/api/ask", { method: "POST", headers: { "Content-Type": "application/json" }, body: "{" })).status, 400);
});
