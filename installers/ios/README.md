# iPhone / iPad build

A distributable iPhone build (a signed `.ipa`) can only be produced on **macOS**
with **Xcode** and an **Apple Developer account**. This repository ships the
Flutter source and the iOS patch script, so the build is ready the moment you
have those.

```bash
cd ../../src
bash tool/bootstrap.sh          # generates ios/ and applies tool/patch_ios.py
flutter build ipa --release
```

`tool/patch_ios.py` sets the display name to **An-Nur Quran** and adds the
microphone & speech-recognition usage descriptions. Open
`src/ios/Runner.xcworkspace` in Xcode to set your signing team, then Archive →
Distribute, or use `flutter build ipa`. Drop a 1024×1024 PNG (no alpha) into the
`AppIcon` asset for the store icon — see `src/tool/icon/`.
