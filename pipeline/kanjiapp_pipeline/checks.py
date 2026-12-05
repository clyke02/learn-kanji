"""Pemeriksaan wajib content.db (spec 6.7). Daftar kosong = lolos."""
import sqlite3


def run_checks(conn: sqlite3.Connection, levels: dict[str, int]) -> list[str]:
    v: list[str] = []
    present = {r[0] for r in conn.execute("SELECT literal FROM kanji")}
    v += [f"{k}: tidak ada di tabel kanji" for k in sorted(levels) if k not in present]
    v += [f"{k}: meaning_en kosong" for (k,) in conn.execute(
        "SELECT literal FROM kanji WHERE trim(meaning_en) = ''")]
    v += [f"{k}: tidak punya bacaan" for (k,) in conn.execute(
        "SELECT literal FROM kanji WHERE literal NOT IN (SELECT literal FROM kanji_reading)")]
    v += [f"{k}: tidak punya bacaan utama" for (k,) in conn.execute(
        "SELECT literal FROM kanji WHERE literal NOT IN (SELECT literal FROM kanji_reading WHERE is_primary = 1)")]
    prev = None
    for k, level in conn.execute("SELECT literal, level FROM kanji ORDER BY learn_order"):
        if prev is not None and level > prev:
            v.append(f"{k}: level naik di tengah urutan belajar (N{prev} -> N{level})")
        prev = level
    (n_fts,) = conn.execute("SELECT count(*) FROM kanji_fts").fetchone()
    if n_fts != len(present):
        v.append(f"kanji_fts berisi {n_fts} baris, kanji {len(present)}")
    v += [f"{vid}: kanji {k} tidak ada di tabel kanji" for vid, k in conn.execute(
        "SELECT vk.vocab_id, vk.literal FROM vocab_kanji vk JOIN vocab ON vocab.id = vk.vocab_id "
        "WHERE vocab.in_path = 1 AND vk.literal NOT IN (SELECT literal FROM kanji)")]
    return v
