import pytest

from kanjiapp_pipeline.kanjidic import KanjiInfo
from kanjiapp_pipeline.ordering import learn_order, similar_kanji, vocab_order
from kanjiapp_pipeline.vocab import Vocab


def _i(lit, strokes, freq):
    return KanjiInfo(lit, strokes, freq, None, ("x",), (), ())


LV = {"木": 5, "休": 5, "本": 5, "人": 5, "体": 4}
INFO = {"木": _i("木", 4, 900), "休": _i("休", 6, 10), "本": _i("本", 5, 20),
        "人": _i("人", 2, 5), "体": _i("体", 7, 1)}
KR = {"木": ("木",), "休": ("化", "木"), "本": ("一", "木"), "人": ("人",), "体": ("木", "一", "化")}


def V(vid, level=5):
    w, r = vid.split("|")
    return Vocab(vid, w, r, level, "x", "")


def test_component_first_even_if_rarer():
    o = learn_order(LV, KR, INFO)
    assert o.index("木") < o.index("休") and o.index("木") < o.index("本")


def test_frequency_breaks_ties():
    o = learn_order(LV, KR, INFO)
    assert o.index("人") < o.index("木")   # 人 tidak bergantung pada apa pun dan lebih sering


def test_levels_never_go_back():
    o = learn_order(LV, KR, INFO)
    assert [LV[k] for k in o] == sorted((LV[k] for k in o), reverse=True)


def test_cycle_raises():
    with pytest.raises(ValueError, match="休"):
        learn_order({"木": 5, "休": 5}, {"木": ("休",), "休": ("木",)}, INFO)


def test_similar():
    sim = similar_kanji(LV, KR, INFO, learn_order(LV, KR, INFO))
    assert "体" in sim["休"] and "休" in sim["体"]
    assert "人" not in sim["休"] and len(sim["休"]) <= 3


def test_vocab_out_of_list_excluded():
    o = learn_order(LV, KR, INFO)
    ids = vocab_order([V("鬱|うつ"), V("休む|やすむ"), V("体|からだ", 4), V("人々|ひとびと")], LV, o)
    assert "鬱|うつ" not in ids
    assert ids.index("休む|やすむ") < ids.index("体|からだ")   # level 5 sebelum level 4
    assert "人々|ひとびと" in ids
