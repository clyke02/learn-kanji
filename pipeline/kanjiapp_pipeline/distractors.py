"""Pengecoh pilihan ganda untuk kartu kosakata (spec 8.2)."""
from .kana import kata_to_hira, to_romaji
from .kanjidic import KanjiInfo
from .readings import TILDES, Candidates, align, reading_base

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
