"""extract-read: per test, extract P5/P6/P7 from READING ETS 2026.pdf.

P5: bare questions 101-130 (2 col x 4). P6: passages w/ numbered blanks 131-146.
P7: passages + questions 147-200. Passages may span pages -> group by
'Questions NNN-MMM refer to the following ...' headers.
Reading answers: location unverified; extract_answers_reading() probes the end
of the PDF for key tables.
"""

from __future__ import annotations

import json
from pathlib import Path

import pymupdf

from .extract_keys import render_page
from .ollama_client import vision_json, run_cached

READ_PROMPT = """This scanned page is from the reading section of a TOEIC test (questions numbered 101-200).
Extract all reading passages and all numbered questions on the page into JSON:
{
 "passages": [{"ref": "147-148" or null, "type": "e-mail|article|notice|advertisement|chat|letter|other",
   "title": "...", "body": "full passage text with blanks like '-------' or '(131)' kept inline"}],
 "questions": [{"no": 147, "prompt": "...", "options": {"A": "..", "B": "..", "C": "..", "D": ".."},
   "blank": false}]
}
Rules:
- 'ref' is the question range in the header 'Questions 147-148 refer to the following ...' (null if none).
- A page may contain multiple passages (e.g. an article AND an e-mail box); extract every one.
- Questions may be arranged in two columns; extract them all.
- P5 questions (101-130) are standalone sentences with a blank shown as dashes: keep the dashes in 'prompt'; no passage.
- For P6, the passage body contains numbered blanks like '(131)'; matching questions offer word/phrase options OR sentence-insertion - set blank=true for P6 questions.
- Exact English text; numbers as ints; output JSON only."""

QUESTIONS_FALLBACK_PROMPT = """Extract all numbered questions on this page with their 4 options
into JSON: {"questions": [{"no": 172, "prompt": "...", "options": {"A": "..", "B": "..", "C": "..", "D": ".."}}]}.
Questions may be in two columns; extract every one. Exact English text; numbers as ints; JSON only."""


def extract_read_page(img):
    """Combined prompt first; if zero questions come back, retry with a
    questions-only prompt - the combined prompt makes the model bail out on
    sparse question-only pages (large empty areas, no passage in sight)."""
    data = vision_json(img, READ_PROMPT)
    if isinstance(data, dict) and not data.get("questions"):
        try:
            qd = vision_json(img, QUESTIONS_FALLBACK_PROMPT)
            if isinstance(qd, dict) and qd.get("questions"):
                data["questions"] = qd["questions"]
        except Exception:
            pass
    return data


ANSWER_KEY_PROBE = """Does this scanned page contain answer-key tables for a TOEIC READING test
(numbers 101-200 each with a letter A-D, possibly in grids/panels, Korean titles)?
If yes extract ALL: {"has_keys": true, "panels": [{"test": 1, "answers": {"101": "B", ...}}]}
If no: {"has_keys": false}. JSON only."""


def probe_reading_keys(pdf: Path, out_dir: Path, tail: int = 30) -> dict[int, dict[str, str]]:
    """Scan the last `tail` pages for reading answer keys. Cached per page."""
    doc = pymupdf.open(str(pdf))
    merged: dict[int, dict[str, str]] = {}
    start = max(0, doc.page_count - tail)
    for p in range(start, doc.page_count):
        img = render_page(doc, p, out_dir / "rkeys" / f"rea_p{p:03d}.png")
        data = run_cached(out_dir / "rkeys" / f"probe_p{p:03d}.json",
                          lambda img=img: vision_json(img, ANSWER_KEY_PROBE))
        if data.get("has_keys"):
            for panel in data.get("panels", []):
                t = int(panel["test"])
                merged.setdefault(t, {}).update(
                    {str(k): str(v).strip().upper() for k, v in panel["answers"].items()})
    doc.close()
    return merged


def probe_read_covers(pdf: Path, out_dir: Path, max_test: int = 10) -> dict[int, int]:
    """Find cover page per test ('RC 기출 TEST NN'). Same approach as listening."""
    from .extract_listen import probe_covers, COVER_PROMPT
    cache = out_dir / "read_covers.json"
    if cache.exists():
        return {int(k): v for k, v in json.loads(cache.read_text()).items()}
    doc = pymupdf.open(str(pdf))
    covers: dict[int, int] = {}
    prompt = COVER_PROMPT.replace("'LC'", "'RC'")
    for test in range(1, max_test + 1):
        approx = round((test - 1) * doc.page_count / 10)
        found = None
        for p in range(max(0, approx - 3), min(doc.page_count, approx + 5)):
            img = render_page(doc, p, out_dir / "probe" / f"rea_p{p:03d}.png", dpi=80)
            r = run_cached(out_dir / "probe" / f"rcover_p{p:03d}.json",
                           lambda img=img: vision_json(img, prompt))
            if r.get("cover") and int(r.get("test") or 0) == test:
                found = p
                break
        if found is None:
            raise RuntimeError(f"reading cover for test {test} not found near {approx}")
        covers[test] = found
    doc.close()
    cache.write_text(json.dumps(covers), encoding="utf-8")
    return covers


def extract_reading_test(pdf: Path, test: int, cover: int, next_cover: int,
                         out_dir: Path) -> dict:
    """Extract all passages + questions for one test."""
    doc = pymupdf.open(str(pdf))
    passages: list[dict] = []
    questions: list[dict] = []
    for p in range(cover + 1, next_cover):
        img = render_page(doc, p, out_dir / "read" / f"t{test:02d}" / f"rea150_p{p:03d}.png")
        try:
            data = run_cached(out_dir / "read" / f"t{test:02d}" / f"page_p{p:03d}.json",
                              lambda img=img: extract_read_page(img))
        except Exception as e:
            print(f"warn: reading page {p} failed, skipped: {e}")
            continue
        for pa in data.get("passages", []):
            pa["page"] = p
            passages.append(pa)
        questions.extend(data.get("questions", []))
    doc.close()
    return {"passages": passages, "questions": questions}
