"""Parse TRANSCRIPT.pdf indra line cache -> transcripts + P1/P2 option texts.

Layout facts (ETS 2026 answer/explanation book):
- P1 (q1-6): accent label line (`W-Am`, often with mangled big-numeral prefix),
  then 4 EN lines `(A)..(D)` -- the statements ARE transcript + option texts.
- P2 (q7-31): dual-accent line (`M-Cn/M-Au`), question line(s), then `(A)..(C)`.
  Numbers 1-31 print in large decorative type that OCR often mangles, so P1/P2
  blocks are numbered sequentially (they appear in order in the book).
- P3/P4: group header `NN-MM <korean kind> W-Br / M-Cn`, then EN transcript
  lines with speaker labels W/M1/M2 (sometimes + accent suffix) until Korean.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

from .xycut import order_lines

HANGUL_RE = re.compile(r"[가-힯ㄱ-ㆎ]")
GROUPHDR_RE = re.compile(r"^(\d{2})\s*[-–]\s*([\d,.]{2,5})\s+\S")
BARENUM_RE = re.compile(r"^(\d{1,2})$")
OPT_RE = re.compile(r"^\(([A-D])\)\s*(.+)$")
SPEAKER_RE = re.compile(r"^(W|M1|M2|M)(-[A-Z][a-z])?(?:\s+(.*))?$")
ACCENTLINE_RE = re.compile(r"^[^a-z()]{0,4}[WM]-[A-Z][a-z](\s*/\s*[WM]-[A-Z][a-z])?\s*$")


def is_hangul(text: str) -> bool:
    return len(HANGUL_RE.findall(text)) > len(text) * 0.25


def linearize(lines_dir: Path, start: int, end: int) -> list[dict]:
    out = []
    for p in sorted(lines_dir.glob("p*.json")):
        n = int(p.stem[1:])
        if start <= n < end:
            d = json.loads(p.read_text(encoding="utf-8"))
            for ln in order_lines(d["lines"]):
                t = ln["text"].strip()
                if t:
                    out.append({"page": n, "text": t})
    return out


def clean_superscripts(text: str, qnums) -> str:
    """Strip inline answer-marker superscript digits OCR glued into words."""
    text = re.sub(r"[$§£]\s?\d{1,3}\s*", " ", text)
    lo, hi = qnums.start, qnums.stop - 1

    def ok(m):
        n = int(m.group(1))
        return "" if lo <= n <= hi else m.group(1)

    text = re.sub(r"(?<![\d.])(\d{2})(?=[A-Za-z])", ok, text)
    text = re.sub(r"(?<=\s)(\d{2})(?=\s)", ok, text)
    return re.sub(r"\s{2,}", " ", text).strip()


def parse_transcript_test(lines: list[dict]) -> dict:
    groups: dict[int, dict] = {}
    problems: list[str] = []
    state = {"p1": 0, "p2": 0}
    i, n = 0, len(lines)
    while i < n:
        text = lines[i]["text"]
        gm = GROUPHDR_RE.match(text)
        if gm:
            lo = int(gm.group(1))
            hi = int(re.sub(r"\D", "", gm.group(2)))
            if 32 <= lo <= 99 and hi - lo <= 4:
                tr, j = capture_conversation(lines, i + 1, range(lo, hi + 1))
                if tr:
                    groups[lo] = {"end": hi, "transcript": tr, "page": lines[i]["page"]}
                else:
                    problems.append(f"q{lo}-{hi}: no transcript captured")
                i = max(j, i + 1)
                continue
        if ACCENTLINE_RE.match(text) and next_has_option(lines, i):
            res, j = capture_p12(lines, i + 1)
            if res:
                nopt = len(res["optionsText"])
                if nopt >= 4 and state["p1"] < 6:
                    state["p1"] += 1
                    no = state["p1"]
                elif nopt in (2, 3) and state["p2"] < 25:
                    state["p2"] += 1
                    no = 6 + state["p2"]
                else:
                    no = 0
                if no and no not in groups:
                    groups[no] = {"end": no, **res, "page": lines[i]["page"]}
                i = max(j, i + 1)
                continue
            i = max(j, i + 1)
            continue
        i += 1
    return {"groups": groups, "problems": problems}


def is_video_marker(text: str) -> bool:
    return bool(re.match(r"^[\s\[\]()]*▶", text))


def next_has_option(lines, i) -> bool:
    for k in range(i + 1, min(i + 8, len(lines))):
        t = lines[k]["text"]
        if is_video_marker(t):
            continue
        if OPT_RE.match(t):
            return True
        if is_hangul(t):
            return False
    return False


def capture_conversation(lines, i, qrange) -> tuple[str, int]:
    out: list[str] = []
    cur_spk = None
    pending = None
    n = len(lines)
    skipped = 0
    while i < n:
        t = lines[i]["text"]
        if is_hangul(t):
            if not out and skipped < 6 and not HANGUL_RE.search(t[:1]):
                pass  # fall through to speaker check below (e.g. korean junk)
            if not out and skipped < 6:
                skipped += 1
                i += 1
                continue
            break
        if len(out) > 40 or (out and (BARENUM_RE.match(t) or GROUPHDR_RE.match(t))):
            break
        sm = SPEAKER_RE.match(t)
        if not sm and not pending and not cur_spk and not out:
            skipped += 1
            if skipped > 6:
                break
            i += 1
            continue
        if sm and sm.group(1) in ("W", "M", "M1", "M2") and len(t) < 200:
            spk, rest = sm.group(1), (sm.group(3) or "").strip()
            if not rest:
                pending = spk
                i += 1
                continue
            cur_spk = spk
            rest = clean_superscripts(rest, qrange)
            if rest:
                out.append(f"{spk}: {rest}")
        elif pending or cur_spk:
            spk = pending or cur_spk
            pending = None
            cont = clean_superscripts(t, qrange)
            if cont:
                if out and out[-1].startswith(spk + ":"):
                    out[-1] += " " + cont
                else:
                    out.append(f"{spk}: {cont}")
                    cur_spk = spk
        i += 1
    merged: list[str] = []
    for ln in out:
        spk = ln.split(":", 1)[0]
        if merged and merged[-1].startswith(spk + ":"):
            merged[-1] += " " + ln.split(":", 1)[1].strip()
        else:
            merged.append(ln)
    return "\n".join(merged), i


def capture_p12(lines, i) -> tuple[dict | None, int]:
    qparts: list[str] = []
    opts: dict[str, str] = {}
    n = len(lines)
    j = i
    while j < n and len(opts) < 4:
        t = lines[j]["text"]
        if is_video_marker(t):
            j += 1
            continue
        if is_hangul(t):
            break
        if len(opts) == 0 and j - i > 8:
            break
        m = OPT_RE.match(t)
        bare = re.match(r"^\(([A-D])\)$", t)
        if m and m.group(1) not in opts:
            opts[m.group(1)] = m.group(2).strip()
        elif bare and bare.group(1) not in opts:
            opts[bare.group(1)] = ""
        elif opts:
            if t and (t[0].islower() or t[0].isupper() or t[0] in ",(") and not opts[sorted(opts)[-1]]:
                opts[sorted(opts)[-1]] = t.strip()
            elif t and (t[0].islower() or t[0] in ",("):
                opts[sorted(opts)[-1]] += " " + t.strip()
        elif len(t) > 8 and not ACCENTLINE_RE.match(t):
            qparts.append(t.strip())
        j += 1
    if len(opts) >= 3:
        out_lines = []
        if qparts:
            out_lines.append("Q: " + " ".join(qparts))
        out_lines += [f"({k}) {opts[k]}" for k in sorted(opts)]
        return {"transcript": "\n".join(out_lines),
                "optionsText": {k: opts[k] for k in sorted(opts)}}, j
    return None, j
