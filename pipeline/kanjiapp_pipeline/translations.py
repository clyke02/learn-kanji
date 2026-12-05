"""Alur terjemahan: ekspor entri todo dan muat hasil terjemahan Indonesia."""
import json
from dataclasses import dataclass
from pathlib import Path

BATCH_SIZE = 200
EM_DASH = "—"


@dataclass(frozen=True)
class Translation:
    meaning_id: str
    perlu_cek: bool


class TranslationError(Exception):
    pass


def export_todo(kind: str, entries: list[dict], todo_dir: Path, done: dict[str, Translation]) -> list[Path]:
    todo_dir.mkdir(parents=True, exist_ok=True)
    for old in todo_dir.glob(f"{kind}_*.json"):
        old.unlink()
    written: list[Path] = []
    for n, start in enumerate(range(0, len(entries), BATCH_SIZE), start=1):
        missing = [e for e in entries[start:start + BATCH_SIZE] if e["id"] not in done]
        if not missing:
            continue
        path = todo_dir / f"{kind}_{n:03d}.json"
        path.write_text(json.dumps(missing, ensure_ascii=False, indent=1), encoding="utf-8")
        written.append(path)
    return written


def load_translations(id_dir: Path, known_ids: set[str]) -> dict[str, Translation]:
    out: dict[str, Translation] = {}
    for path in sorted(id_dir.glob("*.json")):
        try:
            rows = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as e:
            raise TranslationError(f"{path.name}: JSON tidak valid ({e})") from e
        if not isinstance(rows, list):
            raise TranslationError(f"{path.name}: isi harus array")
        for row in rows:
            rid = row.get("id", "?") if isinstance(row, dict) else "?"
            where = f"{path.name} [{rid}]"
            if not isinstance(row, dict) or not {"id", "meaning_id", "perlu_cek"} <= row.keys():
                raise TranslationError(f"{where}: butuh id, meaning_id, perlu_cek")
            if rid in out:
                raise TranslationError(f"{where}: ID ganda")
            if rid not in known_ids:
                raise TranslationError(f"{where}: ID tidak dikenal")
            meaning = str(row["meaning_id"]).strip()
            if not meaning:
                raise TranslationError(f"{where}: meaning_id kosong")
            if EM_DASH in meaning:
                raise TranslationError(f"{where}: meaning_id memuat em dash")
            out[rid] = Translation(meaning, bool(row["perlu_cek"]))
    return out
