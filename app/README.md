# SPNF Assistant — Flutter App

Android client. Chat with the assistant online; browse and search the knowledge base offline.

## Run

```bash
cd app
flutter pub get
flutter run
```

The backend must be running (`cd ../backend && npm run dev`).

### Pointing the app at the backend

| Where you're running | `API_BASE` |
|---|---|
| Android emulator | `http://10.0.2.2:3000` (the default — 10.0.2.2 is the emulator's route to your host) |
| Physical phone, same Wi-Fi | Your laptop's LAN IP, e.g. `http://192.168.1.5:3000` |
| Deployed backend | The deployed URL |

```bash
flutter run --dart-define=API_BASE=http://192.168.1.5:3000
```

Find your laptop's IP with `ipconfig` (look for IPv4 under your Wi-Fi adapter). Both devices must be on the same network, and Windows Firewall must allow inbound connections on port 3000.

## Build an APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`. That file can be copied to a phone directly, or shared over Bluetooth/ShareIt — which is how it reaches farmers without a Play Store listing or a data connection.

The receiving phone needs "install from unknown sources" enabled for whichever app is doing the sharing.

## Updating the content

The knowledge base is **bundled into the APK** as `assets/index.json`. After editing any article:

```bash
cd ../backend && npm run build-index
copy index.json ..\app\assets\index.json
cd ../app && flutter run
```

> A content change therefore requires a rebuild. That's the trade-off for offline-first. `docs/02_Requirements.md` N-07 wants over-the-air content updates — that's a v2 item: ship the bundle as a baseline, then fetch newer articles from `GET /api/articles` when online.

## Structure

```
lib/
├── main.dart                  Entry, language preference, theme
├── theme.dart                 Colours and text sizes
├── strings.dart               All UI text, Marathi + English
├── models/article.dart
├── services/
│   ├── content_service.dart   Bundled knowledge base + offline search
│   └── api_service.dart       Backend calls, offline handling
└── screens/
    ├── home_screen.dart       Tab shell, language toggle, offline banner
    ├── chat_screen.dart       The assistant
    ├── learn_screen.dart      Browse and search
    └── article_screen.dart    Article reader
```

## Design decisions

**AI-first.** Ask is tab 0 and the landing screen — no onboarding to get through (`01_Concept.md` §5). Sample questions on the empty state do real work: most users won't know what this can be asked.

**Offline is a design constraint, not a feature.** Content and search are bundled and always work. The AI needs a connection — no on-device LLM is realistic on low-end Android. So when offline, the chat composer is **replaced** rather than disabled: it explains why and offers the Learn tab, instead of leaving a dead input box the user taps at repeatedly.

**Unverified content is visibly marked.** Articles with `reviewed_by: PENDING` carry an amber badge in lists, an amber chip when cited in chat, and a banner on the article itself. Unverified farming guidance must never look identical to verified guidance.

**Large text, high contrast.** Many users are older and reading outdoors (`02_Requirements.md` N-03). Text sizes are set explicitly in `theme.dart` rather than via `fontSizeFactor` — that parameter asserts when any theme style has a null `fontSize`, which crashes at startup. Explicit sizes also leave the user's own system font-scale setting free to apply on top.

**Local search is deliberately simpler than the backend's.** The backend's TF-IDF + alias ranking feeds the model, so its precision determines answer quality; it's tested at 22/22 and is the single source of truth for that path. The app's search only powers the Learn tab, where the user reads the result and can see a poor match for themselves. Duplicating the full ranking in Dart would mean two implementations that must stay in lockstep forever.

**Hand-written markdown renderer.** Articles use a fixed known subset (`##`, bullets, numbered steps, simple tables, `**bold**`), so a small renderer covers it without a dependency and keeps control of Devanagari line height. Switch to a package if articles ever need images or links.

## Tests

```bash
flutter test
```

Ten tests covering offline content loading, Marathi and English search, topic grouping, both languages of UI strings, and two widget tests that boot the app and switch tabs.

The widget tests are worth keeping: they caught a `TextStyle` assertion in the theme that would have crashed the app on every launch.

## Not built yet

- [ ] Structured learning path (`01_Concept.md` §7) — currently flat browsing by topic
- [ ] Streaming answers, for better perceived latency
- [ ] Over-the-air content updates (N-07)
- [ ] Voice input (D-12, deferred to Week 8)
- [ ] Marathi string review by a native speaker — **needed before field visit #1**
