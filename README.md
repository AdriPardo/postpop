# POSTPOP

Stack the mail. One more round.

POSTPOP is a portrait casual game for iOS and Android, built with Flutter and Flame. A crane swings a parcel over your tower. Tap to drop it. Whatever hangs over the edge falls off and the next parcel is narrower. Land it dead center for a perfect.

## Status

- Stacking round with perfects, combos, fever, pallets after a lost life, and speed with no ceiling
- Novelties one at a time: coin, urgent (double), wind, fragile, heavy, swaying tower
- Adaptive difficulty, tutorial round, daily run
- Levels, titles, achievements, daily and weekly missions, streak, weekly leagues and boards
- Coin shop with parcel skins, cranes and skies, boosters, daily deal
- AdMob (rewarded + interstitial), in-app purchases, push reminders, consent at the splash
- Spanish and English

Still needs store accounts and keys before release: see `docs/LANZAMIENTO.md`. Until AdMob units exist, release builds show no ads; until Firebase keys exist, leagues and stats stay off.

## Install Flutter

Use a current stable Flutter SDK. This foundation was built with **Flutter 3.50.1** (Dart 3.14.0, stable channel). The `pubspec.yaml` SDK constraint is `^3.14.0`.

1. Install Flutter for your OS from [https://docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install). Do not commit the SDK into this repository.
2. Confirm the toolchain:

```bash
flutter --version
flutter doctor
```

3. From the repository root:

```bash
flutter pub get
```

Flame resolves from pub. The lockfile pins Flame **1.38.2**. `material_ui` is the Material library the Flutter 3.50 template uses. `package:flutter/material.dart` is deprecated in that SDK. `flutter_lints` is a dev dependency so `flutter analyze` has a rule set. `path_provider` locates the save file. `audioplayers` plays the original tones in `assets/audio`. `flutter_launcher_icons` is a dev dependency that writes the iOS and Android icons from `assets/branding/app_icon.png`. Ads use `google_mobile_ads` and App Tracking Transparency. Purchases use `in_app_purchase`. Rankings, analytics and push use Firebase, and stay off until `lib/core/firebase_config.dart` has keys.

## Run

Connect a phone or start an emulator, then:

```bash
flutter run
```

The app is portrait only. The iOS target is iPhone and iPad (portrait, full screen). Android `applicationId` and the iOS bundle id are `com.postpopapp.game`. The company name is PostPop. The version is `1.0.0` (`1.0.0+1` in `pubspec.yaml`).

Desktop, web, and a checked-in Flutter SDK are out of scope. Generate those platforms later only if a decision says so.

## Test

```bash
flutter analyze
flutter test
```

Both must pass before a change is treated as done. The environment that landed this foundation ran both clean on Flutter 3.50.1, and also built `flutter build apk --debug` with Android SDK 36. The APK is not committed.

## Layout

```text
lib/core          product constants and route names (no Flame, no Flutter)
lib/rules         stacking round, score, lives, combos, difficulty (no Flutter)
lib/progression   versioned save, coins, challenges, daily rewards, cosmetics, boosters
lib/services      analytics, ad policy, store catalog, audio (no vendor SDK)
lib/shell         bootstrap, menu, HUD, pause, results, meta screens
lib/game          Flame playfield: crane, tower, parcels, effects, tap to drop
assets/audio      original generated tones
assets/branding   source app icon; `dart run flutter_launcher_icons` writes the platform sets
test              rules, save, services, menu, previews, store screenshots
android           applicationId com.postpopapp.game, portrait
ios               bundle id com.postpopapp.game, iPhone and iPad, portrait
Documentation
docs              TestFlight, the store listing, privacy and support pages
fastlane          App Store metadata and screenshots
.github           TestFlight upload and metadata upload
```

Read `Documentation/ARCHITECTURE.md` before adding systems. Read `Documentation/GDD.md` for the product rules. Read `docs/LANZAMIENTO.md` for what is still manual.

## Still manual

Store accounts, AdMob units, the Firebase project and device QA. Everything is listed, in order, in `docs/LANZAMIENTO.md`.
