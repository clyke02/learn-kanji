"""Parser KANJIDIC2 (EDRDG, CC BY-SA 4.0)."""
import gzip
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class KanjiInfo:
    literal: str
    strokes: int
    freq: int | None
    grade: int | None
    meanings_en: tuple[str, ...]
    on: tuple[str, ...]
    kun: tuple[str, ...]


def _int(el: ET.Element | None) -> int | None:
    return int(el.text) if el is not None and el.text else None


def parse_kanjidic(path: Path) -> dict[str, KanjiInfo]:
    out: dict[str, KanjiInfo] = {}
    with gzip.open(path, "rb") as f:
        for _, el in ET.iterparse(f, events=("end",)):
            if el.tag != "character":
                continue
            literal = el.findtext("literal")
            misc = el.find("misc")
            strokes = _int(misc.find("stroke_count")) if misc is not None else None
            on: list[str] = []
            kun: list[str] = []
            meanings: list[str] = []
            for rm in el.iterfind("reading_meaning/rmgroup"):
                for r in rm.iterfind("reading"):
                    if r.get("r_type") == "ja_on":
                        on.append(r.text)
                    elif r.get("r_type") == "ja_kun":
                        kun.append(r.text)
                meanings += [m.text for m in rm.iterfind("meaning") if m.get("m_lang") is None and m.text]
            if literal and strokes is not None:
                out[literal] = KanjiInfo(
                    literal=literal,
                    strokes=strokes,
                    freq=_int(misc.find("freq")),
                    grade=_int(misc.find("grade")),
                    meanings_en=tuple(meanings),
                    on=tuple(on),
                    kun=tuple(kun),
                )
            el.clear()
    return out
