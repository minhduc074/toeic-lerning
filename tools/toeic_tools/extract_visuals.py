"""Visual asset extraction for P3/P4 graphics and P7 visual passages."""

from __future__ import annotations

import json
import re
from dataclasses import dataclass
from pathlib import Path

import pymupdf

from .extract_keys import render_page
from .merge_import import group_key_listening
from .ollama_client import run_cached, vision_json

REPO = Path(__file__).resolve().parents[2]
LISTEN_PDF = REPO / "de-mau" / "LISTENING" / "LISTENING ETS 2026.pdf"
READ_PDF = REPO / "de-mau" / "READING" / "READING ETS 2026.pdf"
INDRA_LISTEN = REPO / "data" / "indralines" / "listening"
INDRA_READ = REPO / "data" / "indralines" / "reading"
EXTRACT = REPO / "data" / "extract"
EXTRACT2 = REPO / "data" / "extract2"
IMAGE_BUILD = REPO / "data" / "de-mau-build" / "images"

GRAPHIC_RE = re.compile(r"^(\d{1,3})\s*[.)]\s*Look at the graphic", re.I)
QUESTION_RE = re.compile(r"^(\d{1,3})\s*[.)]\s+")
HEADER_RE = re.compile(r"^Questions\s+(\d+)\s*-\s*(\d+)\s+refer\b", re.I)

GRAPHICS_PROMPT = """Detect every non-text visual graphic on this scanned TOEIC listening page: tables, charts, maps, diagrams, illustrations.
Do NOT detect ordinary question text, answer options, horizontal separator lines, page numbers, or the side test tab.
Return JSON only: {"graphics":[{"bbox":[x0,y0,x1,y1],"kind":"table|chart|map|diagram|illustration"}]}
Coordinates are normalized integers in the range 0-1000 independent of the image dimensions.
Each bbox must tightly enclose only one visual graphic. Order top-to-bottom, left-to-right."""

VISUAL_P7_TYPES = {
    "advertisement", "chat", "email", "flyer", "form", "memo", "notice",
    "other", "review", "webpage",
}


@dataclass
class Candidate:
    qno: int
    page: int
    x: float
    y: float


def _load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def listen_covers() -> dict[int, int]:
    return {int(k): v for k, v in _load_json(EXTRACT / "listen_covers.json").items()}


def test_range(covers: dict[int, int], test: int, page_count: int) -> tuple[int, int]:
    start = covers[test]
    return start, min(covers.get(test + 1, page_count), page_count)


def graphic_candidates(test: int) -> list[Candidate]:
    """Locate printed P3/P4 'Look at the graphic' questions in Indra OCR."""
    covers = listen_covers()
    with pymupdf.open(str(LISTEN_PDF)) as doc:
        start, end = test_range(covers, test, doc.page_count)
    out: list[Candidate] = []
    for page in range(start, end):
        fp = INDRA_LISTEN / f"p{page:03d}.json"
        if not fp.exists():
            continue
        data = _load_json(fp)
        for ln in data.get("lines", []):
            m = GRAPHIC_RE.match(" ".join(ln.get("text", "").split()))
            if not m:
                continue
            box = ln["box"]
            out.append(Candidate(
                qno=int(m.group(1)), page=page,
                x=box[0] / data["w"], y=box[1] / data["h"],
            ))
    return out


def _norm_box(raw) -> list[float]:
    """Normalize a vision bbox to floats in 0..1, tolerating pixel or 0-1000 output."""
    vals = [float(x) for x in raw]
    if max(vals) <= 1000.0:
        vals = [x / 1000.0 for x in vals]
    else:
        vals = [vals[0] / 1275.0, vals[1] / 1650.0,
                vals[2] / 1275.0, vals[3] / 1650.0]
    x0, y0, x1, y1 = vals
    return [max(0.0, min(x0, x1)), max(0.0, min(y0, y1)),
            min(1.0, max(x0, x1)), min(1.0, max(y0, y1))]


def detect_graphics(doc, test: int, page: int, out_dir: Path) -> list[dict]:
    img = render_page(doc, page, out_dir / "listen" / f"t{test:02d}" / f"lis150_p{page:03d}.png")
    cache = out_dir / "listen" / f"t{test:02d}" / f"graphics_p{page:03d}.json"
    data = run_cached(cache, lambda: vision_json(img, GRAPHICS_PROMPT, retries=1))
    boxes = []
    for g in data.get("graphics", []):
        try:
            box = _norm_box(g.get("bbox", []))
        except Exception:
            continue
        if (box[2] - box[0]) >= 0.08 and (box[3] - box[1]) >= 0.025:
            boxes.append({"bbox": box, "kind": g.get("kind", "graphic")})
    return boxes


def assign_graphics(cands: list[Candidate], boxes: list[dict]) -> dict[int, list[float]]:
    """Assign detected boxes to graphic questions by printed column, then vertical order."""
    result: dict[int, list[float]] = {}
    for side in (0, 1):
        qs = sorted((c for c in cands if (c.x >= 0.5) == bool(side)), key=lambda c: c.y)
        bs = sorted(
            (b for b in boxes if (((b["bbox"][0] + b["bbox"][2]) / 2) >= 0.5) == bool(side)),
            key=lambda b: b["bbox"][1],
        )
        if len(qs) == len(bs):
            for c, b in zip(qs, bs):
                result[c.qno] = b["bbox"]
            continue
        unused = bs[:]
        for c in qs:
            if not unused:
                break
            b = min(unused, key=lambda x: abs(x["bbox"][1] - c.y))
            result[c.qno] = b["bbox"]
            unused.remove(b)
    return result


def _clip_from_norm(box: list[float], page_rect, pad_x: float, pad_y: float) -> pymupdf.Rect:
    x0 = max(0.0, box[0] - pad_x) * page_rect.width
    y0 = max(0.0, box[1] - pad_y) * page_rect.height
    x1 = min(1.0, box[2] + pad_x) * page_rect.width
    y1 = min(1.0, box[3] + pad_y) * page_rect.height
    return pymupdf.Rect(x0, y0, x1, y1)


def _save_clip(page, clip: pymupdf.Rect, out: Path, dpi: int = 300) -> None:
    out.parent.mkdir(parents=True, exist_ok=True)
    if out.exists():
        return
    pix = page.get_pixmap(dpi=dpi, clip=clip, alpha=False)
    pix.save(str(out))


COLUMN_GRAPHIC_PROMPT = """This is a cropped column from a scanned TOEIC listening page. Detect the one non-text visual graphic (table, chart, map, diagram, or illustration) at the top of the column.
Do NOT detect ordinary question text, answer options, horizontal separator lines, page numbers, or the side test tab.
Return JSON only: {"bbox":[x0,y0,x1,y1],"kind":"table|chart|map|diagram|illustration"}
Coordinates are normalized integers 0-1000 relative to this cropped image. bbox tightly encloses only the visual graphic."""


def _valid_graphic_box(data) -> list[float] | None:
    entries = []
    if isinstance(data, dict) and isinstance(data.get("bbox"), list):
        entries = [data]
    elif isinstance(data, dict):
        entries = [x for x in data.get("graphics", []) if isinstance(x, dict)]
    for entry in entries:
        raw = entry.get("bbox")
        if isinstance(raw, list) and len(raw) == 4:
            try:
                box = _norm_box(raw)
            except Exception:
                continue
            if (box[2] - box[0]) >= 0.08 and (box[3] - box[1]) >= 0.025:
                return box
    return None


def detect_graphic_for_candidate(doc, test: int, cand: Candidate, out_dir: Path,
                                 force: bool = False) -> list[float] | None:
    """Detect one graphic in the candidate's printed column.

    Column-cropped prompts are much more reliable for the small local vision
    model than asking for every graphic on a two-column page.
    """
    from PIL import Image

    work = out_dir / "listen" / f"t{test:02d}"
    img_path = render_page(doc, cand.page, work / f"lis150_p{cand.page:03d}.png")
    left = cand.x < 0.5
    x0f, x1f = (0.0, 0.55) if left else (0.45, 1.0)
    side = "left" if left else "right"
    col_path = work / f"col_p{cand.page:03d}_{side}.png"
    if not col_path.exists():
        with Image.open(img_path) as im:
            w, h = im.size
            im.crop((int(w * x0f), 0, int(w * x1f), h)).save(col_path)
    cache = work / f"gcol_p{cand.page:03d}_q{cand.qno:03d}.json"
    if force and cache.exists():
        cache.unlink()
    if cache.exists():
        box = _valid_graphic_box(_load_json(cache))
        if box:
            return _uncrop_box(box, x0f, x1f)
    for _attempt in range(2):
        data = vision_json(col_path, COLUMN_GRAPHIC_PROMPT, retries=0)
        box = _valid_graphic_box(data)
        if box:
            cache.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
            return _uncrop_box(box, x0f, x1f)
    return None


def _uncrop_box(box: list[float], x0f: float, x1f: float) -> list[float]:
    wf = x1f - x0f
    return [x0f + box[0] * wf, box[1], x0f + box[2] * wf, box[3]]


def extract_listening_graphics(test: int, force: bool = False) -> dict[str, list[str]]:
    """Crop P3/P4 graphics for one test and return manifest entries."""
    cands = graphic_candidates(test)
    manifest: dict[str, list[str]] = {}
    if not cands:
        return manifest
    out_dir = EXTRACT / "visuals"
    crop_root = IMAGE_BUILD / f"t{test:02d}"
    with pymupdf.open(str(LISTEN_PDF)) as doc:
        for c in sorted(cands, key=lambda x: (x.page, x.y, x.x)):
            box = detect_graphic_for_candidate(doc, test, c, out_dir, force=force)
            if not box:
                print(f"warn: t{test:02d} p{c.page}: no graphic box assigned for q{c.qno}")
                continue
            part = 3 if c.qno <= 70 else 4
            rel = f"p{part}/q{c.qno:03d}-graphic-v1.png"
            out = crop_root / rel
            clip = _clip_from_norm(box, doc[c.page].rect, pad_x=0.012, pad_y=0.012)
            _save_clip(doc[c.page], clip, out)
            qs, qe = group_key_listening(c.qno)
            gid = f"t{test:02d}-p{part}-q{qs:03d}-{qe:03d}"
            manifest.setdefault(gid, [])
            path = f"images/t{test:02d}/{rel}"
            if path not in manifest[gid]:
                manifest[gid].append(path)
    return manifest


def _reading_lines(page: int) -> dict | None:
    fp = INDRA_READ / f"p{page:03d}.json"
    return _load_json(fp) if fp.exists() else None


def _passage_crop_box(data: dict, qs: int, qe: int) -> list[float] | None:
    """Return normalized crop box for a single-page P7 passage."""
    header_bottom = None
    first_q_top = None
    for ln in data.get("lines", []):
        text = " ".join(ln.get("text", "").split())
        hm = HEADER_RE.match(text)
        if hm and int(hm.group(1)) == qs and int(hm.group(2)) == qe:
            header_bottom = ln["box"][3]
        qm = QUESTION_RE.match(text)
        if qm and int(qm.group(1)) == qs:
            first_q_top = ln["box"][1] if first_q_top is None else min(first_q_top, ln["box"][1])
    if header_bottom is None:
        return None
    # Some single-passage pages (notably long chat discussions) contain no
    # questions at all; questions start on the next page. In that case use the
    # printable area above the footer as the lower boundary.
    if first_q_top is None:
        first_q_top = data["h"] * 0.92
    if first_q_top <= header_bottom + 80:
        return None
    body = []
    for ln in data.get("lines", []):
        box = ln.get("box")
        text = " ".join(ln.get("text", "").split())
        if not box or not text:
            continue
        cy = (box[1] + box[3]) / 2
        if cy > header_bottom + 8 and box[3] < first_q_top - 8:
            if re.search(r"GO ON TO THE NEXT PAGE|^TEST\s+\d+", text, re.I):
                continue
            body.append(box)
    if len(body) < 2:
        return None
    x0 = min(b[0] for b in body)
    y0 = min(b[1] for b in body)
    x1 = max(b[2] for b in body)
    y1 = max(b[3] for b in body)
    w, h = data["w"], data["h"]
    # OCR text usually sits inside borders/phone frames. Generous padding is
    # preferable to clipping the visual artifact; extra whitespace is harmless.
    pad_x = w * 0.095
    pad_y = h * 0.050
    return [max(0.0, (x0 - pad_x) / w), max(0.0, (y0 - pad_y) / h),
            min(1.0, (x1 + pad_x) / w), min(1.0, (y1 + pad_y) / h)]


def extract_p7_passages(test: int) -> dict[str, list[str]]:
    """Crop single-page visual P7 passages and return manifest entries.

    Multi-passage sets (q176-200) often span columns/pages and are left to a
    later placement-aware extractor; most of those are email/article text.
    """
    fp = EXTRACT2 / f"read_t{test:02d}.json"
    if not fp.exists():
        return {}
    data = _load_json(fp)
    manifest: dict[str, list[str]] = {}
    crop_root = IMAGE_BUILD / f"t{test:02d}"
    with pymupdf.open(str(READ_PDF)) as doc:
        for pa in data.get("passages", []):
            ref = str(pa.get("ref") or "")
            m = re.match(r"(\d+)-(\d+)$", ref)
            if not m:
                continue
            qs, qe = int(m.group(1)), int(m.group(2))
            if not (147 <= qs <= 175):
                continue
            if str(pa.get("type", "other")).lower() not in VISUAL_P7_TYPES:
                continue
            page = pa.get("page")
            if not isinstance(page, int) or not (0 <= page < doc.page_count):
                continue
            lines = _reading_lines(page)
            if not lines:
                continue
            box = _passage_crop_box(lines, qs, qe)
            if not box:
                print(f"warn: t{test:02d} p{page}: cannot derive P7 crop for {ref}")
                continue
            rel = f"p7/q{qs:03d}-{qe:03d}-passage-v1.png"
            out = crop_root / rel
            clip = _clip_from_norm(box, doc[page].rect, pad_x=0.0, pad_y=0.0)
            _save_clip(doc[page], clip, out)
            gid = f"t{test:02d}-p7-q{qs:03d}-{qe:03d}"
            manifest.setdefault(gid, [])
            path = f"images/t{test:02d}/{rel}"
            if path not in manifest[gid]:
                manifest[gid].append(path)
    return manifest


def write_manifest(test: int, entries: dict[str, list[str]]) -> Path:
    EXTRACT2.mkdir(parents=True, exist_ok=True)
    fp = EXTRACT2 / f"graphics_t{test:02d}.json"
    fp.write_text(json.dumps(dict(sorted(entries.items())), ensure_ascii=False, indent=1), encoding="utf-8")
    return fp


def extract_visuals(test: int, force: bool = False,
                    listening: bool = True, reading: bool = True) -> dict[str, list[str]]:
    entries: dict[str, list[str]] = {}
    if listening:
        for gid, paths in extract_listening_graphics(test, force=force).items():
            entries.setdefault(gid, []).extend(paths)
    if reading:
        for gid, paths in extract_p7_passages(test).items():
            entries.setdefault(gid, []).extend(paths)
    return {gid: list(dict.fromkeys(paths)) for gid, paths in sorted(entries.items())}
