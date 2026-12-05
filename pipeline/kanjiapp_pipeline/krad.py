"""Parser KRADFILE (EDRDG, CC BY-SA 4.0) dan bentuk tampil radikal.

KRADFILE memakai kanji pengganti untuk sebagian radikal (mis. 化 untuk 亻),
karena bentuk radikalnya tidak ada di JIS X 0208.
"""
import zipfile
from pathlib import Path

RADICAL_DISPLAY = {"化": "亻", "个": "人", "并": "丷", "刈": "刂", "込": "辶", "尚": "⺌",
    "忙": "忄", "扎": "扌", "汁": "氵", "犯": "犭", "艾": "艹", "邦": "阝", "阡": "阝",
    "老": "耂", "杰": "灬", "礼": "礻", "疔": "疒", "初": "衤", "買": "罒", "禹": "禸"}
RADICAL_NAMES_EN = {"亻": "person", "丷": "horns", "刂": "knife", "辶": "road, movement",
    "⺌": "small", "忄": "heart", "扌": "hand", "氵": "water", "犭": "beast", "艹": "grass",
    "阝": "village, hill", "耂": "old", "灬": "fire", "礻": "altar, spirit", "疒": "sickness",
    "衤": "clothing", "罒": "net", "禸": "track"}


def display_component(c: str) -> str:
    return RADICAL_DISPLAY.get(c, c)


def parse_kradfile(zip_path: Path) -> dict[str, tuple[str, ...]]:
    with zipfile.ZipFile(zip_path) as z:
        text = z.read("kradfile").decode("euc-jp", errors="replace")
    out: dict[str, tuple[str, ...]] = {}
    for line in text.splitlines():
        if not line or line.startswith("#") or " : " not in line:
            continue
        kanji, parts = line.split(" : ", 1)
        out[kanji.strip()] = tuple(parts.split())
    return out
