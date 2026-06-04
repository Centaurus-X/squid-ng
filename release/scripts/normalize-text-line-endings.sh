#!/usr/bin/env bash
set -eu

target_dir=${1:-.}

if [ ! -d "$target_dir" ]; then
    echo "Zielverzeichnis nicht gefunden: $target_dir" >&2
    exit 1
fi

python3 - "$target_dir" <<'PY'
from pathlib import Path
import sys

root = Path(sys.argv[1])
binary_suffixes = {'.png', '.jpg', '.jpeg', '.gif', '.webp', '.zip', '.pdf', '.ico'}
skip_parts = {'.git', '.pytest_cache', '__pycache__', 'build', 'install'}

for path in root.rglob('*'):
    if not path.is_file():
        continue
    relative_parts = path.relative_to(root).parts
    if any(part in skip_parts for part in relative_parts):
        continue
    if path.suffix.lower() in binary_suffixes:
        continue
    try:
        data = path.read_bytes()
    except OSError:
        continue
    if b'\x00' in data:
        continue
    normalized = data.replace(b'\r\n', b'\n')
    if normalized != data:
        path.write_bytes(normalized)
PY
