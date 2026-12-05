"""Bacaan utama kanji lewat penjajaran furigana pada kosakata.

Bacaan dianggap "utama" kalau dipakai di minimal satu kosakata N5–N2.
"""
from collections import defaultdict

from .kana import has_kanji, kata_to_hira
from .kanjidic import KanjiInfo
from .vocab import Vocab

TILDES = "～〜"
_SOKUON_END = "つくちき"
_RENDAKU = {
    "か": "が", "き": "ぎ", "く": "ぐ", "け": "げ", "こ": "ご",
    "さ": "ざ", "し": "じ", "す": "ず", "せ": "ぜ", "そ": "ぞ",
    "た": "だ", "ち": "ぢじ", "つ": "づず", "て": "で", "と": "ど",
    "は": "ばぱ", "ひ": "びぴ", "ふ": "ぶぷ", "へ": "べぺ", "ほ": "ぼぽ",
}
# akhiran bentuk kamus -> bentuk -masu (入る -> 入り), untuk okurigana yang tidak ditulis
_U_TO_I = {"う": "い", "く": "き", "ぐ": "ぎ", "す": "し", "つ": "ち", "ぬ": "に", "ぶ": "び", "む": "み", "る": "り"}

Candidates = dict[str, dict[str, list[tuple[str, str]]]]


def _base(reading: str, kind: str) -> str:
    stem = reading.split(".", 1)[0] if kind == "kun" else reading
    return kata_to_hira(stem.replace("-", ""))


def reading_variants(reading: str, kind: str) -> set[str]:
    base = _base(reading, kind)
    if not base:
        return set()
    forms = {base}
    if base[-1] in _SOKUON_END and len(base) > 1:
        forms.add(base[:-1] + "っ")
    if kind == "kun" and "." in reading:
        full = kata_to_hira(reading.replace(".", "").replace("-", ""))
        forms.add(full)
        if full[-1] in _U_TO_I:
            forms.add(full[:-1] + _U_TO_I[full[-1]])
    for f in list(forms):
        for voiced in _RENDAKU.get(f[0], ""):
            forms.add(voiced + f[1:])
    return forms


def build_candidates(kanji: dict[str, KanjiInfo]) -> Candidates:
    cands: Candidates = {}
    for lit, info in kanji.items():
        table: dict[str, list[tuple[str, str]]] = defaultdict(list)
        for kind, readings in (("on", info.on), ("kun", info.kun)):
            for r in readings:
                for v in reading_variants(r, kind):
                    table[v].append((kind, r))
        cands[lit] = dict(table)
    return cands


def align(written: str, reading: str, cands: Candidates) -> list[tuple[int, str]] | None:
    r = kata_to_hira("".join(ch for ch in reading if ch not in TILDES))

    def dfs(i: int, j: int, prev: str | None) -> list[tuple[int, str]] | None:
        if i == len(written):
            return [] if j == len(r) else None
        c = written[i]
        if c in TILDES:
            return dfs(i + 1, j, prev)
        if c == "々" or has_kanji(c):
            owner = prev if c == "々" else c
            table = cands.get(owner) if owner else None
            if not table:
                return None
            for v in sorted(table, key=lambda x: (-len(x), x)):
                if r.startswith(v, j):
                    rest = dfs(i + 1, j + len(v), owner)
                    if rest is not None:
                        return [(i, v)] + rest
            return None
        if j < len(r) and r[j] == kata_to_hira(c):
            return dfs(i + 1, j + 1, prev)
        return None

    return dfs(0, 0, None)


def _owner(written: str, i: int) -> str:
    while written[i] == "々" and i > 0:
        i -= 1
    return written[i]


def _okurigana(reading: str) -> str:
    return reading.split(".", 1)[1].replace("-", "") if "." in reading else ""


def _pick(matches: list[tuple[str, str]], seg: str, follow: str) -> list[tuple[str, str]]:
    """Pilih bacaan paling spesifik yang menjelaskan satu segmen."""
    fitting = []
    for kind, orig in matches:
        oku = _okurigana(orig) if kind == "kun" else ""
        absorbed = len(seg) > len(_base(orig, kind))  # okurigana ikut di segmen (入口)
        if not oku or absorbed or follow.startswith(oku):
            fitting.append((kind, orig))
    exact = [m for m in fitting if _base(m[1], m[0]) == seg]
    pool = exact or fitting
    with_oku = [m for m in pool if m[0] == "kun" and _okurigana(m[1]) and follow.startswith(_okurigana(m[1]))]
    if with_oku:
        longest = max(len(_okurigana(m[1])) for m in with_oku)
        pool = [m for m in with_oku if len(_okurigana(m[1])) == longest]
    plain = [m for m in pool if not m[1].startswith("-")]
    return plain or pool


def primary_readings(
    kanji: dict[str, KanjiInfo],
    vocab: list[Vocab],
    all_kanji: dict[str, KanjiInfo] | None = None,
) -> dict[str, set[tuple[str, str]]]:
    """`kanji` = kanji yang diberi bacaan utama; `all_kanji` dipakai untuk penjajaran."""
    cands = build_candidates(all_kanji if all_kanji is not None else kanji)
    credits: dict[str, set[tuple[str, str]]] = defaultdict(set)
    for v in vocab:
        res = align(v.written, v.reading, cands)
        if res is None:
            continue
        for i, seg in res:
            owner = _owner(v.written, i)
            if owner not in kanji:
                continue
            follow = kata_to_hira(v.written[i + 1:])
            credits[owner].update(_pick(cands[owner][seg], seg, follow))
    out: dict[str, set[tuple[str, str]]] = {}
    for lit, info in kanji.items():
        if credits.get(lit):
            out[lit] = set(credits[lit])
        else:
            fb = set()
            if info.on:
                fb.add(("on", info.on[0]))
            if info.kun:
                fb.add(("kun", info.kun[0]))
            out[lit] = fb
    return out
