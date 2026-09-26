/**
 * Builds content/../index.json from the markdown articles in content/.
 *
 * Run after adding or editing any article:
 *   npm run build-index
 *
 * The output is a single JSON file the server loads at startup and the Flutter
 * app will eventually bundle as an asset for offline search. Keeping it a plain
 * file — rather than a database — is deliberate: at 50–70 articles the whole
 * corpus is a few hundred KB.
 */

import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import matter from "gray-matter";
import { tokenize, termFrequency, consonantSkeleton } from "../src/text.js";
import { publicationMetadata } from "../src/content-policy.js";

// ESM has no __dirname.
const here = path.dirname(fileURLToPath(import.meta.url));
const CONTENT_DIR = path.join(here, "..", "content");
const OUTPUT_FILE = path.join(here, "..", "index.json");

/** Frontmatter fields every article must define. */
const REQUIRED = ["id", "lang", "title", "topic"];

function buildIndex() {
  if (!fs.existsSync(CONTENT_DIR)) {
    throw new Error(`Content directory not found: ${CONTENT_DIR}`);
  }

  const files = fs
    .readdirSync(CONTENT_DIR)
    .filter((name) => name.endsWith(".md"))
    .sort(); // stable output, so the diff is readable

  if (files.length === 0) {
    throw new Error(`No .md files found in ${CONTENT_DIR}`);
  }

  const articles = [];
  const problems = [];

  for (const file of files) {
    const raw = fs.readFileSync(path.join(CONTENT_DIR, file), "utf8");
    const { data: meta, content: body } = matter(raw);

    for (const field of REQUIRED) {
      if (!meta[field]) problems.push(`${file}: missing "${field}"`);
    }
    if (meta.lang && !["en", "mr"].includes(meta.lang)) {
      problems.push(`${file}: lang must be "en" or "mr", got "${meta.lang}"`);
    }

    const aliases = Array.isArray(meta.aliases) ? meta.aliases : [];
    let publication;
    try {
      publication = publicationMetadata(meta);
    } catch (error) {
      problems.push(`${file}: ${error.message}`);
      continue;
    }
    if (articles.some((a) => a.key === `${meta.id}.${meta.lang}`)) {
      problems.push(`${file}: duplicate id/lang`);
    }

    // Title and aliases are weighted more heavily than body text at query time,
    // so they are tokenised into their own buckets rather than merged in.
    articles.push({
      key: `${meta.id}.${meta.lang}`,
      id: meta.id,
      lang: meta.lang,
      title: meta.title,
      topic: meta.topic,
      audience: meta.audience ?? [],
      ...publication,
      file,
      body: body.trim(),
      titleTokens: tokenize(meta.title),
      aliasTokens: aliases.flatMap((alias) => tokenize(alias)),
      // Consonant skeletons of every Latin-script alias and title word, so
      // inconsistently romanised input still matches. This is what lets a
      // speech recogniser's "jivamrit" reach the Jeevamrut article.
      skeletons: [
        ...new Set(
          [...aliases.flatMap((a) => tokenize(a)), ...tokenize(meta.title)]
            .map(consonantSkeleton)
            .filter(Boolean),
        ),
      ],
      // Exact alias strings, normalised — used for a strong phrase-level boost.
      aliasPhrases: aliases.map((alias) => tokenize(alias).join(" ")).filter(Boolean),
      termFreq: termFrequency(tokenize(body)),
      length: tokenize(body).length,
    });
  }

  if (problems.length > 0) {
    console.error("\nFrontmatter problems:\n");
    for (const problem of problems) console.error(`  - ${problem}`);
    console.error("");
    process.exit(1);
  }

  // Document frequency, for the IDF term in scoring: a word appearing in every
  // article ("शेती", "farming") should count for far less than a rare one.
  const docFreq = Object.create(null);
  for (const article of articles) {
    for (const token of Object.keys(article.termFreq)) {
      docFreq[token] = (docFreq[token] ?? 0) + 1;
    }
  }

  const index = {
    builtAt: new Date().toISOString(),
    articleCount: articles.length,
    docFreq,
    articles,
  };

  fs.writeFileSync(OUTPUT_FILE, JSON.stringify(index, null, 2), "utf8");

  const unreviewed = articles.filter((a) => !a.reviewed).length;
  const sizeKb = (fs.statSync(OUTPUT_FILE).size / 1024).toFixed(1);

  // Console output stays ASCII: the legacy Windows console mangles em-dashes
  // and arrows, and a garbled build log is a bad first impression of the tool.
  console.log(`\n  Indexed ${articles.length} articles -> index.json (${sizeKb} KB)`);
  console.log(`  Languages: ${[...new Set(articles.map((a) => a.lang))].join(", ")}`);
  console.log(`  Vocabulary: ${Object.keys(docFreq).length} terms`);
  if (unreviewed > 0) {
    console.log(`\n  [!] ${unreviewed} article(s) await expert review. Only source-backed/expert-reviewed content is published.\n`);
  } else {
    console.log("");
  }
}

buildIndex();
