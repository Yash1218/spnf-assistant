# Broader farming assistant and voice sessions

## Voice correction — 0.2.1+5

The user reported that the screen remained on “Speak…” after speaking. Hosted transcription still passed the synthetic-audio check. The app now provides a microphone level meter, explicit Send now submission, a lower threshold for quiet speech, a 20-second recording ceiling and an in-session retry button. Missing selected-language TTS no longer prevents recording and displaying an answer. A response-body timeout prevents indefinite transcription downloads. Tests cover quiet speech, continuous noise and missing/invalid amplitude samples. Actual pause detection and speaker playback still require phone validation.

Release: 0.2.0+4, 2026-09-24.

The default answer path now allows general agricultural knowledge, with eligible local SPK/SPNF articles supplied as context. Missing article matches no longer trigger a deterministic refusal. Short symptom replies retain conversation history. `ANSWER_MODE=strict` restores the older article-only policy and deterministic crop intake. Internal source eligibility remains unchanged.

The broader mode is model-generated guidance, not independently verified answers. It does not claim general advice is an SPK recommendation, and does not attach unrelated retrieved articles as citations. Available reading references are returned separately in `suggestedArticles`. It bypasses the old first-turn cache. Exact unsupported treatment doses and invented live data are prohibited by the prompt; this is a model instruction, not a guarantee of correctness.

Live web search, market/weather feeds and full ingestion of the resource catalogue are **not implemented in this release**. The prompt explicitly states that these tools are unavailable. These remain necessary follow-on work for current-data questions and stronger source-backed crop coverage. No paid search subscription was enabled.

## Voice

The microphone opens a continuing session: listen, detect a pause, transcribe, request an answer, speak, and listen again. End, dismiss or background the app to stop. The microphone is closed during playback; the Stop answer button interrupts playback. This is turn-based voice, not simultaneous listening with automatic spoken interruption.

Groq Whisper is preferred when the backend has `GROQ_API_KEY`. The key stays in the private server environment, never the APK. Both English and Marathi are supported by the transcription route. The phone's speech recognizer is a fallback only when hosted transcription is unconfigured and the selected language is available. Selected-language TTS must be available on the phone.

Hosted recording uses a 2.5-second silence interval after detected speech, a 12-second initial-silence timeout and a 40-second turn limit. These are initial settings requiring real-phone/noisy-field testing. Clips are temporary and deleted after transcription. No new voice subscription or n8n service is required; provider quotas still apply.

## Checks

- 25 backend tests passing, including empty retrieval, broader-mode history and draft exclusion.
- 34 Flutter regression tests passing; analyzer clean before release build.
- Live Marathi responses checked for cotton symptoms, a symptom follow-up, intercropping and an Akola price question. The price response acknowledged missing live data. These spot checks do not establish factual accuracy across farming topics; Marathi terminology needs further evaluation.
- Hosted transcription enabled after explicit permission to transfer the Groq key.
- A synthetic English audio question was transcribed exactly through the public endpoint. This validates credentials and transport, not real-phone Marathi accuracy.
- Published APK: [v0.2.0](https://spnf.dhanwardhan.tech/spnf.apk?v=4), SHA-256 `2b3c613e8a13f340c5c627e905435785e400e7b8f0d0942032312f02b690c0d2`; upload hash matched.
- Physical-device microphone, Marathi recognition, end/dismiss races, speaker echo and native fallback remain manual acceptance checks.

Acceptance examples: ask the cotton question from the screenshot, describe what you see, switch to soil preparation, ask for today's price, then use the mic for two turns and end the session. Confirm recording stops when the app is backgrounded and no answer is spoken after ending.
