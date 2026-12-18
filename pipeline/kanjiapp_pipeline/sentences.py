"""Kalimat contoh dari Tanaka Corpus (baris A/B) dan terjemahan Indonesia Tatoeba."""
import bz2
import gzip
import re
from dataclasses import dataclass
from pathlib import Path

# kata(bacaan)[sense]{bentuk di kalimat}~
_TOKEN = re.compile(r"^([^(\[{~]+)(?:\(([^)]+)\))?(?:\[(\d+)\])?(?:\{([^}]+)\})?(~)?$")
_LATIN = re.compile(r"[A-Za-z]")
MIN_LEN, MAX_LEN, IDEAL_LEN = 6, 40, 18


@dataclass(frozen=True)
class ExWord:
    headword: str
    reading: str | None
    form: str
    good: bool  # tanda ~: contoh yang sudah dicek


@dataclass(frozen=True)
class Example:
    ja: str
    en: str
    words: tuple[ExWord, ...]


@dataclass(frozen=True)
class VocabRow:
    id: str
    written: str
    readings: tuple[str, ...]
    level: int
    in_path: bool
    jlpt: bool


def _words(b: str) -> tuple[ExWord, ...]:
    out = []
    for t in b.split():
        m = _TOKEN.match(t)
        if "(#" in t or not m:
            continue
        hw, rd, _, form, good = m.groups()
        out.append(ExWord(hw, rd, form or hw, bool(good)))
    return tuple(out)


def parse_examples(path: Path) -> list[Example]:
    out: list[Example] = []
    a = None
    with gzip.open(path, "rt", encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("A: "):
                a = line[3:]
            elif line.startswith("B: ") and a is not None:
                ja, rest = a.split("\t", 1)
                out.append(Example(ja, rest.split("#ID=", 1)[0], _words(line[3:])))
                a = None
    return out


def _tsv(path: Path) -> list[list[str]]:
    with bz2.open(path, "rt", encoding="utf-8") as f:
        return [line.rstrip("\n").split("\t") for line in f if line.strip()]


def load_ind(jpn: Path, ind: Path, links: Path) -> dict[str, str]:
    """Teks Jepang -> terjemahan Indonesia (ID Tatoeba Indonesia terkecil). Dicocokkan lewat teks,
    karena ID di Tanaka Corpus sudah tidak sama dengan ID Tatoeba sekarang."""
    ja = {int(r[0]): r[2] for r in _tsv(jpn)}
    idn = {int(r[0]): r[2] for r in _tsv(ind)}
    out: dict[str, tuple[int, str]] = {}
    for a, b in ((int(r[0]), int(r[1])) for r in _tsv(links)):
        if a in ja and b in idn and (ja[a] not in out or b < out[ja[a]][0]):
            out[ja[a]] = (b, idn[b])
    return {k: v for k, (_, v) in out.items()}


def _is_kanji(c: str) -> bool:
    return c != "々" and ("一" <= c <= "鿿" or "㐀" <= c <= "䶿" or ord(c) >= 0x20000)


def sentence_level(ja: str, kanji_level: dict[str, int]) -> int:
    """Level JLPT kanji tersulit (N5 = 5 … N1 = 1); kanji di luar jalur atau tak dikenal = 0; tanpa kanji = 6."""
    return min((kanji_level.get(c, 0) for c in ja if _is_kanji(c)), default=6)


def utf16_span(ja: str, form: str) -> tuple[int, int] | None:
    i = ja.find(form)
    if i < 0:
        return None
    return len(ja[:i].encode("utf-16-le")) // 2, len(form.encode("utf-16-le")) // 2


def _resolve(w: ExWord, by_wr: dict, by_w: dict) -> VocabRow | None:
    cands = by_wr.get((w.headword, w.reading), []) if w.reading else by_w.get(w.headword, [])
    return min(cands, key=lambda v: (not v.in_path, not v.jlpt, v.id), default=None)


def pick_sentences(examples: list[Example], vocab: list[VocabRow], kanji_level: dict[str, int],
                   ind: dict[str, str], per_word: int = 3,
                   ) -> tuple[list[tuple[str, str, str | None]], dict[str, list[tuple[int, int, int]]]]:
    """Sampai [per_word] kalimat per kata (spec 2.3). Hasil: kalimat terpakai urut korpus, dan
    vocab_id -> [(indeks kalimat, start, len)] urut peringkat; offset dalam satuan UTF-16."""
    by_wr: dict[tuple[str, str], list[VocabRow]] = {}
    by_w: dict[str, list[VocabRow]] = {}
    for v in vocab:
        by_w.setdefault(v.written, []).append(v)
        for r in v.readings:
            by_wr.setdefault((v.written, r), []).append(v)
    cands: dict[str, dict[int, tuple]] = {}  # vocab_id -> indeks contoh -> (kunci urut, start, len)
    for n, e in enumerate(examples):
        if not MIN_LEN <= len(e.ja) <= MAX_LEN or _LATIN.search(e.ja):
            continue
        level = sentence_level(e.ja, kanji_level)
        for w in e.words:
            v = _resolve(w, by_wr, by_w)
            span = utf16_span(e.ja, w.form)
            if v is None or span is None or n in cands.get(v.id, {}):
                continue
            if v.in_path and level == 0:
                continue
            key = (level < v.level, not w.good, e.ja not in ind, -level, abs(len(e.ja) - IDEAL_LEN), n)
            cands.setdefault(v.id, {})[n] = (key, *span)
    chosen = {vid: sorted(c.items(), key=lambda kv: kv[1][0])[:per_word] for vid, c in cands.items()}
    used_n = sorted({n for picks in chosen.values() for n, _ in picks})
    index = {n: i for i, n in enumerate(used_n)}
    used = [(examples[n].ja, examples[n].en, ind.get(examples[n].ja)) for n in used_n]
    links = {vid: [(index[n], s, ln) for n, (_, s, ln) in picks] for vid, picks in chosen.items()}
    return used, links
