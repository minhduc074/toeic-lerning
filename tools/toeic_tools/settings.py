"""Machine-local project settings (env vars or gitignored config.local.json).

Resolution order for each value:
1. Environment variable (TOEIC_PROJECT / TOEIC_BUCKET / TOEIC_TEST_ID_PATTERN /
   TOEIC_SOURCE_COLLECTION)
2. tools/toeic_tools/config.local.json  — copy config.local.example.json and fill in

The real Firebase project id / bucket are intentionally NOT committed to the repo.
"""

from __future__ import annotations

import json
import os
from pathlib import Path

LOCAL_CONFIG = Path(__file__).with_name("config.local.json")


def _load_local() -> dict:
    if LOCAL_CONFIG.exists():
        return json.loads(LOCAL_CONFIG.read_text(encoding="utf-8"))
    return {}


_LOCAL = _load_local()


def _setting(env: str, key: str) -> str | None:
    return os.environ.get(env) or _LOCAL.get(key)


def project() -> str:
    v = _setting("TOEIC_PROJECT", "project")
    if not v:
        raise RuntimeError(
            "Firebase project id is not configured. Set the TOEIC_PROJECT env var or copy "
            "tools/toeic_tools/config.local.example.json to config.local.json and fill it in."
        )
    return v


def bucket() -> str:
    return _setting("TOEIC_BUCKET", "bucket") or f"{project()}.firebasestorage.app"


def source_collection() -> str:
    """Neutral grouping label written to imported questionGroup docs."""
    return _setting("TOEIC_SOURCE_COLLECTION", "sourceCollection") or "practice"


def test_id(test: str) -> str:
    """Public-neutral source id for a test folder like `t01`.

    The pattern is configurable for local banks with a different numbering
    scheme, but the default intentionally contains no publisher/collection mark.
    """
    pattern = _setting("TOEIC_TEST_ID_PATTERN", "testIdPattern") or "T{n:02d}"
    return pattern.format(n=int(test[1:]))
