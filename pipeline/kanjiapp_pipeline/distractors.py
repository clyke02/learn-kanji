"""Pengecoh pilihan ganda untuk kartu kosakata (spec 8.2)."""
from .kana import has_kanji, kata_to_hira, to_romaji
from .kanjidic import KanjiInfo
from .readings import TILDES, Candidates, align, build_candidates, reading_base

SOKUON_NEXT = "かきくけこさしすせそたちつてとぱぴぷぺぽ"
_SMALL_START = "ぁぃぅぇぉっゃゅょゎん"
_I_ROW = "きしちにひみりぎじびぴ"
_YOON = {"ゃ": "や", "ゅ": "ゆ", "ょ": "よ", "や": "ゃ", "ゆ": "ゅ", "よ": "ょ"}
_VOICE: dict[str, str] = {}
for _plain, _voiced in zip("かきくけこさしすせそたてと", "がぎぐげござじずぜぞだでど"):
    _VOICE[_plain], _VOICE[_voiced] = _voiced, _plain
for _plain, _b, _p in zip("はひふへほ", "ばびぶべぼ", "ぱぴぷぺぽ"):
    _VOICE[_plain] = _b + _p
    _VOICE[_b] = _VOICE[_p] = _plain
_VOICE["ぢ"], _VOICE["づ"] = "ち", "つ"


def _vowel(prefix: str) -> str:
    return to_romaji(prefix)[-1:] if prefix else ""


def _ok(m: str) -> bool:
    if not m or m[0] in _SMALL_START or m.endswith("っ"):
        return False
    return all(m[i + 1] in SOKUON_NEXT for i, ch in enumerate(m[:-1]) if ch == "っ")


def reading_mutations(h: str) -> list[str]:
    """Mutasi bunyi satu langkah: dakuten, sokuon, vokal panjang, yōon (urut posisi, lalu jenis)."""
    out: list[str] = []
    for i, ch in enumerate(h):
        cands = [h[:i] + v + h[i + 1:] for v in _VOICE.get(ch, "")]
        if ch == "っ":
            cands.append(h[:i] + h[i + 1:])
        elif i > 0 and ch in SOKUON_NEXT and h[i - 1] not in "っん":
            cands.append(h[:i] + "っ" + h[i:])
        if i > 0 and ((ch == "う" and _vowel(h[:i]) in ("o", "u")) or (ch == "い" and _vowel(h[:i]) == "e")):
            cands.append(h[:i] + h[i + 1:])
        nxt = h[i + 1:i + 2]
        if ch not in "っん" and nxt not in ("ゃ", "ゅ", "ょ"):
            long = {"o": "う", "u": "う", "e": "い"}.get(_vowel(h[:i + 1]))
            if long and nxt != long:
                cands.append(h[:i + 1] + long + h[i + 1:])
        if ch in _YOON and i > 0 and h[i - 1] in _I_ROW:
            cands.append(h[:i] + _YOON[ch] + h[i + 1:])
        for m in cands:
            if m != h and m not in out and _ok(m):
                out.append(m)
    return out


def reading_swaps(written: str, reading: str, cands: Candidates, kanji: dict[str, KanjiInfo]) -> list[str]:
    """Segmen satu kanji diganti dengan bacaan lain kanji itu (学校 がっこう -> がくこう)."""
    segs = align(written, reading, cands)
    if segs is None:
        return []
    r = kata_to_hira("".join(ch for ch in reading if ch not in TILDES))
    seg_at = dict(segs)
    out: list[str] = []
    j = 0
    for idx, ch in enumerate(written):
        if ch in TILDES:
            continue
        if idx not in seg_at:
            j += 1
            continue
        seg = seg_at[idx]
        info = kanji.get(ch)
        for kind, readings in ((("on", info.on), ("kun", info.kun)) if info else ()):
            for rd in readings:
                base = reading_base(rd, kind)
                cand = r[:j] + base + r[j + len(seg):]
                if base and base != seg and cand not in out:
                    out.append(cand)
        j += len(seg)
    return out


def pick(primary: list[list[str]], fallback: list[str], invalid: set[str], n: int = 3) -> list[str]:
    """Ambil bergiliran dari tiap daftar primary, lalu dari fallback kalau masih kurang."""
    out: list[str] = []

    def take(x: str) -> None:
        if len(out) < n and x not in invalid and x not in out:
            out.append(x)

    for k in range(max((len(p) for p in primary), default=0)):
        for p in primary:
            if k < len(p):
                take(p[k])
    for x in fallback:
        take(x)
    return out


def homophone_index(cands: Candidates, order: list[str]) -> dict[str, list[str]]:
    """Varian bacaan -> kanji N5–N2 yang memilikinya, urut learn_order."""
    idx: dict[str, list[str]] = {}
    for k in order:
        for variant in cands.get(k, {}):
            idx.setdefault(variant, []).append(k)
    return idx


def _is_kanji(ch: str) -> bool:
    return has_kanji(ch) and ch != "々"


def writing_swaps(written: str, reading: str, cands: Candidates, similar: dict[str, list[str]],
                  by_reading: dict[str, list[str]]) -> list[str]:
    """Kanji diganti kanji mirip (semua posisi), lalu kanji homofon segmen itu."""
    out: list[str] = []

    def add(i: int, k: str) -> None:
        cand = written[:i] + k + written[i + 1:]
        if k != written[i] and cand not in out:
            out.append(cand)

    for i, ch in enumerate(written):
        if _is_kanji(ch):
            for s in similar.get(ch, []):
                add(i, s)
    for i, seg in align(written, reading, cands) or []:
        if _is_kanji(written[i]):
            for k in by_reading.get(seg, []):
                add(i, k)
    return out


NEAREST_LIMIT = 20


def nearest_kanji_swaps(written: str, order: list[str]) -> list[str]:
    """Cadangan: kanji terakhir di kata diganti kanji di urutan p+1, p-1, p+2, p-2, …"""
    i = next((i for i in range(len(written) - 1, -1, -1) if _is_kanji(written[i]) and written[i] in order), None)
    if i is None:
        return []
    p = order.index(written[i])
    out: list[str] = []
    step = 1
    while len(out) < NEAREST_LIMIT and (p + step < len(order) or p - step >= 0):
        for q in (p + step, p - step):
            if 0 <= q < len(order) and len(out) < NEAREST_LIMIT:
                out.append(written[:i] + order[q] + written[i + 1:])
        step += 1
    return out


def plain_reading(reading: str) -> str:
    """Hiragana tanpa ～, untuk membandingkan bacaan."""
    return kata_to_hira("".join(ch for ch in reading if ch not in TILDES))


FALLBACK_LIMIT = 12


def build_distractors(d) -> dict[str, dict[str, list[str]]]:
    """{vocab_id: {"baca": [3], "tulis": [3]}} untuk setiap kata di jalur belajar."""
    cands = build_candidates(d.kanji)
    by_reading = homophone_index(cands, d.order)
    readings_of: dict[str, set[str]] = {}
    writings_of: dict[str, set[str]] = {}
    for v in d.vocab:
        readings_of.setdefault(v.written, set()).add(plain_reading(v.reading))
        writings_of.setdefault(plain_reading(v.reading), set()).add(v.written)
    by_id = {v.id: v for v in d.vocab}
    by_len: dict[int, list[str]] = {}
    for vid in d.vocab_order:
        h = plain_reading(by_id[vid].reading)
        by_len.setdefault(len(h), []).append(h)

    def fallback_readings(h: str) -> list[str]:
        out: list[str] = []
        for delta in range(0, max(by_len, default=0) + 1):
            for n in dict.fromkeys((len(h) - delta, len(h) + delta)):
                out += [x for x in by_len.get(n, []) if x != h and x not in out][:FALLBACK_LIMIT]
            if len(out) >= FALLBACK_LIMIT:
                break
        return out

    result: dict[str, dict[str, list[str]]] = {}
    for vid in d.vocab_order:
        v = by_id[vid]
        h = plain_reading(v.reading)
        variants = [x for x in v.variants.split("; ") if x]
        bad_baca = {h} | readings_of[v.written] | {plain_reading(x) for x in variants if not has_kanji(x)}
        pre = v.reading[0] if v.reading[0] in TILDES else ""
        suf = v.reading[-1] if v.reading[-1] in TILDES else ""
        if pre and h:
            bad_baca |= {x + h[1:] for x in _VOICE.get(h[0], "")}  # ～本: ～ぼん/～ぽん juga sah
        baca = pick([reading_swaps(v.written, v.reading, cands, d.kanji), reading_mutations(h)],
                    fallback_readings(h), bad_baca)
        bad_tulis = {v.written} | writings_of[h] | {x for x in variants if has_kanji(x)}
        tulis = pick([writing_swaps(v.written, v.reading, cands, d.similar, by_reading)],
                     nearest_kanji_swaps(v.written, d.order), bad_tulis)
        result[vid] = {"baca": [pre + x + suf for x in baca], "tulis": tulis}
    return result
