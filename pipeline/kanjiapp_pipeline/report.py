"""Laporan build (build/report.md)."""
import sqlite3

from .kana import has_kanji
from .readings import align, build_candidates
from .sentences import sentence_level


def build_report(conn: sqlite3.Connection, d, violations: list[str]) -> str:
    q = lambda sql: conn.execute(sql).fetchall()  # noqa: E731
    lines = ["# Laporan build content.db", ""]
    lines += ["## Kanji per level", "", "| Level | Kanji |", "|---|---|"]
    lines += [f"| N{lv} | {n} |" for lv, n in q(
        "SELECT level, count(*) FROM kanji WHERE level > 0 GROUP BY level ORDER BY level DESC")]
    lines += ["", "## Kosakata per level", "", "| Level | Total | Di jalur belajar |", "|---|---|---|"]
    lines += [f"| N{lv} | {n} | {p} |" for lv, n, p in q(
        "SELECT level, count(*), sum(in_path) FROM vocab WHERE level > 0 GROUP BY level ORDER BY level DESC")]
    (k_missing,) = q("SELECT count(*) FROM kanji WHERE level > 0 AND meaning_id IS NULL")[0]
    (c_missing,) = q("SELECT count(*) FROM component WHERE meaning_id IS NULL")[0]
    (k_cek,) = q("SELECT count(*) FROM kanji WHERE perlu_cek = 1")[0]
    (v_path, v_all) = q("SELECT sum(in_path), count(*) FROM vocab WHERE level > 0 AND meaning_id IS NULL")[0]
    (v_cek,) = q("SELECT count(*) FROM vocab WHERE perlu_cek = 1")[0]
    (no_ex,) = q("SELECT count(*) FROM kanji WHERE level > 0 AND literal NOT IN (SELECT literal FROM kanji_example)")[0]
    (k_extra,) = q("SELECT count(*) FROM kanji WHERE level = 0")[0]
    (c_cek,) = q("SELECT count(*) FROM component WHERE perlu_cek = 1")[0]
    jm_common = sum(w.common for w in d.jm)
    jm_unknown = sorted({c for w in d.jm for c in w.written if has_kanji(c) and c != "々" and c not in d.all_kanji})
    cands = build_candidates(d.kanji)
    unaligned = sum(1 for v in d.vocab if align(v.written, v.reading, cands) is None)
    strokes_all, strokes_path = q(
        "SELECT count(*), coalesce(sum(level > 0), 0) FROM kanji WHERE literal IN (SELECT literal FROM kanji_stroke)")[0]
    s_equal = s_harder = s_none = 0
    first = dict(q("SELECT vs.vocab_id, s.ja FROM vocab_sentence vs JOIN sentence s ON s.id = vs.sentence_id "
                   "WHERE vs.rank = 1"))
    for vid, level in q("SELECT id, level FROM vocab WHERE in_path = 1"):
        if vid not in first:
            s_none += 1
        elif sentence_level(first[vid], d.levels) >= level:
            s_equal += 1
        else:
            s_harder += 1
    s_words = len(first)
    s_links, s_norom = q("SELECT count(*), count(*) - count(r_start) FROM vocab_sentence")[0]
    s_all, s_ind, s_rom, s_ruby = q("SELECT count(*), count(ind), count(romaji), count(ruby) FROM sentence")[0]
    first10 = "".join(r[0] for r in q("SELECT literal FROM kanji WHERE learn_order IS NOT NULL ORDER BY learn_order LIMIT 10"))
    lines += ["", "## Terjemahan", "",
              f"- Kanji tanpa meaning_id: {k_missing}",
              f"- Komponen tanpa meaning_id: {c_missing}",
              f"- Kosakata tanpa meaning_id: {v_path or 0} / {v_all} (jalur belajar / total)",
              f"- perlu_cek: kanji {k_cek}, komponen {c_cek}, kosakata {v_cek}",
              "", "## Lain-lain", "",
              f"- 10 kanji pertama: {first10}",
              f"- Kanji tanpa contoh kosakata: {no_ex}",
              f"- Kanji di luar jalur: {k_extra}",
              f"- Kata JMdict: {len(d.jm)} (umum {jm_common})",
              f"- Kanji dengan data goresan: {strokes_all} (jalur {strokes_path})",
              f"- Kata jalur dengan kalimat: {s_equal} setara level, {s_harder} lebih sulit, {s_none} tanpa kalimat",
              f"- Kata dengan kalimat contoh: {s_words}",
              f"- Kalimat: {s_all} (terjemahan Indonesia {s_ind})",
              f"- Kalimat beromaji: {s_rom}",
              f"- Kalimat berfurigana: {s_ruby}",
              f"- Tautan kalimat tanpa romaji: {s_norom} dari {s_links} (bacaan kata tidak cocok atau tanpa transkripsi)",
              f"- Kanji di kata JMdict yang tidak ada di KANJIDIC2: {', '.join(jm_unknown) or 'tidak ada'}",
              f"- Di daftar level tapi tidak ada di KANJIDIC2: {', '.join(d.missing) or 'tidak ada'}",
              f"- Kosakata yang gagal dijajarkan dengan kanji jalur saja: {unaligned}",
              "", "## Pelanggaran", ""]
    lines += [f"- {x}" for x in violations] or ["Tidak ada."]
    return "\n".join(lines) + "\n"
