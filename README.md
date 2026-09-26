# SPNF Assistant

Community Engagement Project (CEP), SSGMCE, Shegaon, Semester 3.

A Marathi-first assistant for **Subhash Palekar Natural Farming**, with English support, voice interaction and offline learning. Its scope is the curated SPNF knowledge base, not unrestricted farming advice.

## Current state

Release 0.2.0 adds broader farming conversations and repeating voice turns. The earlier article-only behavior remains available with `ANSWER_MODE=strict`. See [farming and voice release notes](docs/08_Farming_And_Voice.md) for current scope, checks and limitations; older policy descriptions below describe the strict mode.

- Flutter Android app: chat, Marathi voice input through hosted Whisper, spoken answers, offline article browsing and search.
- Node/Express backend: keyword/alias retrieval, Groq/Gemini/Claude adapters, answer caching and query logs.
- Five topics in Marathi and English (10 articles), source-checked with exact references. **Expert review remains pending.**
- Normal mode includes these source-backed articles in answers, article APIs and offline app browsing; drafts remain excluded.
- An explicit development preview allows testing drafts with visible and spoken warnings. It is disabled in production/release mode.

## Layout

| Path | Purpose |
|---|---|
| [app/](app/README.md) | Flutter Android client and device setup |
| [backend/](backend/README.md) | API, content indexing, configuration and tests |
| [docs/01_Concept.md](docs/01_Concept.md) | Original project concept |
| [docs/02_Requirements.md](docs/02_Requirements.md) | Requirements and original decision register |
| [docs/05_Source_Register.md](docs/05_Source_Register.md) | Source checking and expert review workflow |
| [docs/SPNF_Assistant_Resources.md](docs/SPNF_Assistant_Resources.md) | Research resource catalogue and provenance categories |
| [docs/06_Phase_1.md](docs/06_Phase_1.md) | Implemented reliability policy, tests and remaining limits |

Older planning documents contain historical model, cost and feature assumptions. Use the subproject READMEs for current setup. The resource catalogue identifies material to investigate; it does not by itself verify a claim or approve an article.

## Run locally

Node 20+ and Flutter are required. In separate terminals:

```powershell
cd backend
npm ci
Copy-Item .env.example .env # first setup only; add the selected provider's key
npm run build-index
npm start
```

```powershell
cd app
flutter pub get
flutter run --dart-define=API_BASE=http://10.0.2.2:3000
```

That app command targets an Android emulator. For a USB phone, use `adb reverse tcp:3000 tcp:3000` and the default `http://localhost:3000`. For a phone on Wi-Fi, supply the computer's LAN address. A distributed APK needs a reachable deployed backend URL.

To exercise current draft content locally, set `ALLOW_DRAFT_CONTENT=1` in the backend `.env` and run the debug app with `--dart-define=ALLOW_DRAFT_CONTENT=true`. This is a development preview, not farmer-ready guidance.

## Checks

```powershell
cd backend
npm test
npm run test-retrieval
```

```powershell
cd app
flutter test
flutter analyze
```

Automated backend tests use fake generation or requests that cannot reach a model. They do not evaluate live answer quality. See [Phase 2](docs/07_Phase_2.md) for the source audit and release checks. Expert review and Marathi usability evaluation with real users remain pending.
