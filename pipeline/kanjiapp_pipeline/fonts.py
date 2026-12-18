"""Font bundel (semua OFL): instance statis + subset ke karakter yang dipakai."""
import shutil
import sqlite3
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

from .kana import has_kanji

GF = "https://raw.githubusercontent.com/google/fonts/main/ofl"
FONT_SOURCES = {
    "NotoSerifJP[wght].ttf": f"{GF}/notoserifjp/NotoSerifJP%5Bwght%5D.ttf",
    "OFL-NotoSerifJP.txt": f"{GF}/notoserifjp/OFL.txt",
    "KleeOne-SemiBold.ttf": f"{GF}/kleeone/KleeOne-SemiBold.ttf",
    "OFL-KleeOne.txt": f"{GF}/kleeone/OFL.txt",
    "Literata[opsz,wght].ttf": f"{GF}/literata/Literata%5Bopsz,wght%5D.ttf",
    "OFL-Literata.txt": f"{GF}/literata/OFL.txt",
}
EXTRA_CHARS = "々ー・、。「」（）～〜＿"
LITERATA_OPSZ = 14


def _shown_kanji(conn: sqlite3.Connection) -> set[str]:
    """Kanji jalur, kanji di kata mana pun, dan komponen keduanya. Kanji level 0 di luar kata
    memakai font bawaan Android (spec 4.5)."""
    shown = {k for (k,) in conn.execute("SELECT literal FROM kanji WHERE level > 0")}
    for (w,) in conn.execute("SELECT written FROM vocab"):
        shown.update(c for c in w if has_kanji(c))
    comps = {c for k, c in conn.execute("SELECT literal, component FROM kanji_component") if k in shown}
    return shown | comps


def charset(db_path: Path) -> str:
    chars: set[str] = set(EXTRA_CHARS)
    chars.update(chr(c) for c in range(0x3040, 0x3100))
    chars.update(chr(c) for c in range(0x20, 0x7F))
    conn = sqlite3.connect(db_path)
    try:
        chars |= _shown_kanji(conn)
        for sql in ("SELECT kana FROM kanji_reading JOIN kanji USING(literal) WHERE level > 0",
                    "SELECT written FROM vocab", "SELECT reading FROM vocab", "SELECT text FROM vocab_distractor",
                    "SELECT ja FROM sentence"):
            for (text,) in conn.execute(sql):
                chars.update(text)
    finally:
        conn.close()
    return "".join(sorted(chars))


def _subset(font: TTFont, chars: str) -> None:
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    s = subset.Subsetter(options=opts)
    s.populate(text=chars)
    s.subset(font)


def _static(src: Path, axes: dict, chars: str | None, dest: Path, weight: int) -> Path:
    font = TTFont(src)
    if chars is not None:
        _subset(font, chars)  # subset dulu: instancer jauh lebih cepat pada font kecil
    font = instancer.instantiateVariableFont(font, axes, updateFontNames=False)
    font["OS/2"].usWeightClass = weight
    font.save(dest)
    return dest


def kanji_charset(db_path: Path) -> str:
    """Karakter untuk Klee One: kanji dan komponennya, tanpa teks lain."""
    chars: set[str] = set(EXTRA_CHARS)
    chars.update(chr(c) for c in range(0x3040, 0x3100))
    conn = sqlite3.connect(db_path)
    try:
        chars |= _shown_kanji(conn)
    finally:
        conn.close()
    return "".join(sorted(chars))


def build_fonts(raw_fonts: Path, out_dir: Path, chars: str, klee_chars: str | None = None) -> list[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    noto = raw_fonts / "NotoSerifJP[wght].ttf"
    lit = raw_fonts / "Literata[opsz,wght].ttf"
    made = [
        _static(noto, {"wght": 400}, chars, out_dir / "NotoSerifJP-Regular.ttf", 400),
        _static(noto, {"wght": 600}, chars, out_dir / "NotoSerifJP-SemiBold.ttf", 600),
        _static(lit, {"wght": 400, "opsz": LITERATA_OPSZ}, None, out_dir / "Literata-Regular.ttf", 400),
        _static(lit, {"wght": 600, "opsz": LITERATA_OPSZ}, None, out_dir / "Literata-SemiBold.ttf", 600),
    ]
    klee = TTFont(raw_fonts / "KleeOne-SemiBold.ttf")
    _subset(klee, klee_chars if klee_chars is not None else chars)
    klee.save(out_dir / "KleeOne-SemiBold.ttf")
    made.append(out_dir / "KleeOne-SemiBold.ttf")
    for lic in ("OFL-NotoSerifJP.txt", "OFL-KleeOne.txt", "OFL-Literata.txt"):
        made.append(Path(shutil.copy(raw_fonts / lic, out_dir / lic)))
    return made
