"""Merge data/explain/<test>/<groupId>.json outputs into Firestore questionGroups.

Read-modify-write per group: transcript (when present) and transcriptVi on the
group, explanation/explanationVi/vocab per question matched by `no`. Sets
explanationStatus=draft (admin approves to reviewed), explanationModel,
explanationUpdatedAt. Never touches `status`.
"""

from __future__ import annotations

import json
import urllib.request
import urllib.parse
from datetime import datetime, timezone
from pathlib import Path

from .gauth import FirebaseCliAuth
from .merge_import import fs_base, fs_value


def fs_decode(v):
    """Decode one Firestore REST value back to a python object."""
    if "stringValue" in v:
        return v["stringValue"]
    if "integerValue" in v:
        return int(v["integerValue"])
    if "doubleValue" in v:
        return v["doubleValue"]
    if "booleanValue" in v:
        return v["booleanValue"]
    if "nullValue" in v:
        return None
    if "arrayValue" in v:
        return [fs_decode(x) for x in v.get("arrayValue", {}).get("values", [])]
    if "mapValue" in v:
        return {k: fs_decode(x) for k, x in v.get("mapValue", {}).get("fields", {}).items()}
    if "timestampValue" in v:
        return v["timestampValue"]
    return None


def read_group(key: str, auth: FirebaseCliAuth) -> dict:
    req = urllib.request.Request(f"{fs_base()}/questionGroups/{key}",
                                 headers={"Authorization": f"Bearer {auth.access_token()}"})
    d = json.loads(urllib.request.urlopen(req).read())
    return {k: fs_decode(v) for k, v in d.get("fields", {}).items()}


def write_group(key: str, fields: dict, auth: FirebaseCliAuth) -> None:
    body = json.dumps({"fields": {k: fs_value(v) for k, v in fields.items()}}).encode()
    req = urllib.request.Request(f"{fs_base()}/questionGroups/{key}", data=body, method="PATCH",
                                 headers={"Authorization": f"Bearer {auth.access_token()}",
                                          "Content-Type": "application/json"})
    urllib.request.urlopen(req).read()


def validate_explain(data: dict, expect_nos: list[int]) -> list[str]:
    problems = []
    qs = {q.get("no"): q for q in data.get("questions", [])}
    for no in expect_nos:
        q = qs.get(no)
        if q is None:
            problems.append(f"missing question {no}")
            continue
        if not (q.get("explanation") or "").strip():
            problems.append(f"q{no}: empty explanation")
        if not (q.get("explanationVi") or "").strip():
            problems.append(f"q{no}: empty explanationVi")
    if "transcriptVi" in data and not str(data["transcriptVi"]).strip():
        problems.append("empty transcriptVi")
    return problems


def apply_explain(key: str, data: dict, auth: FirebaseCliAuth,
                  model: str = "swe-agent", dry_run: bool = False) -> tuple[bool, str]:
    """Merge one explain output file into its Firestore group. Returns (ok, msg)."""
    cur = read_group(key, auth)
    part = int(cur.get("part", 0))
    expect_nos = [int(q["no"]) for q in cur.get("questions", [])]
    # P1/P2 and groups without per-question explanations: transcriptVi only
    needs_expl = part >= 3
    problems = validate_explain(data, expect_nos if needs_expl else [])
    if part <= 4 and not data.get("transcriptVi"):
        problems.append("listening group missing transcriptVi")
    if problems:
        return False, "; ".join(problems[:3])

    changed = False
    if data.get("transcript") and data["transcript"] != cur.get("transcript"):
        cur["transcript"] = data["transcript"]
        changed = True
    if data.get("transcriptVi") and data["transcriptVi"] != cur.get("transcriptVi"):
        cur["transcriptVi"] = data["transcriptVi"]
        changed = True
    qmap = {q["no"]: q for q in data.get("questions", [])}
    new_questions = []
    for q in cur.get("questions", []):
        src = qmap.get(q["no"])
        if src:
            for f in ("explanation", "explanationVi"):
                if src.get(f) and src[f] != q.get(f):
                    q[f] = src[f]
                    changed = True
            if src.get("vocab") and src["vocab"] != q.get("vocab"):
                q["vocab"] = src["vocab"]
                changed = True
        new_questions.append(q)
    cur["questions"] = new_questions
    if not changed:
        return True, "unchanged"
    cur["explanationStatus"] = "draft"
    cur["explanationModel"] = model
    cur["explanationUpdatedAt"] = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    if dry_run:
        return True, "would write"
    write_group(key, cur, auth)
    return True, "written"
