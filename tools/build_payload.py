import argparse
import hashlib
import json
import mmap
from pathlib import Path

import numpy as np


def hash_file(path):
    with open(path, "rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


def find_ranges(original, patched, chunk_size, gap):
    ranges = []
    size = len(original)
    position = 0

    while position < size:
        count = min(chunk_size, size - position)
        left = np.frombuffer(original, dtype=np.uint8, count=count, offset=position)
        right = np.frombuffer(patched, dtype=np.uint8, count=count, offset=position)
        indexes = np.flatnonzero(left != right)

        if indexes.size:
            start = None
            previous = None
            for index in indexes:
                absolute = position + int(index)
                if start is None:
                    start = absolute
                elif absolute != previous + 1:
                    ranges.append((start, previous + 1))
                    start = absolute
                previous = absolute
            if start is not None:
                ranges.append((start, previous + 1))

        position += count

    merged = []
    for start, end in ranges:
        if merged and start - merged[-1][1] <= gap:
            merged[-1] = (merged[-1][0], max(merged[-1][1], end))
        else:
            merged.append((start, end))

    return merged


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--original", required=True)
    parser.add_argument("--patched", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--gap", type=int, default=4096)
    parser.add_argument("--chunk", type=int, default=8 * 1024 * 1024)
    args = parser.parse_args()

    original_path = Path(args.original)
    patched_path = Path(args.patched)
    output_path = Path(args.out)
    output_path.mkdir(parents=True, exist_ok=True)

    if original_path.stat().st_size != patched_path.stat().st_size:
        raise SystemExit("Archive sizes differ; range payload cannot be used.")

    original_sha = hash_file(original_path)
    patched_sha = hash_file(patched_path)

    with open(original_path, "rb") as original_file, open(patched_path, "rb") as patched_file:
        original = mmap.mmap(original_file.fileno(), 0, access=mmap.ACCESS_READ)
        patched = mmap.mmap(patched_file.fileno(), 0, access=mmap.ACCESS_READ)

        ranges = find_ranges(original, patched, args.chunk, args.gap)
        payload = bytearray()
        records = []

        for start, end in ranges:
            length = end - start
            original_bytes = original[start:end]
            patched_bytes = patched[start:end]

            original_offset = len(payload)
            payload.extend(original_bytes)
            patched_offset = len(payload)
            payload.extend(patched_bytes)

            records.append(
                {
                    "offset": start,
                    "length": length,
                    "original_offset": original_offset,
                    "patched_offset": patched_offset,
                    "original_sha256": hashlib.sha256(original_bytes).hexdigest(),
                    "patched_sha256": hashlib.sha256(patched_bytes).hexdigest(),
                }
            )

        original.close()
        patched.close()

    ranges_path = output_path / "ranges.bin"
    ranges_path.write_bytes(payload)
    ranges_sha = hashlib.sha256(payload).hexdigest()

    manifest = {
        "format": 1,
        "mod": "gta-vi-niko",
        "version": "1.0.0",
        "scope": [
            "head",
            "face",
            "face_skin",
            "hair",
            "beard",
            "brows",
            "lashes",
            "eyes",
            "teeth",
        ],
        "excluded": ["clothing", "wardrobe", "accessories", "save"],
        "target": {
            "game": "GTA VI Xbox",
            "build": "v1.0.2.1",
            "archive": "packs.rpf",
            "size": original_path.stat().st_size,
            "original_sha256": original_sha,
            "patched_sha256": patched_sha,
        },
        "payload": {
            "file": "ranges.bin",
            "sha256": ranges_sha,
            "range_count": len(records),
            "changed_bytes": sum(record["length"] for record in records),
        },
        "ranges": records,
    }

    manifest_path = output_path / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    print(f"original {original_sha}")
    print(f"patched  {patched_sha}")
    print(f"ranges   {len(records)}")
    print(f"bytes    {sum(record['length'] for record in records)}")
    print(f"payload  {len(payload)}")
    print(f"sha256   {ranges_sha}")


if __name__ == "__main__":
    main()
