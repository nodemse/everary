<p align="center">
  <img src="https://github.com/nodemse/everary/blob/main/assets/icons/full_everary.png?raw=true" alt="Everary Logo" width="150">
</p>

<h1 align="center">Everary</h1>

<p align="center">
  <a href="README.md">🇫🇷 Français</a> &nbsp;|&nbsp; <b>🇺🇸 English</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white" alt="Dart">
  <img src="https://img.shields.io/badge/Platforms-Android%20%7C%20Windows%20%7C%20macOS%20%7C%20Linux-3DDC84" alt="Platforms">
  <img src="https://img.shields.io/github/v/release/nodemse/everary?label=version" alt="Latest version">
  <img src="https://img.shields.io/badge/Languages-127-blue" alt="127 languages">
  <img src="https://img.shields.io/badge/Theme-light%20%2F%20dark-444" alt="Light / dark theme">
</p>

Everary is an app built with Flutter to enrich the spiritual life of a Jehovah's Witness.
It offers a modern experience with a smooth interface, intuitive navigation and practical tools designed to support personal study, meetings, the ministry and day-to-day theocratic organization.

> ⚠️ **Unofficial app.** Everary is an independent project, not affiliated with or endorsed by Watch Tower Bible and Tract Society of Pennsylvania or jw.org.
>
> The publications, videos, audio recordings, images and other content used remain the property of their respective owners and come from jw.org.
>
> Everary does not produce, modify or replace any spiritual content. Its only purpose is to make it easier to access and organize the resources already made available on jw.org.

---

## 📑 Table of contents

- [Overview](#-overview)
- [Screenshots](#-screenshots)
- [Features](#-features)
- [Platforms: phone, tablet and PC](#-platforms-phone-tablet-and-pc)
- [Installation](#-installation)
- [Run the project (developers)](#-run-the-project-developers)
- [Project architecture](#-project-architecture)
- [Technologies](#-technologies)
- [Languages](#-languages)
- [Contributing](#-contributing)
- [Report a bug / suggest an idea](#-report-a-bug--suggest-an-idea)
- [License](#-license)

---

## ✨ Overview

**Everary** is an app designed to support Jehovah's Witnesses in their daily spiritual life.

It aims to:

- Simplify access to useful resources and tools,
- Enrich the study experience with complementary features,
- Offer a modern, fast and pleasant interface,
- Bring everything needed for theocratic organization together in a single app,
- Provide a customizable experience that fits each user's needs.

---

## 📸 Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/en/light/home.jpg" width="180"><br><sub>Home</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/bible.jpg" width="180"><br><sub>Bible</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/publications.jpg" width="180"><br><sub>Publications</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/videos.jpg" width="180"><br><sub>Videos</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/audios.jpg" width="180"><br><sub>Audios</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/en/light/meetings.jpg" width="180"><br><sub>Meetings</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/conventions.jpg" width="180"><br><sub>Conventions</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/predication.jpg" width="180"><br><sub>Ministry</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/personal.jpg" width="180"><br><sub>Personal</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/search.jpg" width="180"><br><sub>Search</sub></td>
  </tr>
</table>

---

## 🚀 Features

### 📖 Reading and study
- **Bible** (translations available in many languages): chapter reading, footnotes, cross-references, commentaries, research guide, verse version comparison.
- **Publications** (JWPUB files): download, manual import, menu navigation, in-publication search. Publications that are not downloaded can be opened directly on **WOL** or **jw.org**.
- **Daily text** and a selection of **articles**, with the latest from jw.org.
- **Teaching Toolbox**, **Favorites**, **Frequently used** and **What's new** items on the home page.
- Text size, light / dark theme, highlighting (including in pop-up windows) and in-page search.

### 📚 Library
- Publications, videos and audios sorted by category.
- **PDF import**: import any PDF and file it in the category of your choice, with automatic detection of the title and year.
- **Downloads** and **Updates**.
- Choose the language of a publication or media item.
- Search across the whole library.

### 🔎 Search
A unified search with dedicated tabs: All, Bible, Publications, Verses, Videos, Audios, Images, Notes, Input fields, Dictionary, Wikipedia and Watchtower Online Library.

### 📝 Notes and personal study
- **Rich-text notes**: bold, italic, lists, **image** insertion and a formatting toolbar. Linked to **Categories** and to the input fields in documents.
- Audio/video **playlists** with trimming and a dedicated player.
- **Backup / transfer** of your personal data (export, import, Google Drive sync).

### 🎬 Audio, Video and Image
- **Audio** player with lyrics, background playback and lock-screen controls.
- **Video** player with **subtitles**, full screen and offline download.
- **Secondary display** mode to show content on a second screen on PC: images, videos and Bible verses.

### 🏠 Ministry and local congregation life
- Personal **status** (publisher, pioneer…), hour goals and **monthly report**.
- **Bible studies**, **Return visits**, reading sessions linked to documents.
- **Territory**, **Letters and QR codes**.
- **People and contacts**, local congregation records, meeting **assistants** / assignments.
- Contact import from the device.

### ⚙️ Miscellaneous
- Interface in **127 languages**.
- Deep links (jw.org links open directly in the app), notifications for the daily text, Bible reading and the ministry report.
- Built-in **feedback / suggestions** page.
- Release notes and a **debug** page for testers.

> This list evolves with the app: check the release notes in **Settings → Release notes**.

---

## 💻 Platforms: phone, tablet and PC

Everary is **adaptive**: the interface automatically adjusts to the screen size.

| Device | Systems | Highlights |
|---|---|---|
| 📱 **Phone** | Android | Bottom navigation bar, one-handed reading, floating audio controls. |
| 📲 **Tablet** | Android | Wider layout, more items on screen, portrait and landscape orientation. |
| 🖥️ **PC** | Windows, macOS, Linux | Wide layout, navigation sidebar, file drag and drop, mouse/keyboard shortcuts, secondary display. |

> ℹ️ iOS (iPhone / iPad) is not available for now.

---

## 📥 Installation

<!-- DOWNLOADS:START (generated by scripts/sync_version_refs.py, do not edit by hand) -->
Latest version: **2.1.11** — all versions are on the [**Releases**](https://github.com/nodemse/everary/releases) page.

| Platform | File | Download |
|---|---|---|
| 🤖 Android (phone / tablet) | `everary-2-1-11-arm64-v8a.apk` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11-arm64-v8a.apk) |
| 🪟 Windows | `everary-2-1-11.msix` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11.msix) |
| 🪟 Windows (installeur .exe) | `everary-2-1-11-windows-setup.exe` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11-windows-setup.exe) |
| 🪟 Windows (portable, .exe unique) | `everary-2-1-11-windows-portable.exe` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11-windows-portable.exe) |
| 🍎 macOS | `everary-2-1-11.dmg` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11.dmg) |
| 🐧 Linux | `everary-2-1-11.AppImage` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11.AppImage) |
<!-- DOWNLOADS:END -->

### Android
1. Download the `.apk` file to your phone or tablet.
2. Open it. If Android asks, allow **installing apps from unknown sources** for your browser or file manager.
3. Install it, then launch Everary.

### Windows

1. Download the `.msix` file and the `everary.cer` certificate ([Releases](https://github.com/nodemse/everary/releases/latest) page).
2. **One time only**: double-click `everary.cer` → **Install Certificate** → **Local Machine** → **Place all certificates in the following store** → **Trusted People** → **Finish** (administrator rights needed). This avoids the "publisher certificate could not be verified" error: the app is not signed by a paid authority.
3. Double-click the `.msix` file, then **Install**.
4. Open Everary from the Start menu. Later updates are done from within the app.

### macOS
1. Open the `.dmg` file and drag **Everary** into the **Applications** folder.
2. On first launch, if macOS blocks the app (unidentified developer), **right-click → Open**.

### Linux
Requirements: a GTK 3 environment and **WebKitGTK 4.1** (`libwebkit2gtk-4.1-0` on Debian/Ubuntu, `webkit2gtk4.1` on Fedora). `libmpv` is already bundled in the AppImage.

**Easiest:** download `everary-2-1-2-linux.tar.gz` (it keeps the executable permission), extract it (`tar xzf everary-2-1-2-linux.tar.gz`) and run the AppImage.

If you downloaded the `.AppImage` directly, the browser removes the executable permission ("Permission denied" error): right-click → **Properties** → **Permissions** → *Allow executing*, or:

```bash
chmod +x everary-2-1-11.AppImage
./everary-2-1-11.AppImage
```

On first launch, Everary adds itself to the applications menu (icon and launcher in `~/.local/share`) and then updates itself automatically. Keep the AppImage in a writable folder (for example `~/Applications`, not `/opt`) so the update can replace it.

---

## 🛠️ Run the project (developers)

### Requirements
- [Flutter](https://docs.flutter.dev/get-started/install) (stable channel, with a recent Dart version)
- Android Studio or VS Code with the Flutter / Dart extensions
- For PC: enable the platform you want
  ```bash
  flutter config --enable-windows-desktop
  flutter config --enable-macos-desktop
  flutter config --enable-linux-desktop
  ```

### Steps

```bash
# 1. Clone the repository
git clone https://github.com/nodemse/everary.git
cd everary

# 2. Install dependencies
flutter pub get

# 3. Run the app
flutter run                 # connected Android device / emulator
flutter run -d windows      # or: macos / linux
```

> The file `lib/core/constants/keys.dart` (API keys) is not versioned. Copy `lib/core/constants/keys.dart.example` to `keys.dart` and fill in your own values.

### Build a release

```bash
flutter build apk --release        # Android  (.apk)
flutter build windows --release    # Windows
flutter build macos --release      # macOS
flutter build linux --release      # Linux
```

New releases are built and published automatically by GitHub Actions when the version in `pubspec.yaml` changes.

---

## 🧱 Project architecture

The code is organized **by feature**:

```
lib/
├─ main.dart
├─ app/        startup, navigation (shell), app services
├─ core/       API, constants, theme (app_colors, app_dimens), utilities, WebView
├─ data/       databases, models, repositories, controllers, JWPUB queries (jwpub/)
├─ features/   audio, bible, daily_text, document, feedback, home, library, notes,
│              personal, playlists, predication, publication, search, settings,
│              video, workship…
├─ shared/     shared widgets, dialogs and actions
├─ i18n/       translations (generated)
└─ generated/  generated files
```

Conventions: colors in `AppColors`, spacing and radii in `AppSpacing` / `AppRadius`, screen logic in `*Controller` classes.

---

## 🧰 Technologies

- **Flutter / Dart** — cross-platform interface (mobile, tablet, PC)
- **SQLite** (`sqflite`) — JWPUB publication databases and personal data
- **media_kit**, **audio_service** — audio / video playback, background playback
- **WebView** — displaying publication documents
- **dio** — network requests, downloads
- **share_plus**, **permission_handler**, **file_picker**, **desktop_drop** — sharing, permissions, files, drag and drop

---

## 🌍 Languages

The app is available in **127 languages**:

- Afrikaans
- Albanian
- Amharic
- Arabic
- Armenian
- Assamese
- Aymara
- Azerbaijani
- Bambara
- Basque
- Bengali
- Bislama
- Bulgarian
- Burmese
- Cantonese
- Catalan
- Chichewa
- Chinese (Simplified)
- Chinese (Traditional, Hong Kong)
- Chinese (Traditional, Taiwan)
- Croatian
- Czech
- Danish
- Dutch
- English
- Estonian
- Ewe
- Fijian
- Finnish
- French
- Galician
- Ganda
- Georgian
- German
- Greek
- Guarani
- Gujarati
- Haitian Creole
- Hausa
- Hebrew
- Herero
- Hindi
- Hiri Motu
- Hungarian
- Icelandic
- Igbo
- Indonesian
- Inuktitut
- Irish
- Italian
- Japanese
- Javanese
- Kannada
- Kazakh
- Khmer
- Kikuyu
- Kinyarwanda
- Kirundi
- Kongo
- Korean
- Kuanyama
- Kyrgyz
- Lao
- Latvian
- Lingala
- Lithuanian
- Luba-Katanga
- Luxembourgish
- Macedonian
- Malagasy
- Malay
- Malayalam
- Maltese
- Maori
- Marathi
- Mongolian
- Nepali
- North Ndebele
- Norwegian (Bokmål)
- Odia
- Oromo
- Persian
- Polish
- Portuguese
- Punjabi
- Quechua
- Romanian
- Russian
- Samoan
- Sango
- Scottish Gaelic
- Serbian
- Shona
- Sinhala
- Slovak
- Slovenian
- Somali
- South Ndebele
- Southern Sotho
- Spanish
- Swahili
- Swati
- Swedish
- Tagalog
- Tahitian
- Tajik
- Tamil
- Tatar
- Telugu
- Thai
- Tigrinya
- Tongan
- Tsonga
- Tswana
- Turkish
- Turkmen
- Twi
- Ukrainian
- Urdu
- Uyghur
- Uzbek
- Venda
- Vietnamese
- Welsh
- Xhosa
- Yoruba
- Zulu

The language is set automatically from the device language, but can be changed at any time in **Settings**.

This README is available in: [🇫🇷 Français](README.md) · [🇺🇸 English](README.en.md)

---

## 🤝 Contributing

Feedback and suggestions are welcome.

If you have an idea for improvement or run into a problem, feel free to open an issue or use the **Feedback** page built into the app.

Code contributions can be proposed through a Pull Request and will be reviewed case by case.

---

## 🐞 Report a bug / suggest an idea

- Open an **issue**: https://github.com/nodemse/everary/issues
- If possible, include:
  - Your device (phone, tablet or PC)
  - The operating system
  - The Everary version
  - The steps to reproduce the problem
  - A screenshot if needed
- You can also use the **Feedback** page built into the app.

---

## 📄 License

Everary's source code is released under the [MIT license](LICENSE): you are free to use, modify and redistribute it, as long as you keep the copyright notice.

The publications, videos, audio recordings, images and other content used remain the property of their respective owners and come from jw.org.
>
> Everary does not produce, modify or replace any spiritual content. Its only purpose is to make it easier to access and organize the resources already made available on jw.org.

---

## 📑 Table of contents

- [Overview](#-overview)
- [Screenshots](#-screenshots)
- [Features](#-features)
- [Platforms: phone, tablet and PC](#-platforms-phone-tablet-and-pc)
- [Installation](#-installation)
- [Run the project (developers)](#-run-the-project-developers)
- [Project architecture](#-project-architecture)
- [Technologies](#-technologies)
- [Languages](#-languages)
- [Contributing](#-contributing)
- [Report a bug / suggest an idea](#-report-a-bug--suggest-an-idea)
- [License](#-license)

---

## ✨ Overview

**Everary** is an app designed to support Jehovah's Witnesses in their daily spiritual life.

It aims to:

- Simplify access to useful resources and tools,
- Enrich the study experience with complementary features,
- Offer a modern, fast and pleasant interface,
- Bring everything needed for theocratic organization together in a single app,
- Provide a customizable experience that fits each user's needs.

---

## 📸 Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/en/light/home.jpg" width="180"><br><sub>Home</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/bible.jpg" width="180"><br><sub>Bible</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/publications.jpg" width="180"><br><sub>Publications</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/videos.jpg" width="180"><br><sub>Videos</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/audios.jpg" width="180"><br><sub>Audios</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/en/light/meetings.jpg" width="180"><br><sub>Meetings</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/conventions.jpg" width="180"><br><sub>Conventions</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/predication.jpg" width="180"><br><sub>Ministry</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/personal.jpg" width="180"><br><sub>Personal</sub></td>
    <td align="center"><img src="docs/screenshots/en/light/search.jpg" width="180"><br><sub>Search</sub></td>
  </tr>
</table>

---

## 🚀 Features

### 📖 Reading and study
- **Bible** (translations available in many languages): chapter reading, footnotes, cross-references, commentaries, research guide, verse version comparison.
- **Publications** (JWPUB files): download, manual import, menu navigation, in-publication search. Publications that are not downloaded can be opened directly on **WOL** or **jw.org**.
- **Daily text** and a selection of **articles**, with the latest from jw.org.
- **Teaching Toolbox**, **Favorites**, **Frequently used** and **What's new** items on the home page.
- Text size, light / dark theme, highlighting (including in pop-up windows) and in-page search.

### 📚 Library
- Publications, videos and audios sorted by category.
- **PDF import**: import any PDF and file it in the category of your choice, with automatic detection of the title and year.
- **Downloads** and **Updates**.
- Choose the language of a publication or media item.
- Search across the whole library.

### 🔎 Search
A unified search with dedicated tabs: All, Bible, Publications, Verses, Videos, Audios, Images, Notes, Input fields, Dictionary, Wikipedia and Watchtower Online Library.

### 📝 Notes and personal study
- **Rich-text notes**: bold, italic, lists, **image** insertion and a formatting toolbar. Linked to **Categories** and to the input fields in documents.
- Audio/video **playlists** with trimming and a dedicated player.
- **Backup / transfer** of your personal data (export, import, Google Drive sync).

### 🎬 Audio, Video and Image
- **Audio** player with lyrics, background playback and lock-screen controls.
- **Video** player with **subtitles**, full screen and offline download.
- **Secondary display** mode to show content on a second screen on PC: images, videos and Bible verses.

### 🏠 Ministry and local congregation life
- Personal **status** (publisher, pioneer…), hour goals and **monthly report**.
- **Bible studies**, **Return visits**, reading sessions linked to documents.
- **Territory**, **Letters and QR codes**.
- **People and contacts**, local congregation records, meeting **assistants** / assignments.
- Contact import from the device.

### ⚙️ Miscellaneous
- Interface in **127 languages**.
- Deep links (jw.org links open directly in the app), notifications for the daily text, Bible reading and the ministry report.
- Built-in **feedback / suggestions** page.
- Release notes and a **debug** page for testers.

> This list evolves with the app: check the release notes in **Settings → Release notes**.

---

## 💻 Platforms: phone, tablet and PC

Everary is **adaptive**: the interface automatically adjusts to the screen size.

| Device | Systems | Highlights |
|---|---|---|
| 📱 **Phone** | Android | Bottom navigation bar, one-handed reading, floating audio controls. |
| 📲 **Tablet** | Android | Wider layout, more items on screen, portrait and landscape orientation. |
| 🖥️ **PC** | Windows, macOS, Linux | Wide layout, navigation sidebar, file drag and drop, mouse/keyboard shortcuts, secondary display. |

> ℹ️ iOS (iPhone / iPad) is not available for now.

---

## 📥 Installation

<!-- DOWNLOADS:START (generated by scripts/sync_version_refs.py, do not edit by hand) -->
Latest version: **2.1.11** — all versions are on the [**Releases**](https://github.com/nodemse/everary/releases) page.

| Platform | File | Download |
|---|---|---|
| 🤖 Android (phone / tablet) | `everary-2-1-11-arm64-v8a.apk` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11-arm64-v8a.apk) |
| 🪟 Windows | `everary-2-1-11.msix` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11.msix) |
| 🪟 Windows (installeur .exe) | `everary-2-1-11-windows-setup.exe` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11-windows-setup.exe) |
| 🪟 Windows (portable, .exe unique) | `everary-2-1-11-windows-portable.exe` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11-windows-portable.exe) |
| 🍎 macOS | `everary-2-1-11.dmg` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11.dmg) |
| 🐧 Linux | `everary-2-1-11.AppImage` | [Download](https://github.com/nodemse/everary/releases/download/v2.1.11/everary-2-1-11.AppImage) |
<!-- DOWNLOADS:END -->

### Android
1. Download the `.apk` file to your phone or tablet.
2. Open it. If Android asks, allow **installing apps from unknown sources** for your browser or file manager.
3. Install it, then launch Everary.

### Windows

1. Download the `.msix` file and the `everary.cer` certificate ([Releases](https://github.com/nodemse/everary/releases/latest) page).
2. **One time only**: double-click `everary.cer` → **Install Certificate** → **Local Machine** → **Place all certificates in the following store** → **Trusted People** → **Finish** (administrator rights needed). This avoids the "publisher certificate could not be verified" error: the app is not signed by a paid authority.
3. Double-click the `.msix` file, then **Install**.
4. Open Everary from the Start menu. Later updates are done from within the app.

### macOS
1. Open the `.dmg` file and drag **Everary** into the **Applications** folder.
2. On first launch, if macOS blocks the app (unidentified developer), **right-click → Open**.

### Linux
Requirements: a GTK 3 environment and **WebKitGTK 4.1** (`libwebkit2gtk-4.1-0` on Debian/Ubuntu, `webkit2gtk4.1` on Fedora). `libmpv` is already bundled in the AppImage.

**Easiest:** download `everary-2-1-2-linux.tar.gz` (it keeps the executable permission), extract it (`tar xzf everary-2-1-2-linux.tar.gz`) and run the AppImage.

If you downloaded the `.AppImage` directly, the browser removes the executable permission ("Permission denied" error): right-click → **Properties** → **Permissions** → *Allow executing*, or:

```bash
chmod +x everary-2-1-11.AppImage
./everary-2-1-11.AppImage
```

On first launch, Everary adds itself to the applications menu (icon and launcher in `~/.local/share`) and then updates itself automatically. Keep the AppImage in a writable folder (for example `~/Applications`, not `/opt`) so the update can replace it.

---

## 🛠️ Run the project (developers)

### Requirements
- [Flutter](https://docs.flutter.dev/get-started/install) (stable channel, with a recent Dart version)
- Android Studio or VS Code with the Flutter / Dart extensions
- For PC: enable the platform you want
  ```bash
  flutter config --enable-windows-desktop
  flutter config --enable-macos-desktop
  flutter config --enable-linux-desktop
  ```

### Steps

```bash
# 1. Clone the repository
git clone https://github.com/nodemse/everary.git
cd everary

# 2. Install dependencies
flutter pub get

# 3. Run the app
flutter run                 # connected Android device / emulator
flutter run -d windows      # or: macos / linux
```

> The file `lib/core/constants/keys.dart` (API keys) is not versioned. Copy `lib/core/constants/keys.dart.example` to `keys.dart` and fill in your own values.

### Build a release

```bash
flutter build apk --release        # Android  (.apk)
flutter build windows --release    # Windows
flutter build macos --release      # macOS
flutter build linux --release      # Linux
```

New releases are built and published automatically by GitHub Actions when the version in `pubspec.yaml` changes.

---

## 🧱 Project architecture

The code is organized **by feature**:

```
lib/
├─ main.dart
├─ app/        startup, navigation (shell), app services
├─ core/       API, constants, theme (app_colors, app_dimens), utilities, WebView
├─ data/       databases, models, repositories, controllers, JWPUB queries (jwpub/)
├─ features/   audio, bible, daily_text, document, feedback, home, library, notes,
│              personal, playlists, predication, publication, search, settings,
│              video, workship…
├─ shared/     shared widgets, dialogs and actions
├─ i18n/       translations (generated)
└─ generated/  generated files
```

Conventions: colors in `AppColors`, spacing and radii in `AppSpacing` / `AppRadius`, screen logic in `*Controller` classes.

---

## 🧰 Technologies

- **Flutter / Dart** — cross-platform interface (mobile, tablet, PC)
- **SQLite** (`sqflite`) — JWPUB publication databases and personal data
- **media_kit**, **audio_service** — audio / video playback, background playback
- **WebView** — displaying publication documents
- **dio** — network requests, downloads
- **share_plus**, **permission_handler**, **file_picker**, **desktop_drop** — sharing, permissions, files, drag and drop

---

## 🌍 Languages

The app is available in **127 languages**:

- Afrikaans
- Albanian
- Amharic
- Arabic
- Armenian
- Assamese
- Aymara
- Azerbaijani
- Bambara
- Basque
- Bengali
- Bislama
- Bulgarian
- Burmese
- Cantonese
- Catalan
- Chichewa
- Chinese (Simplified)
- Chinese (Traditional, Hong Kong)
- Chinese (Traditional, Taiwan)
- Croatian
- Czech
- Danish
- Dutch
- English
- Estonian
- Ewe
- Fijian
- Finnish
- French
- Galician
- Ganda
- Georgian
- German
- Greek
- Guarani
- Gujarati
- Haitian Creole
- Hausa
- Hebrew
- Herero
- Hindi
- Hiri Motu
- Hungarian
- Icelandic
- Igbo
- Indonesian
- Inuktitut
- Irish
- Italian
- Japanese
- Javanese
- Kannada
- Kazakh
- Khmer
- Kikuyu
- Kinyarwanda
- Kirundi
- Kongo
- Korean
- Kuanyama
- Kyrgyz
- Lao
- Latvian
- Lingala
- Lithuanian
- Luba-Katanga
- Luxembourgish
- Macedonian
- Malagasy
- Malay
- Malayalam
- Maltese
- Maori
- Marathi
- Mongolian
- Nepali
- North Ndebele
- Norwegian (Bokmål)
- Odia
- Oromo
- Persian
- Polish
- Portuguese
- Punjabi
- Quechua
- Romanian
- Russian
- Samoan
- Sango
- Scottish Gaelic
- Serbian
- Shona
- Sinhala
- Slovak
- Slovenian
- Somali
- South Ndebele
- Southern Sotho
- Spanish
- Swahili
- Swati
- Swedish
- Tagalog
- Tahitian
- Tajik
- Tamil
- Tatar
- Telugu
- Thai
- Tigrinya
- Tongan
- Tsonga
- Tswana
- Turkish
- Turkmen
- Twi
- Ukrainian
- Urdu
- Uyghur
- Uzbek
- Venda
- Vietnamese
- Welsh
- Xhosa
- Yoruba
- Zulu

The language is set automatically from the device language, but can be changed at any time in **Settings**.

This README is available in: [🇫🇷 Français](README.md) · [🇺🇸 English](README.en.md)

---

## 🤝 Contributing

Feedback and suggestions are welcome.

If you have an idea for improvement or run into a problem, feel free to open an issue or use the **Feedback** page built into the app.

Code contributions can be proposed through a Pull Request and will be reviewed case by case.

---

## 🐞 Report a bug / suggest an idea

- Open an **issue**: https://github.com/nodemse/everary/issues
- If possible, include:
  - Your device (phone, tablet or PC)
  - The operating system
  - The Everary version
  - The steps to reproduce the problem
  - A screenshot if needed
- You can also use the **Feedback** page built into the app.

---

## 📄 License

© 2026 Everary. All rights reserved.

The source code, graphic assets, name, logo and visual identity of Everary may not be copied, modified, redistributed or reused without prior written permission.

The publications, videos, audio recordings, images and other content displayed in the app come from jw.org and remain the property of their respective owners.

Everary is an independent, unofficial project.

---

<p align="center">Made by Noam with ❤️ and Flutter</p>
