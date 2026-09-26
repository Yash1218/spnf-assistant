/**
 * Marathi speech-to-text via Groq's hosted Whisper model.
 *
 * The phone's SpeechRecognizer is deliberately not used here: its available
 * languages depend on a user's device configuration, and an English fallback
 * turns spoken Marathi into unreliable phonetic text. Audio is forwarded in
 * memory only and is never written to the server filesystem.
 */

import { NotConfiguredError, RateLimitError } from "./providers/index.js";

const ENDPOINT = "https://api.groq.com/openai/v1/audio/transcriptions";
const MODEL = process.env.GROQ_TRANSCRIBE_MODEL ?? "whisper-large-v3";

// Domain words improve recognition of uncommon farming terms. The prompt is
// intentionally Marathi because it should guide transcription, not translate.
const MARATHI_FARMING_VOCABULARY =
  "जीवामृत, जिवामृत, बीजामृत, घनजीवामृत, आच्छादन, वाफसा, " +
  "सुभाष पाळेकर, नैसर्गिक शेती, शेण, गोमूत्र, गूळ, डाळीचे पीठ, " +
  "कापूस, सोयाबीन, तूर, हरभरा, संत्रा, कीड, रोग, पेरणी, तयार करणे, वापरणे.";

export function isConfigured() {
  return Boolean(process.env.GROQ_API_KEY);
}

/** @param {Buffer} audio */
export async function transcribeMarathi(audio, filename = "question.m4a", lang = "mr") {
  if (!isConfigured()) {
    throw new NotConfiguredError(
      "GROQ_API_KEY is not set. Add it to backend/.env to use Marathi voice input.",
    );
  }
  if (!Buffer.isBuffer(audio) || audio.length === 0) {
    throw new Error("No audio was received.");
  }

  const form = new FormData();
  const isWav = audio.subarray(0, 4).toString() === 'RIFF' && audio.subarray(8, 12).toString() === 'WAVE';
  form.append("file", new Blob([audio], { type: isWav ? "audio/wav" : "audio/mp4" }), filename);
  form.append("model", MODEL);
  form.append("language", lang);
  form.append("prompt", lang === 'mr' ? MARATHI_FARMING_VOCABULARY : 'Farming conversation: Jeevamrut, Beejamrut, SPNF, cotton, soybean, irrigation.');
  form.append("response_format", "json");
  form.append("temperature", "0");

  const response = await fetch(ENDPOINT, {
    method: "POST",
    headers: { Authorization: `Bearer ${process.env.GROQ_API_KEY}` },
    body: form,
    signal: AbortSignal.timeout(35000),
  });

  if (response.status === 429) {
    throw new RateLimitError("Voice transcription is busy. Please try again shortly.", 15);
  }
  if (!response.ok) {
    const detail = await response.text();
    throw new Error(`Groq transcription error ${response.status}: ${detail}`);
  }

  const data = await response.json();
  const text = String(data.text ?? "").trim();
  if (!text) throw new Error("No speech was recognised. Please try again.");
  return { text, model: MODEL };
}
