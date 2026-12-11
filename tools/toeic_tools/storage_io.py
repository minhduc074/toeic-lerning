"""Upload files to Firebase Storage via the JSON REST API.

Uses FirebaseCliAuth (firebase login session) instead of a service account.
Idempotent: lists existing objects once and skips re-upload unless --force.
Reports quota-relevant stats (class A ops ~= number of uploads performed).
"""

from __future__ import annotations

import json
import urllib.parse
import urllib.request
import uuid
from pathlib import Path

from .gauth import FirebaseCliAuth
from .settings import bucket as _default_bucket

API = "https://storage.googleapis.com"
# Media objects are immutable by policy (replacements get a new name), so the
# browser may cache them for a year. Matches admin uploads in admin_repository.
IMMUTABLE_CACHE = "public, max-age=31536000, immutable"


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


def list_cache_control(auth: FirebaseCliAuth, prefix: str,
                       bucket: str | None = None) -> dict[str, str | None]:
    """Return {object_name: cacheControl or None} for all objects under prefix."""
    bucket = bucket or _default_bucket()
    out: dict[str, str | None] = {}
    page_token = ""
    while True:
        q = urllib.parse.urlencode({"prefix": prefix, "maxResults": 1000,
                                    "fields": "items(name,cacheControl),nextPageToken",
                                    **({"pageToken": page_token} if page_token else {})})
        req = urllib.request.Request(
            f"{API}/storage/v1/b/{bucket}/o?{q}",
            headers={"Authorization": f"Bearer {auth.access_token()}"})
        resp = json.loads(urllib.request.urlopen(req).read())
        for item in resp.get("items", []):
            out[item["name"]] = item.get("cacheControl")
        page_token = resp.get("nextPageToken", "")
        if not page_token:
            return out


def upload_file(auth: FirebaseCliAuth, local: Path, object_name: str,
                content_type: str = "audio/mpeg", bucket: str | None = None,
                cache_control: str = IMMUTABLE_CACHE) -> None:
    """Upload with metadata in one multipart request (media upload cannot set Cache-Control)."""
    bucket = bucket or _default_bucket()
    boundary = uuid.uuid4().hex
    meta = {"name": object_name, "contentType": content_type, "cacheControl": cache_control}
    body = (
        f"--{boundary}\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n"
        f"{json.dumps(meta)}\r\n--{boundary}\r\nContent-Type: {content_type}\r\n\r\n"
    ).encode() + local.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    req = urllib.request.Request(
        f"{API}/upload/storage/v1/b/{bucket}/o?uploadType=multipart",
        data=body, method="POST",
        headers={"Authorization": f"Bearer {auth.access_token()}",
                 "Content-Type": f"multipart/related; boundary={boundary}"})
    urllib.request.urlopen(req).read()


def patch_cache_control(prefix: str, apply: bool = False,
                        bucket: str | None = None) -> tuple[int, int]:
    """Set IMMUTABLE_CACHE on existing objects under prefix that lack it.

    Dry run unless apply=True. Each PATCH is one Class A op. Returns (to_patch, patched).
    """
    bucket = bucket or _default_bucket()
    auth = FirebaseCliAuth()
    todo = [n for n, cc in list_cache_control(auth, prefix, bucket).items()
            if cc != IMMUTABLE_CACHE]
    if not apply:
        return len(todo), 0
    for name in todo:
        req = urllib.request.Request(
            f"{API}/storage/v1/b/{bucket}/o/{urllib.parse.quote(name, safe='')}",
            data=json.dumps({"cacheControl": IMMUTABLE_CACHE}).encode(), method="PATCH",
            headers={"Authorization": f"Bearer {auth.access_token()}",
                     "Content-Type": "application/json"})
        urllib.request.urlopen(req).read()
    return len(todo), len(todo)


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
