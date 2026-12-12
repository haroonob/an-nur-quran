# App icon

`make_icon.py` renders the An-Nur Quran icon (open mushaf + crescent & star on
emerald green) to `icon-master.png` (rounded launcher) and
`icon-foreground.png` (adaptive foreground). `install_icons.py` resizes them
into the Android `res/mipmap-*` buckets and writes the adaptive-icon XML +
background colour.

```
python3 make_icon.py .
python3 install_icons.py icon-master.png icon-foreground.png \
    ../../android/app/src/main/res
```

Requires Pillow (`pip install Pillow`). For iOS, drop a 1024×1024 PNG into
Xcode's AppIcon asset (no alpha) when building on a Mac.
