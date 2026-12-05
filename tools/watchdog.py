# Waits for the in-flight pipeline run to finish, then re-runs pipeline.py up
# to 3 more times. Everything is checkpointed/idempotent, so re-runs resume
# extraction and retry whatever failed (e.g. reading keys killed by the VRAM
# contention incident). Logs to data/watchdog.log.
import subprocess
import sys
import time
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
LOG = REPO / "data" / "pipeline.log"
WLOG = REPO / "data" / "watchdog.log"
PY = REPO / "tools" / ".venv" / "Scripts" / "python.exe"


def wlog(msg: str) -> None:
    line = f"[{time.strftime('%H:%M:%S')}] {msg}"
    print(line, flush=True)
    with open(WLOG, "a", encoding="utf-8") as f:
        f.write(line + "\n")


def pipeline_running() -> bool:
    # the first run appends PIPELINE-EXIT when its shell command ends
    try:
        return "PIPELINE-EXIT" not in LOG.read_text(encoding="utf-8", errors="replace")
    except FileNotFoundError:
        return False


wlog("watchdog started; waiting for in-flight pipeline to finish")
while pipeline_running():
    time.sleep(120)
wlog("in-flight pipeline finished")

for i in range(3):
    wlog(f"re-run {i + 1}/3 starting")
    rc = subprocess.call(
        [str(PY), "-m", "toeic_tools.pipeline"],
        cwd=REPO / "tools",
        stdout=open(LOG, "a", encoding="utf-8"),
        stderr=subprocess.STDOUT,
    )
    wlog(f"re-run {i + 1}/3 exit={rc}")
    if rc == 0:
        # check keys present as success signal
        if (REPO / "data" / "extract" / "answers_reading.json").exists():
            wlog("answers_reading.json present; converged")
            break
    time.sleep(30)
wlog("watchdog done")
