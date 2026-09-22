/**
 * Shared text normalisation for Marathi + English.
 *
 * Both the index builder and the query path must normalise identically —
 * if they drift apart, retrieval silently stops matching. That is why this
 * lives in one file that both import.
 */

/**
 * Characters we keep: Latin letters, digits, and the Devanagari block
 * (U+0900–U+097F). Everything else becomes a space.
 *
 * Devanagari danda (।) and double danda (॥) are punctuation, not letters,
 * so they are stripped here along with Latin punctuation.
 */
const KEEP = /[^a-z0-9ऀ-ॿ]+/g;
const DANDA = /[।॥]/g;

/**
 * Marathi words carry case endings (विभक्ती प्रत्यय) that a farmer's phrasing
 * will include and an article heading will not — "जीवामृत" vs "जीवामृताचे".
 * Stripping the most common ones lets those match without a real stemmer.
 *
 * Ordered longest-first so that "ासाठी" is tried before "ी".
 */
const MR_SUFFIXES = [
  "ापासून", "ासाठी", "ामध्ये", "ाच्या", "ाचे", "ाची", "ाचा", "ाला", "ाने",
  "ावर", "ात", "ां", "पासून", "मध्ये", "साठी", "वर", "चे", "ची", "चा", "ला",
  "ने", "त", "े", "ा", "ी", "ो",
];

/** Latin plural/verb endings, same idea, applied only to longer tokens. */
const EN_SUFFIXES = ["ing", "ed", "es", "s"];

function stripSuffix(token) {
  // Devanagari
  if (/[ऀ-ॿ]/.test(token)) {
    for (const suffix of MR_SUFFIXES) {
      if (token.length > suffix.length + 2 && token.endsWith(suffix)) {
        return token.slice(0, -suffix.length);
      }
    }
    return token;
  }
  // Latin
  for (const suffix of EN_SUFFIXES) {
    if (token.length > suffix.length + 3 && token.endsWith(suffix)) {
      return token.slice(0, -suffix.length);
    }
  }
  return token;
}

/**
 * Words too common to carry meaning. A query of "what is jeevamrut" should
 * score on "jeevamrut" alone, or every article mentioning "is" competes.
 */
const STOPWORDS = new Set([
  // English
  "a", "an", "the", "is", "are", "was", "were", "be", "been", "am",
  "i", "you", "he", "she", "it", "we", "they", "my", "me", "your",
  "what", "how", "when", "where", "why", "which", "who", "whom",
  "do", "does", "did", "can", "could", "should", "would", "will", "shall",
  "of", "to", "in", "on", "at", "for", "with", "from", "by", "as", "and",
  "or", "but", "if", "then", "than", "so", "that", "this", "these", "those",
  "have", "has", "had", "not", "no", "yes", "about", "into", "there", "here",
  // Marathi
  "आहे", "आहेत", "होते", "होता", "होती", "नाही", "काय", "कसे", "कसा", "कशी",
  "कधी", "कुठे", "का", "कोण", "कोणते", "मी", "तू", "तो", "ती", "ते", "आम्ही",
  "तुम्ही", "माझ", "माझा", "माझी", "आणि", "किंवा", "पण", "म्हणजे", "म्हणून",
  "साठी", "मध्ये", "वर", "खाली", "पासून", "पर्यंत", "हे", "ही", "हा", "या",
  "करावे", "करावी", "करायचे", "लागते", "लागेल", "पाहिजे", "शकतो", "शकते",
]);

/**
 * Normalise raw text into a list of comparable tokens.
 * @param {string} input
 * @returns {string[]}
 */
export function tokenize(input) {
  if (!input) return [];
  return String(input)
    .toLowerCase()
    .replace(DANDA, " ")
    .replace(KEEP, " ")
    .split(/\s+/)
    .filter((token) => token.length > 1 && !STOPWORDS.has(token))
    .map(stripSuffix)
    .filter(Boolean);
}

/**
 * Collapse a token list into a frequency map.
 * @param {string[]} tokens
 * @returns {Record<string, number>}
 */
export function termFrequency(tokens) {
  const frequency = Object.create(null);
  for (const token of tokens) {
    frequency[token] = (frequency[token] ?? 0) + 1;
  }
  return frequency;
}

/**
 * Marathi/Hindi function words as people romanise them.
 *
 * These matter because a phone without Marathi speech recognition falls back
 * to English and transcribes spoken Marathi phonetically — "jivamrit Kaise
 * banvaave". Farmers also type this way, since Devanagari keyboards are
 * awkward. Without this the question is treated as English and answered in
 * English, which is the wrong language for someone who just spoke Marathi.
 *
 * Deliberately function words only (how / what / is / make / for), never
 * content words: those are the reliable signal that the *sentence* is Marathi,
 * and they don't appear in ordinary English questions.
 */
const ROMANISED_MR = new Set([
  "kase", "kasa", "kashi", "kaise", "kay", "kaay", "kiti", "kuthe", "kadhi",
  "ahe", "aahe", "ahet", "aahet", "nahi", "nahin",
  "karave", "karaycha", "karaychi", "karayche", "kara", "karu",
  "banvave", "banvaave", "banvaycha", "banaye", "banane",
  "mhanje", "mhanaje", "sathi", "saathi", "madhe", "madhye",
  "majhya", "maza", "mazi", "tumhi", "amhi", "mala", "tyala",
  "pahije", "lagte", "lagel", "shakto", "shakte", "kase",
  // Common Vidarbha crop and symptom words. These are language markers only;
  // retrieval still requires a reviewed source article before giving advice.
  "kapus", "kapas", "soyabean", "soya", "tur", "toor", "harbhara",
  "santara", "paan", "pan", "pivli", "pili", "kida", "rog",
]);

/**
 * Detect the language to answer in.
 *
 * Devanagari wins outright. Otherwise Latin text is checked for romanised
 * Marathi function words, so spoken-Marathi-transcribed-as-English is still
 * answered in Marathi.
 *
 * @param {string} input
 * @returns {"mr" | "en"}
 */
export function detectLanguage(input) {
  if (!input) return "en";

  const devanagari = (input.match(/[ऀ-ॿ]/g) ?? []).length;
  const latin = (input.match(/[a-zA-Z]/g) ?? []).length;

  // Code-mixed input ("solar pump साठी काय लागेल?") should still answer in
  // Marathi — any meaningful Devanagari presence wins.
  if (devanagari > 0 && devanagari * 3 >= latin) return "mr";

  // Pure Latin: look for romanised Marathi markers. One is enough — these
  // words essentially do not occur in English questions.
  const words = String(input).toLowerCase().split(/[^a-z]+/).filter(Boolean);
  if (words.some((w) => ROMANISED_MR.has(w))) return "mr";

  return "en";
}

/**
 * Consonant skeleton of a Latin-script token, for matching inconsistently
 * romanised Indic words.
 *
 * Romanisation of the same word varies wildly — jeevamrut / jivamrut /
 * jivamrit / jeewamrut are all the same thing, and a speech recogniser will
 * pick whichever it likes. Vowels carry almost all of that variance, so
 * dropping them and normalising a few consonant spellings collapses the
 * variants onto one key:
 *
 *   jeevamrut  -> jvmrt
 *   jivamrit   -> jvmrt
 *   beejamrut  -> bjmrt      (still distinct)
 *   ghanajeevamrut -> gnjvmrt (still distinct)
 *
 * Used only as a weak fallback signal, never as a primary match, because it
 * is deliberately lossy.
 *
 * @param {string} token
 * @returns {string} skeleton, or "" if not Latin script or too short
 */
export function consonantSkeleton(token) {
  if (!token || /[ऀ-ॿ]/.test(token)) return "";

  const skeleton = token
    .toLowerCase()
    // Digraphs first, so "sh" does not become "s"+"h" and then collapse wrong.
    .replace(/ph/g, "f")
    .replace(/[cs]h/g, "c")
    .replace(/kh/g, "k")
    .replace(/gh/g, "g")
    .replace(/th/g, "t")
    .replace(/dh/g, "d")
    .replace(/bh/g, "b")
    .replace(/w/g, "v")
    .replace(/y/g, "")
    // Any h left after the digraph rules is an aspiration marker that
    // romanisers place inconsistently — "acchadana" vs "achhadana". Dropping
    // it makes those collapse to the same skeleton.
    .replace(/h/g, "")
    .replace(/[aeiou]/g, "")
    .replace(/(.)\1+/g, "$1") // collapse doubled consonants
    .replace(/[^a-z]/g, "");

  // Below three consonants the skeleton stops discriminating and starts
  // matching everything.
  return skeleton.length >= 3 ? skeleton : "";
}
