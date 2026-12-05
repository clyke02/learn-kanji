from kanjiapp_pipeline.kanjidic import KanjiInfo
from kanjiapp_pipeline.readings import align, build_candidates, primary_readings, reading_variants
from kanjiapp_pipeline.vocab import Vocab


def _k(lit, on, kun):
    return KanjiInfo(lit, 5, None, None, ("x",), tuple(on), tuple(kun))


K = {
    "休": _k("休", ["キュウ"], ["やす.む", "やす.まる", "やす.める"]),
    "学": _k("学", ["ガク"], ["まな.ぶ"]),
    "校": _k("校", ["コウ"], []),
    "時": _k("時", ["ジ"], ["とき"]),
    "大": _k("大", ["ダイ", "タイ"], ["おお-"]),
    "人": _k("人", ["ジン", "ニン"], ["ひと"]),
    "本": _k("本", ["ホン"], ["もと"]),
}


def V(vid, level=5):
    w, r = vid.split("|")
    return Vocab(vid, w, r, level, "x", "")


def test_variants():
    assert reading_variants("ガク", "on") >= {"がく", "がっ"}
    assert reading_variants("とき", "kun") >= {"とき", "どき"}
    assert reading_variants("やす.む", "kun") >= {"やす"}


def test_kun_with_okurigana():
    p = primary_readings(K, [V("休む|やすむ")])
    assert ("kun", "やす.む") in p["休"] and ("kun", "やす.まる") not in p["休"]


def test_sokuon_on():
    p = primary_readings(K, [V("学校|がっこう")])
    assert ("on", "ガク") in p["学"] and ("on", "コウ") in p["校"]


def test_repeat_mark_rendaku():
    assert ("kun", "とき") in primary_readings(K, [V("時々|ときどき")])["時"]


def test_jukujikun_no_alignment():
    assert align("大人", "おとな", build_candidates(K)) is None
    p = primary_readings(K, [V("大人|おとな")])
    assert p["大"] == {("on", "ダイ"), ("kun", "おお-")}  # hanya fallback


def test_fallback_first_on_kun():
    assert primary_readings(K, [])["本"] == {("on", "ホン"), ("kun", "もと")}


def test_tilde_affix_skipped():
    p = primary_readings(K, [V("～人|～じん")])
    assert ("on", "ジン") in p["人"]


def test_omitted_okurigana_in_compound():   # 入口 いりぐち: okurigana り tidak ditulis
    k = dict(K, 入=_k("入", ["ニュウ"], ["い.る", "はい.る"]), 口=_k("口", ["コウ"], ["くち"]))
    p = primary_readings(k, [V("入口|いりぐち")])
    assert p["入"] == {("kun", "い.る")}           # bukan fallback (yang memuat ニュウ)
    assert p["口"] == {("kun", "くち")}


def test_out_of_list_kanji_still_aligns():  # 鉛 di luar daftar, 筆 di dalam
    lst = dict(K, 筆=_k("筆", ["ヒツ"], ["ふで"]))
    allk = dict(lst, 鉛=_k("鉛", ["エン"], ["なまり"]))
    p = primary_readings(lst, [V("鉛筆|えんぴつ")], all_kanji=allk)
    assert p["筆"] == {("on", "ヒツ")} and "鉛" not in p


def test_most_specific_kun_wins():          # 生まれる: う.まれる, bukan -う atau う.まれ
    k = dict(K, 生=_k("生", ["セイ"], ["い.きる", "う.まれる", "う.まれ", "-う"]))
    assert primary_readings(k, [V("生まれる|うまれる")])["生"] == {("kun", "う.まれる")}
