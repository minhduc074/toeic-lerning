"""ingest-audio: map de-mau clip filenames to question groups, re-encode
to 64k mono mp3, write per-test manifests.

Filename grammar (ETS 2026 samples):
  E26-T01-01.mp3       -> test t01, question 1   (P1/P2 single question)
  E26-T01-32-34.mp3    -> test t01, questions 32-34 (P3/P4 shared audio group)

Question number -> part:
  1-6   P1 photographs        7-31  P2 question-response
  32-70 P3 conversations      71-100 P4 talks

Storage layout (docs/DESIGN.md): audio/t01/p3/q032-034.mp3
"""

from __future__ import annotations

import json
import math
import re
import struct
import subprocess
from dataclasses import dataclass, asdict
from pathlib import Path

FILENAME_RE = re.compile(r"E26-T(\d{2})-(\d{2,3})(?:-(\d{2,3}))?\.mp3$", re.I)

EXPECTED_PER_TEST = 54  # 6 P1 + 25 P2 + 13 P3 groups + 10 P4 groups


def part_of(q_start: int) -> int:
    if q_start <= 6:
        return 1
    if q_start <= 31:
        return 2
    if q_start <= 70:
        return 3
    return 4


@dataclass
class ClipEntry:
    source_file: str
    test: str          # 't01'
    part: int
    q_start: int
    q_end: int
    group_id: str      # 't01-p3-q032-034' — matches questionGroups doc id
    storage_path: str  # 'audio/t01/p3/q032-034.mp3'
    duration_sec: float = 0.0
    size_bytes: int = 0
    peaks_path: str | None = None


def group_id(test: str, part: int, q_start: int, q_end: int) -> str:
    if q_start == q_end:
        return f"{test}-p{part}-q{q_start:03d}"
    return f"{test}-p{part}-q{q_start:03d}-{q_end:03d}"


def storage_path(test: str, part: int, q_start: int, q_end: int) -> str:
    gid = group_id(test, part, q_start, q_end).replace(f"{test}-p{part}-", "")
    return f"audio/{test}/p{part}/{gid}.mp3"


def scan_audio_dir(audio_dir: Path) -> list[ClipEntry]:
    """Parse every E26-*.mp3 into clip entries; raise on unparsable names."""
    entries, bad = [], []
    for f in sorted(audio_dir.rglob("E26-T*-*.mp3")):
        m = FILENAME_RE.search(f.name)
        if not m:
            bad.append(f.name)
            continue
        t, qs, qe = int(m.group(1)), int(m.group(2)), m.group(3)
        q_end = int(qe) if qe else qs
        entries.append(ClipEntry(
            source_file=str(f),
            test=f"t{t:02d}",
            part=part_of(qs),
            q_start=qs,
            q_end=q_end,
            group_id=group_id(f"t{t:02d}", part_of(qs), qs, q_end),
            storage_path=storage_path(f"t{t:02d}", part_of(qs), qs, q_end),
        ))
    if bad:
        raise ValueError(f"unparsable filenames: {bad[:5]}{'...' if len(bad) > 5 else ''}")
    return entries


def ffprobe_duration(path: Path) -> float:
    out = subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries", "format=duration",
        "-of", "csv=p=0", str(path)], text=True).strip()
    return float(out)


def reencode(src: Path, dst: Path, bitrate_kbps: int = 64, loudnorm: bool = True) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    if dst.exists():
        return  # idempotent
    cmd = ["ffmpeg", "-y", "-v", "error", "-i", str(src), "-ac", "1",
           "-b:a", f"{bitrate_kbps}k", "-codec:a", "libmp3lame"]
    if loudnorm:
        cmd += ["-af", "loudnorm=I=-16:TP=-1.5:LRA=11"]
    cmd.append(str(dst))
    subprocess.run(cmd, check=True)


def peaks_file_for(mp3_path: Path) -> Path:
    return mp3_path.with_name(mp3_path.name[:-4] + ".peaks.json")


def write_peaks(mp3_path: Path, buckets: int = 800) -> Path:
    """Decode a clip to 8 kHz mono PCM and write normalized max-abs peaks.

    The admin web only needs a review waveform, so a small JSON file beside the
    mp3 is enough (`q032-034.peaks.json`). Generated files are immutable build
    artifacts and are uploaded together with the audio tree.
    """
    out = peaks_file_for(mp3_path)
    if out.exists():
        return out
    pcm = subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", str(mp3_path),
        "-ac", "1", "-ar", "8000", "-f", "s16le", "-",
    ])
    count = len(pcm) // 2
    if count == 0:
        raise ValueError(f"empty PCM decode for {mp3_path}")
    samples = struct.unpack("<" + "h" * count, pcm[: count * 2])
    global_max = max(1, max(abs(x) for x in samples))
    bucket_size = max(1, math.ceil(count / buckets))
    peaks: list[float] = []
    for start in range(0, count, bucket_size):
        v = max(abs(x) for x in samples[start:start + bucket_size]) / global_max
        peaks.append(round(min(1.0, v), 4))
    out.write_text(json.dumps({
        "version": 1,
        "source": mp3_path.name,
        "sampleRate": 8000,
        "buckets": len(peaks),
        "peaks": peaks,
    }, separators=(",", ":")), encoding="utf-8")
    return out


def ingest(audio_dir: Path, build_dir: Path, tests: list[str] | None = None,
           bitrate_kbps: int = 64, loudnorm: bool = True) -> dict[str, Path]:
    """Re-encode all clips and write manifest per test. Returns {test: manifest path}."""
    entries = scan_audio_dir(audio_dir)
    if tests:
        wanted = {t.lower() for t in tests}
        entries = [e for e in entries if e.test in wanted]
    if not entries:
        raise ValueError("no clips matched")

    by_test: dict[str, list[ClipEntry]] = {}
    for e in entries:
        by_test.setdefault(e.test, []).append(e)

    manifests: dict[str, Path] = {}
    for test, clips in sorted(by_test.items()):
        for c in clips:
            dst = build_dir / c.storage_path
            reencode(Path(c.source_file), dst, bitrate_kbps, loudnorm)
            peaks = write_peaks(dst)
            c.duration_sec = round(ffprobe_duration(dst), 2)
            c.size_bytes = dst.stat().st_size
            c.peaks_path = peaks.relative_to(build_dir).as_posix()
        mpath = build_dir / "manifests" / f"{test}.json"
        mpath.parent.mkdir(parents=True, exist_ok=True)
        mpath.write_text(json.dumps(
            {"test": test, "clip_count": len(clips),
             "expected_clip_count": EXPECTED_PER_TEST,
             "complete": len(clips) == EXPECTED_PER_TEST,
             "clips": [asdict(c) for c in clips]},
            indent=2, ensure_ascii=False), encoding="utf-8")
        manifests[test] = mpath
    return manifests
