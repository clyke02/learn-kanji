import pytest

from make_fixtures import KANJI, LEVELS, write_all
from kanjiapp_pipeline.build_db import load_pipeline_data
from kanjiapp_pipeline.distractors import (build_distractors, component_neighbors, nearest_kanji_swaps, pick,
                                           reading_mutations, similar_readings,
                                           reading_swaps, writing_swaps)
from kanjiapp_pipeline.kanjidic import KanjiInfo
from kanjiapp_pipeline.readings import build_candidates

INFO = {k: KanjiInfo(k, s, f, g, tuple(m), tuple(on), tuple(kun)) for k, (s, f, g, on, kun, m) in KANJI.items()}
CANDS = build_candidates(INFO)
SOKUON_NEXT = "かきくけこさしすせそたちつてとぱぴぷぺぽ"


def test_mutations_exact():
    assert reading_mutations("からだ") == ["がらだ", "からた"]


@pytest.mark.parametrize("h,expected", [
    ("がっこう", {"かっこう", "がこう", "がっこ"}),
    ("きょう", {"ぎょう", "きよう", "きょ"}),
    ("せんせい", {"ぜんせい", "せんぜい", "せんせ"}),
])
def test_mutations_include(h, expected):
    out = reading_mutations(h)
    assert expected <= set(out) and h not in out and len(out) == len(set(out))


def test_mutations_phonotactics():
    for h in ("がっこう", "きょう", "せんせい", "やすむ", "からだ", "しんぶん"):
        for m in reading_mutations(h):
            assert m[0] not in "っんゃゅょ" and not m.endswith("っ"), m
            assert all(m[i + 1] in SOKUON_NEXT for i, ch in enumerate(m) if ch == "っ"), m


def test_reading_swaps():
    assert reading_swaps("学校", "がっこう", CANDS, INFO) == ["がくこう", "がっきょう"]
    assert reading_swaps("大人", "おとな", CANDS, INFO) == []


def test_pick():
    assert pick([["a", "b"], ["c"], ["d", "e"]], [], {"b"}) == ["a", "c", "d"]
    assert pick([["x", "x"], []], ["y", "z", "w"], set()) == ["x", "y", "z"]
    assert pick([[]], ["y"], set()) == ["y"]


def test_writing_swaps_and_nearest():
    out = writing_swaps("学校", "がっこう", CANDS, {"学": ["字"], "校": ["柱"]}, {"がっ": ["学"], "こう": ["校", "高", "工"]})
    assert out == ["字校", "学柱", "学高", "学工"]
    assert nearest_kanji_swaps("大きい", ["木", "人", "大", "本"]) == ["本きい", "人きい", "木きい"]


EXTRA = {5: "人,ひと,person,JLPT JLPT_N5,x1\n人,にん,counter for people,JLPT JLPT_N5,x2\n"
            "本,もと,origin,JLPT JLPT_N5,x3\n元,もと,origin,JLPT JLPT_N5,x4\n"
            "～本,～ほん,counter for long objects,JLPT JLPT_N5,x5\n大人,おとな,adult,JLPT JLPT_N5,x6\n"}


@pytest.fixture
def dis(tmp_path):
    kanji = dict(KANJI, 元=(4, 192, 2, ["ゲン", "ガン"], ["もと"], ["origin"]))
    raw = write_all(tmp_path / "raw", kanji=kanji, levels=dict(LEVELS, 元=5), extra=EXTRA)
    return build_distractors(load_pipeline_data(raw))


def test_never_a_valid_answer(dis):
    assert "にん" not in dis["人|ひと"]["baca"] and "ひと" not in dis["人|にん"]["baca"]
    assert "元" not in dis["本|もと"]["tulis"] and "本" not in dis["元|もと"]["tulis"]


def test_three_distinct_each(dis):
    for vid, x in dis.items():
        for kind in ("baca", "tulis"):
            assert len(x[kind]) == 3 == len(set(x[kind])), (vid, kind, x[kind])


def test_tilde_kept(dis):
    assert not {"～ぼん", "～ぽん"} & set(dis["～本|～ほん"]["baca"])
    assert all(r.startswith("～") and r[1:] and all("\u3041" <= ch <= "\u309f" for ch in r[1:]) for r in dis["～本|～ほん"]["baca"])
    assert all(w.startswith("～") for w in dis["～本|～ほん"]["tulis"])


def test_unaligned_word_uses_fallback(dis):
    assert len(dis["大人|おとな"]["baca"]) == 3 and len(dis["大人|おとな"]["tulis"]) == 3


def test_reading_swaps_on_segment_uses_on_readings_only():
    assert reading_swaps("学校", "がっこう", CANDS, INFO, primary={}) == ["がくこう", "がっきょう"]
    assert reading_swaps("休む", "やすむ", CANDS, INFO, primary={}) == ["きゅうむ"]  # segmen kun boleh diganti on


def test_reading_swaps_primary_readings_only():
    primary = {"大": {("on", "ダイ"), ("kun", "おお.きい")}}
    assert reading_swaps("大きい", "おおきい", CANDS, INFO, primary=primary) == ["だいきい"]


@pytest.mark.parametrize("h,bad", [("せんせい", "せいんせい"), ("でんち", "でいんち"), ("よっつ", "ようっつ")])
def test_no_long_vowel_before_n_or_sokuon(h, bad):
    assert bad not in reading_mutations(h)


def test_mutations_removals_first():
    assert reading_mutations("しゅうかん")[0] == "しゅかん"


def test_component_neighbors():
    comps = {"休": ["亻", "木"], "体": ["亻", "木", "一"], "本": ["一", "木"], "木": ["木"], "人": ["人"]}
    strokes = {"休": 6, "体": 7, "本": 5, "木": 4, "人": 2}
    assert component_neighbors(comps, strokes, ["木", "人", "本", "休", "体"])["休"] == ["体", "本", "木"]


def test_sokuon_swaps_with_tsu_ku():
    assert {"がつこう", "がくこう"} <= set(reading_mutations("がっこう"))


@pytest.mark.parametrize("h,bad", [("はったつ", "はったっつ"), ("しゅうかい", "しゅうっかい"), ("かいせつ", "かいっせつ")])
def test_no_unnatural_sokuon(h, bad):
    assert bad not in reading_mutations(h)


def test_no_sokuon_insert_for_okurigana_words():
    assert not any("っ" in m for m in reading_mutations("おろす", sokuon_insert=False))


def test_similar_readings():
    assert similar_readings("えいわ", ["ひとつ", "でんき", "えいが", "えいご"], 2) == ["えいが", "えいご"]


def test_kun_swap_with_matching_okurigana_is_valid_reading():
    info = dict(INFO, 開=KanjiInfo("開", 12, None, 3, ("open",), ("カイ",), ("ひら.く", "ひら.ける", "あ.く", "あ.ける")))
    out = reading_swaps("開ける", "あける", build_candidates(info), info)
    assert "ひらける" not in out and "かいける" in out
