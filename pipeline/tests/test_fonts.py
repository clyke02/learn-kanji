from pathlib import Path

import pytest
from fontTools.ttLib import TTFont

from kanjiapp_pipeline.fonts import build_fonts, charset

RAW_FONTS = Path(__file__).resolve().parents[2] / "data" / "raw" / "fonts"
pytestmark = pytest.mark.skipif(not (RAW_FONTS / "NotoSerifJP[wght].ttf").exists(),
                                reason="font mentah belum diunduh (fetch)")


def test_subset_has_needed_glyphs_only(tmp_path):
    build_fonts(RAW_FONTS, tmp_path, "休亻あア")
    cmap = TTFont(tmp_path / "NotoSerifJP-SemiBold.ttf").getBestCmap()
    assert ord("休") in cmap and ord("亻") in cmap and ord("鬱") not in cmap
    assert (tmp_path / "NotoSerifJP-SemiBold.ttf").stat().st_size < 200_000


def test_all_outputs_and_licenses(tmp_path):
    names = {p.name for p in build_fonts(RAW_FONTS, tmp_path, "休あ")}
    assert names == {"NotoSerifJP-Regular.ttf", "NotoSerifJP-SemiBold.ttf", "KleeOne-SemiBold.ttf",
                     "Literata-Regular.ttf", "Literata-SemiBold.ttf",
                     "OFL-NotoSerifJP.txt", "OFL-KleeOne.txt", "OFL-Literata.txt"}
    assert TTFont(tmp_path / "Literata-SemiBold.ttf")["OS/2"].usWeightClass == 600


def test_charset_includes_kana_and_db_chars(tmp_path, fixtures):
    from kanjiapp_pipeline.build_db import build_content_db
    db = tmp_path / "c.db"
    build_content_db(db, fixtures, tmp_path / "none", 1)
    cs = charset(db)
    assert {"休", "亻", "ゃ", "ヴ", "々", "A"} <= set(cs)


def test_kanji_charset_excludes_vocab_only_chars(tmp_path, fixtures):
    from kanjiapp_pipeline.build_db import build_content_db
    from kanjiapp_pipeline.fonts import kanji_charset
    db = tmp_path / "c.db"
    build_content_db(db, fixtures, tmp_path / "none", 1)
    ks = set(kanji_charset(db))
    assert {"休", "亻", "あ", "婚"} <= ks and "A" not in ks and "A" in charset(db)  # 婚 dari kata 結婚


def test_charsets_skip_rare_kanji_not_in_any_word(tmp_path, fixtures):
    from kanjiapp_pipeline.build_db import build_content_db
    from kanjiapp_pipeline.fonts import kanji_charset
    db = tmp_path / "c.db"
    build_content_db(db, fixtures, tmp_path / "none", 1)
    for cs in (charset(db), kanji_charset(db)):
        assert "凪" in cs and "朝" in cs and "一" in cs   # 凪/朝 dari kata 朝凪
        assert "鬱" in cs                                  # dari kata 鬱々
        assert "亀" not in cs                              # level 0, tidak ada di kata mana pun


def test_charset_includes_distractor_text(tmp_path, fixtures):
    import sqlite3
    from kanjiapp_pipeline.build_db import build_content_db
    db = tmp_path / "c.db"
    build_content_db(db, fixtures, tmp_path / "none", 1)
    texts = [t for (t,) in sqlite3.connect(db).execute("select text from vocab_distractor")]
    assert texts and set("".join(texts)) <= set(charset(db))


def test_charset_includes_sentence_text(tmp_path, fixtures):
    import sqlite3
    from kanjiapp_pipeline.build_db import build_content_db
    db = tmp_path / "c.db"
    build_content_db(db, fixtures, tmp_path / "none", 1)
    texts = [t for (t,) in sqlite3.connect(db).execute("select ja from sentence")]
    assert any("「" in t for t in texts)
    assert set("".join(texts)) <= set(charset(db))


def test_charset_includes_exam_underline(tmp_path, fixtures):
    from kanjiapp_pipeline.build_db import build_content_db
    db = tmp_path / "c.db"
    build_content_db(db, fixtures, tmp_path / "none", 1)
    assert "＿" in charset(db)  # perintah soal ujian: ＿＿の ことばは…
