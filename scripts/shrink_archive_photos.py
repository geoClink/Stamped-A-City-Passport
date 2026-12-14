#!/usr/bin/python3
"""Re-encode the bundled archive photos to cut the app's download size.

Each JPG under "Stamped! A City Passport/Resources" is decoded, turned upright
(EXIF orientation), shrunk only if its long edge is over --max-edge, and saved
again at --quality as a progressive, optimized JPEG with no EXIF/XMP, keeping
its colour sampling (4:4:4 stays 4:4:4). The ICC colour profile is kept so
colours don't shift. A file is only replaced when the
new one is at least --min-saving smaller, so photos that are already lean stay
byte-for-byte the same.

Credits and licences live in Swift/JSON (CampusArchivePhotos.swift etc.), not in
EXIF, so stripping metadata loses nothing the app shows.

Usage (uses macOS's /usr/bin/python3, which has Pillow):
  /usr/bin/python3 scripts/shrink_archive_photos.py --dry-run
  /usr/bin/python3 scripts/shrink_archive_photos.py
  /usr/bin/python3 scripts/shrink_archive_photos.py --only MoreArchives/ma_x.jpg --out /tmp/x
"""
import argparse, io, os, sys
from pathlib import Path
from PIL import Image, ImageOps, JpegImagePlugin

ROOT = Path(__file__).resolve().parent.parent / "Stamped! A City Passport" / "Resources"


def encode(path, quality, max_edge):
    src = Image.open(path)
    icc = src.info.get("icc_profile")
    im = ImageOps.exif_transpose(src)
    if im.mode not in ("RGB", "L"):
        im = im.convert("RGB")
    if max(im.size) > max_edge:
        im.thumbnail((max_edge, max_edge), Image.LANCZOS)
    buf = io.BytesIO()
    kw = dict(quality=quality, optimize=True, progressive=True)
    if im.mode == "RGB":
        # Keep the original's colour sampling: hand-coloured prints (Photochroms) saved
        # at 4:4:4 lose fine colour specks if halved to 4:2:0
        orig = JpegImagePlugin.get_sampling(src) if src.format == "JPEG" else -1
        kw["subsampling"] = {0: "4:4:4", 1: "4:2:2"}.get(orig, "4:2:0")
    if icc:
        kw["icc_profile"] = icc
    im.save(buf, "JPEG", **kw)
    return buf.getvalue()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--quality", type=int, default=76)
    ap.add_argument("--max-edge", type=int, default=1600)
    ap.add_argument("--min-saving", type=float, default=0.15)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--only", nargs="*", help="paths relative to Resources")
    ap.add_argument("--out", help="write results here instead of in place (for side-by-side checks)")
    a = ap.parse_args()

    files = [ROOT / p for p in a.only] if a.only else sorted(ROOT.rglob("*.jpg"))
    before = after = changed = 0
    for f in files:
        old = f.stat().st_size
        new_bytes = encode(f, a.quality, a.max_edge)
        keep = len(new_bytes) <= old * (1 - a.min_saving)
        before += old
        after += len(new_bytes) if keep else old
        if not keep:
            continue
        changed += 1
        if a.dry_run:
            continue
        dest = Path(a.out) / f.name if a.out else f
        dest.parent.mkdir(parents=True, exist_ok=True)
        tmp = dest.with_suffix(".tmp")
        tmp.write_bytes(new_bytes)
        os.replace(tmp, dest)
    mb = 1024 * 1024
    print(f"{len(files)} photos, {changed} re-encoded: {before/mb:.1f} MB -> {after/mb:.1f} MB"
          f" ({(1-after/before)*100:.0f}% smaller){' [dry run]' if a.dry_run else ''}")


if __name__ == "__main__":
    sys.exit(main())
