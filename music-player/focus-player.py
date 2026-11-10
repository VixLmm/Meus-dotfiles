#!/usr/bin/env python3
"""Focuses the window of a music player.

usage: focus-player.py PATTERN [PATTERN ...]

Patterns are lower-case substrings tried in the order given. The first pattern that matches
a window's class or title wins, so put the most specific one first (e.g. "deezer").
Exits 1 if no window matches.
"""
import json
import subprocess
import sys


def main() -> int:
    patterns = [p.lower() for p in sys.argv[1:] if p]
    if not patterns:
        print(__doc__, file=sys.stderr)
        return 2
    try:
        raw = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True,
                             check=True, timeout=5).stdout
        clients = json.loads(raw)
    except (OSError, subprocess.SubprocessError, ValueError) as err:
        print(f"hyprctl clients failed: {err}", file=sys.stderr)
        return 1

    def matches(client, pattern):
        return any(pattern in (client.get(key) or "").lower()
                   for key in ("class", "initialClass", "title", "initialTitle"))

    for pattern in patterns:
        for client in clients:
            if client.get("mapped", True) and matches(client, pattern):
                subprocess.run(["hyprctl", "dispatch", "focuswindow", f"address:{client['address']}"],
                               check=False, timeout=5)
                return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())
