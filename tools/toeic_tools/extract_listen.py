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
still extract the text. If the page has NO printed questions (directions-only or blank pages),
return {"questions": []}. Always respond with valid JSON, never empty. JSON only."""


def page_ink_ratios(doc, dpi: int = 40) -> list[float]:
    """Ink (dark pixel) ratio per page at low dpi - fast, deterministic."""
    import io

    from PIL import Image
    ratios = []
    for p in range(doc.page_count):
        pix = doc[p].get_pixmap(dpi=dpi)
        img = Image.open(io.BytesIO(pix.tobytes("png"))).convert("L")
        px = list(img.getdata())
        ratios.append(sum(1 for x in px if x < 200) / len(px))
    return ratios


def probe_covers(pdf: Path, out_dir: Path, step_hint: int = 14, max_test: int = 10) -> dict[int, int]:
    """Detect covers deterministically: cover pages are near-blank decorative
    title pages (ink ratio < 0.015) while every content page has > 0.017.
    Covers appear in test order, so ordinal position = test number."""
    cache = out_dir / "listen_covers.json"
    if cache.exists():
        cached = {int(k): v for k, v in json.loads(cache.read_text()).items()}
        if len(cached) >= max_test:
            return cached
        cache.unlink()  # partial cache from a smaller max_test - recompute
    doc = pymupdf.open(str(pdf))
    ratios = page_ink_ratios(doc)
    blanks = [p for p, r in enumerate(ratios) if r < 0.015]
    doc.close()
    if len(blanks) < 10:
        raise RuntimeError(f"only {len(blanks)} blank cover-like pages found: {blanks}")
    covers = {t: blanks[t - 1] for t in range(1, 11)}
    cache.write_text(json.dumps(covers), encoding="utf-8")
    print(f"covers by ink: {covers}")
    return covers


def extract_p1_photos(pdf: Path, test: int, cover: int, next_cover: int,
                      out_dir: Path, crop_dir: Path) -> list[dict]:
    """Find photo pages (cover+2 .. cover+4), bbox each photo, crop at 300dpi."""
    doc = pymupdf.open(str(pdf))
    results = []
    for p in range(cover + 2, min(cover + 5, next_cover)):
        img150 = render_page(doc, p, out_dir / "listen" / f"t{test:02d}" / f"lis150_p{p:03d}.png")
        pix = pymupdf.Pixmap(str(img150))
        img150_w, img150_h = pix.width, pix.height
        data = run_cached(out_dir / "listen" / f"t{test:02d}" / f"p1bbox_p{p:03d}.json",
                          lambda img=img150, pix=pix: vision_json(
                              img, P1_BBOX_PROMPT.replace("{w}", str(pix.width)).replace("{h}", str(pix.height))))
        scale = 300 / 150
        page = doc[p]
        for ph in data.get("photos", []):
            x0, y0, x1, y1 = ph["bbox"]
            # vision bboxes run tight — pad 15% of w/h each side, clip to page
            pw, phh = (x1 - x0) * 0.15, (y1 - y0) * 0.15
            x0, x1 = max(0, x0 - pw), min(img150_w, x1 + pw)
            y0, y1 = max(0, y0 - phh), min(img150_h, y1 + phh)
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
        cache = out_dir / "listen" / f"t{test:02d}" / f"q_p{p:03d}.json"
        try:
            data = run_cached(cache, lambda img=img: vision_json(img, QUESTIONS_PROMPT))
            questions.extend(data.get("questions", []))
            print(f"  lis t{test:02d} p{p}: +{len(data.get('questions', []))}q", flush=True)
        except Exception as e:
            print(f"warn: page {p} failed, skipped: {e}")
    doc.close()
    return questions
