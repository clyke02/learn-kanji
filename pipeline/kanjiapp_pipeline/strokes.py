"""Path goresan KanjiVG: dibaca urut nomor goresan, lalu dinormalkan ke M/C absolut."""
import gzip
import re
import xml.etree.ElementTree as ET
from pathlib import Path

_TOKEN = re.compile(r"[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)")
_ARITY = {"c": 6, "s": 4}
_NUM = r"-?\d+(?:\.\d+)?"
_PAIR = rf"{_NUM},{_NUM}"
# Format yang disimpan di content.db dan dibaca aplikasi.
NORMALIZED = re.compile(rf"M{_PAIR}(?: C{_PAIR} {_PAIR} {_PAIR})+")


def _fmt(v: float) -> str:
    s = f"{round(v, 2):.2f}".rstrip("0").rstrip(".")
    return "0" if s == "-0" else s


def normalize_path(d: str) -> str:
    """`M m C c S s` (koordinat boleh berulang tanpa huruf) -> `M x,y C x1,y1 x2,y2 x,y ...` absolut."""
    tokens = _TOKEN.findall(d)
    if len(tokens) < 3 or tokens[0] not in "Mm":
        raise ValueError(f"path harus diawali M: {d!r}")
    x, y = float(tokens[1]), float(tokens[2])
    out = [f"M{_fmt(x)},{_fmt(y)}"]
    prev_c2: tuple[float, float] | None = None
    i, cmd = 3, None
    while i < len(tokens):
        if tokens[i].isalpha():
            cmd = tokens[i]
            i += 1
            if cmd.lower() not in _ARITY:
                raise ValueError(f"perintah {cmd} tidak didukung: {d!r}")
        elif cmd is None:
            raise ValueError(f"koordinat setelah M tanpa perintah: {d!r}")
        n = _ARITY[cmd.lower()]
        nums = tokens[i:i + n]
        if len(nums) < n or any(t.isalpha() for t in nums):
            raise ValueError(f"jumlah angka untuk {cmd} tidak pas: {d!r}")
        i += n
        v = [float(t) for t in nums]
        if cmd.islower():
            v = [c + (x if k % 2 == 0 else y) for k, c in enumerate(v)]
        if cmd.lower() == "s":
            c1 = (2 * x - prev_c2[0], 2 * y - prev_c2[1]) if prev_c2 else (x, y)
            v = [*c1, *v]
        out.append(f"C{_fmt(v[0])},{_fmt(v[1])} {_fmt(v[2])},{_fmt(v[3])} {_fmt(v[4])},{_fmt(v[5])}")
        prev_c2, (x, y) = (v[2], v[3]), (v[4], v[5])
    if len(out) == 1:
        raise ValueError(f"path tanpa segmen: {d!r}")
    return " ".join(out)


def parse_kanjivg(path: Path) -> dict[str, list[str]]:
    """Karakter -> `d` mentah tiap goresan, urut `-sN`. Entri varian (`kvg:kanji_XXXXX-...`) dilewati."""
    out: dict[str, list[str]] = {}
    with gzip.open(path, "rb") as f:
        root = ET.parse(f).getroot()
    for k in root.iter("kanji"):
        code = k.get("id", "").removeprefix("kvg:kanji_")
        if "-" in code:
            continue
        paths = [(int(p.get("id").rsplit("-s", 1)[1]), p.get("d")) for p in k.iter("path")]
        out[chr(int(code, 16))] = [d for _, d in sorted(paths)]
    return out
