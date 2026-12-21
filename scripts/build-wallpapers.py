#!/usr/bin/env python3
"""Download and theme the Udaya wallpapers (runs in CI).

Reads assets/wallpapers/sources.json, downloads each image from the
emkcloud CDN (checking its sha256), uses emkcloud's themed version where
there is one and otherwise grades the master into the Udaya theme, and
writes <out>/<theme>/<NN>-<slug>.webp plus a preview sheet per theme.

  build-wallpapers.py <out-dir> [--only theme,theme]
"""
import argparse
import hashlib
import importlib.util
import io
import json
import re
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
UA = "UdayaOS-wallpapers/1.0 (+https://github.com/Raghava102/Udaya-OS)"
spec = importlib.util.spec_from_file_location("grade", ROOT / "scripts/grade-wallpaper.py")
grade = importlib.util.module_from_spec(spec); spec.loader.exec_module(grade)
CACHE = Path("/tmp/udaya-wp-cache"); CACHE.mkdir(exist_ok=True)


def fetch(url, sha):
    dst = CACHE / sha
    if dst.exists() and hashlib.sha256(dst.read_bytes()).hexdigest() == sha:
        return dst.read_bytes()
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            data = urllib.request.urlopen(req, timeout=120).read()
            if hashlib.sha256(data).hexdigest() != sha:
                raise ValueError("sha256 mismatch")
            dst.write_bytes(data)
            return data
        except Exception as e:
            print("retry", url, e); time.sleep(3 * (attempt + 1))
    raise RuntimeError("download failed: " + url)


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")[:40]


def build_one(theme, i, item, out):
    dst = out / theme / f"{i + 1:02d}-{slug(item['name'])}.webp"
    if dst.exists():
        return dst
    t = json.load(open(ROOT / f"shell/themes/{theme}.json"))
    if "themed" in item:
        im = Image.open(io.BytesIO(fetch(item["themed"], item["themed_sha256"]))).convert("RGB")
        im = grade.fit(im, 2560, 1440)
    else:
        im = grade.grade(t, Image.open(io.BytesIO(fetch(item["master"], item["master_sha256"]))), 0.8, (2560, 1440))
    dst.parent.mkdir(parents=True, exist_ok=True)
    im.save(dst, "WEBP", quality=82, method=5)
    return dst


def sheet(theme, files, out):
    W, H, cols = 480, 270, 4
    g = Image.new("RGB", (W * cols, H * ((len(files) + cols - 1) // cols)), (10, 10, 10))
    for k, f in enumerate(files):
        im = Image.open(f).convert("RGB").resize((W, H))
        ImageDraw.Draw(im).text((6, 4), f.name, fill=(255, 255, 255))
        g.paste(im, ((k % cols) * W, (k // cols) * H))
    (out / "previews").mkdir(exist_ok=True)
    g.save(out / "previews" / f"{theme}.jpg", quality=80)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out"); ap.add_argument("--only", default="")
    o = ap.parse_args()
    out = Path(o.out); out.mkdir(parents=True, exist_ok=True)
    src = json.load(open(ROOT / "assets/wallpapers/sources.json"))
    only = set(filter(None, o.only.split(",")))
    jobs = [(th, i, it) for th, items in src["themes"].items() if not only or th in only for i, it in enumerate(items)]
    with ThreadPoolExecutor(4) as ex:
        list(ex.map(lambda j: build_one(*j, out), jobs))
    index = {}
    for th in src["themes"]:       # every theme in the index, rebuilt or kept
        files = sorted((out / th).glob("*.webp"))
        index[th] = [f.name for f in files]
        if not only or th in only:
            sheet(th, files, out)
    (out / "index.json").write_text(json.dumps({"in_iso": src["in_iso"], "themes": index}, indent=1))
    print("done:", sum(map(len, index.values())), "wallpapers")


if __name__ == "__main__":
    main()
