from make_fixtures import write_all
from kanjiapp_pipeline.build_db import load_pipeline_data
from kanjiapp_pipeline.examples import ExampleCand, kanji_examples, rank_examples


def c(vid, reading, unknown=False, length=2, order=0):
    return ExampleCand(vid, unknown, length, order, reading)


def test_rank_covers_readings_first():
    assert rank_examples([c("a", "だい"), c("b", "だい", order=1), c("x", "おお", length=3)], n=2) == ["a", "x"]


def test_rank_known_kanji_first():
    assert rank_examples([c("a", "だい", unknown=True), c("b", "たい", length=3)], n=1) == ["b"]


def test_rank_fills_and_handles_short_lists():
    cands = [c("a", "だい"), c("b", "だい", order=1), c("d", "だい", order=2), c("e", "だい", order=3)]
    assert rank_examples(cands) == ["a", "b", "d"]
    assert rank_examples([c("a", None)]) == ["a"]


def test_examples_same_or_easier_level_only(tmp_path):
    raw = write_all(tmp_path / "raw", extra={
        5: "大きい,おおきい,big,JLPT JLPT_N5,x1\n大木,たいぼく,big tree,JLPT JLPT_N5,x2\n",
        4: "大体,だいたい,mostly,JLPT JLPT_N4,x3\n"})
    ex = kanji_examples(load_pipeline_data(raw))
    assert set(ex["大"]) == {"大きい|おおきい", "大木|たいぼく"}  # 大体 (N4) tidak untuk 大 (N5)
    assert set(ex["体"]) == {"体|からだ", "大体|だいたい"}
    assert ex["本"] == []
