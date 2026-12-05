"""merge + validate extracted data into questionGroups docs, import to Firestore."""

from __future__ import annotations

import json
import re
import urllib.request
import urllib.parse
from pathlib import Path

from .gauth import FirebaseCliAuth

PROJECT = "<project>"
FS = f"https://firestore.googleapis.com/v1/projects/{PROJECT}/databases/(default)/documents"


def part_of_listen(q: int) -> int:
    return 1 if q <= 6 else 2 if q <= 31 else 3 if q <= 70 else 4


def part_of_read(q: int) -> int:
    return 5 if q <= 130 else 6 if q <= 146 else 7


def group_key_listening(q: int) -> tuple[int, int]:
    """(start, end) of the audio group containing question q."""
    if q <= 31:
        return q, q
    base = 32 if q <= 70 else 71
    idx = (q - base) // 3
    start = base + idx * 3
    return start, min(start + 2, 100)


def fs_value(v):
    if v is None:
        return {"nullValue": None}
    if isinstance(v, bool):
        return {"booleanValue": v}
    if isinstance(v, int):
        return {"integerValue": str(v)}
    if isinstance(v, float):
        return {"doubleValue": v}
    if isinstance(v, str):
        return {"stringValue": v}
    if isinstance(v, list):
        return {"arrayValue": {"values": [fs_value(x) for x in v]}}
    if isinstance(v, dict):
        return {"mapValue": {"fields": {k: fs_value(x) for k, x in v.items()}}}
    raise TypeError(type(v))


def firestore_write(doc_path: str, fields: dict, auth: FirebaseCliAuth) -> None:
    """Create/replace a document via REST. doc_path e.g. 'questionGroups/t01-p1-q001'."""
    url = f"{FS}/{doc_path}"
    body = json.dumps({"fields": {k: fs_value(v) for k, v in fields.items()}}).encode()
    req = urllib.request.Request(url, data=body, method="PATCH",
                                 headers={"Authorization": f"Bearer {auth.access_token()}",
                                          "Content-Type": "application/json"})
    urllib.request.urlopen(req).read()


def build_groups(test: str, answers: dict[str, str], questions: list[dict],
                 p1_photos: list[dict], read_data: dict | None,
                 read_answers: dict[str, str] | None,
                 transcripts: dict | None = None) -> list[dict]:
    """Merge extraction outputs into questionGroup docs (as plain dicts)."""
    tid = int(test[1:])
    groups: dict[str, dict] = {}

    def gkey(part: int, qs: int, qe: int) -> str:
        return f"{test}-p{part}-q{qs:03d}" if qs == qe else f"{test}-p{part}-q{qs:03d}-{qe:03d}"

    def get_group(part: int, qs: int, qe: int) -> dict:
        key = gkey(part, qs, qe)
        if key not in groups:
            g = {
                "part": part, "status": "draft",
                "collection": "ets2026",
                "questions": [], "passages": [], "imagePaths": [],
                "source": {"kind": "test", "testId": f"E26-T{tid:02d}",
                           "qStart": qs, "qEnd": qe},
                "difficulty": 3,
            }
            if part <= 4:
                suffix = f"q{qs:03d}" if qs == qe else f"q{qs:03d}-{qe:03d}"
                g["audioPath"] = f"audio/{test}/p{part}/{suffix}.mp3"
            if part == 1:
                g["imagePaths"] = [f"images/{test}/p1/q{qs:03d}.jpg"]
            groups[key] = g
        return groups[key]

    qmap = {int(q["no"]): q for q in questions}
    transcripts = transcripts or {}

    def transcript_for(qs: int) -> dict:
        return transcripts.get(str(qs)) or transcripts.get(qs) or {}

    # listening: all 100 questions, using answers (P1/P2 have no printed text)
    for qno in range(1, 101):
        part = part_of_listen(qno)
        qs, qe = group_key_listening(qno)
        g = get_group(part, qs, qe)
        src = qmap.get(qno)
        tr = transcript_for(qs)
        if tr.get("transcript") and not g.get("transcript"):
            g["transcript"] = tr["transcript"]
        opts = (src or {}).get("options", {})
        if not opts and tr.get("optionsText"):
            opts = tr["optionsText"]
        q = {"no": qno, "prompt": (src or {}).get("prompt", ""),
             "options": [{"key": k, "text": v} for k, v in sorted(opts.items())],
             "answer": answers.get(str(qno), "")}
        g["questions"].append(q)

    missing = [q["no"] for gr in groups.values() for q in gr["questions"] if not q["answer"]]
    if missing:
        raise ValueError(f"missing answers for questions: {missing[:10]}")

    if read_data:
        # group reading questions: P5 singles; P6/P7 by passage ref
        ref_passages: dict[str, dict] = {}
        for pa in read_data.get("passages", []):
            if pa.get("ref"):
                ref_passages[pa["ref"]] = pa
        for q in sorted(read_data.get("questions", []), key=lambda x: int(x["no"])):
            qno = int(q["no"])
            part = part_of_read(qno)
            ans = (read_answers or {}).get(str(qno), "")
            qq = {"no": qno, "prompt": q.get("prompt", ""),
                  "options": [{"key": k, "text": v} for k, v in sorted(q.get("options", {}).items())],
                  "answer": ans}
            if part == 5:
                g = get_group(5, qno, qno)
                g["questions"].append(qq)
            else:
                # find the passage whose ref range contains qno
                owner = None
                for ref, pa in ref_passages.items():
                    m = re.match(r"(\d+)-(\d+)", str(ref))
                    if m and int(m.group(1)) <= qno <= int(m.group(2)):
                        owner = (ref, pa, int(m.group(1)), int(m.group(2)))
                        break
                if owner:
                    ref, pa, qs, qe = owner
                    g = get_group(part, qs, qe)
                    if not any(p.get("body") == pa.get("body") for p in g["passages"]):
                        g["passages"].append({"type": pa.get("type", "other"),
                                              "title": pa.get("title"),
                                              "body": pa.get("body", "")})
                    if not any(x["no"] == qno for x in g["questions"]):
                        g["questions"].append(qq)
                else:
                    # standalone P7 question without detected passage — own group
                    g = get_group(part, qno, qno)
                    if not any(x["no"] == qno for x in g["questions"]):
                        g["questions"].append(qq)

    out = []
    for key, g in sorted(groups.items()):
        g["questions"].sort(key=lambda x: x["no"])
        if not g["passages"]:
            g.pop("passages")
        if not g.get("imagePaths"):
            g.pop("imagePaths", None)
        out.append((key, g))
    return out


def validate_groups(groups: list[tuple[str, dict]]) -> list[str]:
    problems = []
    for key, g in groups:
        for q in g["questions"]:
            if q["answer"] not in "ABCD" or len(q["answer"]) != 1:
                problems.append(f"{key}: q{q['no']} bad answer '{q['answer']}'")
            if g["part"] >= 3 and len(q["options"]) != 4:
                problems.append(f"{key}: q{q['no']} has {len(q['options'])} options")
            # P1/P2 missing option texts -> skeleton fallback (importable, but
            # transcript-reveal feature won't work for that question)
    return problems
