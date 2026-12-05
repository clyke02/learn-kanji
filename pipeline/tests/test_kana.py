import pytest

from kanjiapp_pipeline.kana import has_kanji, hira_to_kata, kata_to_hira, to_romaji


@pytest.mark.parametrize("kana,romaji", [
    ("きゅう", "kyū"), ("キュウ", "kyū"), ("がっこう", "gakkō"),
    ("しんぶん", "shinbun"), ("ほんや", "hon'ya"), ("まっちゃ", "matcha"),
    ("とうきょう", "tōkyō"), ("おおきい", "ōkii"), ("ちいさい", "chiisai"),
    ("せんせい", "sensei"), ("コーヒー", "kōhī"), ("やす.む", "yasu.mu"),
    ("-じゅう", "-jū"), ("ふじ", "fuji"), ("ちゃ", "cha"), ("しゅっぱつ", "shuppatsu"),
])
def test_to_romaji(kana, romaji):
    assert to_romaji(kana) == romaji


def test_kana_conversion():
    assert kata_to_hira("キュウ") == "きゅう"
    assert hira_to_kata("やす") == "ヤス"


def test_has_kanji():
    assert has_kanji("休む") and has_kanji("々") and not has_kanji("いい")
