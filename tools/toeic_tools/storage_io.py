"""Upload files to Firebase Storage via the JSON REST API.

Uses FirebaseCliAuth (firebase login session) instead of a service account.
Idempotent: lists existing objects once and skips re-upload unless --force.
Reports quota-relevant stats (class A ops ~= number of uploads performed).
"""

from __future__ import annotations

import json
import urllib.parse
import urllib.request
from pathlib import Path

from .gauth import FirebaseCliAuth
from .settings import bucket as _default_bucket

API = "https://storage.googleapis.com"


def list_objects(auth: FirebaseCliAuth, prefix: str, bucket: str | None = None) -> dict[str, int]:
    """Return {object_name: size} for all objects under prefix."""
    bucket = bucket or _default_bucket()
    out: dict[str, int] = {}
    page_token = ""
    while True:
        q = urllib.parse.urlencode({"prefix": prefix, "maxResults": 1000,
                                    **({"pageToken": page_token} if page_token else {})})
        req = urllib.request.Request(
            f"{API}/storage/v1/b/{bucket}/o?{q}",
            headers={"Authorization": f"Bearer {auth.access_token()}"})
        resp = json.loads(urllib.request.urlopen(req).read())
        for item in resp.get("items", []):
            out[item["name"]] = int(item.get("size", 0))
        page_token = resp.get("nextPageToken", "")
        if not page_token:
            return out


def upload_file(auth: FirebaseCliAuth, local: Path, object_name: str,
                content_type: str = "audio/mpeg", bucket: str | None = None) -> None:
    bucket = bucket or _default_bucket()
    data = local.read_bytes()
    name = urllib.parse.quote(object_name, safe="")
    req = urllib.request.Request(
        f"{API}/upload/storage/v1/b/{bucket}/o?uploadType=media&name={name}",
        data=data, method="POST",
        headers={"Authorization": f"Bearer {auth.access_token()}",
                 "Content-Type": content_type})
    urllib.request.urlopen(req).read()


def content_type_for(path: Path) -> str:
    suffix = path.suffix.lower()
    return ("audio/mpeg" if suffix == ".mp3"
            else "application/json" if suffix == ".json"
            else "image/png" if suffix == ".png"
            else "image/jpeg" if suffix in {".jpg", ".jpeg"}
            else "image/webp" if suffix == ".webp"
            else "application/octet-stream")


def upload_tree(local_root: Path, prefix: str, force: bool = False,
                bucket: str | None = None) -> tuple[int, int, int]:
    """Upload every file under local_root into `<prefix>/<relative path>`.

    Returns (uploaded, skipped, total_bytes_uploaded).
    """
    bucket = bucket or _default_bucket()
    auth = FirebaseCliAuth()
    existing = list_objects(auth, prefix, bucket)
    uploaded = skipped = total_bytes = 0
    for f in sorted(p for p in local_root.rglob("*") if p.is_file()):
        rel = f.relative_to(local_root).as_posix()
        obj = f"{prefix.rstrip('/')}/{rel}"
        if not force and obj in existing and existing[obj] == f.stat().st_size:
            skipped += 1
            continue
        upload_file(auth, f, obj, content_type_for(f), bucket)
        uploaded += 1
        total_bytes += f.stat().st_size
    return uploaded, skipped, total_bytes
