from kanjiapp_pipeline.jmdict import JmWord, merge_jmdict, parse_jmdict


def test_parse_jmdict(fixtures):
    w = {x.id: x for x in parse_jmdict(fixtures / "JMdict_e.gz")}
    assert w["朝凪|あさなぎ"] == JmWord("朝凪|あさなぎ", "朝凪", "あさなぎ", "朝なぎ", "morning calm (over the ocean)", False)
    assert w["ありがとう|ありがとう"].written == "ありがとう" and w["ありがとう|ありがとう"].common
    assert w["鬱々|うつうつ"].meaning_en == "gloomy / melancholy"


def test_merge_jmdict_drops_jlpt_ids_and_joins_duplicates(fixtures):
    merged = merge_jmdict(parse_jmdict(fixtures / "JMdict_e.gz"), {"休む|やすむ"})
    ids = [x.id for x in merged]
    assert "休む|やすむ" not in ids
    assert len(ids) == len(set(ids))
    assert next(x for x in merged if x.id == "本|もと").meaning_en == "origin / base"
    assert ids[:3] == ["朝凪|あさなぎ", "ありがとう|ありがとう", "本|もと"]  # urutan file dipertahankan
