"""Listening questions extraction v2 (P3/P4 printed questions, q32-100):
indra line OCR + xy-cut ordering + deterministic parse. No passages here.

Output per test: [{"no", "prompt", "options": {"A"..}}] -> data/extract2/listen_q_tXX.json
"""

from __future__ import annotations

import json
import re
from pathlib import Path

from .parse_reading import linearize_indra, is_noise, split_question_lines

REPO = Path(__file__).resolve().parents[2]
LINES = REPO / "data" / "indralines" / "listening"
OUT = REPO / "data" / "extract2"

QSTART_RE = re.compile(r"^(\d{1,3})\s*[.)]\s*(\S.*)?$")
PART_RE = re.compile(r"^PART\s+\d", re.I)
DIRECTIONS_RE = re.compile(r"^(Directions|In the Listening test|You will hear)", re.I)


def covers() -> dict[int, int]:
    return {int(k): v for k, v in
            json.loads((REPO / "data" / "extract" / "listen_covers.json").read_text()).items()}


def parse_listen_test(test: int) -> dict:
    cv = covers()
    start = cv[test]
    end = cv.get(test + 1)
    if end is None:  # last test: cap at real page count (cv.get default 1e9 hangs)
        end = max(int(p.stem[1:]) for p in LINES.glob("p*.json")) + 1
    lines = linearize_indra(LINES, start, end)
    questions: list[dict] = []
    cur: dict | None = None
    in_directions = False

    def flush():
        nonlocal cur
        if cur:
            questions.append(cur)
            cur = None

    for ln in lines:
        text = ln["text"]
        if PART_RE.match(text) or DIRECTIONS_RE.match(text):
            flush()
            in_directions = True
            continue
        qm = QSTART_RE.match(text)
        if qm and 1 <= int(qm.group(1)) <= 100:
            in_directions = False
        if in_directions:
            continue
        if qm:
            no = int(qm.group(1))
            if 32 <= no <= 100:
                flush()
                cur = {"no": no, "lines": [qm.group(2) or ""], "page": ln["page"]}
                continue
        if cur is not None:
            cur["lines"].append(text)
    flush()

    out, problems = [], []
    for q in questions:
        r = split_question_lines(q["lines"])
        if r is None:
            problems.append(f"q{q['no']}: cannot split options :: {' '.join(q['lines'])[:90]}")
            continue
        prompt, opts = r
        out.append({"no": q["no"], "prompt": prompt, "options": opts})
    return {"test": test, "questions": out, "problems": problems}


def main(tests: list[int]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for t in tests:
        r = parse_listen_test(t)
        (OUT / f"listen_q_t{t:02d}.json").write_text(json.dumps(
            r["questions"], ensure_ascii=False, indent=1), encoding="utf-8")
        have = {q["no"] for q in r["questions"]}
        missing = [n for n in range(32, 101) if n not in have]
        print(f"t{t:02d}: {len(r['questions'])} questions, "
              f"{len(r['problems'])} problems, missing: {missing[:12]}")
        for p in r["problems"][:6]:
            print("  PROB", p[:110])
