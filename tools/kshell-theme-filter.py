#!/usr/bin/env python3
"""Git clean filter for kshell's config.toml: keep [theme] out of the diffs.

kshell rewrites the [theme] section every time a theme goes on, and under
Chameleon every time the wallpaper changes, so left alone config.toml would
show up as changed all day. This filter hands git the file with its [theme]
section as last committed; the file on disk (what kshell and everything else
reads) is never touched.

To commit a change to [theme] on purpose:
    KSHELL_THEME_COMMIT=1 git add kshell/.config/kshell/config.toml

Set up by install.sh:
    git config filter.kshell-theme.clean 'tools/kshell-theme-filter.py %f'
"""
import os
import subprocess
import sys


def theme_span(lines):
    """(start, end) of the [theme] section: its header to the blank line or
    next header that ends it, as kshell writes it. None when there is none."""
    for start, line in enumerate(lines):
        if line.strip() == "[theme]":
            end = start + 1
            while end < len(lines) and lines[end].strip() and not lines[end].lstrip().startswith("["):
                end += 1
            return start, end
    return None


def main():
    data = sys.stdin.buffer.read()
    path = sys.argv[1] if len(sys.argv) > 1 else ""
    if os.environ.get("KSHELL_THEME_COMMIT") or not path:
        sys.stdout.buffer.write(data)
        return
    try:
        committed = subprocess.run(
            ["git", "show", f"HEAD:{path}"], capture_output=True, check=True
        ).stdout.decode("utf-8")
        text = data.decode("utf-8")
    except (subprocess.CalledProcessError, UnicodeDecodeError, OSError):
        sys.stdout.buffer.write(data)
        return

    lines = text.split("\n")
    old = committed.split("\n")
    here, there = theme_span(lines), theme_span(old)
    if here is None or there is None:
        sys.stdout.buffer.write(data)
        return
    lines[here[0]:here[1]] = old[there[0]:there[1]]
    sys.stdout.buffer.write("\n".join(lines).encode("utf-8"))


main()
