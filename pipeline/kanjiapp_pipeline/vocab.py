"""Parser kosakata JLPT (tanos, lewat jamsinclair/open-anki-jlpt-decks)."""
import csv
import re
from dataclasses import dataclass
from pathlib import Path

from .kana import has_kanji

_PAREN = re.compile(r"\s*[(（][^)）]*[)）]")


@dataclass(frozen=True)
class Vocab:
    id: str
    written: str
    reading: str
    level: int
    meaning_en: str
    variants: str


def _split(s: str) -> list[str]:
    parts = ("".join(p.split()) for p in _PAREN.sub("", s).split(";"))
    return [p for p in parts if p]


def parse_vocab(paths: dict[int, Path]) -> list[Vocab]:
    by_id: dict[str, Vocab] = {}
    for level in sorted(paths, reverse=True):
        with open(paths[level], encoding="utf-8", newline="") as f:
            for row in csv.DictReader(f):
                writtens, readings = _split(row["expression"]), _split(row["reading"])
                if writtens and not writtens[0].endswith("する"):
                    # tanos kadang menulis kata benda する dengan bacaan berakhiran する (運転, うんてんする)
                    readings = [r[:-2] if r.endswith("する") and len(r) > 2 else r for r in readings]
                if not writtens or not readings or not has_kanji(writtens[0]):
                    continue
                vid = f"{writtens[0]}|{readings[0]}"
                if vid in by_id:
                    continue  # level yang lebih mudah sudah tersimpan
                by_id[vid] = Vocab(
                    id=vid,
                    written=writtens[0],
                    reading=readings[0],
                    level=level,
                    meaning_en=row["meaning"].strip(),
                    variants="; ".join(writtens[1:] + readings[1:]),
                )
    return list(by_id.values())
