# ZaraiLink app

Flutter app for Pakistani farmers and buyers: market listings and negotiation, crop advisory (Module 3),
soil analysis (Module 2), on-device leaf disease detection (Module 4), ZaraiReels, market insights,
ZaraiDost chat and voice control (Urdu, English, Punjabi, Saraiki).

## Setup

1. `flutter pub get`
2. Copy `.env.example` to `.env` and fill in the four values. `.env` ships inside the APK, so it holds
   public values only (no backend keys).
3. Firebase config is not in this repo. Run `flutterfire configure` with your own Firebase project to
   generate `lib/firebase_options.dart`, `android/app/google-services.json` and `firebase.json`.
4. `flutter run` / `flutter test`

## Where things are

| Folder | What |
|---|---|
| `lib/` | App code: `core/` (API client, theme, voice, startup), `features/<feature>/` (screens, engine, data) |
| `assets/` | Images, fonts, TFLite disease models, `crop_advisory/` (crop calendar, protection rules, shared with the backend), `disease_context/` |
| `test/` | Flutter tests; `test/module3/` holds the test vectors the backend reuses |
| `zarai_brain/` | ZaraiDost brain (Python). Master copy: the backend copies it, so tell them when it changes |
| `voice_server/`, `voice_eval/` | Voice Studio (speech data collection) and voice model evaluation |
| `tool/` | Dev scripts (crop region data, model input dump) |
