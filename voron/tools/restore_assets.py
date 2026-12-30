"""Restore the binary inputs for the Voron working tree without replacing code."""
import argparse
import hashlib
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
def install(relative, data):
    target = (ROOT / relative).resolve()
    if ROOT not in target.parents:
        raise SystemExit(f"Invalid path: {relative}")
    if target.exists():
        if target.read_bytes() != data:
            raise SystemExit(f"Existing asset differs: {relative}")
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(data)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    args = parser.parse_args()
    import json
    manifest = json.loads((ROOT / "tools/assets.json").read_text())
    with ZipFile(args.archive) as source:
        for name, digest in manifest.items():
            data = source.read(name)
            if hashlib.sha256(data).hexdigest() != digest:
                raise SystemExit(f"Unexpected asset version: {name}")
            install(name, data)
