#!/usr/bin/env python3
"""Builds the wallpaper picker index: one cached thumbnail per image.

Wallpaper folder, in order of priority:
  1. $WALLPAPER_DIR
  2. first line of ~/.config/wallpaper-picker/wallpaper_dir
  3. the first of ~/Pictures/Wallpapers, ~/Pictures/wallpapers, ~/Wallpapers, ~/wallpapers

Images directly in the folder have no category. Each subfolder becomes a category tab.
Problems are written to ~/.cache/wallpaper-picker/index.log.
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HOME = Path.home()
CONFIG_FILE = HOME / ".config" / "wallpaper-picker" / "wallpaper_dir"
CACHE = HOME / ".cache" / "wallpaper-picker"
THUMBS = CACHE / "thumbs"
INDEX = CACHE / "index.json"
LOG = CACHE / "index.log"
DEFAULT_DIRS = [
    HOME / "Pictures" / "Wallpapers",
    HOME / "Pictures" / "wallpapers",
    HOME / "Wallpapers",
    HOME / "wallpapers",
]
EXTENSIONS = {".jpg", ".jpeg", ".png", ".gif", ".webp"}


def log(message: str) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    line = f"{time.strftime('%F %T')} {message}"
    print(line, file=sys.stderr)
    with LOG.open("a") as fh:
        fh.write(line + "\n")


def write_atomic(path: Path, text: str) -> None:
    tmp = path.with_suffix(path.suffix + f".{os.getpid()}.tmp")
    tmp.write_text(text)
    os.replace(tmp, path)


def wallpaper_dir() -> Path | None:
    env = os.environ.get("WALLPAPER_DIR")
    if env:
        return Path(env).expanduser()
    if CONFIG_FILE.exists():
        lines = CONFIG_FILE.read_text().strip().splitlines()
        if lines and lines[0].strip():
            return Path(lines[0].strip()).expanduser()
    for candidate in DEFAULT_DIRS:
        if candidate.is_dir():
            return candidate
    return None


def magick_cmd() -> str | None:
    # ImageMagick 7 ships "magick"; ImageMagick 6 only has "convert".
    return shutil.which("magick") or shutil.which("convert")


def key_for(path: Path) -> str:
    stat = path.stat()
    return hashlib.sha1(f"{path}:{stat.st_mtime_ns}:{stat.st_size}".encode()).hexdigest()


def make_thumb(tool: str, path: Path, key: str) -> Path:
    thumb = THUMBS / f"{key}.jpg"
    if not thumb.exists():
        tmp = thumb.with_suffix(".tmp.jpg")
        # [0] = first frame, so animated gifs work too.
        subprocess.run(
            [tool, f"{path}[0]", "-auto-orient", "-thumbnail", "640x360^",
             "-gravity", "center", "-extent", "640x360", "-quality", "85", str(tmp)],
            check=True, capture_output=True, timeout=60,
        )
        tmp.rename(thumb)
    return thumb


def main() -> int:
    root = wallpaper_dir()
    if root is None or not root.is_dir():
        log(f"wallpaper folder not found ({root or 'none of the defaults exist'}); "
            f"put its path in {CONFIG_FILE}")
        return 1

    tool = magick_cmd()
    if tool is None:
        log("ImageMagick not found (need 'magick' or 'convert')")
        return 1

    THUMBS.mkdir(parents=True, exist_ok=True)

    files = sorted(
        (
            p for p in root.rglob("*")
            if p.is_file()
            and p.suffix.lower() in EXTENSIONS
            and not any(part.startswith(".") for part in p.relative_to(root).parts)
        ),
        key=lambda p: str(p.relative_to(root)).lower(),
    )

    def work(path: Path):
        try:
            key = key_for(path)
            thumb = make_thumb(tool, path, key)
        except (subprocess.CalledProcessError, subprocess.TimeoutExpired, OSError) as err:
            detail = (getattr(err, "stderr", None) or b"").decode(errors="replace").strip()
            reason = detail.splitlines()[0][:200] if detail else type(err).__name__
            log(f"skip {path}: {reason}")
            return None
        rel = path.relative_to(root)
        return {
            "path": str(path),
            "name": path.stem,
            # Only a subfolder counts as a category; loose files have none.
            "theme": rel.parts[0] if len(rel.parts) > 1 else "",
            "thumb": str(thumb),
        }

    with ThreadPoolExecutor(max_workers=4) as pool:
        entries = [e for e in pool.map(work, files) if e]

    # Drop thumbnails of images that no longer exist.
    keep = {Path(e["thumb"]).name for e in entries}
    for old in THUMBS.glob("*.jpg"):
        if old.name not in keep and not old.name.endswith(".tmp.jpg"):
            old.unlink(missing_ok=True)

    write_atomic(INDEX, json.dumps(entries))
    print(f"indexed {len(entries)} wallpapers from {root}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
