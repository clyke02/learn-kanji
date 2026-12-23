"""Unduh sumber data mentah ke data/raw/."""
import urllib.request
from pathlib import Path

SOURCES = {
    "kanjidic2.xml.gz": "http://ftp.edrdg.org/pub/Nihongo/kanjidic2.xml.gz",
    "kradzip.zip": "http://ftp.edrdg.org/pub/Nihongo/kradzip.zip",
    "JMdict_e.gz": "http://ftp.edrdg.org/pub/Nihongo/JMdict_e.gz",
    "kanjivg.xml.gz": "https://github.com/KanjiVG/kanjivg/releases/download/r20260714/kanjivg-20260714.xml.gz",
    "examples.utf.gz": "http://ftp.edrdg.org/pub/Nihongo/examples.utf.gz",
    **{f"{n}.tsv.bz2": f"https://downloads.tatoeba.org/exports/per_language/{p}/{n}.tsv.bz2"
       for p, n in (("jpn", "jpn_sentences"), ("ind", "ind_sentences"), ("jpn", "jpn-ind_links"), ("jpn", "jpn_transcriptions"))},
    "kanji.json": "https://raw.githubusercontent.com/davidluzgouveia/kanji-data/master/kanji.json",
    **{
        f"n{n}.csv": f"https://raw.githubusercontent.com/jamsinclair/open-anki-jlpt-decks/main/src/n{n}.csv"
        for n in (5, 4, 3, 2)
    },
}
TIMEOUT_S = 120


def _download(url: str, dest: Path) -> None:
    with urllib.request.urlopen(url, timeout=TIMEOUT_S) as resp:
        data = resp.read()
    dest.write_bytes(data)
    print(f"{dest.name}: {len(data):,} byte")


def _fetch(sources: dict[str, str], dest_dir: Path, force: bool) -> None:
    dest_dir.mkdir(parents=True, exist_ok=True)
    for name, url in sources.items():
        dest = dest_dir / name
        if dest.exists() and not force:
            continue
        _download(url, dest)


def fetch_all(raw_dir: Path, force: bool = False) -> None:
    from .fonts import FONT_SOURCES

    _fetch(SOURCES, raw_dir, force)
    _fetch(FONT_SOURCES, raw_dir / "fonts", force)
