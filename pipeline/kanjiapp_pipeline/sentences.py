"""Kalimat contoh dari Tanaka Corpus (baris A/B), terjemahan Indonesia dan furigana Tatoeba."""
import bz2
import gzip
import re
import unicodedata
from dataclasses import dataclass
from pathlib import Path

from .kana import kata_to_hira, to_romaji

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


def load_jpn(jpn: Path) -> dict[int, str]:
    """ID kalimat Tatoeba Jepang -> teksnya."""
    return {int(r[0]): r[2] for r in _tsv(jpn)}


def load_ind(ja: dict[int, str], ind: Path, links: Path) -> dict[str, str]:
    """Teks Jepang -> terjemahan Indonesia (ID Tatoeba Indonesia terkecil). Dicocokkan lewat teks,
    karena ID di Tanaka Corpus sudah tidak sama dengan ID Tatoeba sekarang. [ja] dari [load_jpn]."""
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


_FURI = re.compile(r"\[([^|\]]+)((?:\|[^|\]]*)+)\]")  # [帽子|ぼう|し]
_PUNCT = {"。": ".", "、": ",", "！": "!", "？": "?", "「": "“", "」": "”", "『": "“", "』": "”",
          "（": "(", "）": ")", "…": "…", "・": "·", "～": "~", "〜": "~"}
_OPEN, _CLOSE = "“(", ".,!?”)~"  # dicek pada karakter pertama potongan (NFKC: … jadi ...)
_JAPANESE = re.compile(r"[\u3040-\u30ff\u3400-\u9fff々]")


def _plain(furigana: str) -> str:
    return _FURI.sub(lambda m: m.group(1), furigana)


def load_furigana(ja: dict[int, str], transcriptions: Path) -> dict[str, str]:
    """Teks Jepang -> transkripsi furigana Tatoeba. Hanya yang cocok dengan teks kalimat sekarang;
    yang sudah dicek manusia (kolom pengguna terisi) didahulukan. [ja] dari [load_jpn]."""
    out: dict[str, tuple[bool, str]] = {}
    for r in _tsv(transcriptions):
        text = ja.get(int(r[0]))
        if text is None or len(r) < 5 or _plain(r[4]) != text:
            continue
        reviewed = r[3] != ""
        if text not in out or (reviewed and not out[text][0]):
            out[text] = (reviewed, r[4])
    return {k: v for k, (_, v) in out.items()}


def _readings(furigana: str) -> list[str | None]:
    """Bacaan per karakter kalimat; None = karakter itu sendiri (kana, tanda baca)."""
    out: list[str | None] = []
    pos = 0
    for m in _FURI.finditer(furigana):
        out += [None] * (m.start() - pos)
        base, rd = m.group(1), m.group(2).split("|")[1:]
        # bacaan kosong ([１|]) = tidak diketahui: karakternya dipakai apa adanya
        out += [r or None for r in rd] if len(rd) == len(base) else ["".join(rd) or None] + [""] * (len(base) - 1)
        pos = m.end()
    return out + [None] * (len(furigana) - pos)


def _segments(ja: str, words: tuple[ExWord, ...]) -> list[tuple[int, int]]:
    """Batas kata dari bentuk baris B (dicari berurutan); teks di antaranya dan tiap tanda baca jadi segmen sendiri."""
    cuts, cur = {0, len(ja)}, 0
    for w in words:
        i = ja.find(w.form, cur)
        if i >= 0:
            cuts |= {i, i + len(w.form)}
            cur = i + len(w.form)
    cuts |= {i for i, c in enumerate(ja) if c in _PUNCT} | {i + 1 for i, c in enumerate(ja) if c in _PUNCT}
    b = sorted(c for c in cuts if c <= len(ja))
    return [(a, z) for a, z in zip(b, b[1:]) if a < z]


def romanize(ja: str, furigana: str | None, words: tuple[ExWord, ...],
             ) -> tuple[str, list[tuple[int, int, int, int]]] | None:
    """Romaji berspasi per kata, dan segmen (awal, akhir di ja, awal, akhir di romaji); None kalau tak bisa."""
    if furigana is None or _plain(furigana) != ja:
        return None
    rd = _readings(furigana)
    out, segs = "", []
    for a, z in _segments(ja, words):
        text = ja[a:z]
        if text in _PUNCT:
            piece = _PUNCT[text]
        elif text == "へ":
            piece = "e"
        elif text[-1] == "は" and rd[z - 1] is None:  # は di akhir kata: partikel (では, には, こんにちは)
            piece = to_romaji("".join(ja[i] if rd[i] is None else rd[i] for i in range(a, z - 1))) + "wa"
        else:
            piece = to_romaji("".join(ja[i] if rd[i] is None else rd[i] for i in range(a, z)))
        piece = unicodedata.normalize("NFKC", piece).strip()  # angka/huruf/spasi lebar: １ -> 1; spasi asli dibuang
        if out and piece and piece[0] not in _CLOSE and out[-1] not in _OPEN:  # potongan kosong: bacaannya di segmen lain
            out += " "
        segs.append((a, z, len(out), len(out) + len(piece)))
        out += piece
    return None if _JAPANESE.search(out) else (out, segs)


def span_reading(ja: str, furigana: str | None, start: int, n: int) -> str | None:
    """Bacaan hiragana rentang kata (UTF-16) sampai kanji terakhirnya; "" kalau tanpa kanji, None kalau tak bisa."""
    if furigana is None or _plain(furigana) != ja:
        return None
    rd = _readings(furigana)
    r = _py_range(ja, start, n)
    if r is None or rd[r[0]] == "":  # "" = bacaannya menempel di karakter sebelum kata ([２月|にがつ])
        return None
    a, z = r
    while z > a and rd[z - 1] is None:  # buang okurigana/kana di ekor
        z -= 1
    return kata_to_hira("".join(ja[i] if rd[i] is None else rd[i] for i in range(a, z)))


def ruby_groups(ja: str, furigana: str | None) -> str | None:
    """Furigana untuk app: `awal,panjang,bacaan;…` (offset UTF-16 di ja, bacaan hiragana). Per kanji kalau
    Tatoeba memecah bacaannya, per kelompok kalau tidak. Bacaan kosong atau sama dengan tulisannya dilewati;
    None kalau tanpa transkripsi yang cocok atau tanpa kelompok."""
    if furigana is None or _plain(furigana) != ja:
        return None
    out, plain_pos, pos = [], 0, 0
    for m in _FURI.finditer(furigana):
        plain_pos += m.start() - pos
        base, rd = m.group(1), m.group(2).split("|")[1:]
        parts = list(zip(range(len(base)), [1] * len(base), rd)) if len(rd) == len(base) else [(0, len(base), "".join(rd))]
        for i, n, r in parts:
            r = kata_to_hira(r)
            text = base[i:i + n]
            if r and r != kata_to_hira(text):
                a = plain_pos + i
                out.append(f"{_u16(ja, a)},{_u16(ja, a + n) - _u16(ja, a)},{r}")
        plain_pos += len(base)
        pos = m.end()
    return ";".join(out) or None


def _u16(s: str, i: int) -> int:
    return len(s[:i].encode("utf-16-le")) // 2


def _py_range(ja: str, start: int, n: int) -> tuple[int, int] | None:
    """Rentang UTF-16 (start, n) di [ja] sebagai indeks Python (awal, akhir); None kalau di luar kalimat."""
    idx = [i for i in range(len(ja) + 1) if _u16(ja, i) in (start, start + n)]
    return (idx[0], idx[1]) if len(idx) == 2 else None


def romaji_span(ja: str, romaji: str, segs: list[tuple[int, int, int, int]], start: int, n: int,
                ) -> tuple[int, int] | None:
    """Rentang kata (start, n dalam UTF-16 di ja) di romaji, dalam UTF-16; None kalau tak ada segmennya."""
    r = _py_range(ja, start, n)
    if r is None:
        return None
    hit = [(ra, rz) for a, z, ra, rz in segs if a < r[1] and z > r[0]]
    if not hit:
        return None
    ra, rz = hit[0][0], hit[-1][1]
    return _u16(romaji, ra), _u16(romaji, rz) - _u16(romaji, ra)
