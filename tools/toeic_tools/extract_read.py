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

QUESTIONS_FALLBACK_PROMPT = """This page contains only multiple-choice questions; their reading passage is printed on a different page. Extract all numbered questions on this page with their 4 options
into JSON: {"questions": [{"no": 172, "prompt": "...", "options": {"A": "..", "B": "..", "C": "..", "D": ".."}}]}.
Questions may be in two columns; extract every one. Exact English text; numbers as ints; JSON only."""


def extract_read_page(img):
    """Combined prompt first; if zero questions come back, retry with a
    questions-only prompt - the combined prompt makes the model bail out on
    sparse question-only pages (large empty areas, no passage in sight).
    The model is stochastic even at temperature 0, so empty results retry."""
    data = {}
    for _ in range(3):
        try:
            data = vision_json(img, READ_PROMPT)
        except Exception:
            continue
        if isinstance(data, dict) and (data.get("questions") or data.get("passages")):
            break
    if not isinstance(data, dict):
        return {"passages": [], "questions": []}
    for _ in range(3):
        if data.get("questions"):
            break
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
    """Deterministic cover detection via ink ratio: covers are near-blank
    decorative pages (< 0.02 ink). Consecutive low-ink pages group together
    (cover + inside-title); first of each group is the cover. Group ordinal
    = test number. Validated against vision probes: T1@0, T2@29, keys@299."""
    from .extract_listen import page_ink_ratios
    cache = out_dir / "read_covers.json"
    if cache.exists():
        cached = {int(k): v for k, v in json.loads(cache.read_text()).items()}
        if len(cached) >= max_test:
            return cached
        cache.unlink()
    doc = pymupdf.open(str(pdf))
    ratios = page_ink_ratios(doc)
    doc.close()
    lows = [p for p, x in enumerate(ratios) if x < 0.02]
    groups: list[list[int]] = []
    cur = [lows[0]]
    for p in lows[1:]:
        if p - cur[-1] <= 1:
            cur.append(p)
        else:
            groups.append(cur)
            cur = [p]
    groups.append(cur)
    firsts = [g[0] for g in groups]
    if len(firsts) < max_test + 1:
        raise RuntimeError(f"expected at least {max_test + 1} blank groups, got {firsts}")
    covers = {t: firsts[t - 1] for t in range(1, 11)}
    cache.write_text(json.dumps(covers), encoding="utf-8")
    print(f"read covers by ink: {covers}")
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
        print(f"  read t{test:02d} p{p}: +{len(data.get('questions', []))}q +{len(data.get('passages', []))}p", flush=True)
    doc.close()
    return {"passages": passages, "questions": questions}
