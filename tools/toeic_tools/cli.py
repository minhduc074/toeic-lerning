"""toeic-tools CLI. Run from tools/:  python -m toeic_tools.cli <command>"""

from __future__ import annotations

import re
from pathlib import Path

import typer
from rich.console import Console
from rich.table import Table

from .ingest_audio import ingest, EXPECTED_PER_TEST
from .storage_io import list_objects, patch_cache_control, upload_tree

app = typer.Typer(no_args_is_help=True)
console = Console()

REPO = Path(__file__).resolve().parents[2]
DEMAU_AUDIO = REPO / "de-mau" / "LISTENING" / "Audio"
BUILD = REPO / "data" / "de-mau-build"


@app.command("ingest-audio")
def ingest_audio_cmd(
    tests: str = typer.Option("", help="comma list, e.g. 't01,t02,t03'; empty = all"),
    audio_dir: Path = typer.Option(DEMAU_AUDIO),
    build_dir: Path = typer.Option(BUILD),
    bitrate: int = typer.Option(64),
    no_loudnorm: bool = typer.Option(False),
) -> None:
    """Re-encode de-mau clips (64k mono) and write per-test manifests."""
    test_list = [t.strip() for t in tests.split(",") if t.strip()] or None
    with console.status("re-encoding clips..."):
        manifests = ingest(audio_dir, build_dir, test_list, bitrate, not no_loudnorm)
    table = Table(title="ingest-audio")
    table.add_column("test")
    table.add_column("clips", justify="right")
    table.add_column("complete")
    table.add_column("manifest")
    import json
    for test, mpath in sorted(manifests.items()):
        m = json.loads(mpath.read_text(encoding="utf-8"))
        ok = m["clip_count"] == EXPECTED_PER_TEST
        table.add_row(test, str(m["clip_count"]),
                      "[green]yes[/]" if ok else "[red]NO[/]", str(mpath))
    console.print(table)


@app.command("upload-audio")
def upload_audio_cmd(
    tests: str = typer.Option("t01,t02,t03", help="comma list of tests to upload"),
    build_dir: Path = typer.Option(BUILD),
    force: bool = typer.Option(False),
) -> None:
    """Upload re-encoded clips for the given tests to Firebase Storage."""
    total_up = total_skip = total_bytes = 0
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        local = build_dir / "audio" / test
        if not local.exists():
            console.print(f"[red]missing {local} — run ingest-audio first[/]")
            raise typer.Exit(1)
        up, skip, nbytes = upload_tree(local, f"audio/{test}", force)
        total_up += up
        total_skip += skip
        total_bytes += nbytes
        console.print(f"{test}: uploaded {up}, skipped {skip} "
                      f"({nbytes / 1e6:.1f} MB)")
    console.print(f"[bold]total: {total_up} uploaded, {total_skip} skipped, "
                  f"{total_bytes / 1e6:.1f} MB transferred[/]")
    console.print("note: each upload is a class A operation "
                  "(free quota 5k/day on Blaze)")


@app.command("set-cache-control")
def set_cache_control_cmd(
    prefixes: str = typer.Option("audio/,images/", help="comma list of object prefixes"),
    apply: bool = typer.Option(False, "--apply", help="patch objects (default: dry run)"),
) -> None:
    """Set immutable Cache-Control on existing media objects that lack it."""
    for prefix in [p.strip() for p in prefixes.split(",") if p.strip()]:
        to_patch, patched = patch_cache_control(prefix, apply=apply)
        verb = "patched" if apply else "would patch"
        console.print(f"{prefix}: {verb} {patched if apply else to_patch} of {to_patch} objects")
    if not apply:
        console.print("dry run: re-run with --apply to write (each PATCH is one class A op)")


_P1_IMAGE_RE = re.compile(r"(?:^|/)q(\d{3})(?:-v(\d+))?\.(jpe?g|png|webp)$", re.IGNORECASE)


def _latest_p1_images(object_names: list[str]) -> dict[int, str]:
    best: dict[int, tuple[tuple[int, int, str], str]] = {}
    for name in object_names:
        m = _P1_IMAGE_RE.search(name)
        if not m:
            continue
        qno = int(m.group(1))
        if not 1 <= qno <= 6:
            continue
        version = int(m.group(2) or -1)
        ext_rank = 2 if m.group(3).lower() == "png" else 1
        score = (version, ext_rank, name)
        if qno not in best or score > best[qno][0]:
            best[qno] = (score, name)
    return {qno: name for qno, (_, name) in sorted(best.items())}


@app.command("sync-p1-images")
def sync_p1_images_cmd(
    tests: str = typer.Option("t01,t02,t03", help="comma list of tests to sync"),
    dry_run: bool = typer.Option(False, "--dry-run", help="print changes without writing Firestore"),
) -> None:
    """Point P1 questionGroups at the newest versioned images in Storage."""
    from .gauth import FirebaseCliAuth
    from .merge_import import bump_content_version, firestore_patch, firestore_read

    auth = FirebaseCliAuth()
    changed = False
    table = Table(title="sync-p1-images" + (" (dry run)" if dry_run else ""))
    for col in ["test", "question", "old", "new", "action"]:
        table.add_column(col)
    updated = unchanged = missing = 0
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        latest = _latest_p1_images(list(list_objects(auth, f"images/{test}/p1/")))
        for qno in range(1, 7):
            key = f"{test}-p1-q{qno:03d}"
            new = latest.get(qno)
            if not new:
                missing += 1
                table.add_row(test, f"q{qno:03d}", "", "", "[red]missing object[/]")
                continue
            cur = firestore_read(f"questionGroups/{key}", auth)
            if cur is None:
                missing += 1
                table.add_row(test, f"q{qno:03d}", "", new, "[red]missing doc[/]")
                continue
            old_paths = cur.get("imagePaths") or []
            old = ", ".join(p.rsplit("/", 1)[-1] for p in old_paths)
            if old_paths == [new]:
                unchanged += 1
                action = "unchanged"
            else:
                updated += 1
                action = "[yellow]would update[/]" if dry_run else "[green]updated[/]"
                if not dry_run:
                    firestore_patch(f"questionGroups/{key}", {"imagePaths": [new]}, auth)
                    changed = True
            table.add_row(test, f"q{qno:03d}", old, new.rsplit("/", 1)[-1], action)
    console.print(table)
    verb = "would update" if dry_run else "updated"
    console.print(f"[bold]{updated} {verb}, {unchanged} unchanged, {missing} missing[/]")
    if changed:
        bump_content_version(auth)


@app.command("extract-keys")
def extract_keys_cmd(
    out_dir: Path = typer.Option(REPO / "data" / "extract"),
) -> None:
    """Extract listening answer keys for all 10 tests (2-3 vision calls)."""
    from .extract_keys import extract_answer_keys
    keys = extract_answer_keys(REPO / "de-mau" / "LISTENING" / "TRANSCRIPT.pdf", out_dir)
    import json as j
    (out_dir / "answers_listening.json").write_text(
        j.dumps({str(k): v for k, v in sorted(keys.items())}, indent=1), encoding="utf-8")
    for t in sorted(keys):
        console.print(f"test {t}: {len(keys[t])} answers")


@app.command("extract-test")
def extract_test_cmd(
    test: str = typer.Argument(..., help="e.g. t01"),
    out_dir: Path = typer.Option(REPO / "data" / "extract"),
) -> None:
    """Extract one test: listening questions + P1 photos + reading."""
    import json as j
    from .extract_listen import probe_covers, extract_p1_photos, extract_questions_range
    from .extract_read import probe_read_covers, extract_reading_test
    n = int(test[1:])
    lis_pdf = REPO / "de-mau" / "LISTENING" / "LISTENING.pdf"
    rea_pdf = REPO / "de-mau" / "READING" / "READING.pdf"
    covers = probe_covers(lis_pdf, out_dir, max_test=min(n + 1, 10))
    nxt = covers.get(n + 1, 10**9)
    end = min(nxt, pymupdf_page_count(lis_pdf))
    console.print(f"[cyan]listening covers: test {n} at page {covers[n]}, end {end}")
    photos = extract_p1_photos(lis_pdf, n, covers[n], end, out_dir, REPO / "data" / "de-mau-build" / "images")
    console.print(f"p1 photos: {len(photos)}")
    qs = extract_questions_range(lis_pdf, n, covers[n], end, out_dir)
    console.print(f"listening questions extracted: {len(qs)}")
    (out_dir / f"listen_q_t{n:02d}.json").write_text(j.dumps(qs, ensure_ascii=False, indent=1), encoding="utf-8")
    rcovers = probe_read_covers(rea_pdf, out_dir, max_test=min(n + 1, 10))
    rend = rcovers.get(n + 1, 10**9)
    rd = extract_reading_test(rea_pdf, n, rcovers[n], min(rend, pymupdf_page_count(rea_pdf)), out_dir)
    console.print(f"reading: {len(rd['questions'])} questions, {len(rd['passages'])} passages")
    (out_dir / f"read_t{n:02d}.json").write_text(j.dumps(rd, ensure_ascii=False, indent=1), encoding="utf-8")


def pymupdf_page_count(p: Path) -> int:
    import pymupdf
    d = pymupdf.open(str(p))
    c = d.page_count
    d.close()
    return c



@app.command("import-test")
def import_test_cmd(
    test: str = typer.Argument(..., help="e.g. t01"),
    parts: str = typer.Option("1,2,3,4", help="listening parts to import"),
    publish: bool = typer.Option(True, help="import as published (else draft)"),
    out_dir: Path = typer.Option(REPO / "data" / "extract"),
) -> None:
    """Merge extraction outputs + answers into Firestore questionGroups."""
    import json as j
    from .merge_import import (
        build_groups,
        bump_content_version,
        validate_groups,
        firestore_write,
        preserve_p1_image_paths,
    )
    from .gauth import FirebaseCliAuth
    n = int(test[1:])
    answers = j.loads((out_dir / "answers_listening.json").read_text(encoding="utf-8")).get(str(n), {})
    if len(answers) != 100:
        console.print(f"[red]answers for test {n}: {len(answers)}/100 — extract keys first[/]")
        raise typer.Exit(1)
    lq_file = out_dir / f"listen_q_t{n:02d}.json"
    questions = j.loads(lq_file.read_text(encoding="utf-8")) if lq_file.exists() else []
    if not questions:
        console.print("[yellow]no extracted listening questions — importing P1/P2 skeletons only[/]")
    rd_file = out_dir / f"read_t{n:02d}.json"
    read_data = j.loads(rd_file.read_text(encoding="utf-8")) if rd_file.exists() else None
    ra_file = out_dir / "answers_reading.json"
    read_answers = j.loads(ra_file.read_text(encoding="utf-8")).get(str(n), {}) if ra_file.exists() else {}

    groups = build_groups(test, answers, questions, [], read_data, read_answers)
    wanted = {int(p) for p in parts.split(",") if p.strip()}
    groups = [(k, g) for k, g in groups if g["part"] in wanted]
    # validate per group: skip invalid ones instead of aborting everything
    good, bad = [], []
    for key, g in groups:
        probs = validate_groups([(key, g)])
        if probs:
            bad.append((key, probs))
        else:
            good.append((key, g))
    if bad:
        console.print(f"[yellow]skipping {len(bad)} invalid groups:[/]")
        for key, probs in bad[:8]:
            console.print(f"  {key}: {probs[0]}")
    auth = FirebaseCliAuth()
    ok = 0
    for key, g in good:
        if publish:
            g["status"] = "published"
        preserve_p1_image_paths(f"questionGroups/{key}", g, auth)
        firestore_write(f"questionGroups/{key}", g, auth)
        ok += 1
    if ok:
        bump_content_version(auth)
    console.print(f"[green]imported {ok}/{len(groups)} groups for {test} parts {sorted(wanted)}[/]")


@app.command("import-test2")
def import_test2_cmd(
    test: str = typer.Argument(..., help="e.g. t01"),
    publish: bool = typer.Option(True),
    prune: bool = typer.Option(False, help="delete remote groups of this test not in the new import set"),
    dry_run: bool = typer.Option(False),
) -> None:
    """Import using the v2 indra-OCR extraction (data/extract2) incl. transcripts."""
    import json as j
    import urllib.request
    from .merge_import import (
        build_groups,
        bump_content_version,
        validate_groups,
        firestore_write_preserving,
        fs_base,
        preserve_p1_image_paths,
    )
    from .gauth import FirebaseCliAuth
    n = int(test[1:])
    ex2 = REPO / "data" / "extract2"
    answers = j.loads((REPO / "data" / "extract" / "answers_listening.json").read_text(encoding="utf-8")).get(str(n), {})
    read_answers = j.loads((REPO / "data" / "extract" / "answers_reading.json").read_text(encoding="utf-8")).get(str(n), {})
    questions = j.loads((ex2 / f"listen_q_t{n:02d}.json").read_text(encoding="utf-8"))
    read_data = j.loads((ex2 / f"read_t{n:02d}.json").read_text(encoding="utf-8"))
    transcripts = j.loads((ex2 / f"transcript_t{n:02d}.json").read_text(encoding="utf-8"))

    groups = build_groups(test, answers, questions, [], read_data, read_answers, transcripts)
    good, bad = [], []
    for key, g in groups:
        probs = validate_groups([(key, g)])
        (bad if probs else good).append((key, probs if probs else g))
    if bad:
        console.print(f"[yellow]{len(bad)} invalid groups (skipped):[/]")
        for key, probs in bad[:10]:
            console.print(f"  {key}: {probs[0][:90]}")
    # coverage report
    parts = {}
    for key, g in good:
        parts.setdefault(g["part"], 0)
        parts[g["part"]] += 1
    ntr = sum(1 for _, g in good if g.get("transcript"))
    console.print(f"groups per part: {dict(sorted(parts.items()))} | with transcript: {ntr}")
    if dry_run:
        console.print("[cyan]dry run — nothing written[/]")
        return
    auth = FirebaseCliAuth()
    from .import_meta import (partition_import_changes, sync_partindex_for_import,
                              update_exam_meta, write_import_hashes)
    for _, g in good:
        if publish:
            g["status"] = "published"
        else:
            g["status"] = "draft"
    changed, unchanged, hashes, hash_meta_changed = partition_import_changes(test, good, auth)
    ok = 0
    version_bumped = bool(changed)
    for key, g in changed:
        preserve_p1_image_paths(f"questionGroups/{key}", g, auth)
        firestore_write_preserving(f"questionGroups/{key}", g, auth)
        ok += 1
    if hash_meta_changed:
        write_import_hashes(test, hashes, auth)
    console.print(f"[green]{test}: wrote {ok} changed groups, skipped {len(unchanged)} unchanged[/]")
    stale: list[str] = []
    if prune:
        new_keys = {k for k, _ in good}
        docs = []
        token = None
        while True:
            url = f"{fs_base()}/questionGroups?pageSize=300" + (f"&pageToken={token}" if token else "")
            req = urllib.request.Request(url, headers={"Authorization": f"Bearer {auth.access_token()}"})
            r = j.loads(urllib.request.urlopen(req).read())
            docs += r.get("documents", [])
            token = r.get("nextPageToken")
            if not token:
                break
        stale = [d["name"].split("/")[-1] for d in docs
                 if d["name"].split("/")[-1].startswith(f"{test}-p")
                 and d["name"].split("/")[-1] not in new_keys]
        if stale and not version_bumped:
            version_bumped = True
        for key in stale:
            req = urllib.request.Request(f"{fs_base()}/questionGroups/{key}", method="DELETE",
                                         headers={"Authorization": f"Bearer {auth.access_token()}"})
            urllib.request.urlopen(req).read()
        console.print(f"[red]pruned {len(stale)} stale groups: {stale[:8]}[/]")
    index_reads, index_writes = sync_partindex_for_import(
        good,
        auth,
        publish=publish,
        remove_ids=set(stale),
        content_version_bumped=version_bumped,
    )
    update_exam_meta(
        good,
        test,
        auth,
        publish=publish,
        content_version_bumped=version_bumped,
    )
    if version_bumped:
        bump_content_version(auth)
    console.print(f"metadata: partIndex {index_reads} reads/{index_writes} writes; exams catalog checked")


@app.command("explain-write")
def explain_write_cmd(
    tests: str = typer.Option("t01,t02,t03"),
    dry_run: bool = typer.Option(False),
) -> None:
    """Merge data/explain/<test>/<groupId>.json into Firestore (as draft)."""
    from .explain_write import apply_explain
    from .gauth import FirebaseCliAuth
    from .merge_import import bump_content_version, firestore_patch, firestore_read
    import hashlib
    import json as j
    from concurrent.futures import ThreadPoolExecutor

    def output_hash(data: dict) -> str:
        blob = j.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
        return hashlib.sha256(blob.encode("utf-8")).hexdigest()[:24]

    auth = FirebaseCliAuth()
    hash_meta = {}
    jobs = []
    skipped_by_hash = 0
    for test in [t.strip() for t in tests.split(",") if t.strip()]:
        d = REPO / "data" / "explain" / test
        if not d.exists():
            console.print(f"[yellow]{test}: no explain dir[/]")
            continue
        meta = firestore_read(f"meta/explain_{test}", auth) or {}
        old_hashes = dict(meta.get("hashes") or {})
        hash_meta[test] = {"old": old_hashes, "new": {}, "dirty": False}
        for fp in sorted(d.glob("*.json")):
            data = j.loads(fp.read_text(encoding="utf-8"))
            h = output_hash(data)
            key = fp.stem
            hash_meta[test]["new"][key] = h
            if old_hashes.get(key) == h:
                skipped_by_hash += 1
                continue
            jobs.append((test, key, data, h))

    def one(job):
        test, key, data, h = job
        try:
            return test, key, h, *apply_explain(key, data, auth, dry_run=dry_run)
        except Exception as e:  # noqa: BLE001 - report and continue batch
            return test, key, h, False, f"error: {e}"

    ok = unchanged = failed = 0
    with ThreadPoolExecutor(max_workers=8) as ex:
        for test, key, h, good, msg in ex.map(one, jobs):
            if good and msg == "unchanged":
                unchanged += 1
            elif good:
                ok += 1
            else:
                failed += 1
                console.print(f"[red]{key}: {msg}[/]")
            if good and not dry_run:
                hash_meta[test]["dirty"] = True
    if ok and not dry_run:
        bump_content_version(auth)
    written_meta = 0
    # If any group failed, leave the whole hash snapshot untouched so the next
    # run retries conservatively instead of marking failed output as synced.
    if not dry_run and failed == 0:
        for test, state in hash_meta.items():
            if state["old"] != state["new"]:
                firestore_patch(f"meta/explain_{test}", {"hashes": state["new"], "schemaVersion": 1}, auth)
                written_meta += 1
    console.print(f"[green]written {ok}, unchanged {unchanged}, hash-skipped {skipped_by_hash}, "
                  f"failed {failed} / {len(jobs) + skipped_by_hash}; meta writes {written_meta}[/]")


@app.command("sync-partindex")
def sync_partindex_cmd() -> None:
    """Rebuild meta/partIndex_1..7 from all published questionGroups."""
    import json as j
    import urllib.request
    from .merge_import import bump_content_version, firestore_read, fs_base, fs_value
    from .gauth import FirebaseCliAuth
    auth = FirebaseCliAuth()
    docs = []
    token = None
    while True:
        url = f"{fs_base()}/questionGroups?pageSize=300" + (f"&pageToken={token}" if token else "")
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {auth.access_token()}"})
        r = j.loads(urllib.request.urlopen(req).read())
        docs += r.get("documents", [])
        token = r.get("nextPageToken")
        if not token:
            break
    parts: dict[int, list[str]] = {p: [] for p in range(1, 8)}
    by_test: dict[int, dict[str, list[str]]] = {p: {} for p in range(1, 8)}
    for d in docs:
        f = d.get("fields", {})
        if f.get("status", {}).get("stringValue") != "published":
            continue
        part = int(f.get("part", {}).get("integerValue", 0))
        if part not in parts:
            continue
        gid = d["name"].split("/")[-1]
        parts[part].append(gid)
        source = f.get("source", {}).get("mapValue", {}).get("fields", {})
        if source.get("kind", {}).get("stringValue") == "test":
            test_id = str(source.get("testId", {}).get("stringValue") or "").strip()
            if test_id:
                by_test[part].setdefault(test_id, []).append(gid)
    content_changed = False
    for part, ids in sorted(parts.items()):
        ids.sort()
        test_map = {t: sorted(v) for t, v in sorted(by_test[part].items())}
        existing = firestore_read(f"meta/partIndex_{part}", auth) or {}
        old_ids = list(existing.get("groupIds") or [])
        old_by_test = existing.get("byTest") or {}
        if old_ids == ids and old_by_test == test_map:
            console.print(f"partIndex_{part}: unchanged ({len(ids)} groups, {len(test_map)} tests)")
            continue
        if old_ids != ids:
            content_changed = True
        body = j.dumps({"fields": {
            "groupIds": fs_value(ids),
            "byTest": fs_value(test_map),
            "count": fs_value(len(ids)),
        }}).encode()
        req = urllib.request.Request(f"{fs_base()}/meta/partIndex_{part}", data=body, method="PATCH",
                                     headers={"Authorization": f"Bearer {auth.access_token()}",
                                              "Content-Type": "application/json"})
        urllib.request.urlopen(req).read()
        console.print(f"partIndex_{part}: {len(ids)} groups, {len(test_map)} tests")
    if content_changed:
        bump_content_version(auth)


@app.command("neutralize-test-ids")
def neutralize_test_ids_cmd(
    dry_run: bool = typer.Option(True, help="scan and report without writing"),
    yes: bool = typer.Option(False, "--yes", help="confirm production Firestore rewrite"),
) -> None:
    """Rewrite source test ids/collection labels to opaque neutral ids.

    This maintenance command only touches provenance metadata (`source`,
    `collection`, content hashes and `meta/exams`); question content, media
    paths, statuses and explanations are left unchanged.
    """
    from .gauth import FirebaseCliAuth
    from .merge_import import bump_content_version
    from .neutralize import apply_neutralization, collect_neutralization_plan

    auth = FirebaseCliAuth()
    changes, all_groups = collect_neutralization_plan(auth)
    by_id = {}
    for c in changes:
        by_id.setdefault((c.before_test_id, c.after_test_id), 0)
        by_id[(c.before_test_id, c.after_test_id)] += 1
    console.print(f"groups scanned: {len(all_groups)}; needing neutralization: {len(changes)}")
    for (before, after), count in sorted(by_id.items()):
        console.print(f"  {before or '<empty>'} -> {after or '<empty>'}: {count}")
    if dry_run or not yes:
        console.print("[cyan]dry run — pass --no-dry-run --yes to write[/]")
        return
    result = apply_neutralization(changes, all_groups, auth)
    if result["groupWrites"]:
        bump_content_version(auth)
    console.print(
        f"[green]neutralized {result['groupWrites']} groups; "
        f"import meta writes {result['importMetaWrites']}; "
        f"exam catalog tests {result['examCount']}[/]"
    )


@app.command("sync-exams")
def sync_exams_cmd() -> None:
    """Rebuild meta/exams from all published test-sourced questionGroups.

    This is a rare repair/maintenance scan. Normal `import-test2` updates the
    same metadata incrementally without scanning the collection.
    """
    import json as j
    import urllib.request
    from .exam_meta import rebuild_exam_catalog
    from .explain_write import fs_decode
    from .merge_import import bump_content_version, fs_base
    from .gauth import FirebaseCliAuth
    auth = FirebaseCliAuth()
    docs = []
    token = None
    while True:
        url = f"{fs_base()}/questionGroups?pageSize=300" + (f"&pageToken={token}" if token else "")
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {auth.access_token()}"})
        r = j.loads(urllib.request.urlopen(req).read())
        docs += r.get("documents", [])
        token = r.get("nextPageToken")
        if not token:
            break
    groups = [
        {k: fs_decode(v) for k, v in d.get("fields", {}).items()}
        for d in docs
    ]
    tests = rebuild_exam_catalog(groups, auth)
    bump_content_version(auth)
    console.print(f"meta/exams: {len(tests)} tests")
    for test_id, entry in tests.items():
        bits = []
        for section, s in entry.get("sections", {}).items():
            bits.append(f"{section}: {s['questionCount']}q/{s['groupCount']}g")
        console.print(f"  {test_id}: {', '.join(bits)}")


@app.command("transcript-parse")
def transcript_parse_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't04,t05'"),
    force: bool = typer.Option(False, help="reparse even if output exists"),
) -> None:
    """Parse TRANSCRIPT.pdf indra lines -> extract2/transcript_tXX.json.

    Test sections start with a dense page holding the test's answer grid plus
    a 'TEST n' marker; detection is cached to data/extract/transcript_covers.json.
    """
    import json as j
    from .parse_transcript import MANUAL_TRANSCRIPT_PATCHES, linearize, parse_transcript_test
    lines_dir = REPO / "data" / "indralines" / "transcript"
    out_dir = REPO / "data" / "extract2"
    covers_cache = REPO / "data" / "extract" / "transcript_covers.json"

    if covers_cache.exists() and not force:
        starts = {int(k): v for k, v in j.loads(covers_cache.read_text()).items()}
    else:
        testmark = re.compile(r"TEST\s*(\d{1,2})\b")
        gridline = re.compile(r"^\d{1,3}\s*\([A-D]\)")
        starts = {}
        for fp in sorted(lines_dir.glob("p*.json")):
            pg = int(fp.stem[1:])
            if pg < 4:
                continue  # front-matter answer-key summary pages
            d = j.loads(fp.read_text(encoding="utf-8"))
            txts = [ln["text"].strip() for ln in d["lines"] if ln["text"].strip()]
            head = " ".join(txts[:12])
            m = testmark.search(head)
            ngrid = sum(1 for t in txts if gridline.match(t))
            if m and ngrid >= 15:
                n = int(m.group(1))
                if 1 <= n <= 10 and n not in starts:
                    starts[n] = pg
        missing = [n for n in range(1, 11) if n not in starts]
        if missing:
            console.print(f"[red]transcript cover detection incomplete, missing tests: {missing}[/]")
            raise typer.Exit(1)
        covers_cache.write_text(j.dumps(starts), encoding="utf-8")
    console.print(f"transcript starts: {starts}")

    total_pages = len(list(lines_dir.glob("p*.json")))
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        n = int(test[1:])
        out_file = out_dir / f"transcript_t{n:02d}.json"
        if out_file.exists() and not force:
            console.print(f"{test}: already parsed (use --force to redo)")
            continue
        start = starts[n]
        end = starts.get(n + 1, total_pages)
        lines = linearize(lines_dir, start, end)
        r = parse_transcript_test(lines)
        for (tn, qstart), fixed in MANUAL_TRANSCRIPT_PATCHES.items():
            if tn == n and qstart in r["groups"]:
                r["groups"][qstart]["transcript"] = fixed
                r["groups"][qstart]["manualPatch"] = True
        groups = {str(k): v for k, v in sorted(r["groups"].items())}
        out_file.write_text(j.dumps(groups, ensure_ascii=False, indent=1), encoding="utf-8")
        have = sorted(int(k) for k in groups)
        p12 = [x for x in have if x <= 31]
        p34 = [x for x in have if x >= 32]
        console.print(f"{test}: pages {start}-{end - 1}, {len(groups)} groups "
                      f"(p1/p2: {len(p12)}, p3/p4 starts: {len(p34)}), "
                      f"{len(r['problems'])} problems")
        miss12 = [x for x in range(1, 32) if x not in have]
        if miss12:
            console.print(f"  [yellow]missing p1/p2: {miss12}[/]")
        for p in r["problems"][:8]:
            console.print(f"  PROB {p[:110]}")


@app.command("extract2-run")
def extract2_run_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't04,t05'"),
) -> None:
    """Deterministic v2 parse of listening+reading questions from indra lines."""
    from .extract_listen2 import main as listen_main
    from .extract_read2 import main as read_main
    nums = [int(t.strip()[1:]) for t in tests.split(",") if t.strip()]
    console.print("[cyan]listening parse[/]")
    listen_main(nums)
    console.print("[cyan]reading parse[/]")
    read_main(nums)


@app.command("p1-photos")
def p1_photos_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't04,t05'"),
) -> None:
    """Crop P1 photos (vision bbox) without the v1 question extraction."""
    from .extract_listen import probe_covers, extract_p1_photos
    lis_pdf = REPO / "de-mau" / "LISTENING" / "LISTENING.pdf"
    out_dir = REPO / "data" / "extract"
    crop_dir = REPO / "data" / "de-mau-build" / "images"
    covers = probe_covers(lis_pdf, out_dir, max_test=10)
    npages = pymupdf_page_count(lis_pdf)
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        n = int(test[1:])
        end = min(covers.get(n + 1, 10**9), npages)
        photos = extract_p1_photos(lis_pdf, n, covers[n], end, out_dir, crop_dir)
        have = sorted(p["no"] for p in photos)
        missing = [x for x in range(1, 7) if x not in have]
        msg = f"{test}: {len(photos)} photos"
        if missing:
            msg += f" [red]missing q{missing}[/]"
        console.print(msg)


@app.command("explain-in")
def explain_in_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't04,t05'"),
) -> None:
    """Export Firestore questionGroups -> data/explain_in/<test>/<groupId>.json.

    Input files for explain generation: transcript, passages, questions with
    options as a letter-keyed dict plus the correct answer.
    """
    import json as j
    from .merge_import import firestore_read
    from .gauth import FirebaseCliAuth
    auth = FirebaseCliAuth()
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        out_dir = REPO / "data" / "explain_in" / test
        out_dir.mkdir(parents=True, exist_ok=True)
        written = skipped = 0
        for part in range(1, 8):
            # ids sortable: q001..q130 etc — enumerate by reading partIndex when available
            idx = firestore_read(f"meta/partIndex_{part}", auth) or {}
            ids = [i for i in (idx.get("groupIds") or []) if i.startswith(f"{test}-p{part}-")]
            for gid in ids:
                fp = out_dir / f"{gid}.json"
                if fp.exists():
                    skipped += 1
                    continue
                doc = firestore_read(f"questionGroups/{gid}", auth)
                if doc is None:
                    console.print(f"[red]{gid}: missing in Firestore[/]")
                    continue
                payload = {
                    "groupId": gid,
                    "part": doc.get("part"),
                    "transcript": doc.get("transcript", ""),
                    "passages": doc.get("passages") or [],
                    "questions": [
                        {"no": q["no"], "prompt": q.get("prompt", ""),
                         "options": {o["key"]: o.get("text", "") for o in q.get("options", [])},
                         "answer": q.get("answer", "")}
                        for q in doc.get("questions", [])
                    ],
                }
                fp.write_text(j.dumps(payload, ensure_ascii=False, indent=1), encoding="utf-8")
                written += 1
        console.print(f"{test}: written {written}, skipped {skipped}")


@app.command("explain-check")
def explain_check_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't04,t05'"),
) -> None:
    """Offline audit of the explain pipeline before writing to Firestore.

    Compares data/explain_in/<test> (inputs) with data/explain/<test> (outputs):
    reports inputs without output, outputs failing validate_explain, and stray
    outputs with no input.  No Firestore reads — safe to run any time.
    """
    import json as j
    from .explain_write import validate_explain
    failed = False
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        in_dir = REPO / "data" / "explain_in" / test
        out_dir = REPO / "data" / "explain" / test
        inputs = {fp.stem: fp for fp in in_dir.glob("*.json")} if in_dir.exists() else {}
        outputs = {fp.stem: fp for fp in out_dir.glob("*.json")} if out_dir.exists() else {}
        missing = sorted(set(inputs) - set(outputs))
        stray = sorted(set(outputs) - set(inputs))
        invalid: list[tuple[str, list[str]]] = []
        for gid in sorted(set(inputs) & set(outputs)):
            try:
                data = j.loads(outputs[gid].read_text(encoding="utf-8"))
                src = j.loads(inputs[gid].read_text(encoding="utf-8"))
            except (ValueError, OSError) as e:
                invalid.append((gid, [f"unreadable json: {e}"]))
                continue
            expect_nos = [int(q["no"]) for q in src.get("questions", [])]
            part = int(src.get("part") or 0)
            # mirror apply_explain: explanations required for part >= 3 only;
            # transcriptVi required for every listening part 1-4
            probs = validate_explain(data, expect_nos if part >= 3 else [])
            if part <= 4 and not str(data.get("transcriptVi", "")).strip():
                probs.append("listening group missing transcriptVi")
            if probs:
                invalid.append((gid, probs))
        ok = len(set(inputs) & set(outputs)) - len(invalid)
        console.print(f"{test}: {ok} ok / {len(inputs)} inputs; "
                      f"missing outputs {len(missing)}, invalid {len(invalid)}, stray {len(stray)}")
        for gid in missing[:5]:
            console.print(f"  MISSING {gid}")
        for gid, probs in invalid[:5]:
            console.print(f"  INVALID {gid}: {'; '.join(probs[:3])[:110]}")
        for gid in stray[:3]:
            console.print(f"  STRAY {gid}")
        failed = failed or bool(missing or invalid)
    if failed:
        raise typer.Exit(1)


@app.command("extract-visuals")
def extract_visuals_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't01,t02,t03'"),
    force: bool = typer.Option(False, "--force", help="re-run vision bbox detection"),
    skip_listening: bool = typer.Option(False, "--skip-listening"),
    skip_reading: bool = typer.Option(False, "--skip-reading"),
) -> None:
    """Crop P3/P4 graphics + visual P7 passages and write graphics manifests."""
    import json as j
    from .extract_visuals import EXTRACT2, extract_visuals, write_manifest
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        n = int(test[1:])
        entries = extract_visuals(n, force=force,
                                  listening=not skip_listening,
                                  reading=not skip_reading)
        # Partial regeneration preserves the other visual kind from the existing
        # manifest; a full run is an exact rewrite so stale generated paths vanish.
        fp_old = EXTRACT2 / f"graphics_{test}.json"
        if fp_old.exists() and (skip_listening or skip_reading):
            old = j.loads(fp_old.read_text(encoding="utf-8"))
            for gid, paths in old.items():
                is_listening = "-p3-" in gid or "-p4-" in gid
                if (skip_listening and is_listening) or (skip_reading and not is_listening):
                    entries.setdefault(gid, [])
                    entries[gid] = list(dict.fromkeys([*entries[gid], *paths]))
        fp = write_manifest(n, entries)
        npaths = sum(len(v) for v in entries.values())
        console.print(f"{test}: {len(entries)} groups, {npaths} visual assets -> {fp}")


@app.command("audit-visual")
def audit_visual_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't01,t02,t03'"),
    remote: bool = typer.Option(False, "--remote", help="also check Firestore/Storage state"),
) -> None:
    """Audit expected visual assets against local manifests, Firestore and Storage."""
    import json as j
    from .extract_visuals import EXTRACT2, IMAGE_BUILD, graphic_candidates
    from .merge_import import group_key_listening

    auth = None
    storage_objects = None
    if remote:
        from .gauth import FirebaseCliAuth
        from .merge_import import firestore_read
        from .storage_io import list_objects
        auth = FirebaseCliAuth()

    table = Table(title="audit-visual" + (" (remote)" if remote else " (local)"))
    for col in ["test", "kind", "group", "expected", "manifest", "local", "remote"]:
        table.add_column(col)
    missing_manifest = missing_local = missing_remote = 0
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        n = int(test[1:])
        manifest_fp = EXTRACT2 / f"graphics_{test}.json"
        manifest = j.loads(manifest_fp.read_text(encoding="utf-8")) if manifest_fp.exists() else {}
        expected: dict[str, str] = {}
        for c in graphic_candidates(n):
            qs, qe = group_key_listening(c.qno)
            part = 3 if c.qno <= 70 else 4
            expected[f"{test}-p{part}-q{qs:03d}-{qe:03d}"] = f"P{part} graphic q{c.qno}"
        rd_fp = EXTRACT2 / f"read_t{n:02d}.json"
        if rd_fp.exists():
            from .extract_visuals import VISUAL_P7_TYPES
            rd = j.loads(rd_fp.read_text(encoding="utf-8"))
            for pa in rd.get("passages", []):
                m = re.match(r"(\d+)-(\d+)$", str(pa.get("ref") or ""))
                if not m:
                    continue
                qs, qe = int(m.group(1)), int(m.group(2))
                if 147 <= qs <= 175 and str(pa.get("type", "other")).lower() in VISUAL_P7_TYPES:
                    expected[f"{test}-p7-q{qs:03d}-{qe:03d}"] = f"P7 {pa.get('type', 'passage')} {qs}-{qe}"
        if remote:
            storage_objects = list_objects(auth, f"images/{test}/")
        for gid in sorted(expected):
            paths = manifest.get(gid, [])
            local_ok = bool(paths) and all((IMAGE_BUILD / p.replace("images/", "", 1)).exists() for p in paths)
            remote_text = "-"
            if remote:
                cur = firestore_read(f"questionGroups/{gid}", auth)
                remote_paths = (cur or {}).get("imagePaths") or []
                storage_ok = bool(remote_paths) and all(p in storage_objects for p in remote_paths)
                remote_text = "[green]ok[/]" if storage_ok else "[red]missing[/]"
                if not storage_ok:
                    missing_remote += 1
            if not paths:
                missing_manifest += 1
            if paths and not local_ok:
                missing_local += 1
            table.add_row(
                test, expected[gid], gid, "yes",
                "[green]yes[/]" if paths else "[red]missing[/]",
                "[green]ok[/]" if local_ok else ("[red]missing[/]" if paths else "-"),
                remote_text,
            )
    console.print(table)
    console.print(f"manifest gaps: {missing_manifest}, "
                  f"local crop gaps: {missing_local}, remote gaps: {missing_remote}")


@app.command("sync-graphics")
def sync_graphics_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't04,t05'"),
    dry_run: bool = typer.Option(False, "--dry-run"),
) -> None:
    """Upload cropped graphics and patch imagePaths into questionGroups.

    Reads data/extract2/graphics_tNN.json manifests mapping groupId ->
    [storage-relative image paths]. Local files must exist under
    data/de-mau-build/. Existing curated paths in Firestore are merged
    (new paths appended), never silently dropped.
    """
    import json as j
    from .gauth import FirebaseCliAuth
    from .merge_import import bump_content_version, firestore_read, firestore_patch
    from .storage_io import content_type_for, list_objects, upload_file
    auth = FirebaseCliAuth()
    changed = False
    for test in [t.strip().lower() for t in tests.split(",") if t.strip()]:
        mpath = REPO / "data" / "extract2" / f"graphics_{test}.json"
        if not mpath.exists():
            console.print(f"[yellow]{test}: no graphics manifest[/]")
            continue
        manifest = j.loads(mpath.read_text(encoding="utf-8"))
        # Upload only objects referenced by the manifest. Versioned object names
        # are immutable: if a different-size object already exists, warn instead
        # of overwriting it; improved crops must use a new -vN filename.
        image_root = REPO / "data" / "de-mau-build" / "images"
        existing = list_objects(auth, f"images/{test}/")
        uploaded = skipped = conflicts = missing_files = 0
        for path in sorted({p for paths in manifest.values() for p in paths}):
            local = image_root / path.replace("images/", "", 1)
            if not local.exists():
                console.print(f"[red]{path}: local crop missing[/]")
                missing_files += 1
                continue
            size = local.stat().st_size
            if path in existing:
                if existing[path] == size:
                    skipped += 1
                else:
                    console.print(f"[red]{path}: remote exists with different size; not overwriting immutable object[/]")
                    conflicts += 1
                continue
            if not dry_run:
                upload_file(auth, local, path, content_type_for(local))
            uploaded += 1
        console.print(f"{test}: {uploaded} images {'would upload' if dry_run else 'uploaded'}, "
                      f"{skipped} already present, {conflicts} immutable conflicts, "
                      f"{missing_files} missing local files")
        patched = merged_missing = 0
        for gid, paths in manifest.items():
            cur = firestore_read(f"questionGroups/{gid}", auth)
            if cur is None:
                console.print(f"[red]{gid}: missing in Firestore[/]")
                merged_missing += 1
                continue
            old = list(cur.get("imagePaths") or [])
            new = list(dict.fromkeys([*old, *paths]))  # merge, dedupe, keep order
            if new == old:
                continue
            console.print(f"  {gid}: {len(old)} -> {len(new)} images")
            if not dry_run:
                firestore_patch(f"questionGroups/{gid}", {"imagePaths": new}, auth)
                changed = True
            patched += 1
        console.print(f"{test}: {patched} groups patched, {merged_missing} missing docs")
    if changed:
        bump_content_version(auth)


@app.command("approve-explain")
def approve_explain_cmd(
    tests: str = typer.Option(..., help="comma list, e.g. 't04,t05'"),
    dry_run: bool = typer.Option(False, "--dry-run"),
) -> None:
    """Flip explanationStatus draft -> reviewed for groups of the given tests.

    Equivalent to the admin dashboard bulk-approve button, but scriptable.
    Only touches groups currently in draft (admin-edited/reviewed untouched).
    """
    import json as j
    import urllib.request
    from .merge_import import bump_content_version, fs_base, firestore_patch
    from .gauth import FirebaseCliAuth
    auth = FirebaseCliAuth()
    wanted = {t.strip().lower() for t in tests.split(",") if t.strip()}
    docs = []
    token = None
    while True:
        url = f"{fs_base()}/questionGroups?pageSize=300" + (f"&pageToken={token}" if token else "")
        req = urllib.request.Request(url, headers={"Authorization": f"Bearer {auth.access_token()}"})
        r = j.loads(urllib.request.urlopen(req).read())
        docs += r.get("documents", [])
        token = r.get("nextPageToken")
        if not token:
            break
    flipped = skipped = 0
    for d in docs:
        f = d.get("fields", {})
        gid = d["name"].split("/")[-1]
        test = gid.split("-")[0]
        if test not in wanted:
            continue
        if f.get("explanationStatus", {}).get("stringValue") != "draft":
            skipped += 1
            continue
        if not dry_run:
            firestore_patch(f"questionGroups/{gid}", {"explanationStatus": "reviewed"}, auth)
        flipped += 1
    verb = "would flip" if dry_run else "flipped to reviewed"
    console.print(f"[green]{flipped} {verb}, {skipped} not draft[/]")
    if flipped and not dry_run:
        bump_content_version(auth)


@app.command("recut")
def recut_cmd(
    dry_run: bool = typer.Option(False, "--dry-run"),
) -> None:
    """Process groups flagged cần cắt lại in admin: cut [start,end] from the
    original de-mau clip, encode+peaks, upload versioned object, update audioPath."""
    from .gauth import FirebaseCliAuth
    from .recut import process_recuts
    auth = FirebaseCliAuth()
    done, problems = process_recuts(auth, dry_run=dry_run)
    console.print(f"recut done {done}, problems {len(problems)}")
    for p in problems[:10]:
        console.print(f"  [red]{p}[/]")
    if problems:
        raise typer.Exit(1)


@app.command("set-latest-android")
def set_latest_android_cmd(
    version: str = typer.Option(..., help="latest released APK version, e.g. 1.8.0+18"),
) -> None:
    """Publish the Android version used by the learner app's update prompt."""
    from .gauth import FirebaseCliAuth
    from .merge_import import firestore_patch, firestore_read
    auth = FirebaseCliAuth()
    firestore_patch("meta/appConfig", {"latestAndroidVersion": version}, auth)
    current = firestore_read("meta/appConfig", auth) or {}
    console.print(
        f"[green]latestAndroidVersion={current.get('latestAndroidVersion')}[/]"
    )


@app.command("gen-guide-config")
def gen_guide_config_cmd(
    web_app_url: str = typer.Option("", help="override the learner web app URL (default: https://<project>.web.app)"),
) -> None:
    """Generate download-guide/public/guide-config.js (gitignored) for the guide site.

    The guide page is static and committed, but the learner web app URL must
    stay out of the repo — it is injected at deploy time into this file.
    """
    from .settings import project as default_project
    url = web_app_url or f"https://{default_project()}.web.app"
    out = REPO / "download-guide" / "public" / "guide-config.js"
    lines = [
        "// GENERATED by gen-guide-config — gitignored, do not commit.",
        "// Regenerate before deploying the guide site.",
        f'window.GUIDE_CONFIG = {{ webAppUrl: "{url}" }};',
    ]
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    console.print(f"[green]wrote {out}[/]  webAppUrl={url}")


@app.command("set-admin")
def set_admin_cmd(
    email: str = typer.Option(..., help="Firebase Auth user email"),
    project: str = typer.Option("", help="Firebase project id (default: config.local.json / TOEIC_PROJECT)"),
    revoke: bool = typer.Option(False, help="remove instead of granting admin"),
) -> None:
    """Grant/revoke the `admin` custom claim used by admin web and rules."""
    from .set_admin import set_admin
    from .settings import project as default_project
    uid, claims = set_admin(email, project or default_project(), revoke)
    action = "revoked" if revoke else "granted"
    console.print(f"[green]{action} admin for {email} (uid {uid})[/]")
    console.print(f"custom claims: {claims}")
    console.print("the user must refresh their ID token / sign in again")

if __name__ == "__main__":
    app()
