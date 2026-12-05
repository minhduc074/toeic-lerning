"""Set/revoke the Firebase Auth `admin` custom claim without a service account.

Uses the OAuth access token minted from the local `firebase login` session and
Identity Toolkit's admin REST endpoints. The local login user must have
`firebaseauth.users.get/update` on the project (project owner/editor does).
"""

from __future__ import annotations

import json
import urllib.error
import urllib.request

from .gauth import FirebaseCliAuth

API = "https://identitytoolkit.googleapis.com/v1"


def _post(path: str, body: dict, auth: FirebaseCliAuth) -> dict:
    req = urllib.request.Request(
        f"{API}/{path}",
        data=json.dumps(body).encode(),
        method="POST",
        headers={
            "Authorization": f"Bearer {auth.access_token()}",
            "Content-Type": "application/json",
        },
    )
    try:
        return json.loads(urllib.request.urlopen(req).read())
    except urllib.error.HTTPError as e:
        detail = e.read().decode(errors="replace")
        raise RuntimeError(f"Identity Toolkit {e.code}: {detail}") from e


def set_admin(email: str, project: str, revoke: bool = False) -> tuple[str, dict]:
    """Set or revoke `admin: true` for the first account matching email.

    Returns `(localId, resulting_claims)`. Existing custom claims are preserved:
    `customAttributes` is a replacement field on the REST API, not a patch.
    """
    auth = FirebaseCliAuth()
    lookup = _post(
        f"projects/{project}/accounts:lookup",
        {"email": [email]},
        auth,
    )
    users = lookup.get("users") or []
    if not users:
        raise ValueError(f"no Firebase Auth user with email {email!r}")
    user = users[0]
    local_id = user["localId"]
    try:
        claims = json.loads(user.get("customAttributes") or "{}")
    except json.JSONDecodeError:
        claims = {}
    if revoke:
        claims.pop("admin", None)
    else:
        claims["admin"] = True
    _post(
        f"projects/{project}/accounts:update",
        {"localId": local_id, "customAttributes": json.dumps(claims, separators=(",", ":"))},
        auth,
    )
    return local_id, claims
