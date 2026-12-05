"""Utilities to work with marker-pdf JSON output (per-page html blocks)."""

from __future__ import annotations

import html as html_mod
import re
import unicodedata
from pathlib import Path

TAG_RE = re.compile(r"<[^>]+>")


def block_text(block: dict) -> str:
    """Extract plain text from a marker block's html."""
    h = block.get("html") or ""
    # separate <p> tags with newlines before stripping
    h = re.sub(r"</p>\s*<p[^>]*>", "\n", h)
    h = re.sub(r"<br\s*/?>", "\n", h)
    h = TAG_RE.sub("", h)
    txt = html_mod.unescape(h)
    return clean_text(txt)


def clean_text(txt: str) -> str:
    txt = unicodedata.normalize("NFC", txt)
    txt = txt.replace("￾", "").replace("�", "")
    # normalize whitespace within lines, keep line breaks
    lines = [re.sub(r"[ \t]+", " ", ln).strip() for ln in txt.split("\n")]
    return "\n".join(lines).strip()


def iter_pages(json_path: Path):
    """Yield (page_no, page_id, blocks) for each Page in document order.

    page_no is parsed from the block id '/page/16/Page/11' -> 16.
    """
    import json
    doc = json.loads(Path(json_path).read_text(encoding="utf-8"))
    for page in doc.get("children", []):
        if page.get("block_type") != "Page":
            continue
        m = re.search(r"/page/(\d+)/", page.get("id", ""))
        pno = int(m.group(1)) if m else -1
        yield pno, page.get("id", ""), page.get("children") or []


def page_lines(blocks: list[dict], keep_footers: bool = False) -> list[tuple[dict, str]]:
    """Flatten a page's blocks into (block, line) pairs in reading order."""
    out = []
    for b in blocks:
        bt = b.get("block_type", "")
        if bt == "PageFooter" and not keep_footers:
            continue
        txt = block_text(b)
        if not txt:
            continue
        for ln in txt.split("\n"):
            ln = ln.strip()
            if ln:
                out.append((b, ln))
    return out
