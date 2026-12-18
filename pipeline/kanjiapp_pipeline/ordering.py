"""Urutan belajar kanji/kosakata dan kanji mirip."""
import heapq

from .kana import has_kanji
from .kanjidic import KanjiInfo
from .krad import display_component
from .vocab import Vocab

MAX_SIMILAR = 3
MIN_JACCARD = 0.5
MAX_STROKE_DIFF = 2


def _comps(lit: str, components: dict[str, tuple[str, ...]]) -> set[str]:
    return {display_component(c) for c in components.get(lit, ())} - {lit}


def _key(info: KanjiInfo) -> tuple:
    return (info.freq is None, info.freq or 0, info.strokes, info.literal)


def learn_order(
    levels: dict[str, int],
    components: dict[str, tuple[str, ...]],
    info: dict[str, KanjiInfo],
) -> list[str]:
    order: list[str] = []
    for level in (5, 4, 3, 2, 1):
        members = {k for k, v in levels.items() if v == level}
        deps = {k: _comps(k, components) & members for k in members}
        users: dict[str, list[str]] = {k: [] for k in members}
        for k, ds in deps.items():
            for d in ds:
                users[d].append(k)
        indeg = {k: len(ds) for k, ds in deps.items()}
        ready = [(_key(info[k]), k) for k, n in indeg.items() if n == 0]
        heapq.heapify(ready)
        done: list[str] = []
        while ready:
            _, k = heapq.heappop(ready)
            done.append(k)
            for u in users[k]:
                indeg[u] -= 1
                if indeg[u] == 0:
                    heapq.heappush(ready, (_key(info[u]), u))
        if len(done) != len(members):
            stuck = sorted(members - set(done))
            raise ValueError(f"siklus komponen di level N{level}: {' '.join(stuck)}")
        order += done
    return order


def similar_kanji(
    levels: dict[str, int],
    components: dict[str, tuple[str, ...]],
    info: dict[str, KanjiInfo],
    order: list[str],
) -> dict[str, list[str]]:
    pos = {k: i for i, k in enumerate(order)}
    comps = {k: {display_component(c) for c in components.get(k, ())} for k in levels}
    out: dict[str, list[str]] = {}
    for a in levels:
        scored = []
        for b in levels:
            if a == b or not comps[a] or not comps[b]:
                continue
            shared = len(comps[a] & comps[b])
            diff = abs(info[a].strokes - info[b].strokes)
            if shared and shared / len(comps[a] | comps[b]) >= MIN_JACCARD and diff <= MAX_STROKE_DIFF:
                scored.append((-shared, diff, pos[b], b))
        out[a] = [b for *_, b in sorted(scored)[:MAX_SIMILAR]]
    return out


def vocab_order(vocab: list[Vocab], levels: dict[str, int], order: list[str]) -> list[str]:
    pos = {k: i for i, k in enumerate(order)}
    keyed = []
    for v in vocab:
        chars = [c for c in v.written if has_kanji(c) and c != "々"]
        if chars and all(c in levels for c in chars):
            keyed.append((-v.level, max(pos[c] for c in chars), v.id))
    return [vid for *_, vid in sorted(keyed)]
