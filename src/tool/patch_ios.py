#!/usr/bin/env python3
"""Add microphone + speech usage descriptions to the iOS Info.plist."""
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
plist = root / "ios/Runner/Info.plist"
if not plist.exists():
    print(f"   Info.plist not found at {plist}; skipping", file=sys.stderr)
    sys.exit(0)

text = plist.read_text()
entries = {
    "NSMicrophoneUsageDescription":
        "The microphone is used so you can recite along and the app can follow your place.",
    "NSSpeechRecognitionUsageDescription":
        "Speech recognition is used to follow your recitation and track your progress.",
}
added = []
for key, val in entries.items():
    if key in text:
        continue
    block = f"\t<key>{key}</key>\n\t<string>{val}</string>\n"
    text = text.replace("</dict>\n</plist>", block + "</dict>\n</plist>", 1)
    added.append(key)

if added:
    plist.write_text(text)
    print("   added iOS keys:", ", ".join(added))
else:
    print("   iOS Info.plist already has usage descriptions")

# Set the iOS display name to the app's brand name.
text = plist.read_text()
if "<key>CFBundleDisplayName</key>" not in text:
    block = "\t<key>CFBundleDisplayName</key>\n\t<string>An-Nur Quran</string>\n"
    text = text.replace("</dict>\n</plist>", block + "</dict>\n</plist>", 1)
    plist.write_text(text)
    print("   set iOS CFBundleDisplayName to 'An-Nur Quran'")
