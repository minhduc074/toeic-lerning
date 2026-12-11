"""Build and maintain the cheap learner exam catalog in `meta/exams`."""

from __future__ import annotations

from datetime import datetime, timezone

from .gauth import FirebaseCliAuth
from .merge_import import bump_content_version, firestore_read, firestore_write
from .settings import test_id as source_test_id_for


def section_of_part(part: int) -> str | None:
    if 1 <= part <= 4:
        return "listening"
    if 5 <= part <= 7:
        return "reading"
    return None


def summarize_test_groups(groups: list[dict]) -> dict:
    """Return the `sections` summary for published groups of one test."""
    sections: dict[str, dict] = {}
    for g in groups:
        part = int(g.get("part") or 0)
        section = section_of_part(part)
        if section is None:
            continue
        cur = sections.setdefault(section, {"groupCount": 0, "questionCount": 0, "partCount": 0, "_parts": set(), "_qnos": set()})
        cur["groupCount"] += 1
        cur["_parts"].add(part)
        for q in g.get("questions", []):
            try:
                cur["_qnos"].add(int(q.get("no")))
            except (TypeError, ValueError):
                pass
    return {
        name: {
            "groupCount": s["groupCount"],
            "questionCount": len(s["_qnos"]),
            "partCount": len(s["_parts"]),
        }
        for name, s in sorted(sections.items())
        if s["groupCount"] > 0
    }


def source_test_id(g: dict) -> str | None:
    source = g.get("source") or {}
    if source.get("kind") != "test":
        return None
    test_id = str(source.get("testId") or "").strip()
    return test_id or None


def write_exam_catalog(tests: dict[str, dict], auth: FirebaseCliAuth) -> None:
    payload = {
        "tests": dict(sorted(tests.items())),
        "updatedAt": datetime.now(timezone.utc).isoformat(),
        "schemaVersion": 1,
    }
    firestore_write("meta/exams", payload, auth)


def update_exam_catalog_for_import(test: str, groups: list[dict], auth: FirebaseCliAuth,
                                   published: bool = True,
                                   content_version_bumped: bool = False) -> None:
    """Update one test entry using the complete group set produced by an import.

    This costs one metadata read + one metadata write per test import, instead
    of rescanning the bank. `groups` must be the full extracted group set for
    that test; partial repair tooling should run `sync-exams` instead.
    """
    cur = firestore_read("meta/exams", auth) or {}
    tests = dict(cur.get("tests") or {})
    test_id = source_test_id_for(test)
    sections = summarize_test_groups(groups) if published else {}
    desired = {"sections": sections} if sections else None
    if desired is None and test_id not in tests:
        return
    if desired is not None and tests.get(test_id) == desired:
        return
    if desired is not None:
        tests[test_id] = desired
    else:
        tests.pop(test_id, None)
    write_exam_catalog(tests, auth)
    if not content_version_bumped:
        bump_content_version(auth)


def rebuild_exam_catalog(all_groups: list[dict], auth: FirebaseCliAuth) -> dict[str, dict]:
    """Rebuild the complete catalog from already-decoded questionGroup fields."""
    by_test: dict[str, list[dict]] = {}
    for g in all_groups:
        if g.get("status") != "published":
            continue
        test_id = source_test_id(g)
        if test_id:
            by_test.setdefault(test_id, []).append(g)
    tests = {}
    for test_id, groups in sorted(by_test.items()):
        sections = summarize_test_groups(groups)
        if sections:
            tests[test_id] = {"sections": sections}
    write_exam_catalog(tests, auth)
    return tests
