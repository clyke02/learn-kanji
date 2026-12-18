"""Parser JMdict_e: semua kata untuk kamus (di luar jalur belajar)."""
import gzip
import xml.etree.ElementTree as ET
from dataclasses import dataclass, replace
from pathlib import Path

COMMON_PRI = {"news1", "ichi1", "spec1", "gai1"}


@dataclass(frozen=True)
class JmWord:
    id: str
    written: str
    reading: str
    variants: str
    meaning_en: str
    common: bool


def parse_jmdict(path: Path) -> list[JmWord]:
    words: list[JmWord] = []
    with gzip.open(path, "rb") as f:
        for _, el in ET.iterparse(f):
            if el.tag != "entry":
                continue
            kebs = [x.text for x in el.iterfind("k_ele/keb")]
            rebs = [x.text for x in el.iterfind("r_ele/reb")]
            if rebs:
                written, reading = (kebs or rebs)[0], rebs[0]
                senses = ["; ".join(g.text for g in s.iterfind("gloss") if g.text) for s in el.iterfind("sense")]
                pri = {x.text for x in el.iterfind("k_ele/ke_pri")} | {x.text for x in el.iterfind("r_ele/re_pri")}
                words.append(JmWord(
                    f"{written}|{reading}", written, reading,
                    "; ".join(x for x in kebs + rebs if x not in (written, reading)),
                    " / ".join(s for s in senses if s), bool(pri & COMMON_PRI)))
            el.clear()
    return words


def merge_jmdict(words: list[JmWord], taken_ids: set[str]) -> list[JmWord]:
    """Buang ID kata JLPT; entri dengan ID sama digabung, urutan file dipertahankan."""
    out: dict[str, JmWord] = {}
    for w in words:
        if w.id in taken_ids:
            continue
        prev = out.get(w.id)
        out[w.id] = w if prev is None else replace(
            prev, meaning_en=f"{prev.meaning_en} / {w.meaning_en}", common=prev.common or w.common)
    return list(out.values())
