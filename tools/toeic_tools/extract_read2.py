"""Reading extraction v2: indra line OCR + xy-cut ordering + deterministic parse.

extract_read2(tests='t01,t02,...') -> data/extract2/read_tXX.json + validation report.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

from .parse_reading import parse_test, finalize, validate, linearize_indra

REPO = Path(__file__).resolve().parents[2]
LINES = REPO / "data" / "indralines" / "reading"
OUT = REPO / "data" / "extract2"

PASSAGE_TYPE_WORDS = {
    "article": "article", "e-mail": "email", "email": "email", "notice": "notice",
    "advertisement": "advertisement", "letter": "letter", "memo": "memo",
    "online chat": "chat", "chat": "chat", "text-message": "chat",
    "flyer": "flyer", "form": "form", "invoice": "invoice", "review": "review",
    "schedule": "schedule", "web page": "webpage", "webpage": "webpage",
}


def passage_type(hint: str) -> str:
    h = hint.lower()
    for k, v in PASSAGE_TYPE_WORDS.items():
        if k in h:
            return v
    return "other"


def covers() -> dict[int, int]:
    return {int(k): v for k, v in
            json.loads((REPO / "data" / "extract" / "read_covers.json").read_text()).items()}


def extract_test_read(test: int) -> dict:
    cv = covers()
    start = cv[test]
    end = cv.get(test + 1, 10**9)
    nxt = end
    # pages exist up to cover of next test or end of book
    lines = linearize_indra(LINES, start, min(nxt, 10**9))
    fin = finalize(parse_test(None, start, nxt, lines))
    errs = validate(fin)
    for pa in fin["passages"]:
        pa["type"] = passage_type(pa.get("hint", ""))
        pa.pop("hint", None)
    return {"test": test, "questions": fin["questions"], "passages": fin["passages"],
            "problems": fin["problems"], "errors": errs}


def main(tests: list[int]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for t in tests:
        r = extract_test_read(t)
        out = OUT / f"read_t{t:02d}.json"
        out.write_text(json.dumps(
            {"passages": r["passages"], "questions": r["questions"]},
            ensure_ascii=False, indent=1), encoding="utf-8")
        nq = len(r["questions"])
        print(f"t{t:02d}: {nq} questions, {len(r['passages'])} passages, "
              f"{len(r['problems'])} problems, {len(r['errors'])} errors")
        for p in r["problems"][:5]:
            print("  PROB", p[:110])
        for e in r["errors"]:
            print("  ERR", e[:160])
