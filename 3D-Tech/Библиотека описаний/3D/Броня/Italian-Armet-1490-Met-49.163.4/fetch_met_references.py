#!/usr/bin/env python3
"""Download The Met's five official reference photographs for object 49.163.4.

Run from any Python 3 environment with network access:
  python fetch_met_references.py
The photographs are reference-only and must not enter the ViK runtime package.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

OBJECT_ID = 24810
BASE = f"https://collectionapi.metmuseum.org/api/collection/v1/iiif/{OBJECT_ID}"
USER_AGENT = "ViK-Armet-Reference-Archiver/1.0"
VIEWS = [
    ("V1", "three-quarter-front", 1522016),
    ("V2", "front", 1522012),
    ("V3", "left-profile", 1522013),
    ("V4", "rear", 1522014),
    ("V5", "right-profile-ventilated", 1522015),
]
SOF = {0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF}


def jpeg_size(data: bytes) -> tuple[int, int]:
    if not data.startswith(b"\xff\xd8"):
        raise ValueError("Not a JPEG (missing SOI marker)")
    i = 2
    while i + 4 <= len(data):
        if data[i] != 0xFF:
            i += 1
            continue
        while i < len(data) and data[i] == 0xFF:
            i += 1
        if i >= len(data):
            break
        marker = data[i]
        i += 1
        if marker in (0xD8, 0xD9, 0x01) or 0xD0 <= marker <= 0xD7:
            continue
        if i + 2 > len(data):
            break
        length = int.from_bytes(data[i:i + 2], "big")
        if length < 2 or i + length > len(data):
            break
        if marker in SOF and length >= 7:
            height = int.from_bytes(data[i + 3:i + 5], "big")
            width = int.from_bytes(data[i + 5:i + 7], "big")
            return width, height
        i += length
    raise ValueError("JPEG dimensions not found")


def download(url: str, timeout: int, retries: int) -> tuple[bytes, str, int]:
    last_error = None
    for attempt in range(retries + 1):
        try:
            request = urllib.request.Request(url, headers={
                "User-Agent": USER_AGENT,
                "Accept": "image/jpeg,*/*;q=0.8",
            })
            with urllib.request.urlopen(request, timeout=timeout) as response:
                data = response.read()
                content_type = response.headers.get("Content-Type", "unknown")
                status = response.status
            jpeg_size(data)  # validates the response before saving
            return data, content_type, status
        except (urllib.error.URLError, urllib.error.HTTPError, TimeoutError, ValueError) as exc:
            last_error = exc
            if attempt < retries:
                time.sleep(min(2 ** attempt, 8))
    raise RuntimeError(f"{url}: {last_error}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=Path(__file__).parent / "refs")
    parser.add_argument("--timeout", type=int, default=45)
    parser.add_argument("--retries", type=int, default=3)
    parser.add_argument("--force", action="store_true", help="replace existing files")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)

    records, failures = [], []
    for view, label, image_id in VIEWS:
        filename = f"{view}_{label}.jpg"
        target = args.output / filename
        url = f"{BASE}/{image_id}/main-image"
        try:
            if target.exists() and not args.force:
                data = target.read_bytes()
                status = "EXISTING_NOT_OVERWRITTEN"
                content_type = "existing-file"
            else:
                data, content_type, status = download(url, args.timeout, args.retries)
                temp = target.with_suffix(".jpg.part")
                temp.write_bytes(data)
                os.replace(temp, target)
            width, height = jpeg_size(data)
            record = {
                "view": view, "label": label, "image_id": image_id,
                "source_url": url, "file": filename, "status": status,
                "content_type": content_type, "bytes": len(data),
                "width_px": width, "height_px": height,
                "sha256": hashlib.sha256(data).hexdigest(),
            }
            records.append(record)
            print(f"{view}: {filename} {width}x{height}, {len(data)} bytes, SHA-256 {record['sha256']}")
        except Exception as exc:
            failures.append({"view": view, "image_id": image_id, "url": url, "error": str(exc)})
            print(f"{view}: ERROR: {exc}")

    manifest = {
        "schema_version": 1,
        "object_id": OBJECT_ID,
        "accession_number": "49.163.4",
        "museum": "The Metropolitan Museum of Art",
        "object_page": "https://www.metmuseum.org/art/collection/search/24810",
        "rights_basis": "The Met Open Access / Public Domain designation; verify again before redistribution.",
        "retrieved_utc": datetime.now(timezone.utc).isoformat(),
        "runtime_use": "reference-only; never package these photographs as ViK runtime assets",
        "views": records,
        "failures": failures,
    }
    manifest_path = args.output / "manifest.json"
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Manifest: {manifest_path}")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
