"""Google OAuth access tokens from the firebase-tools CLI login session.

Reuses the refresh token stored by `firebase login` in
~/.config/configstore/firebase-tools.json together with the firebase-tools
public OAuth client credentials (read from the installed npm package, not
hardcoded), so no service account key is needed for local tooling.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import time
import urllib.parse
import urllib.request
from pathlib import Path

CONFIGSTORE = Path.home() / ".config" / "configstore" / "firebase-tools.json"


def _cli_client_creds() -> tuple[str, str]:
    """Read client_id / client_secret from the installed firebase-tools package."""
    root = subprocess.check_output(["npm", "root", "-g"], text=True,
                                   shell=True).strip()
    api_js = Path(root) / "firebase-tools" / "lib" / "api.js"
    src = api_js.read_text(encoding="utf-8", errors="replace")

    def _grab(name: str) -> str:
        m = re.search(rf'{name}.*?"([^"]+@[^"]+|[^"]+)"', src)
        # simpler: match the literal envOverride fallback string
        m = re.search(rf'FIREBASE_{name.upper()}",\s*"([^"]+)"', src)
        if not m:
            raise RuntimeError(f"cannot extract {name} from firebase-tools api.js")
        return m.group(1)

    return _grab("client_id"), _grab("client_secret")


class FirebaseCliAuth:
    """Mints short-lived access tokens from the firebase CLI refresh token."""

    def __init__(self) -> None:
        cfg = json.loads(CONFIGSTORE.read_text(encoding="utf-8"))
        self._refresh_token = cfg["tokens"]["refresh_token"]
        self._client_id, self._client_secret = _cli_client_creds()
        self._access_token: str | None = None
        self._expires_at = 0.0

    def access_token(self) -> str:
        if self._access_token and time.time() < self._expires_at - 60:
            return self._access_token
        data = urllib.parse.urlencode({
            "client_id": self._client_id,
            "client_secret": self._client_secret,
            "refresh_token": self._refresh_token,
            "grant_type": "refresh_token",
        }).encode()
        req = urllib.request.Request("https://oauth2.googleapis.com/token", data=data)
        resp = json.loads(urllib.request.urlopen(req).read())
        self._access_token = resp["access_token"]
        self._expires_at = time.time() + int(resp.get("expires_in", 3600))
        return self._access_token
