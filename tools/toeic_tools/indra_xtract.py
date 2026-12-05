"""Line-level OCR cache using indra-ocr. Each page -> json {lines: [{box,text,conf}]}
in data/indralines/<book>/pNNN.json. Idempotent per page."""

from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
OUT = REPO / "data" / "indralines"

_conv = None


def converter():
    global _conv
    if _conv is None:
        import indra_ocr
        _conv = indra_ocr.load(math=False)
    return _conv


def ocr_pages(pdf: Path, book: str, pages: list[int] | None = None,
              out_dir: Path = OUT, dpi: float = 200.0) -> dict[int, Path]:
    """OCR the given 0-based page indices (None = all), caching per page.
    Returns {page_index: cache_path}."""
    book_dir = out_dir / book
    book_dir.mkdir(parents=True, exist_ok=True)
    if pages is None:
        import pymupdf
        d = pymupdf.open(str(pdf))
        pages = list(range(d.page_count))
        d.close()
    todo = [p for p in pages if not (book_dir / f"p{p:03d}.json").exists()]
    done = {p: book_dir / f"p{p:03d}.json" for p in pages if (book_dir / f"p{p:03d}.json").exists()}
    if todo:
        conv = converter()
        conv.dpi = dpi
        want = set(todo)
        for idx, pg in conv.convert(str(pdf)):
            if idx not in want:
                if idx > max(want):
                    break
                continue
            lines = [{"box": [round(v, 1) for v in ln.box], "text": ln.text,
                      "conf": round(float(ln.conf), 3)} for ln in pg.lines]
            width = max((ln["box"][2] for ln in lines), default=0)
            height = max((ln["box"][3] for ln in lines), default=0)
            (book_dir / f"p{idx:03d}.json").write_text(json.dumps(
                {"page": idx, "lines": lines, "w": width, "h": height},
                ensure_ascii=False), encoding="utf-8")
            done[idx] = book_dir / f"p{idx:03d}.json"
            want.discard(idx)
            print(f"  indra {book} p{idx}: {len(lines)} lines", flush=True)
            if not want:
                break
    return done


def load_page(path: Path) -> dict:
    return json.loads(Path(path).read_text(encoding="utf-8"))
