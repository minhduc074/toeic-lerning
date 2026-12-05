"""Parse marker-pdf OCR output of READING ETS 2026.pdf into per-test
passages + questions. Deterministic: layout order is already correct in the
marker JSON; we linearize, filter noise, and split by question numbers.

Output schema matches extract_read.extract_reading_test:
{"passages": [{"ref", "type", "title", "body", "page"}],
 "questions": [{"no", "prompt", "options": {"A"..}, "blank"}]}
"""

from __future__ import annotations

import json
import re
from pathlib import Path

from .ocr_md import iter_pages, block_text

REF_RE = re.compile(r"Questions?\s+(\d{3})\s*[-–—]\s*(\d{3})\s+refer to the following(.*)", re.I)
QSTART_RE = re.compile(r"^(1\d\d|200)\s*[.)]\s*(\S.*)?$")
PART_RE = re.compile(r"^PART\s+[567]\b", re.I)
OPT_RE = re.compile(r"\(([A-D])\)")
DASH_RUN_RE = re.compile(r"(?:\s|^)[-_‑–—‒―]{2,}(?:\s*[-_‑–—‒―]+)*")
BARE_NUM_RE = re.compile(r"^\d{1,3}$")

NOISE_LINE_RES = [
    re.compile(r"^GO ON TO THE NEXT PAGE", re.I),
    re.compile(r"^N$"),  # stray margin artifact, one per page in ETS2026 print
    re.compile(r"^[A-Za-z؀-ۿ]$"),  # single-letter margin/interface artifacts
    re.compile(r"^(TE|IJE|Jー|IJ|IE)$"),  # scrollbar/interface icon misreads
    re.compile(r"^TEST\s+\d+\s+\d+$"),
    re.compile(r"^[•·∙\s]*$"),
    re.compile(r"^\(\d\)$"),  # misread icons like (9)
    re.compile(r"^READING TEST$", re.I),
]

DIRECTIONS_RE = re.compile(r"^(Directions|In the Reading test|You must mark your answers)", re.I)


def is_noise(line: str) -> bool:
    if BARE_NUM_RE.match(line):
        return True
    return any(r.search(line) for r in NOISE_LINE_RES)


def table_to_text(html: str) -> str:
    """Convert a marker Table block's html to pipe-ish plain text rows."""
    rows = re.findall(r"<tr[^>]*>(.*?)</tr>", html, re.S)
    out = []
    for row in rows:
        cells = re.findall(r"<t[dh][^>]*>(.*?)</t[dh]>", row, re.S)
        cells = [re.sub(r"<[^>]+>", "", c).strip() for c in cells]
        cells = [re.sub(r"\s+", " ", c) for c in cells]
        if any(cells):
            out.append(" | ".join(c for c in cells if c))
    return "\n".join(out)


def linearize(json_path: Path, page_start: int, page_end: int) -> list[dict]:
    """Flatten pages [start, end) into annotated lines."""
    lines: list[dict] = []
    for pno, _pid, blocks in iter_pages(json_path):
        if not (page_start <= pno < page_end):
            continue
        for b in blocks:
            bt = b.get("block_type", "")
            if bt == "PageFooter":
                continue
            if bt == "Table":
                from .mdtable import table_lines
                for tl in table_lines(b.get("html") or "")[0]:
                    lines.append({"page": pno, "type": "Table", "text": tl})
                continue
            txt = block_text(b)
            for ln in txt.split("\n"):
                ln = ln.strip()
                if ln and not is_noise(ln):
                    lines.append({"page": pno, "type": bt, "text": ln})
    return lines


def parse_test(json_path: Path, page_start: int, page_end: int, lines: list[dict] | None = None) -> dict:
    if lines is None:
        lines = linearize(json_path, page_start, page_end)
    # state machine
    passages: list[dict] = []
    questions: list[dict] = []
    cur_passage: dict | None = None  # {'ref','lines'}
    cur_q: dict | None = None  # {'no','lines'}
    in_directions = False

    def flush_q():
        nonlocal cur_q
        if cur_q:
            questions.append(cur_q)
            cur_q = None

    def flush_passage():
        nonlocal cur_passage
        if cur_passage:
            passages.append(cur_passage)
            cur_passage = None

    def attach(line):
        """attach a content line to whatever is open"""
        if cur_q is not None:
            cur_q["lines"].append(line)
        elif cur_passage is not None:
            cur_passage["lines"].append(line)

    for idx, ln in enumerate(lines):
        text, ltype, page = ln["text"], ln["type"], ln["page"]
        if PART_RE.match(text) or DIRECTIONS_RE.match(text):
            flush_q()
            in_directions = True
            continue
        m = REF_RE.search(text)
        if m:
            flush_q()
            flush_passage()
            cur_passage = {"ref": f"{m.group(1)}-{m.group(2)}",
                           "qs": int(m.group(1)), "qe": int(m.group(2)),
                           "hint": m.group(3).strip(), "lines": [], "page": page}
            in_directions = False
            continue
        if in_directions:
            # skip directions body lines until first question/ref
            qm = QSTART_RE.match(text)
            if not qm:
                continue
            in_directions = False
        qm = QSTART_RE.match(text)
        if qm:
            no = int(qm.group(1))
            rest = qm.group(2) or ""
            # P6 blank labels leak into passage text as bare numbers at line
            # start. Real P6 questions have no prompt: they start 'NNN. (A)'
            # or are bare 'NNN.' cells with options in the next cell/line.
            # Noise = in-range number inside an open P6 passage whose own text
            # AND the following line both fail to start with '(A)'.
            nxt = lines[idx + 1]["text"] if idx + 1 < len(lines) else ""
            is_p6_noise = (
                cur_passage is not None and cur_q is None
                and 131 <= cur_passage["qs"] <= 146
                and cur_passage["qs"] <= no <= cur_passage["qe"]
                and not rest.lstrip().startswith("(A)")
                and not nxt.lstrip().startswith("(A)")
            )
            if is_p6_noise:
                if rest:
                    cur_passage["lines"].append(rest)
                continue
            flush_q()
            cur_q = {"no": no, "lines": [rest], "page": page}
            continue
        attach(text)

    flush_q()
    flush_passage()
    return {"passages": passages, "questions": questions,
            "debug_lines": len(lines)}


def split_question_lines(lines: list[str]) -> tuple[str, dict[str, str]] | None:
    """Join question lines, split prompt + (A)-(D) options."""
    text = " ".join(x for x in lines if x).strip()
    text = re.sub(r"\s+", " ", text)
    marks = list(OPT_RE.finditer(text))
    if len(marks) < 4:
        return None
    # use the LAST run of 4 consecutive A,B,C,D markers (prompt may contain
    # stray '(A)'-like text rarely; last-run is the options)
    best = None
    for i in range(len(marks) - 3):
        keys = [m.group(1) for m in marks[i:i + 4]]
        if keys == ["A", "B", "C", "D"]:
            best = i  # keep scanning, take the latest valid run
    if best is None:
        return None
    a, b, c, d = marks[best:best + 4]
    prompt = text[:a.start()].strip()
    opts = {
        "A": text[a.end():b.start()].strip(),
        "B": text[b.end():c.start()].strip(),
        "C": text[c.end():d.start()].strip(),
        "D": text[d.end():].strip(),
    }
    return prompt, opts


STRAY_NUM_RE = re.compile(r"(?<![\d.])(1[3-9]\d|200)\s*[.)](?=\s)")
DASHES_RE = re.compile(r"[-_‑–—‒―][-_\s‑–—‒―]*[-_‑–—‒―]")


WRAP_BLANK_RE = re.compile(r"(?<![\w])[-_‑–—‒―]{1,6}\s*\n\s*[-_‑–—‒―]{1,6}(?![\w])")
ISO_DASH_RE = re.compile(r"\x00|(?<![\w])[-_‑–—‒―]{1,15}(?![\w])")


def number_p6_blanks(text: str, qs: int, qe: int) -> tuple[str, int]:
    """P6 blanks print as bare dash-runs inside the passage, always in question
    order. OCR renders them as 1-6 dash chars, sometimes wrapping across lines.
    Normalize to `--NNN--` markers so the app can render numbered blank chips.
    Only applied when the count matches exactly — otherwise left untouched."""
    text = WRAP_BLANK_RE.sub(" \x00 ", text)
    hits = list(ISO_DASH_RE.finditer(text))
    want = qe - qs + 1
    if len(hits) != want:
        return text.replace("\x00", "____"), len(hits)
    out, last = [], 0
    for i, m in enumerate(hits):
        out.append(text[last:m.start()])
        out.append(f"--{qs + i}--")
        last = m.end()
    out.append(text[last:])
    return "".join(out).replace("\x00", ""), want


def clean_passage_text(lines: list[str], qs: int, qe: int) -> str:
    """Join passage lines; drop stray blank-number labels (P6)."""
    text = "\n".join(lines)
    # drop stray blank-number tokens in range (printed under dashes in P6)
    def strip_num(m):
        n = int(m.group(1))
        return "" if qs <= n <= qe else m.group(0)
    text = STRAY_NUM_RE.sub(strip_num, text)
    if 131 <= qs <= 146:
        text, _found = number_p6_blanks(text, qs, qe)
    text = re.sub(r"[ \t]+", " ", text)
    text = re.sub(r" +\n", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def finalize(parsed: dict) -> dict:
    """Turn raw state-machine output into final schema + validation report."""
    out_passages = []
    for pa in parsed["passages"]:
        body = clean_passage_text(pa["lines"], pa["qs"], pa["qe"])
        hint = pa.get("hint", "")
        ptype = "other"
        m = re.search(r"following\s+(?:the\s+)?([\w\s-]+?)[.\s]*$", hint, re.I) or \
            re.search(r"([\w\s-]+?)[.\s]*$", hint)
        out_passages.append({"ref": pa["ref"], "type": ptype, "title": None,
                             "body": body, "page": pa["page"], "hint": hint})
    out_questions = []
    problems = []
    for q in parsed["questions"]:
        r = split_question_lines(q["lines"])
        if r is None:
            problems.append(f"q{q['no']}: cannot split options :: {' '.join(q['lines'])[:80]}")
            continue
        prompt, opts = r
        opts = {k: re.sub(r"\s*TEST\s+\d+(\s+\d+)?\s*N?\s*$", "", v) for k, v in opts.items()}
        opts = {k: re.sub(r"\s*Stop!\s*This is the end of the test.*$", "", v, flags=re.S).strip()
                for k, v in opts.items()}
        empty = [k for k, v in opts.items() if not v]
        if empty:
            problems.append(f"q{q['no']}: empty options {empty}")
        out_questions.append({"no": q["no"], "prompt": prompt, "options": opts,
                              "blank": 131 <= q["no"] <= 146, "page": q["page"]})
    return {"passages": out_passages, "questions": out_questions, "problems": problems}


def validate(final: dict) -> list[str]:
    errs = []
    have = {q["no"] for q in final["questions"]}
    missing = [n for n in range(101, 201) if n not in have]
    if missing:
        errs.append(f"missing questions: {missing}")
    dup = [n for n in sorted(have) if sum(1 for q in final["questions"] if q["no"] == n) > 1]
    if dup:
        errs.append(f"duplicate questions: {dup}")
    return errs


BLANK_LABEL_RE = re.compile(r"^(\d{3})\.$")
DASHRUN_RE = re.compile(r"[-_‐‑‒–—―]{2,}")


def _merge_blank_labels(page_lines: list[dict]) -> list[dict]:
    """P6 blanks print as dash-runs with the question number in small type
    beside/under the blank. OCR splits the number into its own line — fold it
    back into the text as a numbered marker `--NNN--` so downstream rendering
    knows which blank belongs to which question."""
    labels = []
    texts = []
    for ln in page_lines:
        m = BLANK_LABEL_RE.match(ln["text"].strip())
        if m and 131 <= int(m.group(1)) <= 146:
            labels.append((ln, int(m.group(1))))
        else:
            texts.append(ln)
    if not labels:
        return page_lines
    consumed = set()
    for lab, no in labels:
        lx = lab["box"][0]
        ly = (lab["box"][1] + lab["box"][3]) / 2
        best = None
        for ln in texts:
            if not DASHRUN_RE.search(ln["text"]):
                continue
            cy = (ln["box"][1] + ln["box"][3]) / 2
            dy = abs(cy - ly)
            if dy < 55 and (best is None or dy < best[0]):
                best = (dy, ln)
        if best is None:
            continue
        ln = best[1]
        runs = list(DASHRUN_RE.finditer(ln["text"]))
        if not runs:
            continue
        # pick the run closest to the label's x position (proportional estimate)
        w = max(ln["box"][2] - ln["box"][0], 1)
        def xoff(m):
            frac = (m.start() + m.end()) / 2 / max(len(ln["text"]), 1)
            return abs((ln["box"][0] + frac * w) - lx)
        run = min(runs, key=xoff)
        marker = f"--{no}--"
        ln["text"] = ln["text"][:run.start()] + marker + ln["text"][run.end():]
        consumed.add(id(lab))
    # labels that found no host stay dropped (they are noise either way);
    # `texts` preserves the original xy-cut column order
    return texts


def linearize_indra(cache_dir: Path, page_start: int, page_end: int) -> list[dict]:
    """Flatten indra OCR cache pages [start, end) into ordered lines."""
    from .xycut import order_lines
    lines: list[dict] = []
    for p in range(page_start, page_end):
        fp = cache_dir / f"p{p:03d}.json"
        if not fp.exists():
            continue
        data = json.loads(fp.read_text(encoding="utf-8"))
        for ln in order_lines(data["lines"]):
            txt = re.sub(r"\s+", " ", ln["text"]).strip()
            if txt and not is_noise(txt):
                lines.append({"page": p, "type": "Text", "text": txt})
    return lines
