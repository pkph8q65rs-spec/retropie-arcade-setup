#!/usr/bin/env bash
set -euo pipefail
# Usage: ./rom_inventory.sh ~/RetroPie/roms [additional roots...] > inventory.csv
exec python3 - "$@" <<'PY'
import csv
import hashlib
import os
import sys
from pathlib import Path


def fail(error):
    raise error


roots = [Path(arg).resolve(strict=True) for arg in sys.argv[1:] or ["."]]
# Follow only the four system links at the top level, avoiding recursive loops.
for root in roots.copy():
    if not root.is_dir():
        sys.exit(f"Not a directory: {root}")
    for name in ("gamecube", "wii", "ps2", "xbox"):
        link = root / name
        if link.is_symlink():
            target = link.resolve(strict=True)
            if target.is_dir():
                roots.append(target)

writer = csv.writer(sys.stdout, lineterminator="\n")
writer.writerow(["path", "size_bytes", "sha256"])
seen = set()
for root in roots:
    for folder, dirs, files in os.walk(root, onerror=fail):
        if ".git" in dirs:
            dirs.remove(".git")
        for name in files:
            path = Path(folder) / name
            if name == ".DS_Store" or path in seen or path.is_symlink() or not path.is_file():
                continue
            seen.add(path)
            digest = hashlib.sha256()
            with path.open("rb") as stream:
                for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                    digest.update(chunk)
            writer.writerow([path, path.stat().st_size, digest.hexdigest()])
PY
