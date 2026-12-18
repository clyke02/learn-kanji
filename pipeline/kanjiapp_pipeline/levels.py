"""Level JLPT kanji (daftar Jonathan Waller, lewat davidluzgouveia/kanji-data).

Hanya field `jlpt_new` yang dibaca. Field `wk_*` adalah data WaniKani
berhak cipta dan sengaja tidak disentuh.
"""
import json
from pathlib import Path

VALID_LEVELS = (5, 4, 3, 2, 1)


def parse_kanji_levels(path: Path) -> dict[str, int]:
    data = json.loads(path.read_text(encoding="utf-8"))
    return {k: v["jlpt_new"] for k, v in data.items() if v.get("jlpt_new") in VALID_LEVELS}
