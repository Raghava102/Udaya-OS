#!/usr/bin/env python3
"""Turn a copy of Debian's Calamares branding folder into Udaya OS's.
Usage: calamares-rebrand.py /etc/calamares/branding/udaya"""
import re
import shutil
import sys
from pathlib import Path

REPO = "https://github.com/Raghava102/udaya-os"
d = Path(sys.argv[1])
desc = d / "branding.desc"
text = desc.read_text()

version = "0.1"
try:
    for line in Path("/usr/lib/os-release").read_text().splitlines():
        if line.startswith("VERSION_ID="):
            version = line.split("=", 1)[1].strip('"')
except OSError:
    pass

strings = {
    "productName": "Udaya OS",
    "shortProductName": "Udaya",
    "version": version,
    "shortVersion": version,
    "versionedName": f"Udaya OS {version}",
    "shortVersionedName": f"Udaya {version}",
    "bootloaderEntryName": "Udaya OS",
    "productUrl": REPO,
    "supportUrl": f"{REPO}/issues",
    "releaseNotesUrl": f"{REPO}/releases",
}
for key, value in strings.items():
    text = re.sub(rf'(^\s*{key}:\s*).*$', rf'\g<1>"{value}"', text, flags=re.M)
text = re.sub(r'^componentName:.*$', 'componentName:  udaya', text, flags=re.M)

# Sunrise colours for the installer sidebar (Calamares wants these keys
# capitalised; replace Debian's whole style block)
style = """style:
   SidebarBackground:        "#120e22"
   SidebarText:              "#e6def7"
   SidebarTextCurrent:       "#1b1630"
   SidebarBackgroundCurrent: "#ff8a4c"
"""
if re.search(r"^style:\s*$", text, flags=re.M):
    text = re.sub(r"^style:\s*\n(?:[ \t]+.*\n?)*", style, text, flags=re.M)
else:
    text = text.rstrip("\n") + "\n\n" + style

# Swap every referenced image for Udaya artwork
brand = Path("/usr/share/udaya/branding")
for m in re.finditer(r'^\s*(productLogo|productIcon|productWelcome):\s*"?([^"\n]+)"?', text, flags=re.M):
    key, name = m.group(1), m.group(2).strip()
    src = brand / ("welcome.png" if key == "productWelcome" else "logo-256.png")
    target = d / name
    if target.suffix.lower() == ".png":
        shutil.copyfile(src, target)
    else:
        new = Path(name).with_suffix(".png").name
        shutil.copyfile(src, d / new)
        text = text.replace(name, new)

desc.write_text(text)

# Udaya's own slideshow and dark stylesheet (stylesheet.qss in the branding
# folder is picked up by Calamares)
src = brand / "calamares"
for name in ("show.qml", "stylesheet.qss"):
    shutil.copyfile(src / name, d / name)
text = re.sub(r'^slideshow:.*$', 'slideshow: "show.qml"', text, flags=re.M)
if re.search(r'^slideshowAPI:', text, flags=re.M):
    text = re.sub(r'^slideshowAPI:.*$', 'slideshowAPI: 2', text, flags=re.M)
else:
    text += "\nslideshowAPI: 2\n"
desc.write_text(text)

# Slide pictures: the first wallpaper of a few themes
walls = Path("/usr/share/udaya/wallpapers")
for k, theme in enumerate(("udaya", "tokyo-night", "deccan", "student", "nord"), 1):
    pics = sorted((walls / theme).glob("*.webp"))
    if pics:
        shutil.copyfile(pics[0], d / f"slide{k}.webp")
