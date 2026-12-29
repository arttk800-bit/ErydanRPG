"""Restore the binary inputs for the Voron working tree without replacing code."""
import argparse
import hashlib
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
def checked(path, digest):
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise SystemExit(f"Unexpected input version: {path}")
    return path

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
    parser.add_argument("horse", type=Path)
    args = parser.parse_args()
    checked(args.archive, "a85b8a49160ca010630954356657975157da3f5c5a1c49b17fa1ba4f0b59e3d3")
    checked(args.horse, "ba81c044a4835dd304771b78fa5ab542f9460948a6e88ae0d113d53b29f9c179")
    with ZipFile(args.archive) as source:
        for name in source.namelist():
            if Path(name).suffix in {".bin", ".glb", ".png", ".webp", ".wav", ".jpg"}:
                install(name, source.read(name))
    install("horse.glb", args.horse.read_bytes())
