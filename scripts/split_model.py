#!/usr/bin/env python3
"""Split a large binary file into numbered chunks and write its SHA-256."""
from __future__ import annotations
import argparse, hashlib
from pathlib import Path
BUFFER_SIZE = 8 * 1024 * 1024

def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(BUFFER_SIZE), b""):
            digest.update(block)
    return digest.hexdigest()

def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path)
    parser.add_argument("--chunk-size", type=int, default=1_800_000_000)
    args = parser.parse_args()
    source = args.model
    if not source.is_file():
        parser.error(f"File not found: {source}")
    if args.chunk_size <= 0:
        parser.error("--chunk-size must be greater than zero")
    checksum = sha256_file(source)
    parts = 0
    with source.open("rb") as stream:
        while True:
            block = stream.read(args.chunk_size)
            if not block:
                break
            parts += 1
            part_path = source.with_name(f"{source.name}.part-{parts:03d}")
            if part_path.exists():
                raise FileExistsError(f"Refusing to overwrite {part_path}")
            part_path.write_bytes(block)
            print(f"Created {part_path.name} ({len(block):,} bytes)")
    checksum_path = source.parent / "SHA256.txt"
    if checksum_path.exists():
        raise FileExistsError(f"Refusing to overwrite {checksum_path}")
    checksum_path.write_text(f"{checksum}  {source.name}\n", encoding="ascii")
    print(f"SHA-256: {checksum}")
    print(f"Parts created: {parts}")
    print(f"Checksum written to: {checksum_path}")

if __name__ == "__main__":
    main()
