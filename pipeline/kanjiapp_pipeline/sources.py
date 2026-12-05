"""Unduh sumber data mentah ke data/raw/."""
import urllib.request
from pathlib import Path

SOURCES = {
    "kanjidic2.xml.gz": "http://ftp.edrdg.org/pub/Nihongo/kanjidic2.xml.gz",
    "kradzip.zip": "http://ftp.edrdg.org/pub/Nihongo/kradzip.zip",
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


def fetch_all(raw_dir: Path, force: bool = False) -> None:
    raw_dir.mkdir(parents=True, exist_ok=True)
    for name, url in SOURCES.items():
        dest = raw_dir / name
        if dest.exists() and not force:
            continue
        _download(url, dest)
