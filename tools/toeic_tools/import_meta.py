"""Incremental import metadata: content hashes, partIndex and exam catalog."""

from __future__ import annotations

from .exam_meta import update_exam_catalog_for_import
from .gauth import FirebaseCliAuth
from .merge_import import (
    bump_content_version,
    firestore_patch,
    firestore_read,
    group_content_hash,
)


def partition_import_changes(test: str, groups: list[tuple[str, dict]],
                             auth: FirebaseCliAuth) -> tuple[list[tuple[str, dict]], list[str], dict[str, str], bool]:
    """Split groups into changed/unchanged using `meta/import_<test>` hashes.

    Returns (changed_groups, unchanged_keys, new_hashes, hash_meta_changed).
    The caller writes changed groups and then persists `new_hashes` in one
    metadata write. A no-change re-import therefore costs one metadata read and
    zero document writes.
    """
    meta = firestore_read(f"meta/import_{test}", auth) or {}
    old_hashes = meta.get("hashes") or {}
    new_hashes = {key: group_content_hash(g) for key, g in groups}
    changed = []
    unchanged = []
    for key, g in groups:
        g["contentHash"] = new_hashes[key]
        old = old_hashes.get(key)
        if old == new_hashes[key]:
            unchanged.append(key)
            continue
        if old is None:
            # Bootstrap path for banks imported before contentHash existed:
            # if the remote doc's extraction content already matches, record
            # the hash without rewriting the group at all.
            remote = firestore_read(f"questionGroups/{key}", auth)
            if remote is not None and group_content_hash(remote) == new_hashes[key]:
                unchanged.append(key)
                continue
        changed.append((key, g))
    return changed, unchanged, new_hashes, old_hashes != new_hashes


def write_import_hashes(test: str, hashes: dict[str, str], auth: FirebaseCliAuth) -> None:
    firestore_patch(f"meta/import_{test}", {"hashes": hashes, "schemaVersion": 1}, auth)


def sync_partindex_for_import(groups: list[tuple[str, dict]], auth: FirebaseCliAuth,
                              publish: bool = True,
                              remove_ids: set[str] | None = None,
                              content_version_bumped: bool = False) -> tuple[int, int]:
    """Incrementally apply imported ids to meta/partIndex_1..7.

    Returns (reads, writes) for visibility in import output. Unchanged passes
    still need the metadata reads to verify membership but normally perform no writes.
    """
    remove_ids = remove_ids or set()
    ids_by_part: dict[int, set[str]] = {p: set() for p in range(1, 8)}
    for key, g in groups:
        ids_by_part[int(g["part"])].add(key)
    reads = writes = 0
    version_bumped = content_version_bumped
    for part in range(1, 8):
        idx = firestore_read(f"meta/partIndex_{part}", auth) or {}
        reads += 1
        ids = set(idx.get("groupIds") or [])
        before = set(ids)
        if publish:
            ids.update(ids_by_part[part])
        else:
            ids.difference_update(ids_by_part[part])
        ids.difference_update(remove_ids)
        if ids == before:
            continue
        firestore_patch(f"meta/partIndex_{part}", {
            "groupIds": sorted(ids),
            "count": len(ids),
        }, auth)
        writes += 1
    if writes and not version_bumped:
        bump_content_version(auth)
    return reads, writes


def update_exam_meta(groups: list[tuple[str, dict]], test: str,
                     auth: FirebaseCliAuth, publish: bool = True,
                     content_version_bumped: bool = False) -> None:
    update_exam_catalog_for_import(
        test,
        [g for _, g in groups],
        auth,
        published=publish,
        content_version_bumped=content_version_bumped,
    )
