#!/usr/bin/env python3
"""Udaya's own apps: their icons (one look: a rounded square in the app's
colours with a white line drawing) and their .desktop entries.

  python3 scripts/make-app-icons.py

writes iso/config/includes.chroot/usr/share/icons/hicolor/scalable/apps/org.udaya.<app>.svg
and    iso/config/includes.chroot/usr/share/applications/org.udaya.<app>.desktop
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
C = ROOT / "iso/config/includes.chroot"
kit = (C / "usr/lib/udaya/python/udaya_app.py").read_text()
extra = dict(re.findall(r'^\s*"(\w+)":\s*"([^"]+)"', kit, re.M))
shell = dict(re.findall(r'^\s*(\w+):\s*"([^"]+)"', (ROOT / "shell/icons.js").read_text(), re.M))
PATHS = {**shell, **extra}
STRINGS = json.loads((ROOT / "i18n/strings.json").read_text())

# id, English name, name key, glyph, colour top, bottom, exec, categories, mime types, comment, keywords
APPS = [
    ("files", "Files", "files_name", "folder", "#8b7bff", "#5b49d6", "udaya-files %U", "System;FileTools;FileManager;",
     "inode/directory;", "Find and tidy your files", "folder;explorer;dolphin;file manager;"),
    ("store", "App Store", "store_name", "store", "#4cc2ff", "#2378d8", "udaya-store", "System;PackageManager;",
     "x-scheme-handler/appstream;", "Install and update apps", "apps;install;software;discover;flatpak;"),
    ("text", "Text", "text_name", "doc", "#5fd39a", "#2a9a66", "udaya-text %F", "Utility;TextEditor;",
     "text/plain;text/markdown;text/x-python;application/x-shellscript;text/x-csrc;text/x-c++src;application/json;"
     "text/x-log;application/xml;text/css;text/html;application/javascript;", "Write notes and edit text files",
     "notepad;editor;kate;notes;code;"),
    ("photos", "Photos", "photos_name", "photo", "#ffb347", "#ff6b4a", "udaya-photos %F", "Graphics;Viewer;",
     "image/png;image/jpeg;image/webp;image/gif;image/bmp;image/svg+xml;image/tiff;image/avif;", "Look at your pictures",
     "pictures;images;viewer;gallery;gwenview;"),
    ("reader", "Reader", "reader_name", "book", "#ff7a8a", "#d63a5a", "udaya-reader %f", "Office;Viewer;",
     "application/pdf;", "Read PDF documents", "pdf;document;okular;book;"),
    ("archive", "Archive", "archive_name", "archive", "#c9a26b", "#8d6a3c", "udaya-archive %f", "Utility;Archiving;Compression;",
     "application/zip;application/x-tar;application/x-compressed-tar;application/x-xz-compressed-tar;"
     "application/x-bzip-compressed-tar;application/x-7z-compressed;application/vnd.rar;application/x-rar;application/gzip;"
     "application/zstd;", "Open and make .zip files", "zip;rar;7z;tar;extract;compress;ark;"),
    ("calculator", "Calculator", "calc_name", "calc", "#7a8cff", "#3f51c9", "udaya-calculator", "Utility;Calculator;",
     "", "Everyday and scientific sums", "calculator;maths;kcalc;"),
    ("monitor", "System Monitor", "mon_name", "chip", "#4fd1c5", "#1f8a80", "udaya-monitor", "System;Monitor;",
     "", "See what is using your computer", "task manager;processes;cpu;memory;"),
]

# apps whose .desktop entry lives elsewhere, but which wear the same kind of icon
ICON_ONLY = [("settings", "gear", "#9aa4b8", "#5b6478")]

ICONS = C / "usr/share/icons/hicolor/scalable/apps"
DESKTOP = C / "usr/share/applications"
ICONS.mkdir(parents=True, exist_ok=True)
import sys  # noqa: E402
sys.path.insert(0, str(Path(__file__).resolve().parent))
import app_icon_art  # noqa: E402


def write_icon(aid, glyph, c1, c2):
    if aid in app_icon_art.ART:          # the drawn icons (folder, bag, page, ...)
        (ICONS / f"org.udaya.{aid}.svg").write_text(app_icon_art.svg(aid))
        return
    (ICONS / f"org.udaya.{aid}.svg").write_text(f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>
    <linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="0.28"/><stop offset="0.5" stop-color="#ffffff" stop-opacity="0"/></linearGradient>
  </defs>
  <rect x="8" y="10" width="112" height="112" rx="30" fill="#000000" opacity="0.18"/>
  <rect x="8" y="6" width="112" height="112" rx="30" fill="url(#g)"/>
  <rect x="8" y="6" width="112" height="112" rx="30" fill="url(#s)"/>
  <g transform="translate(28 26) scale(3)" fill="none" stroke="#ffffff" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="{PATHS[glyph]}"/></g>
</svg>
''')


for aid, glyph, c1, c2 in ICON_ONLY:
    write_icon(aid, glyph, c1, c2)
for aid, name, key, glyph, c1, c2, ex, cats, mimes, comment, kw in APPS:
    write_icon(aid, glyph, c1, c2)
    names = "".join(f"Name[{lang}]={STRINGS['strings'].get(key, {}).get(lang)}\n"
                    for lang in ("te", "hi", "ta", "kn", "ml", "mr", "bn") if STRINGS["strings"].get(key, {}).get(lang))
    entry = (f"[Desktop Entry]\nType=Application\nName={name}\n{names}Comment={comment}\nExec={ex}\nIcon=org.udaya.{aid}\n"
             f"Categories={cats}\nKeywords={kw}\nStartupWMClass=org.udaya.{aid}\nTerminal=false\n")
    if mimes:
        entry += f"MimeType={mimes}\n"
    (DESKTOP / f"org.udaya.{aid}.desktop").write_text(entry)
print(f"{len(APPS)} app icons and .desktop files written")
