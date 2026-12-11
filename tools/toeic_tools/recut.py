"""End-to-end recut of listening clips flagged in admin import review.

Flow: admin marks a group with `recut: {start, end, note?}` (seconds on the
clip timeline) and status review -> this tool finds the original de-mau source
clip, cuts [start, end] with ffmpeg, re-encodes 64k mono + loudnorm, writes
fresh waveform peaks, uploads both under a versioned object name (`-vN`),
updates the group's audioPath, clears the recut marker.  Status stays review —
the admin re-checks the waveform and publishes manually.
"""

from __future__ import annotations

import json
import re
import subprocess
import urllib.parse
import urllib.request
from pathlib import Path

from .gauth import FirebaseCliAuth
from .ingest_audio import group_id, peaks_file_for, scan_audio_dir, write_peaks
from .merge_import import (
    bump_content_version,
    firestore_patch,
    firestore_read,
    fs_base,
)
from .storage_io import content_type_for, upload_file

REPO = Path(__file__).resolve().parent.parent.parent
AUDIO_SRC = REPO / "de-mau" / "LISTENING" / "Audio" / "Audio"
BUILD_AUDIO = REPO / "data" / "de-mau-build" / "audio"

GID_RE = re.compile(r"^(t\d{2})-p(\d)-q(\d{3})(?:-(\d{3}))?$")


def query_recut_groups(auth: FirebaseCliAuth) -> list[dict]:
    """runQuery: groups having recut.requestedAt set (inequality matches only
    docs where the field exists)."""
    url = f"{fs_base().rsplit('/documents', 1)[0]}/documents:runQuery"
    body = json.dumps({
        "structuredQuery": {
            "from": [{"collectionId": "questionGroups"}],
            "where": {
                "fieldFilter": {
                    "field": {"fieldPath": "recut.requestedAt"},
                    "op": "GREATER_THAN_OR_EQUAL",
                    "value": {"timestampValue": "1970-01-01T00:00:00Z"},
                }
            },
        }
    }).encode()
    req = urllib.request.Request(
        url, data=body,
        headers={"Authorization": f"Bearer {auth.access_token()}",
                 "Content-Type": "application/json"})
    out = []
    for row in json.loads(urllib.request.urlopen(req).read()):
        doc = row.get("document")
        if doc:
            out.append({"id": doc["name"].rsplit("/", 1)[-1], "fields": doc.get("fields", {})})
    return out


def recut_clip(src: Path, dst: Path, start: float, end: float,
               bitrate_kbps: int = 64) -> None:
    """Accurate-seek trim + 64k mono loudnorm encode in one ffmpeg pass."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    if end <= start:
        raise ValueError(f"end {end} <= start {start}")
    subprocess.run([
        "ffmpeg", "-y", "-v", "error", "-i", str(src),
        "-ss", f"{start:.3f}", "-to", f"{end:.3f}",
        "-ac", "1", "-b:a", f"{bitrate_kbps}k", "-codec:a", "libmp3lame",
        "-af", "loudnorm=I=-16:TP=-1.5:LRA=11", str(dst),
    ], check=True)


def next_versioned(audio_path: str) -> str | None:
    """audio/t01/p3/q062-064.mp3 -> audio/t01/p3/q062-064-v2.mp3 (or -vN+1)."""
    m = re.match(r"^(.*?)(?:-v(\d+))?\.mp3$", audio_path)
    if not m:
        return None
    return f"{m.group(1)}-v{int(m.group(2) or 1) + 1}.mp3"


def process_recuts(auth: FirebaseCliAuth, dry_run: bool = False) -> tuple[int, list[str]]:
    rows = query_recut_groups(auth)
    problems: list[str] = []
    if not rows:
        return 0, problems
    entries = {e.group_id: e for e in scan_audio_dir(AUDIO_SRC)}
    done = 0
    for row in rows:
        gid = row["id"]
        m = GID_RE.match(gid)
        doc = firestore_read(f"questionGroups/{gid}", auth)
        recut = (doc or {}).get("recut") if doc else None
        if not m or doc is None or not isinstance(recut, dict):
            problems.append(f"{gid}: unparsable id or missing recut")
            continue
        start, end = float(recut.get("start") or 0), float(recut.get("end") or 0)
        entry = entries.get(gid)
        cur_audio = doc.get("audioPath") or ""
        new_path = next_versioned(cur_audio)
        if entry is None or not new_path or end <= start:
            problems.append(f"{gid}: no source clip / bad audioPath / bad range")
            continue
        local_mp3 = BUILD_AUDIO / new_path
        if dry_run:
            print(f"DRY {gid}: cut {entry.source_file} [{start:.1f},{end:.1f}] -> {new_path}")
            done += 1
            continue
        try:
            recut_clip(Path(entry.source_file), local_mp3, start, end)
            write_peaks(local_mp3)
            upload_file(auth, local_mp3, new_path, content_type_for(local_mp3))
            peaks_local = peaks_file_for(local_mp3)
            peaks_obj = new_path[:-4] + ".peaks.json"
            upload_file(auth, peaks_local, peaks_obj, content_type_for(peaks_local))
            firestore_patch(f"questionGroups/{gid}", {
                "audioPath": new_path,
                "recut": None,
            }, auth)
            done += 1
            print(f"{gid}: recut -> {new_path}")
        except Exception as e:  # keep processing other groups
            problems.append(f"{gid}: {e}")
    if done and not dry_run:
        bump_content_version(auth)
    return done, problems
