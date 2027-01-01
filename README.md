# CHECKLIST for Android

CHECKLIST keeps your checklists, notes, calendar and finances on your device. Designed by Ákos Nemes using Codex AI.

[Privacy policy](https://akosnemes-art.github.io/CHECKLIST-releases/) · [Latest Android release](https://github.com/akosnemes-art/CHECKLIST-releases/releases/latest) · [All releases](https://github.com/akosnemes-art/CHECKLIST-releases/releases)

The privacy policy is available in English, Hungarian, French, Czech, German and Simplified Chinese. For privacy requests or support, email akosnemes@proton.me. Please keep private data out of public issues.

## Source code

This repository contains the Flutter source for **v0.7.6, build 107**, including the Android and iOS projects, themes and tests. [Download the source ZIP](https://github.com/akosnemes-art/CHECKLIST-releases/archive/refs/heads/main.zip) or clone the main branch.

### Run on Android

Use Flutter 3.47.9 with Dart 3.13.7, JDK 17 and Android SDK 36. Connect an Android device or start an emulator. Android 8.0 or newer is required.

```sh
git clone https://github.com/akosnemes-art/CHECKLIST-releases.git
cd CHECKLIST-releases
flutter doctor
flutter pub get
flutter run
```

Use a test device if you already have the official app installed. A local debug build uses a different signing key. Back up your data before changing installations.

To check your changes, run these commands from the project root.

```sh
flutter analyze
flutter test
```

The Dart code lives in [lib](lib), the Android integration in [android/app/src](android/app/src) and the iPhone integration in [ios/Runner](ios/Runner). See the [iPhone setup guide](IOS_INSTALL.md) for Xcode signing.

### Forks and releases

The official release keys and local SDK configuration are private. Debug builds do not require the official keys. For your own distribution, use your own application identifiers and signing keys. Update the privacy notices, support contact and donation links to reflect your project.

## Licences

- Original source code is available under the [MIT licence](LICENSE).
- Original artwork and the CHECKLIST logo are available under [CC BY 4.0](ARTWORK.md). Please credit Ákos Nemes and indicate changes.
- Fonts, Material Symbols and other third-party assets retain their own [licences and notices](THIRD_PARTY_NOTICES.md).
