import gzip

import pytest

from kanjiapp_pipeline.strokes import normalize_path, parse_kanjivg


def test_normalize_absolute_cubic():
    assert normalize_path("M54.5,15.79C54.5,21.86 54.21,71.28 54.21,76.34") == \
        "M54.5,15.79 C54.5,21.86 54.21,71.28 54.21,76.34"


def test_normalize_relative_and_repeated():
    # c berulang tanpa huruf: dua segmen, masing-masing relatif ke ujung segmen sebelumnya
    assert normalize_path("M10,10c1,0 2,0 3,0 1,1 2,2 3,3") == \
        "M10,10 C11,10 12,10 13,10 C14,11 15,12 16,13"


def test_normalize_smooth_reflects_previous_control():
    # S: kontrol 1 = pantulan kontrol 2 sebelumnya (12,10) terhadap (13,10) = (14,10)
    assert normalize_path("M10,10C11,10 12,10 13,10S16,12 17,13") == \
        "M10,10 C11,10 12,10 13,10 C14,10 16,12 17,13"
    assert normalize_path("M10,10c1,0 2,0 3,0s3,2 4,3") == \
        "M10,10 C11,10 12,10 13,10 C14,10 16,12 17,13"


def test_normalize_smooth_without_previous_cubic_uses_current_point():
    assert normalize_path("m5,5s1,1 2,2") == "M5,5 C5,5 6,6 7,7"


def test_normalize_number_forms():
    # ".333", "1.5.5" (dua angka), pembulatan 2 desimal, -0 jadi 0
    assert normalize_path("M1.5.5c-0.001,0 .333,0 1,0") == "M1.5,0.5 C1.5,0.5 1.83,0.5 2.5,0.5"


def test_normalize_multiline_whitespace():
    assert normalize_path("M1,1 c 0,1\n 0,2 0,3") == "M1,1 C1,2 1,3 1,4"


@pytest.mark.parametrize("d", ["M1,1L2,2", "M1,1C1,1 2,2", "M1,1C1,1 2,2 3,3M4,4C4,4 5,5 6,6", "C1,1 2,2 3,3", "M1,1"])
def test_normalize_rejects_unsupported(d):
    with pytest.raises(ValueError):
        normalize_path(d)


def test_parse_kanjivg_orders_strokes_and_skips_variants(tmp_path):
    xml = """<?xml version="1.0" encoding="UTF-8"?>
<kanjivg xmlns:kvg='http://kanjivg.tagaini.net'>
<kanji id="kvg:kanji_05341">
<g id="kvg:05341" kvg:element="十">
  <path id="kvg:05341-s2" d="M3,3c0,0 1,1 2,2"/>
  <g id="kvg:05341-g1"><path id="kvg:05341-s1" d="M1,1c0,0 1,1 2,2"/></g>
</g>
</kanji>
<kanji id="kvg:kanji_05341-Kaisho">
<g id="kvg:05341-Kaisho"><path id="kvg:05341-Kaisho-s1" d="M9,9c0,0 1,1 2,2"/></g>
</kanji>
</kanjivg>
"""
    p = tmp_path / "kanjivg.xml.gz"
    with gzip.open(p, "wt", encoding="utf-8") as f:
        f.write(xml)
    assert parse_kanjivg(p) == {"十": ["M1,1c0,0 1,1 2,2", "M3,3c0,0 1,1 2,2"]}
