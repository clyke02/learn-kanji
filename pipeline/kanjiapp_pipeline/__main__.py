"""CLI: python -X utf8 -m kanjiapp_pipeline {fetch|todo|build|fonts|app}"""
import argparse
import sys
from datetime import UTC, datetime
from pathlib import Path

from .app_assets import export_app_assets
from .build_db import build_content_db, load_pipeline_data, todo_entries
from .fonts import build_fonts, charset, kanji_charset
from .sources import fetch_all
from .translations import TranslationError, export_todo, load_translations

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "data" / "raw"
TR_ID = ROOT / "data" / "translations" / "id"
TR_TODO = ROOT / "data" / "translations" / "todo"
BUILD = ROOT / "build"


def _todo() -> int:
    d = load_pipeline_data(RAW)
    entries = todo_entries(d)
    known = {e["id"] for es in entries.values() for e in es} | {f"vocab:{v.id}" for v in d.vocab}
    done = load_translations(TR_ID, known) if TR_ID.exists() else {}
    for kind, es in entries.items():
        files = export_todo(kind, es, TR_TODO, done)
        print(f"{kind}: {len(files)} file todo")
    return 0


def _build() -> int:
    version = int(datetime.now(UTC).strftime("%Y%m%d%H%M%S"))
    result = build_content_db(BUILD / "content.db", RAW, TR_ID, version)
    (BUILD / "report.md").write_text(result.report_md, encoding="utf-8")
    print(f"content.db versi {version} -> {BUILD / 'content.db'}")
    if result.violations:
        # Ganti nama supaya perintah `app` tidak bisa menyalin hasil yang gagal pemeriksaan.
        failed = (BUILD / "content.db").replace(BUILD / "content.gagal.db")
        print(f"{len(result.violations)} pelanggaran (hasil disimpan sebagai {failed.name}):")
        for v in result.violations:
            print(f"  - {v}")
        return 1
    return 0


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(prog="kanjiapp_pipeline")
    p.add_argument("command", choices=["fetch", "todo", "build", "fonts", "app"])
    args = p.parse_args(argv)
    try:
        if args.command == "fetch":
            fetch_all(RAW)
            return 0
        if args.command == "app":
            for f in export_app_assets(BUILD, ROOT / "app"):
                print(f"{f.relative_to(ROOT)}: {f.stat().st_size:,} byte")
            return 0
        if args.command == "fonts":
            db = BUILD / "content.db"
            made = build_fonts(RAW / "fonts", BUILD / "fonts", charset(db), kanji_charset(db))
            for f in made:
                print(f"{f.name}: {f.stat().st_size:,} byte")
            return 0
        return _todo() if args.command == "todo" else _build()
    except TranslationError as e:
        print(f"Terjemahan rusak: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
