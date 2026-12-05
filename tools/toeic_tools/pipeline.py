"""Full M3 pipeline driver for T01-T03. Runs strictly sequentially (single GPU).

Order per test: covers+questions+photos (extract-test) -> reading keys (once) ->
merge+import -> upload P1 images. Everything checkpoints, so re-running is safe.

Usage: .venv/Scripts/python.exe -m toeic_tools.pipeline 2>&1 | tee data/pipeline.log
"""

from __future__ import annotations

import json
import subprocess
import sys
import time
import traceback
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DATA = REPO / "data"
TESTS = ["t01", "t02", "t03"]

PY = REPO / "tools" / ".venv" / "Scripts" / "python.exe"


def log(msg: str) -> None:
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def run_cli(args: list[str]) -> int:
    cmd = [str(PY), "-m", "toeic_tools.cli", *args]
    log(f"$ {' '.join(args)}")
    return subprocess.call(cmd, cwd=REPO / "tools")


def reading_keys() -> None:
    log("extracting reading answer keys (pages 301-303)")
    code = subprocess.call(
        [str(PY), "-c", """
import json
from pathlib import Path
from toeic_tools.extract_keys import extract_answer_keys
keys = extract_answer_keys(Path('../de-mau/READING/READING ETS 2026.pdf'), Path('../data/extract/rkeys'), pages=(301,302,303))
out = Path('../data/extract/answers_reading.json')
out.write_text(json.dumps({str(k): v for k, v in sorted(keys.items())}, indent=1), encoding='utf-8')
for t in sorted(keys):
    print(f'TEST {t}: {len(keys[t])} answers')
"""],
        cwd=REPO / "tools")
    log(f"reading keys exit={code}")


def upload_images(test: str) -> None:
    code = subprocess.call(
        [str(PY), "-c", f"""
from pathlib import Path
from toeic_tools.storage_io import upload_tree
local = Path('../data/de-mau-build/images/{test}')
if local.exists():
    up, skip, nbytes = upload_tree(local, 'images/{test}')
    print(f'{test}: uploaded {{up}}, skipped {{skip}}')
else:
    print('{test}: no images dir')
"""],
        cwd=REPO / "tools")
    log(f"upload images {test} exit={code}")


def main() -> None:
    # 1. reading keys once (needed for reading imports)
    if not (DATA / "extract" / "answers_reading.json").exists():
        reading_keys()
    else:
        log("reading keys already present")

    for test in TESTS:
        try:
            # 2. full extraction (cached pages skip instantly)
            rc = run_cli(["extract-test", test])
            log(f"extract-test {test} exit={rc}")

            # 3. images up
            upload_images(test)

            # 4. import listening 1-4
            rc = run_cli(["import-test", test, "--parts", "1,2,3,4"])
            log(f"import-test {test} listening exit={rc}")

            # 5. import reading 5-7 (separate pass; validate may complain if extraction partial)
            rc = run_cli(["import-test", test, "--parts", "5,6,7"])
            log(f"import-test {test} reading exit={rc}")
        except Exception:
            traceback.print_exc()
    log("PIPELINE DONE")


if __name__ == "__main__":
    main()
