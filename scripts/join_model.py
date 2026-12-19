#!/usr/bin/env python3
"""Reassemble numbered model parts and verify the resulting SHA-256."""
from __future__ import annotations
import argparse, hashlib, re
from pathlib import Path
BUFFER_SIZE = 8 * 1024 * 1024
PART_PATTERN = re.compile(r"^(?P<name>.+\.part-)(?P<number>\d{3})$")

def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("output_name", help="Exact output GGUF filename")
    args = parser.parse_args()
    directory = args.directory
    checksum_file = directory / "SHA256.txt"
    output = directory / args.output_name
    if not directory.is_dir():
        parser.error(f"Directory not found: {directory}")
    if not checksum_file.is_file():
        parser.error(f"Missing checksum file: {checksum_file}")
    if output.exists():
        parser.error(f"Refusing to overwrite existing file: {output}")
    matches = []
    for path in directory.iterdir():
        match = PART_PATTERN.match(path.name)
        if match and match.group("name") == f"{args.output_name}.part-":
            matches.append((int(match.group("number")), path))
    matches.sort(key=lambda item: item[0])
    if not matches:
        parser.error(f"No parts found for {args.output_name}")
    numbers = [number for number, _ in matches]
    if numbers != list(range(1, len(matches) + 1)):
        parser.error(f"Missing or misnumbered parts: found {numbers}")
    expected_hash = None
    for line in checksum_file.read_text(encoding="ascii").splitlines():
        fields = line.strip().split()
        if len(fields) == 2 and fields[1].lstrip("*") == args.output_name:
            expected_hash = fields[0].lower()
            break
    if not expected_hash or not re.fullmatch(r"[0-9a-f]{64}", expected_hash):
        parser.error(f"No valid SHA-256 entry for {args.output_name} in {checksum_file.name}")
    digest = hashlib.sha256()
    try:
        with output.open("xb") as destination:
            for _, part in matches:
                print(f"Appending {part.name}")
                with part.open("rb") as source:
                    for block in iter(lambda: source.read(BUFFER_SIZE), b""):
                        destination.write(block)
                        digest.update(block)
    except Exception:
        output.unlink(missing_ok=True)
        raise
    actual_hash = digest.hexdigest()
    if actual_hash != expected_hash:
        output.unlink(missing_ok=True)
        raise SystemExit(f"SHA-256 mismatch; output removed.\nExpected: {expected_hash}\nActual:   {actual_hash}")
    print(f"Verified: {actual_hash}")
    print(f"Model ready: {output}")

if __name__ == "__main__":
    main()
