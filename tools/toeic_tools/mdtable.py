"""Minimal html table cell extraction for marker Table blocks.

Two modes:
- row-major (passage tables like e-mail headers): each row -> a line of cells joined by ' | '
- col-major (question tables: 2-col exam layout): column by column, each cell -> own line
"""

from __future__ import annotations

import re
from html.parser import HTMLParser


class _TableParser(HTMLParser):
    def __init__(self):
        super().__init__()
        self.rows: list[list[str]] = []
        self._row: list[str] | None = None
        self._cell: list[str] | None = None

    def handle_starttag(self, tag, attrs):
        if tag == "tr":
            self._row = []
        elif tag in ("td", "th") and self._row is not None:
            self._cell = []
        elif tag in ("br",) and self._cell is not None:
            self._cell.append("\n")

    def handle_endtag(self, tag):
        if tag in ("td", "th") and self._cell is not None and self._row is not None:
            txt = "".join(self._cell)
            txt = re.sub(r"[ \t]+", " ", txt).strip()
            self._row.append(txt)
            self._cell = None
        elif tag == "tr" and self._row is not None:
            self.rows.append(self._row)
            self._row = None

    def handle_data(self, data):
        if self._cell is not None:
            self._cell.append(data)


def parse_table(html: str) -> list[list[str]]:
    p = _TableParser()
    p.feed(html)
    return p.rows


QCELL_RE = re.compile(r"^(1\d\d|200)\s*[.)]")
OPTCELL_RE = re.compile(r"^\([A-D]\)")


def is_question_table(rows: list[list[str]]) -> bool:
    cells = [c for row in rows for c in row]
    qmarks = sum(1 for c in cells if QCELL_RE.match(c))
    opts = sum(1 for c in cells if OPTCELL_RE.match(c))
    return qmarks >= 1 and opts >= 2


def table_lines(html: str) -> tuple[list[str], bool]:
    """Return (lines, is_question_table). Question tables read col-major
    (cell per line); passage tables row-major (row joined by ' | ')."""
    rows = parse_table(html)
    if not rows:
        return [], False
    if is_question_table(rows):
        # row-major, one cell per line: in print each question is atomic within
        # its column cell-run; exam number anchors make ordering irrelevant as
        # long as no question is interrupted. Interleaving corruption is caught
        # by downstream validation (missing/empty options).
        out = []
        for row in rows:
            for cell in row:
                for ln in cell.split("\n"):
                    ln = ln.strip()
                    if ln:
                        out.append(ln)
        return out, True
    out = []
    for row in rows:
        line = " | ".join(c.replace("\n", " ") for c in row if c)
        if line.strip(" |"):
            out.append(line)
    return out, False
