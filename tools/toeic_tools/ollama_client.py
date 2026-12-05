"""Ollama vision/text client with JSON extraction, retry, and per-page checkpointing."""

from __future__ import annotations

import json
import re
from pathlib import Path

import ollama

VISION_MODEL = "qwen3-vl:4b-instruct"
TEXT_MODEL = "qwen3:8b"


def extract_json(text: str) -> dict | list:
    """Pull the first JSON object/array out of a model response."""
    # strip thinking blocks if present
    text = re.sub(r"<think>.*?</think>", "", text, flags=re.S).strip()
    for start, end in (("{", "}"), ("[", "]")):
        i = text.find(start)
        if i == -1:
            continue
        # find matching close by scanning
        depth = 0
        instr = False
        esc = False
        for j in range(i, len(text)):
            c = text[j]
            if esc:
                esc = False
                continue
            if c == "\\":
                esc = True
                continue
            if c == '"':
                instr = not instr
                continue
            if instr:
                continue
            if c == start:
                depth += 1
            elif c == end:
                depth -= 1
                if depth == 0:
                    chunk = text[i:j + 1]
                    try:
                        return json.loads(chunk)
                    except json.JSONDecodeError:
                        return json.loads(repair_json_text(chunk))
    raise ValueError(f"no JSON found in response: {text[:200]}")


def repair_json_text(text: str) -> str:
    """Fix common model JSON mistakes: leading zeros in numbers, trailing commas."""
    text = re.sub(r":\s*0+(\d+)", lambda m: ": " + m.group(1), text)  # : 02 -> : 2
    text = re.sub(r",\s*([}\]])", lambda m: m.group(1), text)         # trailing commas
    return text


def chat_vision(image: Path, prompt: str, model: str = VISION_MODEL,
                keep_alive: str = "10m", num_ctx: int = 8192) -> str:
    resp = ollama.chat(
        model=model,
        messages=[{"role": "user", "content": prompt, "images": [str(image)]}],
        options={"temperature": 0, "num_ctx": num_ctx},
        keep_alive=keep_alive,
    )
    return resp["message"]["content"]


def chat_text(prompt: str, model: str = TEXT_MODEL, keep_alive: int = 0,
              num_ctx: int = 8192) -> str:
    resp = ollama.chat(
        model=model,
        messages=[{"role": "user", "content": prompt}],
        options={"temperature": 0, "num_ctx": num_ctx},
        keep_alive=keep_alive,
    )
    return resp["message"]["content"]


def vision_json(image: Path, prompt: str, retries: int = 2,
                model: str = VISION_MODEL, num_ctx: int = 8192) -> dict | list:
    """chat_vision + extract_json with retries; error includes raw text.

    Network-level failures (server busy or restarting) retry with backoff and
    do not consume JSON retries, so a transient ollama hiccup does not kill a
    multi-hour unattended run.
    """
    import time

    import httpx

    last = ""
    netfails = 0
    jsonfails = 0
    while True:
        try:
            last = chat_vision(image, prompt, model, num_ctx=num_ctx)
            return extract_json(last)
        except (httpx.RemoteProtocolError, httpx.ConnectError, httpx.ReadTimeout) as e:
            netfails += 1
            if netfails > 8:
                raise RuntimeError(f"vision_json: server unreachable after {netfails} tries: {e}")
            time.sleep(min(30, 5 * netfails))
        except (ValueError, json.JSONDecodeError) as e:
            jsonfails += 1
            if jsonfails > retries:
                raise RuntimeError(f"vision_json failed after {jsonfails} tries: {e}\nraw: {last[:500]}")


def checkpoint_path(out_dir: Path, tag: str, page: int) -> Path:
    return out_dir / f"{tag}_p{page:03d}.json"


def run_cached(out_file: Path, fn) -> dict | list:
    """Return cached JSON if exists, else run fn(), save, return."""
    if out_file.exists():
        return json.loads(out_file.read_text(encoding="utf-8"))
    result = fn()
    out_file.parent.mkdir(parents=True, exist_ok=True)
    out_file.write_text(json.dumps(result, ensure_ascii=False, indent=1), encoding="utf-8")
    return result
