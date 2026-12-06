"""Neutralize test provenance labels stored in Firestore.

The public app only needs opaque test ids such as `T01`. Older banks may carry
collection-specific prefixes in `source.testId`; this maintenance command
rewrites those ids to the neutral form without touching question content.
"""

from __future__ import annotations

import json
import re
import urllib.request
from collections import defaultdict
from dataclasses import dataclass

from .exam_meta import rebuild_exam_catalog
from .explain_write import fs_decode
from .gauth import FirebaseCliAuth
from .merge_import import firestore_patch, fs_base, fs_value, group_content_hash
from .settings import source_collection

_TEST_SUFFIX_RE = re.compile(r"(?:^|-)T?(\d+)$", re.I)
_TEST_FOLDER_RE = re.compile(r"^(t\d{2})-", re.I)


@dataclass
class ProvenanceChange:
    doc_name: str
    group_id: str
    before_test_id: str
    after_test_id: str
    patch: dict
    group_after: dict


def neutral_test_id(raw: object) -> str:
    """Return an opaque `Tnn` id when the source id ends in a test number."""
    text = str(raw or "").strip()
    m = _TEST_SUFFIX_RE.search(text.upper())
    if not m:
        return text
    return f"T{int(m.group(1)):02d}"


def list_question_groups(auth: FirebaseCliAuth) -> list[tuple[str, str, dict]]:
    """Scan questionGroups as (resource name, document id, decoded fields)."""
    docs: list[tuple[str, str, dict]] = []
    token = None
    while True:
        url = f"{fs_base()}/questionGroups?pageSize=300" + (
            f"&pageToken={token}" if token else ""
        )
        req = urllib.request.Request(
            url, headers={"Authorization": f"Bearer {auth.access_token()}"}
        )
        r = json.loads(urllib.request.urlopen(req).read())
        for d in r.get("documents", []):
            fields = {k: fs_decode(v) for k, v in d.get("fields", {}).items()}
            docs.append((d["name"], d["name"].split("/")[-1], fields))
        token = r.get("nextPageToken")
        if not token:
            break
    return docs


def collect_neutralization_plan(
    auth: FirebaseCliAuth,
) -> tuple[list[ProvenanceChange], list[dict]]:
    """Build an idempotent rewrite plan; does not write anything."""
    desired_collection = source_collection()
    changes: list[ProvenanceChange] = []
    all_groups: list[dict] = []
    for name, group_id, fields in list_question_groups(auth):
        all_groups.append(fields)
        source = fields.get("source")
        if not isinstance(source, dict) or source.get("kind") != "test":
            continue
        before = str(source.get("testId") or "").strip()
        after = neutral_test_id(before)
        patch: dict = {}
        if before and before != after:
            source = dict(source)
            source["testId"] = after
            fields["source"] = source
            patch["source"] = source
        if fields.get("collection") != desired_collection:
            fields["collection"] = desired_collection
            patch["collection"] = desired_collection
        if patch:
            patch["contentHash"] = group_content_hash(fields)
            changes.append(
                ProvenanceChange(
                    doc_name=name,
                    group_id=group_id,
                    before_test_id=before,
                    after_test_id=after,
                    patch=patch,
                    group_after=fields,
                )
            )
    return changes, all_groups


def _batch_patch_documents(changes: list[ProvenanceChange], auth: FirebaseCliAuth) -> int:
    """Patch documents through Firestore batchWrite, chunked below the API cap."""
    root = fs_base().rsplit("/documents", 1)[0]
    written = 0
    for start in range(0, len(changes), 400):
        chunk = changes[start : start + 400]
        writes = [
            {
                "update": {
                    "name": c.doc_name,
                    "fields": {k: fs_value(v) for k, v in c.patch.items()},
                },
                "updateMask": {"fieldPaths": list(c.patch)},
            }
            for c in chunk
        ]
        req = urllib.request.Request(
            f"{root}/documents:batchWrite",
            data=json.dumps({"writes": writes}).encode(),
            method="POST",
            headers={
                "Authorization": f"Bearer {auth.access_token()}",
                "Content-Type": "application/json",
            },
        )
        response = json.loads(urllib.request.urlopen(req).read())
        statuses = response.get("status") or []
        failures = [s for s in statuses if s.get("code", 0) not in (0, None)]
        if failures:
            raise RuntimeError(f"batchWrite failed: {failures[:2]}")
        written += len(chunk)
    return written


def _write_import_hash_updates(changes: list[ProvenanceChange], auth: FirebaseCliAuth) -> int:
    """Merge rewritten hashes into meta/import_tNN so re-imports stay incremental."""
    by_test: dict[str, dict[str, str]] = defaultdict(dict)
    for c in changes:
        m = _TEST_FOLDER_RE.match(c.group_id)
        if m:
            by_test[m.group(1).lower()][c.group_id] = c.patch["contentHash"]
    writes = 0
    for test, updates in sorted(by_test.items()):
        from .merge_import import firestore_read

        meta = firestore_read(f"meta/import_{test}", auth) or {}
        hashes = dict(meta.get("hashes") or {})
        if any(hashes.get(k) != v for k, v in updates.items()):
            hashes.update(updates)
            firestore_patch(
                f"meta/import_{test}", {"hashes": hashes, "schemaVersion": 1}, auth
            )
            writes += 1
    return writes


def apply_neutralization(changes: list[ProvenanceChange], all_groups: list[dict], auth: FirebaseCliAuth) -> dict:
    """Apply a collected plan and rebuild the learner exam catalog."""
    written = _batch_patch_documents(changes, auth) if changes else 0
    hash_meta_writes = _write_import_hash_updates(changes, auth) if changes else 0
    tests = rebuild_exam_catalog(all_groups, auth)
    return {
        "groupWrites": written,
        "importMetaWrites": hash_meta_writes,
        "examCount": len(tests),
    }
