#!/usr/bin/env python3
"""Derives the music player's colours from an album cover.

usage: art-color.py <cover>      cover = http(s) URL, file:// URL or a plain path

Writes ~/.cache/music-player/palette.json (atomically) and prints it:
  {"accent": "#rrggbb", "bg": ..., "fg": ..., "bright": ..., "spectrum": [5 colours]}

Needs ImageMagick ("magick" or "convert") to decode the cover. Results are cached per
cover, so a repeated track costs nothing. On any failure the previous palette is left
untouched and the reason goes to ~/.cache/music-player/art-color.log.
"""
import colorsys
import hashlib
import json
import math
import os
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.parse
import urllib.request
from pathlib import Path

CACHE = Path.home() / ".cache" / "music-player"
PALETTE = CACHE / "palette.json"
MEMO = CACHE / "palette-cache.json"
LOG = CACHE / "art-color.log"
MEMO_LIMIT = 300
SAMPLE = 48                      # the cover is shrunk to SAMPLE x SAMPLE pixels
MAX_BYTES = 12 * 1024 * 1024     # refuse absurdly large downloads
NEUTRAL_HUE = 215 / 360          # tint used for black-and-white covers


def log(msg: str) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    line = f"{time.strftime('%F %T')} {msg}"
    print(line, file=sys.stderr)
    with LOG.open("a") as fh:
        fh.write(line + "\n")


def write_atomic(path: Path, text: str) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + f".{os.getpid()}.tmp")
    tmp.write_text(text)
    os.replace(tmp, path)


# --------------------------------------------------------------------------- colour maths

def hex_of(rgb) -> str:
    return "#{:02x}{:02x}{:02x}".format(*[max(0, min(255, round(c * 255))) for c in rgb])


def hls(h, l, s):
    return colorsys.hls_to_rgb(h % 1.0, max(0.0, min(1.0, l)), max(0.0, min(1.0, s)))


def luminance(rgb) -> float:
    def lin(c):
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(c) for c in rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b) -> float:
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def lighten_until(h, l, s, against, ratio, step=0.02, cap=0.97):
    """Raises lightness until the colour reaches `ratio` contrast against `against`."""
    rgb = hls(h, l, s)
    while contrast(rgb, against) < ratio and l < cap:
        l += step
        rgb = hls(h, l, s)
    return rgb


def hue_gap(a, b) -> float:
    d = abs(a - b) % 1.0
    return min(d, 1.0 - d)


# --------------------------------------------------------------------------- analysis

def decode_pixels(src: str):
    tool = shutil.which("magick") or shutil.which("convert")
    if tool is None:
        raise RuntimeError("ImageMagick not found (need 'magick' or 'convert')")
    cmd = [tool, f"{src}[0]", "-background", "#202020", "-alpha", "remove", "-alpha", "off",
           "-resize", f"{SAMPLE}x{SAMPLE}!", "-depth", "8", "rgb:-"]
    out = subprocess.run(cmd, check=True, capture_output=True, timeout=30).stdout
    if len(out) < 3:
        raise RuntimeError("cover decoded to nothing")
    return out


def buckets_from(raw: bytes):
    """Groups pixels by hue / saturation / value and returns [(share, (h, s, v))]."""
    n = len(raw) // 3
    groups = {}
    for i in range(n):
        r, g, b = raw[3 * i] / 255, raw[3 * i + 1] / 255, raw[3 * i + 2] / 255
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        key = (-1 if s < 0.12 else int(h * 24) % 24, min(int(s * 4), 3), min(int(v * 4), 3))
        acc = groups.setdefault(key, [0, 0.0, 0.0, 0.0])
        acc[0] += 1
        acc[1] += r
        acc[2] += g
        acc[3] += b
    result = []
    for count, sr, sg, sb in groups.values():
        mean = (sr / count, sg / count, sb / count)
        result.append((count / n, colorsys.rgb_to_hsv(*mean)))
    return result


def build_palette(raw: bytes) -> dict:
    buckets = buckets_from(raw)

    # Only colourful, not-too-dark buckets can be the accent.
    chromatic = [(p, hsv) for p, hsv in buckets if hsv[1] >= 0.18 and hsv[2] >= 0.2]
    neutral = sum(p for p, _ in chromatic) < 0.08

    if neutral:
        h0, s0 = NEUTRAL_HUE, 0.10
        accent_rgb_for = lambda bg: lighten_until(h0, 0.80, s0, bg, 4.5)
        bg_rgb = hls(h0, 0.10, 0.10)
        accent = accent_rgb_for(bg_rgb)
        fg = lighten_until(h0, 0.86, 0.06, bg_rgb, 7.0)
        bright = hls(h0, 0.97, 0.05)
        spectrum = [hex_of(hls(h0, 0.50 + 0.09 * i, 0.08)) for i in range(5)]
        return {"accent": hex_of(accent), "bg": hex_of(bg_rgb), "fg": hex_of(fg),
                "bright": hex_of(bright), "spectrum": spectrum}

    def score(item):
        p, (h, s, v) = item
        return (p ** 0.6) * (0.08 + s * math.sqrt(v))

    ranked = sorted(chromatic, key=score, reverse=True)
    h0, s_seed, _ = ranked[0][1]

    s_acc = max(0.45, min(0.90, s_seed))
    bg_rgb = hls(h0, 0.10, min(0.40, 0.18 + 0.3 * s_seed))
    accent = lighten_until(h0, 0.62, s_acc, bg_rgb, 4.5)
    fg = lighten_until(h0, 0.86, 0.22, bg_rgb, 7.0)
    bright = hls(h0, 0.96, 0.18)

    # Up to five clearly different hues from the cover for the visualizer gradient.
    picked = []
    for _, (h, s, v) in ranked:
        if all(hue_gap(h, ph) >= 28 / 360 for ph, _ in picked):
            picked.append((h, s))
        if len(picked) == 5:
            break
    colours = [(h, hls(h, 0.64, max(0.55, min(0.90, s)))) for h, s in picked]
    offsets = [0, 14, -14, 28, -28]
    k = 0
    while len(colours) < 5:           # sparse cover: fill with neighbours of the accent hue
        h = h0 + offsets[k % len(offsets)] / 360
        if all(hue_gap(h, ph) >= 10 / 360 for ph, _ in colours):
            colours.append((h, hls(h, 0.64, s_acc)))
        k += 1
        if k > 20:
            colours.append((h0, hls(h0, 0.64 + 0.04 * len(colours), s_acc)))
    # Order around the accent hue so the gradient flows instead of jumping.
    colours.sort(key=lambda hc: (hc[0] - h0 + 0.5) % 1.0)
    return {"accent": hex_of(accent), "bg": hex_of(bg_rgb), "fg": hex_of(fg),
            "bright": hex_of(bright), "spectrum": [hex_of(c) for _, c in colours]}


# --------------------------------------------------------------------------- input

def fetch_to_temp(url: str, tmpdir: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": "music-player-art-color/1.0"})
    target = Path(tmpdir) / "cover"
    size = 0
    with urllib.request.urlopen(req, timeout=8) as resp, target.open("wb") as fh:
        while True:
            chunk = resp.read(65536)
            if not chunk:
                break
            size += len(chunk)
            if size > MAX_BYTES:
                raise RuntimeError("cover is too large")
            fh.write(chunk)
    return str(target)


def resolve(cover: str, tmpdir: str) -> str:
    parsed = urllib.parse.urlparse(cover)
    if parsed.scheme in ("http", "https"):
        return fetch_to_temp(cover, tmpdir)
    if parsed.scheme == "file":
        return urllib.parse.unquote(parsed.path)
    return cover


def load_memo() -> dict:
    try:
        return json.loads(MEMO.read_text())
    except (OSError, ValueError):
        return {}


def main() -> int:
    if len(sys.argv) != 2 or not sys.argv[1]:
        print(__doc__, file=sys.stderr)
        return 2
    cover = sys.argv[1]
    key = hashlib.sha1(cover.encode()).hexdigest()

    memo = load_memo()
    palette = memo.get(key)
    if palette is None:
        try:
            with tempfile.TemporaryDirectory() as tmp:
                palette = build_palette(decode_pixels(resolve(cover, tmp)))
        except Exception as err:   # network, decode, missing tool: keep the old palette
            detail = getattr(err, "stderr", None)
            reason = detail.decode(errors="replace").strip().splitlines()[0] if detail else str(err)
            log(f"{cover[:120]}: {type(err).__name__}: {reason[:200]}")
            return 1
        memo[key] = palette
        if len(memo) > MEMO_LIMIT:
            for old in list(memo)[: len(memo) - MEMO_LIMIT]:
                del memo[old]
        write_atomic(MEMO, json.dumps(memo))

    text = json.dumps(palette)
    write_atomic(PALETTE, text)
    print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
