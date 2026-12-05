"""extract-listen: per test, extract from LISTENING ETS 2026.pdf
- P1 photo bboxes (pages with 2 photos each) -> crop at 300dpi
- P3/P4 printed questions + options

Page discovery: tests start at cover pages ('LC 기출 TEST NN'). We locate the
test's page range by scanning for covers programmatically is impossible (scans),
so ranges are passed in or derived: 144 pages / 10 tests, test n covers occupy
roughly n*14.4 — instead we require an explicit mapping file data/extract/listen_ranges.json
built once by probe_covers() which vision-checks candidate pages.
"""

from __future__ import annotations

import json
from pathlib import Path

import pymupdf

from .extract_keys import render_page
from .ollama_client import vision_json, run_cached

COVER_PROMPT = """Look at this scanned book page. Is it a section cover page with large
letters 'LC' and text '기출 TEST' followed by a number? Answer JSON only:
{"cover": true, "test": <number or null>}"""

P1_BBOX_PROMPT = """This scanned TOEIC page shows Part 1 photographs: large photos each
labeled with a question number like '3.' at its top-left corner.
For EACH photo return JSON {"photos": [{"no": <int>, "bbox": [x0, y0, x1, y1]}]}
where bbox is the PHOTO IMAGE rectangle in PIXELS on this {w}x{h} image (not the label).
Order top-to-bottom. JSON only."""

QUESTIONS_PROMPT = """This scanned TOEIC listening page has printed questions, each like:
'32. What type of food ...?' followed by options '(A) Candy' '(B) Cheese' '(C) Bread' '(D) Pasta'.
Extract EVERY question on the page into JSON:
{"questions": [{"no": 32, "prompt": "...", "options": {"A": "Candy", "B": "Cheese", "C": "Bread", "D": "Pasta"}}]}
Rules: exact English text, fix obvious scan artifacts; question numbers as ints;
ignore directions boxes/part headers; if a graphic or chart belongs to a question,
still extract the text. JSON only."""


def probe_covers(pdf: Path, out_dir: Path, step_hint: int = 14, max_test: int = 10) -> dict[int, int]:
    """Vision-check pages to find cover page index per test. Cached."""
    cache = out_dir / "listen_covers.json"
    if cache.exists():
        return {int(k): v for k, v in json.loads(cache.read_text()).items()}
    doc = pymupdf.open(str(pdf))
    covers: dict[int, int] = {}
    # cover pages are roughly every 14-15 pages; probe expected neighborhoods
    for test in range(1, max_test + 1):
        approx = round((test - 1) * doc.page_count / 10)
        found = None
        for p in range(max(0, approx - 3), min(doc.page_count, approx + 5)):
            img = render_page(doc, p, out_dir / "probe" / f"lis_p{p:03d}.png", dpi=80)
            r = run_cached(out_dir / "probe" / f"cover_p{p:03d}.json",
                           lambda img=img: vision_json(img, COVER_PROMPT))
            if r.get("cover") and int(r.get("test") or 0) == test:
                found = p
                break
        if found is None:
            raise RuntimeError(f"cover for test {test} not found near page {approx}")
        covers[test] = found
    doc.close()
    cache.write_text(json.dumps(covers), encoding="utf-8")
    return covers


def extract_p1_photos(pdf: Path, test: int, cover: int, next_cover: int,
                      out_dir: Path, crop_dir: Path) -> list[dict]:
    """Find photo pages (cover+2 .. cover+4), bbox each photo, crop at 300dpi."""
    doc = pymupdf.open(str(pdf))
    results = []
    for p in range(cover + 2, min(cover + 5, next_cover)):
        img150 = render_page(doc, p, out_dir / "listen" / f"t{test:02d}" / f"lis150_p{p:03d}.png")
        pix = pymupdf.Pixmap(str(img150))
        data = run_cached(out_dir / "listen" / f"t{test:02d}" / f"p1bbox_p{p:03d}.json",
                          lambda img=img150, pix=pix: vision_json(
                              img, P1_BBOX_PROMPT.replace("{w}", str(pix.width)).replace("{h}", str(pix.height))))
        scale = 300 / 150
        page = doc[p]
        for ph in data.get("photos", []):
            x0, y0, x1, y1 = ph["bbox"]
            # bbox is in pixels of the 150dpi render -> pdf points = px / (150/72)
            pt = 72 / 150
            clip = pymupdf.Rect(x0 * pt, y0 * pt, x1 * pt, y1 * pt)
            out_img = crop_dir / f"t{test:02d}" / "p1" / f"q{int(ph['no']):03d}.jpg"
            out_img.parent.mkdir(parents=True, exist_ok=True)
            if not out_img.exists():
                pm = page.get_pixmap(dpi=300, clip=clip)
                pm.save(str(out_img))
            results.append({"no": int(ph["no"]), "image": str(out_img), "page": p})
    doc.close()
    return results


def extract_questions_range(pdf: Path, test: int, cover: int, next_cover: int,
                            out_dir: Path) -> list[dict]:
    """Extract all printed questions (P3/P4) in the test range after photo pages."""
    doc = pymupdf.open(str(pdf))
    questions: list[dict] = []
    for p in range(cover + 5, next_cover):
        img = render_page(doc, p, out_dir / "listen" / f"t{test:02d}" / f"lis150_p{p:03d}.png")
        data = run_cached(out_dir / "listen" / f"t{test:02d}" / f"q_p{p:03d}.json",
                          lambda img=img: vision_json(img, QUESTIONS_PROMPT))
        questions.extend(data.get("questions", []))
    doc.close()
    return questions
