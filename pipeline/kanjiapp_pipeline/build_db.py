"""Menyusun content.db dari sumber mentah dan terjemahan."""
import json
import re
import sqlite3
from dataclasses import dataclass, field
from datetime import UTC, datetime
from pathlib import Path

from .checks import run_checks
from .distractors import build_distractors, plain_reading
from .examples import kanji_examples
from .jmdict import JmWord, merge_jmdict, parse_jmdict
from .sentences import (VocabRow, load_furigana, load_ind, load_jpn, parse_examples, pick_sentences, romaji_span, romanize,
                        ruby_groups, span_reading)
from .strokes import normalize_path, parse_kanjivg
from .kana import has_kanji, kata_to_hira, to_romaji
from .kanjidic import KanjiInfo, parse_kanjidic
from .krad import RADICAL_NAMES_EN, display_component, parse_kradfile
from .levels import parse_kanji_levels
from .ordering import _key, learn_order, similar_kanji, vocab_order
from .readings import TILDES, primary_readings
from .report import build_report
from .sources import SOURCES
from .translations import Translation, load_translations
from .vocab import Vocab, parse_vocab

SCHEMA_SQL = """
CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE kanji(literal TEXT PRIMARY KEY, level INTEGER NOT NULL, learn_order INTEGER UNIQUE,
  strokes INTEGER NOT NULL, freq INTEGER, grade INTEGER, meaning_en TEXT NOT NULL,
  meaning_id TEXT, perlu_cek INTEGER NOT NULL DEFAULT 0);
CREATE TABLE kanji_reading(literal TEXT NOT NULL REFERENCES kanji, kind TEXT NOT NULL CHECK(kind IN('on','kun')),
  kana TEXT NOT NULL, romaji TEXT NOT NULL, is_primary INTEGER NOT NULL, pos INTEGER NOT NULL,
  PRIMARY KEY(literal, kind, kana));
CREATE TABLE component(char TEXT PRIMARY KEY, meaning_en TEXT NOT NULL, meaning_id TEXT, perlu_cek INTEGER NOT NULL DEFAULT 0);
CREATE TABLE kanji_component(literal TEXT NOT NULL REFERENCES kanji, pos INTEGER NOT NULL,
  component TEXT NOT NULL REFERENCES component, PRIMARY KEY(literal, pos));
CREATE TABLE kanji_similar(literal TEXT NOT NULL REFERENCES kanji, rank INTEGER NOT NULL,
  similar TEXT NOT NULL REFERENCES kanji, PRIMARY KEY(literal, rank));
CREATE TABLE vocab(id TEXT PRIMARY KEY, written TEXT NOT NULL, reading TEXT NOT NULL, romaji TEXT NOT NULL,
  level INTEGER NOT NULL, meaning_en TEXT NOT NULL, meaning_id TEXT, perlu_cek INTEGER NOT NULL DEFAULT 0,
  variants TEXT NOT NULL DEFAULT '', in_path INTEGER NOT NULL, learn_order INTEGER UNIQUE,
  common INTEGER NOT NULL DEFAULT 0);
-- searah ORDER BY pencarian kata di aplikasi: berhenti setelah 50 hasil, tidak mengurutkan puluhan ribu
CREATE INDEX vocab_rank ON vocab(in_path DESC, learn_order, common DESC, level DESC, id);
CREATE TABLE vocab_kanji(vocab_id TEXT NOT NULL REFERENCES vocab, pos INTEGER NOT NULL, literal TEXT NOT NULL,
  PRIMARY KEY(vocab_id, pos));
CREATE INDEX vocab_kanji_literal ON vocab_kanji(literal);
CREATE TABLE sentence(id INTEGER PRIMARY KEY, ja TEXT NOT NULL, en TEXT NOT NULL, ind TEXT, romaji TEXT,
  ruby TEXT);
CREATE TABLE vocab_sentence(vocab_id TEXT NOT NULL REFERENCES vocab, rank INTEGER NOT NULL,
  sentence_id INTEGER NOT NULL REFERENCES sentence, start INTEGER NOT NULL, len INTEGER NOT NULL,
  r_start INTEGER, r_len INTEGER, PRIMARY KEY(vocab_id, rank)) WITHOUT ROWID;
CREATE TABLE kanji_stroke(literal TEXT NOT NULL REFERENCES kanji, pos INTEGER NOT NULL, path TEXT NOT NULL,
  PRIMARY KEY(literal, pos)) WITHOUT ROWID;
CREATE TABLE kanji_example(literal TEXT NOT NULL REFERENCES kanji, rank INTEGER NOT NULL,
  vocab_id TEXT NOT NULL REFERENCES vocab, PRIMARY KEY(literal, rank));
CREATE TABLE vocab_distractor(vocab_id TEXT NOT NULL REFERENCES vocab, kind TEXT NOT NULL CHECK(kind IN('baca','tulis')),
  rank INTEGER NOT NULL, text TEXT NOT NULL, romaji TEXT NOT NULL DEFAULT '', PRIMARY KEY(vocab_id, kind, rank), UNIQUE(vocab_id, kind, text));
CREATE VIRTUAL TABLE kanji_fts USING fts5(literal UNINDEXED, meaning_id, meaning_en, kana, romaji,
  tokenize="unicode61 remove_diacritics 2");
CREATE VIRTUAL TABLE vocab_fts USING fts5(id UNINDEXED, written, reading, romaji, meaning_id, meaning_en,
  tokenize="unicode61 remove_diacritics 2");
"""
_RADICAL_NOTE = re.compile(r"\s*\(?radical\b.*$", re.IGNORECASE)


@dataclass
class PipelineData:
    kanji: dict[str, KanjiInfo]          # hanya kanji jalur (N5–N1) yang ada di KANJIDIC2
    levels: dict[str, int]
    missing: list[str]                   # di daftar level tapi tidak ada di KANJIDIC2
    order: list[str]
    components: dict[str, list[str]]     # literal -> bentuk tampil
    component_en: dict[str, str]         # bentuk tampil -> arti Inggris
    primary: dict[str, set[tuple[str, str]]]
    similar: dict[str, list[str]]
    vocab: list[Vocab]
    vocab_order: list[str]
    examples: dict[str, list[str]] = field(default_factory=dict)            # literal -> vocab_id
    distractors: dict[str, dict[str, list[str]]] = field(default_factory=dict)  # vocab_id -> baca/tulis
    all_kanji: dict[str, KanjiInfo] = field(default_factory=dict)  # semua KANJIDIC2
    extra: list[str] = field(default_factory=list)  # kanji di luar jalur (level 0), urut frekuensi
    jm: list[JmWord] = field(default_factory=list)  # kata JMdict di luar jalur, tanpa ID kata JLPT
    strokes: dict[str, list[str]] = field(default_factory=dict)  # literal -> path KanjiVG ternormalisasi
    sentences: list[tuple[str, str, str | None]] = field(default_factory=list)  # (ja, en, ind) urut id
    sentence_links: dict[str, list[tuple[int, int, int]]] = field(default_factory=dict)  # vocab_id -> (indeks, start, len)
    romaji: list[tuple[str, list] | None] = field(default_factory=list)  # per kalimat: hasil romanize
    furigana: list[str | None] = field(default_factory=list)  # per kalimat: transkripsi Tatoeba
    readings: dict[str, set[str]] = field(default_factory=dict)  # vocab_id -> bacaan hiragana


@dataclass
class BuildResult:
    violations: list[str]
    report_md: str


def _component_en(char: str, all_kanji: dict[str, KanjiInfo]) -> str:
    if char in RADICAL_NAMES_EN:
        return RADICAL_NAMES_EN[char]
    info = all_kanji.get(char)
    for m in info.meanings_en if info else ():
        cleaned = _RADICAL_NOTE.sub("", m).strip()
        if cleaned:
            return cleaned
    return ""


def load_pipeline_data(raw_dir: Path) -> PipelineData:
    all_kanji = parse_kanjidic(raw_dir / "kanjidic2.xml.gz")
    krad = parse_kradfile(raw_dir / "kradzip.zip")
    all_levels = parse_kanji_levels(raw_dir / "kanji.json")
    missing = sorted(k for k in all_levels if k not in all_kanji)
    levels = {k: v for k, v in all_levels.items() if k in all_kanji}
    kanji = {k: all_kanji[k] for k in levels}
    vocab = parse_vocab({n: raw_dir / f"n{n}.csv" for n in (5, 4, 3, 2)})
    jm = merge_jmdict(parse_jmdict(raw_dir / "JMdict_e.gz"), {v.id for v in vocab})
    primary = primary_readings(kanji, vocab, all_kanji=all_kanji)
    in_jlpt = {c for v in vocab for c in v.written}
    n1_alone = {k: kanji[k] for k, lv in levels.items() if lv == 1 and k not in in_jlpt}
    common = [Vocab(w.id, w.written, w.reading, 0, w.meaning_en, "") for w in jm if w.common]
    primary.update(primary_readings(n1_alone, common, all_kanji=all_kanji))  # N1 tanpa kata JLPT: pakai kata JMdict umum
    order = learn_order(levels, krad, kanji)
    extra = sorted((k for k in all_kanji if k not in levels), key=lambda k: _key(all_kanji[k]))
    components: dict[str, list[str]] = {}
    for k in order + extra:
        seen: list[str] = []
        for c in krad.get(k, ()):
            d = display_component(c)
            if d not in seen:
                seen.append(d)
        components[k] = seen
    component_en = {c: _component_en(c, all_kanji) for cs in components.values() for c in cs}
    d = PipelineData(
        kanji=kanji, levels=levels, missing=missing, order=order,
        components=components, component_en=component_en,
        primary=primary,
        similar=similar_kanji(levels, krad, kanji, order),
        vocab=vocab, vocab_order=vocab_order(vocab, levels, order),
    )
    d.all_kanji, d.extra, d.jm = all_kanji, extra, jm
    d.strokes = {k: [normalize_path(p) for p in ps]
                 for k, ps in parse_kanjivg(raw_dir / "kanjivg.xml.gz").items() if k in all_kanji}
    d.examples = kanji_examples(d)
    in_path = set(d.vocab_order)
    rows = [VocabRow(v.id, v.written, tuple({*v.reading.split('; '), v.id.split('|', 1)[1]}), v.level,
                     v.id in in_path, True) for v in vocab]
    rows += [VocabRow(w.id, w.written, (w.reading,), 0, False, False) for w in jm]
    jpn = load_jpn(raw_dir / "jpn_sentences.tsv.bz2")
    ind = load_ind(jpn, raw_dir / "ind_sentences.tsv.bz2",
                   raw_dir / "jpn-ind_links.tsv.bz2")
    examples = parse_examples(raw_dir / "examples.utf.gz")
    d.sentences, d.sentence_links = pick_sentences(examples, rows, levels, ind)
    furigana = load_furigana(jpn, raw_dir / "jpn_transcriptions.tsv.bz2")
    words: dict[str, tuple] = {}
    for e in examples:
        words.setdefault(e.ja, e.words)
    d.furigana = [furigana.get(ja) for ja, _, _ in d.sentences]
    d.romaji = [romanize(ja, f, words[ja]) for (ja, _, _), f in zip(d.sentences, d.furigana)]
    d.readings = {r.id: {kata_to_hira("".join(c for c in x if c not in TILDES)) for x in r.readings} for r in rows}
    d.distractors = build_distractors(d)
    return d


def _primary_text(d: PipelineData, k: str) -> str:
    info = d.kanji[k]
    return " / ".join(r for kind, rs in (("on", info.on), ("kun", info.kun)) for r in rs if (kind, r) in d.primary[k])


def todo_entries(d: PipelineData) -> dict[str, list[dict]]:
    kanji = [{"id": f"kanji:{k}", "text": k, "level": d.levels[k], "readings": _primary_text(d, k),
              "meaning_en": "; ".join(d.kanji[k].meanings_en)} for k in d.order]
    comps: list[dict] = []
    seen: set[str] = set()
    for k in d.order:
        for c in d.components[k]:
            if c not in seen:
                seen.add(c)
                comps.append({"id": f"component:{c}", "text": c, "level": d.levels[k], "readings": "",
                              "meaning_en": d.component_en[c]})
    in_path = set(d.vocab_order)
    by_id = {v.id: v for v in d.vocab}
    rest = sorted((v for v in d.vocab if v.id not in in_path), key=lambda v: (-v.level, v.id))
    vocab = [{"id": f"vocab:{v.id}", "text": v.written, "level": v.level,
              "readings": v.reading + (f" / {v.variants}" if v.variants else ""), "meaning_en": v.meaning_en}
             for v in [by_id[i] for i in d.vocab_order] + rest]
    return {"kanji": kanji, "component": comps, "vocab": vocab}


def _search_forms(reading: str, kind: str) -> list[str]:
    clean = reading.replace("-", "")
    full = kata_to_hira(clean.replace(".", ""))
    stem = kata_to_hira(clean.split(".", 1)[0]) if kind == "kun" else full
    return [full] if stem == full else [full, stem]


def _write(conn: sqlite3.Connection, d: PipelineData, tr: dict[str, Translation], version: int) -> None:
    conn.executescript(SCHEMA_SQL)
    meta = {"content_version": str(version), "built_at": datetime.now(UTC).isoformat(timespec="seconds"),
            "sources": json.dumps(SOURCES)}
    conn.executemany("INSERT INTO meta VALUES(?,?)", meta.items())
    for c, en in d.component_en.items():
        t = tr.get(f"component:{c}")
        conn.execute("INSERT INTO component VALUES(?,?,?,?)", (c, en, t and t.meaning_id, int(bool(t and t.perlu_cek))))
    extra_primary = primary_readings({k: d.all_kanji[k] for k in d.extra}, [], all_kanji=d.all_kanji)
    rows = [(k, d.levels[k], pos, d.primary[k]) for pos, k in enumerate(d.order, start=1)]
    rows += [(k, 0, None, extra_primary[k]) for k in d.extra]
    for k, level, pos, primary in rows:
        info, t = d.all_kanji.get(k) or d.kanji[k], tr.get(f"kanji:{k}")
        conn.execute("INSERT INTO kanji VALUES(?,?,?,?,?,?,?,?,?)", (
            k, level, pos, info.strokes, info.freq, info.grade, "; ".join(info.meanings_en),
            t and t.meaning_id, int(bool(t and t.perlu_cek))))
        kana_forms: list[str] = []
        rpos = 0
        for kind, readings in (("on", info.on), ("kun", info.kun)):
            for r in readings:
                cur = conn.execute("INSERT OR IGNORE INTO kanji_reading VALUES(?,?,?,?,?,?)",
                                   (k, kind, r, to_romaji(r), int((kind, r) in primary), rpos))
                rpos += cur.rowcount
                kana_forms += _search_forms(r, kind)
        conn.executemany("INSERT INTO kanji_stroke VALUES(?,?,?)",
                         [(k, pos, p) for pos, p in enumerate(d.strokes.get(k, []), start=1)])
        for i, c in enumerate(d.components[k]):
            conn.execute("INSERT INTO kanji_component VALUES(?,?,?)", (k, i, c))
        for rank, s in enumerate(d.similar.get(k, []), start=1):
            conn.execute("INSERT INTO kanji_similar VALUES(?,?,?)", (k, rank, s))
        forms = list(dict.fromkeys(kana_forms))
        conn.execute("INSERT INTO kanji_fts VALUES(?,?,?,?,?)", (
            k, t.meaning_id if t else "", "; ".join(info.meanings_en), " ".join(forms),
            " ".join(to_romaji(f) for f in forms)))
    vpos = {vid: i for i, vid in enumerate(d.vocab_order, start=1)}
    for v in d.vocab:
        t = tr.get(f"vocab:{v.id}")
        plain = kata_to_hira("".join(ch for ch in v.reading if ch not in TILDES))
        conn.execute("INSERT INTO vocab VALUES(?,?,?,?,?,?,?,?,?,?,?,?)", (
            v.id, v.written, v.reading, to_romaji(plain), v.level, v.meaning_en, t and t.meaning_id,
            int(bool(t and t.perlu_cek)), v.variants, int(v.id in vpos), vpos.get(v.id), 1))
        chars = [c for c in v.written if has_kanji(c) and c != "々"]
        conn.executemany("INSERT INTO vocab_kanji VALUES(?,?,?)", [(v.id, i, c) for i, c in enumerate(chars)])
        conn.execute("INSERT INTO vocab_fts VALUES(?,?,?,?,?,?)", (
            v.id, v.written, plain, to_romaji(plain), t.meaning_id if t else "", v.meaning_en))
    conn.executemany("INSERT INTO vocab(id, written, reading, romaji, level, variants, meaning_en, in_path, common) "
                     "VALUES(?,?,?,?,0,?,?,0,?)", (
        (w.id, w.written, w.reading, to_romaji(kata_to_hira(w.reading)), w.variants, w.meaning_en, int(w.common))
        for w in d.jm))
    conn.executemany("INSERT INTO vocab_kanji VALUES(?,?,?)", (
        (w.id, i, c) for w in d.jm
        for i, c in enumerate(c for c in w.written if c != "々" and c in d.all_kanji)))
    conn.executemany("INSERT INTO vocab_fts VALUES(?,?,?,?,?,?)", (
        (w.id, w.written, kata_to_hira(w.reading), to_romaji(kata_to_hira(w.reading)), "", w.meaning_en)
        for w in d.jm))
    conn.executemany("INSERT INTO sentence VALUES(?,?,?,?,?,?)", [
        (i, *s, r and r[0], ruby_groups(s[0], f))
        for i, (s, r, f) in enumerate(zip(d.sentences, d.romaji, d.furigana, strict=True), start=1)])

    def span(vid: str, i: int, start: int, n: int) -> tuple[int, int] | tuple[None, None]:
        """Rentang kata di romaji; kosong kalau bacaan kata di furigana tidak cocok dengan kamus (bacaan otomatis salah)."""
        r, ja = d.romaji[i], d.sentences[i][0]
        sr = span_reading(ja, d.furigana[i], start, n)
        if r is None or sr is None or not any(x.startswith(sr) for x in d.readings[vid]):
            return None, None
        return romaji_span(ja, r[0], r[1], start, n) or (None, None)

    conn.executemany("INSERT INTO vocab_sentence VALUES(?,?,?,?,?,?,?)", [
        (vid, rank, i + 1, start, n, *span(vid, i, start, n)) for vid, picks in d.sentence_links.items()
        for rank, (i, start, n) in enumerate(picks, start=1)])
    for k, vids in d.examples.items():
        conn.executemany("INSERT INTO kanji_example VALUES(?,?,?)", [(k, r, vid) for r, vid in enumerate(vids, start=1)])
    for vid, sets in d.distractors.items():
        for kind in ("baca", "tulis"):
            conn.executemany("INSERT INTO vocab_distractor VALUES(?,?,?,?,?)", [
                (vid, kind, r, text, to_romaji(plain_reading(text)) if kind == "baca" else "")
                for r, text in enumerate(sets[kind], start=1)])


def build_content_db(out_path: Path, raw_dir: Path, translations_dir: Path, content_version: int) -> BuildResult:
    d = load_pipeline_data(raw_dir)
    known = {f"kanji:{k}" for k in d.kanji} | {f"component:{c}" for c in d.component_en} | \
            {f"vocab:{v.id}" for v in d.vocab}
    tr = load_translations(translations_dir, known) if translations_dir.exists() else {}
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.unlink(missing_ok=True)
    conn = sqlite3.connect(out_path)
    try:
        with conn:
            _write(conn, d, tr, content_version)
        violations = [f"{k}: ada di daftar level tapi tidak ada di KANJIDIC2" for k in d.missing]
        violations += run_checks(conn, d.levels)
        report = build_report(conn, d, violations)
    finally:
        conn.close()
    return BuildResult(violations, report)
