<p align="center">
  <img src="media/icon.png" alt="An-Nur Quran icon" width="120"/>
</p>

<h1 align="center">An-Nur Quran</h1>
<p align="center"><i>Your hifz companion & daily Quran.</i></p>

A cross-platform (Android & iPhone) Quran **memorization** app built with Flutter.
Memorize the classic madrasa way — today's **Sabak, Sabqi & Manzil** on one screen —
read authentic page-accurate Mushaf layouts, recite aloud with a voice listener,
and download translations & tafsir in many languages. Everything is stored
**on your device**. No account. Fully **open-source and free**.

<p align="center">
  <img src="media/demo.gif" alt="App walkthrough" width="280"/>
</p>

---

## ✨ Features

- **Today — daily hifz workflow:** Sabak (new lesson), Sabqi (recent revision in
  your current Parah) and Manzil (older revision on a rotating cycle), with a
  streak, line estimates, "Revision only today", Free practice and a diary.
- **Voice listener:** recite aloud and the app follows your place word-by-word.
- **Two authentic Mushaf layouts** (download on demand): **King Fahd 15-line**
  (Uthmani, QCF glyph fonts) and **Taj Indo-Pak 16-line** (Nastaʿleeq).
- **Nazra & Hifz on the same page:** one switch hides the ayahs in place while
  keeping the exact page layout; tap or recite to reveal.
- **Translations & Tafsir (downloadable, not bundled):** Asan Tarjuma & The Noble
  Quran (Mufti Taqi Usmani), Saheeh International, and many languages; tafsir from
  Ibn Kathir, Maʿarif al-Qurʾan, Tazkirul Quran and more. Shown under each ayah /
  in a tap-to-open sheet, cached for offline use.
- **Adaptive layout** for phones, tablets and foldables (multi-column on wide screens).
- **100% on-device** storage, daily reminders, stats, streaks and weak-ayah review.

---

## 📁 Repository layout

| Path | Contents |
|------|----------|
| [`src/`](src/) | Flutter/Dart source (`lib/`, `tool/` build scripts, `test/`, pubspec). |
| [`assets/`](assets/) | On-demand Mushaf data pack (Taj 16-line layout, words, font). |
| [`installers/android/`](installers/android/) | Release APKs. |
| [`installers/ios/`](installers/ios/) | iOS build instructions (needs a Mac + Apple Developer account). |
| [`media/`](media/) | Icon, promo audio, demo and screenshots. |

> Mushaf layouts, scripts and translation/tafsir packs are **downloaded on
> demand** so the installed app stays small.

---

## 📱 Install (Android)

| Device | APK |
|--------|-----|
| Most phones (64-bit, arm64) | [an-nur-quran-v1.0.0-arm64-v8a.apk](installers/android/an-nur-quran-v1.0.0-arm64-v8a.apk) |
| Older 32-bit phones | [an-nur-quran-v1.0.0-armeabi-v7a.apk](installers/android/an-nur-quran-v1.0.0-armeabi-v7a.apk) |

Open the link on your phone, allow "install from unknown sources", and install.
iPhone: see [`installers/ios/`](installers/ios/) — a signed build needs a Mac.

---

## 🛠️ Build from source

```bash
cd src
bash tool/bootstrap.sh        # generates the native android/ios projects + patches
flutter pub get
flutter build apk --release --split-per-abi
```

Requires the Flutter SDK (3.x), JDK 17 and the Android SDK. See
[`src/tool/`](src/tool/) for the bootstrap and platform-patch scripts, and
[`src/tool/icon/`](src/tool/icon/) for regenerating the app icon.

---

## 🧾 Content sources & credits

- **Quran text & audio:** [alquran.cloud](https://alquran.cloud),
  [quran.com API](https://api.quran.com) (text, audio, QCF fonts, King Fahd layout).
- **Taj 16-line layout & Indo-Pak script:** [Quranic Universal Library (QUL)](https://qul.tarteel.ai).
- **Translations:** [fawazahmed0 Quran API](https://github.com/fawazahmed0/quran-api).
- **Tafsir:** [quran.com](https://quran.com) tafsir resources.

Each translation and tafsir remains the property of its author/publisher and is
used here for study and worship.

---

## 📄 License

Code is released under the [MIT License](LICENSE). Quran text, audio, fonts,
Mushaf layouts, translations and tafsir are third-party content under their own
terms — see the LICENSE file's NOTICE.

<p align="center"><sub>Powered by <a href="https://codenexr.com/">Codenexr</a></sub></p>
