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
SPEAKER_RE = re.compile(r"^(W1|W2|W|M1|M2|M)(-[A-Z][a-z])?(?:\s+(.*))?$")
ACCENTLINE_RE = re.compile(r"^[^a-z()]{0,4}[WM]-[A-Z][a-z](?:\s*/\s*[WM]-[A-Z][a-z])*\s*$")

# Small red question-reference numbers are much harder for OCR than the
# surrounding transcript.  The same few digit substitutions recur in the line
# cache (8/6, 9/5, 9/0, ...), so fused references are allowed one of those
# substitutions -- but never an arbitrary rewrite of a real-world number.
_OCR_DIGIT_PAIRS = {
    frozenset(pair) for pair in (
        "06", "08", "09", "29", "35", "58", "59", "68", "69", "89",
    )
}
_REF_LIST_RE = re.compile(r"(?<![\w$])((\d{1,3})([.,])\s*(\d{1,3}))(?=[A-Za-z’'])")
_OCR_I_APOS_RE = re.compile(r"(?<![\w.])(\d{3,4})(?=['’](?:ll|re|ve|d|m)\b)", re.IGNORECASE)
_OCR_I_SPACE_RE = re.compile(r"(?<![\w.])(\d{3,4})(?=\s+[a-z])")
_SEPARATED_OCR_I_RE = re.compile(r"(?<![\w.])(\d{2,3})\s+1(?=\s+[a-z])")
_BRACE7_QREF_RE = re.compile(r"(?<!\w)\{(\d)(?=[A-Za-z])")
_FUSED_NUM_RE = re.compile(r"(?<![\w])(\d{1,4})(?=[A-Za-z’'])")
_STANDALONE_NUM_RE = re.compile(r"(?<![\w.,:$%/-])(\d{2,3})(?=\s|$)")
_STANDALONE_FUZZY_RE = re.compile(
    r"(?<![\w.,:$%/-])(\d{2,3})(?=\s+([A-Za-z]+(?:['’][A-Za-z]+)?))"
)
_DECIMAL_SPACE_RE = re.compile(r"(?<![\w])(\$?\d+\.\d{1,2})(?=[a-z])")
_OCR_L_CONTRACTION_RE = re.compile(r"(?<![A-Za-z])(?:Il|l)(['’])['’]?(ll|re|ve|d|m)\b")
_ORDINAL_SUFFIXES = {"st", "nd", "rd", "th"}
# Deliberately exclude in/am/pm here: those are common English words, and
# treating them as units would preserve real superscript noise.
_UNIT_SUFFIXES = {"kg", "km", "cm", "mm", "ml", "lb", "oz", "ft"}
# A bare cardinal number cannot normally be followed immediately by one of
# these pronouns/determiners (`50 my`, `78 you'll`).  Capitalized function
# words are additional evidence because a real numeric subject is followed by
# a lowercase verb inside the same sentence (`50 people`, `50 percent`).
_PRONOUN_FOLLOWERS = {
    "i", "you", "he", "she", "it", "we", "they",
    "my", "your", "his", "her", "its", "our", "their",
    "everyone", "someone", "anyone",
}
_CAPITAL_FUNCTION_FOLLOWERS = _PRONOUN_FOLLOWERS | {
    "all", "are", "do", "does", "did", "is", "just", "no", "now",
    "please", "this", "that", "these", "those", "why",
}
# These words can license an elliptical quantity such as "the 50 you ordered".
# In that construction the number is real even though a pronoun follows it.
_ELLIPTICAL_NUMBER_LEADINS = {"the", "these", "those", "of"}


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


def _qstrings(qnums) -> list[str]:
    return sorted((str(n) for n in qnums), key=len, reverse=True)


def _fuzzy_qnum_match(token: str, qnum: str) -> bool:
    """True when token is qnum with one plausible superscript-OCR error."""
    if len(token) != len(qnum):
        return False
    if len(token) == 2 and token == qnum[::-1]:
        return True
    mismatches = [(a, b) for a, b in zip(token, qnum) if a != b]
    return (len(mismatches) == 1
            and frozenset(mismatches[0]) in _OCR_DIGIT_PAIRS)


def _best_qnum(token: str, qstrings: list[str]) -> tuple[str, int]:
    """Return (matching question number, strength): 2 exact, 1 OCR-fuzzy."""
    if token in qstrings:
        return token, 2
    for q in qstrings:
        if _fuzzy_qnum_match(token, q):
            return q, 1
    return "", 0


def _qnum_strength(token: str, qstrings: list[str]) -> int:
    return _best_qnum(token, qstrings)[1]


def _split_ocred_i(digits: str, qstrings: list[str]) -> str:
    """Split `<qref>1` where OCR read pronoun I as digit 1.

    Examples: 401'll => 40 + I'll; 551 can => 55 + I can.  The returned
    prefix may itself be fuzzy because the superscript digits are small.
    """
    if len(digits) >= 3 and digits.endswith("1"):
        prefix = digits[:-1]
        if _qnum_strength(prefix, qstrings):
            return prefix
    return ""


def _cluster_has_reference(digits: str, qstrings: list[str]) -> bool:
    """Whether a longer digit cluster plausibly contains a question reference.

    OCR sometimes splits or adds a digit in the tiny red superscript (for
    example 652 for printed 82).  This is only used for directly fused text,
    never for standalone numbers.
    """
    if _qnum_strength(digits, qstrings):
        return True
    if len(digits) < 3:
        return False
    for width in (2, 3):
        if len(digits) <= width:
            continue
        if (_qnum_strength(digits[:width], qstrings)
                or _qnum_strength(digits[-width:], qstrings)):
            return True
    return False


def _protected_numeric_suffix(text: str, pos: int) -> bool:
    """True for digit+letter forms that are real notation, not fused prose."""
    wm = re.match(r"[A-Za-z]+", text[pos:])
    suffix = wm.group(0) if wm else ""
    end = pos + len(suffix)
    low = suffix.lower()
    if low in _ORDINAL_SUFFIXES or low in _UNIT_SUFFIXES:
        return True
    if end < len(text) and text[end].isdigit():
        return True  # alphanumeric code such as 62H5
    # Apartment/model suffixes such as 35B are legitimate.  A and I are not
    # protected: they are English words and occur in the OCR noise itself.
    if (len(suffix) == 1 and suffix.isupper() and suffix not in {"A", "I"}
            and (end == len(text) or not text[end].isalnum())):
        return True
    return False


def _strip_reference_lists(text: str, qstrings: list[str]) -> str:
    """Strip comma-separated reference lists such as printed `86,87the`.

    OCR often renders the comma as a period, making the result look like a
    decimal number (86.57the).  Both numeric parts must decode to question
    numbers in this group, and at least one must be exact; consequently a
    normal price/decimal is left alone unless it coincides very closely with
    the group's reference numbers.
    """
    def repl(m: re.Match) -> str:
        left, right = m.group(2), m.group(4)
        qleft, sleft = _best_qnum(left, qstrings)
        qright, sright = _best_qnum(right, qstrings)
        if sleft and sright and (sleft == 2 or sright == 2) and qleft != qright:
            return ""
        return m.group(0)

    return _REF_LIST_RE.sub(repl, text)


def _restore_ocred_pronouns(text: str, qstrings: list[str]) -> str:
    """Restore capital I that OCR merged into a question number as digit 1."""
    def repl_attached(m: re.Match) -> str:
        return "I" if _split_ocred_i(m.group(1), qstrings) else m.group(0)

    def repl_separated(m: re.Match) -> str:
        # Example: printed `61 I offer` OCR'd as `61 1 offer`.
        return "I" if _qnum_strength(m.group(1), qstrings) else m.group(0)

    text = _OCR_I_APOS_RE.sub(repl_attached, text)
    text = _OCR_I_SPACE_RE.sub(repl_attached, text)
    return _SEPARATED_OCR_I_RE.sub(repl_separated, text)


def _strip_symbolic_start_reference(text: str, qstrings: list[str]) -> str:
    """Handle OCR reading a turn-initial superscript as $/§/£ + digits.

    This deliberately applies only at the start of a speaker turn.  Ordinary
    currency amounts elsewhere are never stripped.
    """
    m = re.match(r"^([$§£])(\s?)(\d{1,3})(?=(\s|[A-Za-z’']))", text)
    if not m:
        return text
    digits = m.group(3)
    end = m.end(3)
    fused = end < len(text) and (text[end].isalpha() or text[end] in "'’")
    strength = _qnum_strength(digits, qstrings)
    # A currency amount is not normally glued directly to the next word; at
    # turn start that shape is overwhelmingly a mangled superscript.  With a
    # space after the symbol ($ 61), require the digits to decode as a qref.
    if (fused and 1 <= int(digits) <= 100) or (m.group(2) and strength):
        return text[end:]
    return text


def _strip_fused_references(text: str, qstrings: list[str]) -> str:
    """Strip qref digits glued directly to the following word/contraction."""
    out: list[str] = []
    last = 0
    for m in _FUSED_NUM_RE.finditer(text):
        digits = m.group(1)
        start = m.start()
        if start and text[start - 1] in ".,:/$%§£-":
            continue
        if _protected_numeric_suffix(text, m.end()):
            continue

        strip = bool(_qnum_strength(digits, qstrings))
        if not strip and len(digits) == 1 and text[m.end():m.end() + 1] == "I":
            # Occasionally one digit of a two-digit superscript disappears
            # entirely (9I for printed 79I).  Only accept this for the pronoun
            # I, where a bare digit followed by I is not plausible English.
            strip = any(len(q) == 2 and q.endswith(digits) for q in qstrings)
        if not strip and len(digits) >= 3 and _cluster_has_reference(digits, qstrings):
            wm = re.match(r"[A-Za-z]+", text[m.end():])
            suffix = wm.group(0) if wm else ""
            # Longer clusters are uncertain; use them only for uppercase
            # continuations and apostrophe contractions (652I'd, 257Unfortunately).
            strip = not suffix or suffix[:1].isupper()
        if not strip:
            continue
        out.append(text[last:start])
        last = m.end()
    if last == 0:
        return text
    out.append(text[last:])
    return "".join(out)


def _strip_standalone_exact_references(text: str, qstrings: list[str]) -> str:
    """Strip complete standalone numbers exactly matching a question number."""
    def repl(m: re.Match) -> str:
        return "" if m.group(1) in qstrings else m.group(0)

    return _STANDALONE_NUM_RE.sub(repl, text)


def _normalize_ocred_i_contractions(text: str) -> str:
    """Normalize OCR reading pronoun I as lowercase l in contractions."""
    return _OCR_L_CONTRACTION_RE.sub(
        lambda m: "I" + m.group(1) + m.group(2), text,
    )


def _strip_standalone_fuzzy_references(text: str, qstrings: list[str]) -> str:
    """Strip a fuzzy standalone qref only when syntax rules out a quantity.

    A bare number followed by a pronoun/determiner (`50 my`, `78 you'll`) is
    not normal English.  Likewise, a real numeric subject is followed by a
    lowercase verb, so a capitalized function word (`90 Are`, `53 All`) is
    strong evidence that the number is an interpolated superscript and the
    capitalized word starts the printed sentence.  Followers such as
    `people`, `percent`, `grams`, and proper nouns (`42 West`) are not in
    these closed classes and are therefore preserved.  A leading `the/of/
    these/those` also preserves elliptical quantities such as "the 50 you
    ordered".
    """
    def repl(m: re.Match) -> str:
        if _qnum_strength(m.group(1), qstrings) != 1:
            return m.group(0)
        word = m.group(2)
        base = re.split(r"['’]", word, maxsplit=1)[0].lower()
        strong = base in _PRONOUN_FOLLOWERS
        capital_function = word[:1].isupper() and base in _CAPITAL_FUNCTION_FOLLOWERS
        if not (strong or capital_function):
            return m.group(0)
        prefix = text[:m.start()].rstrip()
        pm = re.search(r"([A-Za-z]+)$", prefix)
        if pm and pm.group(1).lower() in _ELLIPTICAL_NUMBER_LEADINS:
            return m.group(0)
        return ""

    return _STANDALONE_FUZZY_RE.sub(repl, text)


def clean_superscripts(text: str, qnums) -> str:
    """Strip inline question-reference superscripts OCR glued into prose.

    The conservative order is important: first decode multi-number reference
    lists and qref+`1` pronoun fusions, then remove directly fused reference
    digits.  Standalone fuzzy numbers are normally preserved as possible
    quantities; they are removed only with independent closed-class evidence
    that they cannot be part of the surrounding sentence.
    """
    qstrings = _qstrings(qnums)

    def brace7(m: re.Match) -> str:
        return "" if _qnum_strength("7" + m.group(1), qstrings) else m.group(0)

    text = _BRACE7_QREF_RE.sub(brace7, text)
    text = _strip_reference_lists(text, qstrings)
    text = _restore_ocred_pronouns(text, qstrings)
    text = _normalize_ocred_i_contractions(text)
    text = _strip_symbolic_start_reference(text, qstrings)
    text = _strip_fused_references(text, qstrings)
    text = _strip_standalone_exact_references(text, qstrings)
    text = _strip_standalone_fuzzy_references(text, qstrings)
    # If a genuine decimal did survive but lost its following space, repair
    # the spacing without deleting any of the number itself.
    text = _DECIMAL_SPACE_RE.sub(r"\1 ", text)
    return re.sub(r"\s{2,}", " ", text).strip()


def unfold_fused_speaker_line(text: str) -> str:
    """Insert the missing space in `W257...` / `M1$99...` speaker lines.

    In three-speaker conversations the printed labels include W1/W2.  OCR can
    glue the following superscript question reference (or its currency-symbol
    misread) directly to that label.  Treating the prefix as a speaker here
    lets clean_superscripts judge the digits in the right context; ordinary
    lines are unchanged.
    """
    for spk in ("W1", "W2", "M1", "M2", "W", "M"):
        if not text.startswith(spk):
            continue
        rest = text[len(spk):]
        if not rest or rest[0].isspace():
            return text
        # OCR often adds a stray currency-like glyph immediately after the
        # speaker letter (`M$ Actually, ...`).  There is no spoken English
        # token of that shape, so drop only the glyph and keep the words.
        stray = re.match(r"^[$§£]\s+([^0-9].*)$", rest)
        if stray:
            return f"{spk} {stray.group(1)}"
        if re.match(r"(?:[$§£]\s?)?\d{1,3}(?=[\sA-Za-z’'])", rest):
            return f"{spk} {rest}"
        return text
    return text


# Manual fixes for transcripts whose capture is structurally truncated or
# mis-attributed (verified against raw indra lines + rendered PDF pages).
# Keyed by (test number, group start question).  Applied in transcript-parse
# after the deterministic parse; also applied one-off to existing extract2
# transcript jsons (2026-12-06) since subagent-audited jsons must not be
# regenerated by re-running the parser.
MANUAL_TRANSCRIPT_PATCHES: dict[tuple[int, int], str] = {
    # capture stopped at the page boundary p020->p021, losing the final W/M turns
    (1, 62): (
        "W: Hi, Suresh. I’m at the airport waiting for my flight. I want to meet with a potential investor while I’m in Chicago. Her name’s Marta Gomez. I can send you her contact information.\n"
        "M: OK. Which day would you prefer to meet with her?\n"
        "W: How about right after my meeting with the Chicago staff?\n"
        "M: OK. By the way, did you see that our company won an award for our contributions to the community? It was just announced this morning."
    ),
    # capture stopped at the bare `M` speaker line mid-conversation (3 of 6 turns)
    (3, 41): (
        "W: Marcel, I don’t know if you reviewed the latest report. Unfortunately, our sales are continuing to drop.\n"
        "M: Yes, competition is at an all-time high. More and more companies are selling clothing and gear for outdoor recreation.\n"
        "W: We need better ways to make our brand stand out.\n"
        "M: Well, we could probably benefit from having more direct input from athletes who use our gear. I was thinking maybe we could hire a professional rock climber to consult with our designers.\n"
        "W: That’s an interesting idea. Is there anyone you have in mind?\n"
        "M: I’ll e-mail you a list this afternoon."
    ),
    # lowercase `w` speaker label was not recognized, fusing all turns into the man's opening
    (3, 68): (
        "M: Hi, Marina. Do you have receipts for your expenses from the dental hygienists’ conference you attended last week?\n"
        "W: Yes, I have them. I was just going to scan them and send them to you by e-mail.\n"
        "M: Thanks very much. Once I receive them, I’ll process your request for reimbursement. Don’t forget to fill out the travel expenses form and include it in your e-mail, too.\n"
        "W: OK. Remind me, what should I use for the department code?\n"
        "M: Oh, sorry. I forgot to tell you. Use number 1009."
    ),
}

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
        t = unfold_fused_speaker_line(lines[i]["text"])
        if is_hangul(t):
            if not out and skipped < 6 and not HANGUL_RE.search(t[:1]):
                pass  # fall through to speaker check below (e.g. korean junk)
            if not out and skipped < 6:
                skipped += 1
                i += 1
                continue
            break
        # Page furniture sometimes falls between two OCR lines of the same
        # conversation.  It is never spoken content, so skip it rather than
        # appending it to the current speaker turn.
        if ACCENTLINE_RE.match(t) or re.match(r"^TEST\s+\d", t):
            i += 1
            continue
        if len(out) > 40 or (out and (BARENUM_RE.match(t) or GROUPHDR_RE.match(t))):
            break
        sm = SPEAKER_RE.match(t)
        if not sm and not pending and not cur_spk and not out:
            skipped += 1
            if skipped > 6:
                break
            i += 1
            continue
        if sm and sm.group(1) in ("W", "W1", "W2", "M", "M1", "M2") and len(t) < 200:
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
    # Run once more after physical OCR lines have been joined.  In particular,
    # a qref+misread-I token can be at the end of one OCR line while its verb
    # starts the next (`331` / `tried` => q33 + `I tried`).  The cleaner still
    # requires the following lowercase word, so this does not make numeric
    # matching any broader than the same-line case.
    return clean_superscripts("\n".join(merged), qrange), i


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
        elif not ACCENTLINE_RE.match(t) and not BARENUM_RE.match(t) and (
                len(t) > 8 or qparts):
            # wrapped print lines: once the question has started, short
            # continuation fragments (`analyst.`, `report?`) belong to it;
            # the >8 guard only applies to the first line.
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
