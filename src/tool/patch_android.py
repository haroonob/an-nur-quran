#!/usr/bin/env python3
"""Inject required permissions into the generated AndroidManifest.xml and
enable core-library desugaring (needed by flutter_local_notifications)."""
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
manifest = root / "android/app/src/main/AndroidManifest.xml"

PERMS = """    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <queries>
        <intent>
            <action android:name="android.speech.RecognitionService"/>
        </intent>
        <intent>
            <action android:name="android.intent.action.VIEW"/>
            <data android:scheme="https"/>
        </intent>
    </queries>
"""

if not manifest.exists():
    print(f"   manifest not found at {manifest}; skipping", file=sys.stderr)
    sys.exit(0)

text = manifest.read_text()
# Set the launcher label to the app's brand name.
if 'android:label="hifzapp"' in text:
    text = text.replace('android:label="hifzapp"', 'android:label="An-Nur Quran"')
    manifest.write_text(text)
    print('   set android:label to "An-Nur Quran"')
# Add the round launcher icon reference.
if "android:roundIcon" not in text and 'android:icon="@mipmap/ic_launcher"' in text:
    text = text.replace(
        'android:icon="@mipmap/ic_launcher"',
        'android:icon="@mipmap/ic_launcher"\n        android:roundIcon="@mipmap/ic_launcher_round"')
    manifest.write_text(text)
    print("   added android:roundIcon")
if "RECORD_AUDIO" not in text:
    text = text.replace("<manifest", "<manifest", 1)
    # insert permissions right after the opening <manifest ...> tag
    text = re.sub(r"(<manifest[^>]*>\n)", r"\1" + PERMS, text, count=1)
    manifest.write_text(text)
    print("   patched AndroidManifest.xml with permissions")
else:
    print("   AndroidManifest.xml already has permissions")

# --- enable desugaring in app/build.gradle(.kts) ---
for name in ("android/app/build.gradle.kts", "android/app/build.gradle"):
    gradle = root / name
    if not gradle.exists():
        continue
    g = gradle.read_text()
    changed = False
    if "isCoreLibraryDesugaringEnabled" not in g and "coreLibraryDesugaringEnabled" not in g:
        if name.endswith(".kts"):
            g = re.sub(r"(compileOptions\s*\{)",
                       r"\1\n        isCoreLibraryDesugaringEnabled = true",
                       g, count=1)
            dep = 'coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")'
        else:
            g = re.sub(r"(compileOptions\s*\{)",
                       r"\1\n        coreLibraryDesugaringEnabled true",
                       g, count=1)
            dep = "coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'"

        if "coreLibraryDesugaring(" not in g and "coreLibraryDesugaring " not in g:
            if re.search(r"\ndependencies\s*\{", g):
                g = re.sub(r"(\ndependencies\s*\{)", r"\1\n    " + dep, g, count=1)
            else:
                # No dependencies block (default Flutter app) — append one.
                g = g.rstrip() + "\n\ndependencies {\n    " + dep + "\n}\n"
        changed = True
    if changed:
        gradle.write_text(g)
        print(f"   enabled desugaring in {name}")
    else:
        print(f"   desugaring already present in {name}")
    break
