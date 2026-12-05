"""Contoh kosakata per kanji (spec 6.2): maksimal n kata, level sama atau lebih mudah."""
from dataclasses import dataclass

from .kana import has_kanji
from .readings import align, build_candidates


@dataclass(frozen=True)
class ExampleCand:
    vocab_id: str
    unknown_kanji: bool      # ada kanji lain di kata ini yang diperkenalkan sesudah kanji ini
    length: int
    order: int               # posisi di vocab_order
    reading: str | None      # segmen bacaan kanji ini di kata; None kalau tidak terjajar


def rank_examples(cands: list[ExampleCand], n: int = 3) -> list[str]:
    ranked = sorted(cands, key=lambda c: (c.unknown_kanji, c.length, c.order, c.vocab_id))
    picked: list[ExampleCand] = []
    seen: set[str | None] = set()
    for c in ranked:  # putaran 1: setiap bacaan terwakili dulu
        if len(picked) < n and c.reading not in seen:
            picked.append(c)
            seen.add(c.reading)
    for c in ranked:  # putaran 2: isi sisa slot
        if len(picked) < n and c not in picked:
            picked.append(c)
    return [c.vocab_id for c in sorted(picked, key=ranked.index)]


def kanji_examples(d, n: int = 3) -> dict[str, list[str]]:
    pos = {k: i for i, k in enumerate(d.order)}
    vpos = {vid: i for i, vid in enumerate(d.vocab_order)}
    cands_table = build_candidates(d.kanji)
    by_kanji: dict[str, list[ExampleCand]] = {k: [] for k in d.order}
    for v in d.vocab:
        if v.id not in vpos:
            continue
        chars = [ch for ch in v.written if has_kanji(ch) and ch != "々"]
        segs = align(v.written, v.reading, cands_table)
        for k in dict.fromkeys(chars):
            if v.level < d.levels[k]:
                continue
            seg = next((s for i, s in segs if v.written[i] == k), None) if segs else None
            by_kanji[k].append(ExampleCand(
                v.id, any(pos[ch] > pos[k] for ch in chars), len(v.written), vpos[v.id], seg))
    return {k: rank_examples(cs, n) for k, cs in by_kanji.items()}
