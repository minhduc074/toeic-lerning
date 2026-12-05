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


# Manual question repairs: questions the geometric parse cannot recover
# (dense column interleaving). Content verified against the print layout.
MANUAL_QUESTIONS = {
    (1, 162): {
        "no": 162,
        "options": {"A": "recently", "B": "exactly", "C": "slightly", "D": "only"},
    },
    (2, 168): {
        "no": 168,
        "prompt": "Who most likely is the intended audience of the advertisement?",
        "options": {
            "A": "Coordinators of after-school music programs",
            "B": "Professional musicians",
            "C": "Individuals with no music experience",
            "D": "Music store owners",
        },
    },
}


# Manual repairs for cases OCR fundamentally cannot capture (e.g. a blank
# line for a sentence-insertion question renders as pure whitespace).
# (test, ref) -> list of (find, replace) applied to the passage body.
MANUAL_PASSAGE_PATCHES = {
    (1, "161-163"): [
        ("as well as their healthy", """as well as their healthy
vitamins and minerals. Now our customers can enjoy the convenience of frozen food
without sacrificing quality.
Vimalo Brands has partnered with Vancouver-area farms to obtain produce and
meat for the Nutridinna line. “By keeping our operations local, we avoid shipping
delays and can flash-freeze freshly harvested vegetables at their peak of ripeness,”
Martens said. “Our customers benefit further, since our products can be kept in the
freezer for up to six months.” Nutridinna foods will be available in supermarkets
beginning in November. Frozen fish and other seafood will be added early next year."""),
    ],
    (3, "135-138"): [
        ("company. --- , Winnie", "company. --135-- , Winnie"),
        ("about her -.", "about her --136-- ."),
        ("her -- day with us. .", "her --137-- day with us. --138--"),
    ],
}


def extract_test_read(test: int) -> dict:
    cv = covers()
    start = cv[test]
    end = cv.get(test + 1, 10**9)
    nxt = end
    # pages exist up to cover of next test or end of book
    lines = linearize_indra(LINES, start, min(nxt, 10**9))
    fin = finalize(parse_test(None, start, nxt, lines))
    for pa in fin["passages"]:
        for find, repl in MANUAL_PASSAGE_PATCHES.get((test, pa["ref"]), []):
            if find in pa.get("body", ""):
                pa["body"] = pa["body"].replace(find, repl)
            elif "--137--" in pa.get("body", ""):
                pass  # already numbered; the --137-- replace below handles q138 only
    for (tt, qno), q in MANUAL_QUESTIONS.items():
        if tt != test:
            continue
        existing = next((x for x in fin["questions"] if x["no"] == qno), None)
        if existing is None:
            fin["questions"].append(dict(q))
            fin["questions"].sort(key=lambda x: x["no"])
        else:
            for k, v in q.items():
                if k != "no":
                    existing[k] = v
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
