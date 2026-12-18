from kanjiapp_pipeline.kanjidic import parse_kanjidic
from kanjiapp_pipeline.krad import display_component, parse_kradfile
from kanjiapp_pipeline.levels import parse_kanji_levels
from kanjiapp_pipeline.vocab import parse_vocab


def test_parse_kanjidic(fixtures):
    k = parse_kanjidic(fixtures / "kanjidic2.xml.gz")["休"]
    assert k.strokes == 6 and k.freq == 642
    assert "rest" in k.meanings_en and "fr" not in k.meanings_en
    assert k.on == ("キュウ",) and "やす.む" in k.kun and "なのり" not in k.kun


def test_parse_kradfile(fixtures):
    r = parse_kradfile(fixtures / "kradzip.zip")
    assert r["休"] == ("化", "木") and display_component("化") == "亻"
    assert display_component("木") == "木"


def test_levels_ignore_wanikani(fixtures):
    lv = parse_kanji_levels(fixtures / "kanji.json")
    assert lv["休"] == 5 and lv["体"] == 4
    assert "鬱" not in lv and lv["一"] == 1
    assert all(v in (5, 4, 3, 2, 1) for v in lv.values())


def test_vocab_cleaning(fixtures):
    paths = {n: fixtures / f"n{n}.csv" for n in (5, 4, 3, 2)}
    v = {x.id: x for x in parse_vocab(paths)}
    assert "足|あし" in v and v["足|あし"].variants == "脚"
    assert "結婚|けっこん" in v
    assert v["行く|いく"].variants == "ゆく"
    assert "～円|～えん" in v
    assert "〜式|～しき" in v
    assert not any(x.written in ("いい", "じゃ") for x in v.values())
    assert v["会う|あう"].level == 5
    assert v["体|からだ"].level == 4
    assert not any(c in i for i in v for c in ("; ", "(", " "))


def test_parse_vocab_strips_suru_from_noun_reading(tmp_path):
    header = "expression,reading,meaning,tags,guid\n"
    (tmp_path / "n4.csv").write_text(header + "運転,うんてんする,driving,JLPT,a\n愛する,あいする,to love,JLPT,b\n", encoding="utf-8")
    (tmp_path / "n3.csv").write_text(header + "運転,うんてん,operation,JLPT,c\n", encoding="utf-8")
    v = {x.id: x for x in parse_vocab({4: tmp_path / "n4.csv", 3: tmp_path / "n3.csv"})}
    assert set(v) == {"運転|うんてん", "愛する|あいする"}
    assert v["運転|うんてん"].level == 4


def test_parse_vocab_keeps_suru_reading_of_okurigana_verb(tmp_path):
    header = "expression,reading,meaning,tags,guid\n"
    (tmp_path / "n2.csv").write_text(header + "擦る,こする,to rub,JLPT,a\n", encoding="utf-8")
    assert [x.id for x in parse_vocab({2: tmp_path / "n2.csv"})] == ["擦る|こする"]
