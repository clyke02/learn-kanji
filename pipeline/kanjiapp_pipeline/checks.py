"""Pemeriksaan wajib content.db (spec 6.7). Daftar kosong = lolos."""
import sqlite3

from .distractors import plain_reading
from .sentences import sentence_level
from .strokes import NORMALIZED


def run_checks(conn: sqlite3.Connection, levels: dict[str, int]) -> list[str]:
    v: list[str] = []
    present = {r[0] for r in conn.execute("SELECT literal FROM kanji")}
    v += [f"{k}: tidak ada di tabel kanji" for k in sorted(levels) if k not in present]
    v += [f"{k}: meaning_en kosong" for (k,) in conn.execute(
        "SELECT literal FROM kanji WHERE level > 0 AND trim(meaning_en) = ''")]
    v += [f"{k}: tidak punya bacaan" for (k,) in conn.execute(
        "SELECT literal FROM kanji WHERE level > 0 AND literal NOT IN (SELECT literal FROM kanji_reading)")]
    v += [f"{k}: tidak punya bacaan utama" for (k,) in conn.execute(
        "SELECT literal FROM kanji WHERE level > 0 "
        "AND literal NOT IN (SELECT literal FROM kanji_reading WHERE is_primary = 1)")]
    prev = None
    for k, level in conn.execute("SELECT literal, level FROM kanji WHERE learn_order IS NOT NULL ORDER BY learn_order"):
        if prev is not None and level > prev:
            v.append(f"{k}: level naik di tengah urutan belajar (N{prev} -> N{level})")
        prev = level
    (n_fts,) = conn.execute("SELECT count(*) FROM kanji_fts").fetchone()
    if n_fts != len(present):
        v.append(f"kanji_fts berisi {n_fts} baris, kanji {len(present)}")
    v += [f"{vid}: kanji {k} tidak ada di tabel kanji" for vid, k in conn.execute(
        "SELECT vk.vocab_id, vk.literal FROM vocab_kanji vk JOIN vocab ON vocab.id = vk.vocab_id "
        "WHERE vocab.in_path = 1 AND vk.literal NOT IN (SELECT literal FROM kanji)")]
    v += _phase2_checks(conn)
    v += _stroke_checks(conn)
    v += _sentence_checks(conn, levels)
    return v


def _sentence_checks(conn: sqlite3.Connection, levels: dict[str, int]) -> list[str]:
    v: list[str] = []
    rows = conn.execute("SELECT vs.vocab_id, vs.sentence_id, vs.start, vs.len, s.ja, vocab.in_path "
                        "FROM vocab_sentence vs JOIN sentence s ON s.id = vs.sentence_id "
                        "JOIN vocab ON vocab.id = vs.vocab_id ORDER BY 1, vs.rank")
    for vid, sid, start, n, ja, in_path in rows:
        u = ja.encode("utf-16-le")
        units = len(u) // 2
        def low_surrogate(i: int) -> bool:
            return i < units and 0xDC00 <= int.from_bytes(u[2 * i:2 * i + 2], "little") <= 0xDFFF
        if n <= 0 or start < 0 or start + n > units or low_surrogate(start) or low_surrogate(start + n):
            v.append(f"{vid}: posisi kata di kalimat {sid} tidak sah")
        if in_path and sentence_level(ja, levels) == 0:
            v.append(f"{vid}: kalimat {sid} memuat kanji di luar jalur")
    return v


def _stroke_checks(conn: sqlite3.Connection) -> list[str]:
    v = [f"{k}: tidak punya data goresan" for (k,) in conn.execute(
        "SELECT literal FROM kanji WHERE level > 0 AND literal NOT IN (SELECT literal FROM kanji_stroke)")]
    v += [f"{k}: goresan KanjiVG {n}, KANJIDIC2 {m}" for k, n, m in conn.execute(
        "SELECT k.literal, count(*), k.strokes FROM kanji k JOIN kanji_stroke s ON s.literal = k.literal "
        "WHERE k.level > 0 GROUP BY k.literal HAVING count(*) != k.strokes")]
    v += [f"{k}: path goresan {pos} tidak dinormalisasi" for k, pos, p in conn.execute(
        "SELECT literal, pos, path FROM kanji_stroke ORDER BY literal, pos") if not NORMALIZED.fullmatch(p)]
    return v


def _phase2_checks(conn: sqlite3.Connection) -> list[str]:
    v = [f"{k}: contoh {vid} (N{vl}) lebih sulit dari kanji ini (N{kl})" for k, vid, vl, kl in conn.execute(
        "SELECT e.literal, e.vocab_id, vocab.level, kanji.level FROM kanji_example e "
        "JOIN vocab ON vocab.id = e.vocab_id JOIN kanji ON kanji.literal = e.literal WHERE vocab.level < kanji.level")]
    v += [f"{k}: contoh {vid} tidak memuat kanji ini" for k, vid in conn.execute(
        "SELECT literal, vocab_id FROM kanji_example e WHERE NOT EXISTS "
        "(SELECT 1 FROM vocab_kanji vk WHERE vk.vocab_id = e.vocab_id AND vk.literal = e.literal)")]
    for kind in ("baca", "tulis"):
        v += [f"{vid}: pengecoh {kind} berjumlah {n}, harus 3" for vid, n in conn.execute(
            "SELECT id, (SELECT count(*) FROM vocab_distractor x WHERE x.vocab_id = vocab.id AND x.kind = ?) AS n "
            "FROM vocab WHERE in_path = 1 AND n != 3", (kind,))]
    words = conn.execute("SELECT id, written, reading FROM vocab").fetchall()
    readings_of: dict[str, set[str]] = {}
    writings_of: dict[str, set[str]] = {}
    for _, w, r in words:
        readings_of.setdefault(w, set()).add(plain_reading(r))
        writings_of.setdefault(plain_reading(r), set()).add(w)
    word = {vid: (w, r) for vid, w, r in words}
    for vid, kind, text in conn.execute("SELECT vocab_id, kind, text FROM vocab_distractor ORDER BY 1, 2, 3"):
        w, r = word[vid]
        if (kind == "baca" and plain_reading(text) in readings_of[w]) or                 (kind == "tulis" and text in writings_of[plain_reading(r)]):
            v.append(f"{vid}: pengecoh {kind} {text} adalah jawaban sah")
    v += [f"{vid}: meaning_en kosong" for (vid,) in conn.execute(
        "SELECT id FROM vocab WHERE in_path = 1 AND trim(meaning_en) = ''")]
    (n_vocab,), (n_fts,) = conn.execute("SELECT count(*) FROM vocab"), conn.execute("SELECT count(*) FROM vocab_fts")
    if n_vocab != n_fts:
        v.append(f"vocab_fts berisi {n_fts} baris, vocab {n_vocab}")
    return v
