# SPNF Assistant — Flutter Android App

Marathi/English chat, voice questions, spoken answers, and offline SPNF learning.

## Setup and connection

```powershell
cd app
flutter pub get
flutter run
```

Start the [backend](../backend/README.md) separately. `API_BASE` is a build-time setting:

| Device | Setup |
|---|---|
| USB-connected physical phone | `adb reverse tcp:3000 tcp:3000`; default `http://localhost:3000` |
| Android emulator | `--dart-define=API_BASE=http://10.0.2.2:3000` |
| Phone on the same Wi-Fi | `--dart-define=API_BASE=http://YOUR_LAN_IP:3000`; allow the port through the firewall |
| Distributed APK | Supply a reachable HTTPS backend URL |

```powershell
flutter build apk --release --dart-define=API_BASE=https://YOUR_BACKEND
```

APK output: `build/app/outputs/flutter-apk/app-release.apk`.

## Content and development preview

The bundled `assets/index.json` makes articles and search available offline. Normal builds show only `source-backed` or `expert-reviewed` articles. All five current topics (10 language variants) are source-backed and available in Learn. Expert review remains pending. The backend declines questions without eligible content.

For local development with the draft corpus:

```powershell
flutter run --dart-define=ALLOW_DRAFT_CONTENT=true
```

Also set `ALLOW_DRAFT_CONTENT=1` in the backend `.env` and restart it. The app shows a development warning; draft answers carry a warning in their spoken text. **Release apps ignore the draft flag.** Source-backed articles still carry expert-review warnings. Named sources and page/section references appear in the article reader when available.

After editing content:

```powershell
cd ../backend
npm run build-index
Copy-Item index.json ../app/assets/index.json
cd ../app
flutter run
```

Content updates require an APK rebuild; background content sync is not implemented.

## Chat and voice

- The app sends the selected UI language and up to six previous conversation pairs.
- Unsupported questions receive a limitation response; ambiguous short follow-ups ask for a topic.
- Marathi audio is recorded temporarily, uploaded to the backend's Groq Whisper endpoint and removed locally after transcription. Cloud transcription requires connectivity.
- Android text-to-speech reads articles and answers; Marathi voice availability depends on the installed device voice pack.
- Voice questions receive an automatic spoken answer. Review warnings are part of answer text and are read aloud.
- The old native-recognizer service remains in the repository, but the active chat flow uses hosted Whisper.

## Structure and checks

`lib/screens/` contains chat, learning and article UI. `lib/services/` contains API access, local content, recording and speech. `lib/models/article.dart` carries review status and provenance. `lib/strings.dart` holds bilingual UI text.

```powershell
flutter test
flutter analyze
```

Tests cover local search with explicit draft fixtures, draft exclusion, review-status handling, speech text and basic screens. They do not exercise a microphone, live transcription or real AI generation. Marathi wording and voice behavior still need device/native-speaker review before a farmer demonstration.
