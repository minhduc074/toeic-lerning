"""Geometric reading-order reconstruction for OCR'd exam pages.

XY-cut-lite over line boxes: split into horizontal bands at whitespace gaps
(union coverage), then split each band into columns at vertical gutters.
Correct for the exam book's regular layout: full-width passage bands and
two-column question/article bands.
"""

from __future__ import annotations


def _split_bands(lines: list[dict], min_gap: float) -> list[list[dict]]:
    """Split into horizontal bands wherever a y-gap of union coverage > min_gap."""
    out: list[list[dict]] = []
    cur: list[dict] = []
    cur_end = -1e9
    for ln in sorted(lines, key=lambda l: (l["box"][1], l["box"][0])):
        y0, y1 = ln["box"][1], ln["box"][3]
        if cur and y0 > cur_end + min_gap:
            out.append(cur)
            cur = []
            cur_end = y1
        else:
            cur_end = max(cur_end, y1)
        cur.append(ln)
    if cur:
        out.append(cur)
    return out


def _find_gutter(lines: list[dict], min_width: float) -> float | None:
    """Widest zero-coverage vertical strip, or None. Requires the strip to
    leave meaningful content on both sides."""
    spans = sorted((ln["box"][0], ln["box"][2]) for ln in lines)
    best_w, best_mid = 0.0, None
    cur_end = spans[0][1]
    for a, b in spans[1:]:
        if a > cur_end:
            if a - cur_end > best_w:
                best_w, best_mid = a - cur_end, (cur_end + a) / 2
            cur_end = b
        else:
            cur_end = max(cur_end, b)
    if best_mid is None or best_w < min_width:
        return None
    left = [ln for ln in lines if ln["box"][2] <= best_mid]
    right = [ln for ln in lines if ln["box"][0] >= best_mid]
    if len(left) < 2 or len(right) < 1:
        return None
    # lines crossing the gutter dilute it; bail if any wide line crosses center
    for ln in lines:
        if ln["box"][0] < best_mid < ln["box"][2]:
            w = ln["box"][2] - ln["box"][0]
            total = max(l["box"][2] for l in lines) - min(l["box"][0] for l in lines)
            if w > total * 0.45:
                return None
    return best_mid


def _ysort(lines: list[dict]) -> list[dict]:
    """Sort top-to-bottom; lines sharing a visual row (y-overlap) go by x."""
    lines = sorted(lines, key=lambda ln: (ln["box"][1], ln["box"][0]))
    rows: list[list[dict]] = []
    for ln in lines:
        placed = False
        y0, y1 = ln["box"][1], ln["box"][3]
        for row in rows[-2:]:
            ry0 = min(r["box"][1] for r in row)
            ry1 = max(r["box"][3] for r in row)
            ov = min(y1, ry1) - max(y0, ry0)
            if ov > 0 and ov >= 0.5 * min(y1 - y0, ry1 - ry0):
                row.append(ln)
                placed = True
                break
        if not placed:
            rows.append([ln])
    out: list[dict] = []
    for row in rows:
        out.extend(sorted(row, key=lambda ln: ln["box"][0]))
    return out


def order_lines(lines: list[dict]) -> list[dict]:
    """Lines in reconstructed reading order (recursive xy-cut)."""
    lines = [ln for ln in lines if ln.get("text", "").strip()]
    if len(lines) <= 1:
        return lines
    hs = sorted((ln["box"][3] - ln["box"][1]) for ln in lines)
    med_h = hs[len(hs) // 2] or 20
    return _order(lines, med_h, 0)


def _order(lines: list[dict], med_h: float, depth: int) -> list[dict]:
    """Vertical-first xy-cut: newspaper columns must be separated before any
    horizontal banding, otherwise staggered columns get interleaved. A column
    gutter only counts when zero lines cross it for the region's full height;
    full-width content (passage boxes) therefore blocks the vertical cut and
    falls back to horizontal bands."""
    if len(lines) <= 2 or depth > 4:
        return _ysort(lines)
    gutter = _find_gutter(lines, max(16.0, med_h * 0.5))
    if gutter is not None:
        left = [ln for ln in lines if ln["box"][2] <= gutter]
        rest = [ln for ln in lines if ln["box"][2] > gutter]
        right = [ln for ln in rest if ln["box"][0] >= gutter]
        cross = [ln for ln in rest if ln["box"][0] < gutter]
        for ln in cross:
            lw = gutter - ln["box"][0]
            rw = ln["box"][2] - gutter
            (left if lw >= rw else right).append(ln)
        if left and right:
            return _order(left, med_h, depth + 1) + _order(right, med_h, depth + 1)
    bands = _split_bands(lines, med_h * 0.9)
    out: list[dict] = []
    for band in bands:
        if len(band) > 2 and depth <= 4:
            out.extend(_order(band, med_h, depth + 1) if len(bands) > 1 else _ysort(band))
        else:
            out.extend(_ysort(band))
    return out
