"""Salin content.db, versi konten, font, dan lisensi font ke folder aset aplikasi Flutter."""
import shutil
import sqlite3
from pathlib import Path


def export_app_assets(build_dir: Path, app_dir: Path) -> list[Path]:
    assets = app_dir / "assets"
    fonts, licenses = assets / "fonts", assets / "licenses"
    for d in (fonts, licenses):
        d.mkdir(parents=True, exist_ok=True)
    src = build_dir / "content.db"
    if not src.exists():  # sqlite3.connect akan membuat file kosong dan galatnya membingungkan
        raise FileNotFoundError(f"{src} tidak ada. Jalankan build dulu sampai tanpa pelanggaran.")
    with sqlite3.connect(src) as c:
        version = c.execute("select value from meta where key='content_version'").fetchone()[0]
    out = [Path(shutil.copyfile(src, assets / "content.db"))]
    ver = assets / "content_version.txt"
    ver.write_text(str(version), encoding="utf-8")
    out.append(ver)
    for f in sorted((build_dir / "fonts").glob("*.ttf")):
        out.append(Path(shutil.copyfile(f, fonts / f.name)))
    for f in sorted((build_dir / "fonts").glob("OFL-*.txt")):
        out.append(Path(shutil.copyfile(f, licenses / f.name)))
    return out
