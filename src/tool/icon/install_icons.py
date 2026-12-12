import os, sys
from PIL import Image

master = Image.open(sys.argv[1]).convert("RGBA")       # rounded full icon 1024
fg = Image.open(sys.argv[2]).convert("RGBA")           # adaptive foreground 1024
resroot = sys.argv[3]                                   # android .../res

legacy = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
adaptive = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}

for bucket, sz in legacy.items():
    d = os.path.join(resroot, f"mipmap-{bucket}")
    os.makedirs(d, exist_ok=True)
    master.resize((sz, sz), Image.LANCZOS).save(os.path.join(d, "ic_launcher.png"))
    # round variant = same rounded master (already rounded corners); use full master
    master.resize((sz, sz), Image.LANCZOS).save(os.path.join(d, "ic_launcher_round.png"))
    fsz = adaptive[bucket]
    fg.resize((fsz, fsz), Image.LANCZOS).save(os.path.join(d, "ic_launcher_foreground.png"))

# adaptive xml (anydpi-v26)
anydpi = os.path.join(resroot, "mipmap-anydpi-v26")
os.makedirs(anydpi, exist_ok=True)
xml = ('<?xml version="1.0" encoding="utf-8"?>\n'
       '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
       '    <background android:drawable="@color/ic_launcher_background"/>\n'
       '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
       '</adaptive-icon>\n')
open(os.path.join(anydpi, "ic_launcher.xml"), "w").write(xml)
open(os.path.join(anydpi, "ic_launcher_round.xml"), "w").write(xml)

# background color
vals = os.path.join(resroot, "values")
os.makedirs(vals, exist_ok=True)
colors_path = os.path.join(vals, "colors.xml")
color_entry = '    <color name="ic_launcher_background">#0D3D26</color>\n'
if os.path.exists(colors_path):
    c = open(colors_path).read()
    if "ic_launcher_background" not in c:
        c = c.replace("</resources>", color_entry + "</resources>")
        open(colors_path, "w").write(c)
else:
    open(colors_path, "w").write(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n' + color_entry + '</resources>\n')
print("icons installed")
