"""toeic-tools CLI. Run from tools/:  python -m toeic_tools.cli <command>"""

from __future__ import annotations

from pathlib import Path

import typer
from rich.console import Console
from rich.table import Table

from .ingest_audio import ingest, EXPECTED_PER_TEST
from .storage_io import upload_tree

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
    lis_pdf = REPO / "de-mau" / "LISTENING" / "LISTENING ETS 2026.pdf"
    rea_pdf = REPO / "de-mau" / "READING" / "READING ETS 2026.pdf"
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

if __name__ == "__main__":
    app()
