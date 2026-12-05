"""extract-keys: read listening answer-key summary pages from TRANSCRIPT.pdf.

Pages 1-3 (0-indexed) hold panels '기출 TEST n' in a 2x2 grid, each panel a
5-column grid of 'N (X)' answers. The full page is too dense for one vision
call (400 answers -> truncated JSON), so the page is split into quadrants
first; each quadrant usually holds exactly one test panel.
"""

from __future__ import annotations

import json
from pathlib import Path

import pymupdf

from .ollama_client import vision_json, run_cached

PANEL_PROMPT = """This image is one panel of a Korean TOEIC answer key titled "기출 TEST n".
It lists answers as: question_number (LETTER) in a 5-column grid, e.g. 1 (B)  2 (D).
Extract into JSON: {"test": <panel number int>, "answers": {"1": "B", "2": "D", ...}}
Include EVERY visible question (up to 100). Letters in {A,B,C,D}. JSON only."""


def render_page(doc: pymupdf.Document, page: int, out: Path, dpi: int = 150) -> Path:
    out.parent.mkdir(parents=True, exist_ok=True)
    pix = doc[page].get_pixmap(dpi=dpi)
    pix.save(str(out))
    return out


def quadrants(img: Path) -> list[tuple[str, pymupdf.Rect]]:
    """Split an image into 4 quadrant rects in pixel coords."""
    pix = pymupdf.Pixmap(str(img))
    w, h = pix.width, pix.height
    return [
        ("tl", pymupdf.Rect(0, 0, w / 2, h / 2)),
        ("tr", pymupdf.Rect(w / 2, 0, w, h / 2)),
        ("bl", pymupdf.Rect(0, h / 2, w / 2, h)),
        ("br", pymupdf.Rect(w / 2, h / 2, w, h)),
    ]


def crop_png(img: Path, rect: pymupdf.Rect, out: Path) -> Path:
    pix = pymupdf.Pixmap(str(img))
    clip = pymupdf.IRect(int(rect.x0), int(rect.y0), int(rect.x1), int(rect.y1))
    sub = pymupdf.Pixmap(pix, clip)
    out.parent.mkdir(parents=True, exist_ok=True)
    sub.save(str(out))
    return out


def extract_answer_keys(pdf: Path, out_dir: Path, pages=(1, 2, 3)) -> dict[int, dict[str, str]]:
    """Return {test_no: {question_no_str: letter}}."""
    work = out_dir / "keys"
    doc = pymupdf.open(str(pdf))
    merged: dict[int, dict[str, str]] = {}
    for p in pages:
        if p >= doc.page_count:
            continue
        img = render_page(doc, p, work / f"tra_p{p:03d}.png")
        for quad, rect in quadrants(img):
            qimg = crop_png(img, rect, work / f"tra_p{p:03d}_{quad}.png")
            cache = work / f"keys_p{p:03d}_{quad}.json"
            data = run_cached(cache, lambda qimg=qimg: vision_json(qimg, PANEL_PROMPT))
            if data.get("test") and data.get("answers"):
                t = int(data["test"])
                merged.setdefault(t, {}).update(
                    {str(k): str(v).strip().upper() for k, v in data["answers"].items()})
    doc.close()
    return merged
