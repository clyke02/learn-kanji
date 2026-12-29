import bz2
import json
import sqlite3

import pytest

from make_fixtures import LEVELS, write_all
from kanjiapp_pipeline.build_db import build_content_db, load_pipeline_data, todo_entries
from kanjiapp_pipeline.checks import run_checks
from kanjiapp_pipeline.distractors import plain_reading
from kanjiapp_pipeline.kana import to_romaji
from kanjiapp_pipeline.translations import TranslationError


@pytest.fixture
def tr_fixture(tmp_path):
    d = tmp_path / "id"
    d.mkdir()
    (d / "kanji_001.json").write_text(json.dumps(
        [{"id": "kanji:休", "meaning_id": "istirahat, libur", "perlu_cek": False}], ensure_ascii=False),
        encoding="utf-8")
    (d / "component_001.json").write_text(json.dumps(
        [{"id": "component:亻", "meaning_id": "orang", "perlu_cek": False}], ensure_ascii=False),
        encoding="utf-8")
    return d


def test_build_fixture(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, content_version=1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    assert c.execute("select literal from kanji_fts where kanji_fts match 'yasu*'").fetchall() == [("休",)]
    assert c.execute("select literal from kanji_fts where kanji_fts match 'kyu*'").fetchall() == [("休",)]
    assert c.execute("select literal from kanji_fts where kanji_fts match 'istirahat'").fetchall() == [("休",)]
    assert c.execute("select component from kanji_component where literal='休' order by pos").fetchall() == [("亻",), ("木",)]
    assert c.execute("select meaning_id from component where char='亻'").fetchone() == ("orang",)
    assert c.execute("select meaning_id, perlu_cek from kanji where literal='休'").fetchone() == ("istirahat, libur", 0)
    assert ("やす.む",) in c.execute("select kana from kanji_reading where literal='休' and is_primary=1").fetchall()
    assert c.execute("select value from meta where key='content_version'").fetchone() == ("1",)
    assert c.execute("select in_path from vocab where id='休む|やすむ'").fetchone() == (1,)
    assert c.execute("select in_path, learn_order from vocab where id='結婚|けっこん'").fetchone() == (0, None)
    assert "N5" in r.report_md


def test_build_is_deterministic(tmp_path, fixtures, tr_fixture):
    build_content_db(tmp_path / "a.db", fixtures, tr_fixture, 1)
    build_content_db(tmp_path / "b.db", fixtures, tr_fixture, 2)
    ca, cb = sqlite3.connect(tmp_path / "a.db"), sqlite3.connect(tmp_path / "b.db")
    for q in ("select literal, learn_order from kanji order by learn_order",
              "select id, learn_order from vocab order by id",
              "select literal, rank, similar from kanji_similar order by 1, 2",
              "select literal, rank, vocab_id from kanji_example order by 1, 2",
              "select vocab_id, kind, rank, text from vocab_distractor order by 1, 2, 3"):
        assert ca.execute(q).fetchall() == cb.execute(q).fetchall()


def test_missing_kanjidic_entry_is_violation(tmp_path, tr_fixture):
    raw = write_all(tmp_path / "raw", levels=dict(LEVELS, 鬼=5))
    r = build_content_db(tmp_path / "c.db", raw, tr_fixture, 1)
    assert any("鬼" in v and "tidak ada di KANJIDIC2" in v for v in r.violations)


def test_bad_translation_fails_build(tmp_path, fixtures):
    d = tmp_path / "id"
    d.mkdir()
    (d / "kanji_001.json").write_text('[{"id":"kanji:鬱","meaning_id":"x","perlu_cek":false}]', encoding="utf-8")
    with pytest.raises(TranslationError, match="kanji:鬱"):
        build_content_db(tmp_path / "c.db", fixtures, d, 1)


def test_todo_entries_follow_learn_order(fixtures):
    e = todo_entries(load_pipeline_data(fixtures))
    ids = [x["id"] for x in e["kanji"]]
    assert ids.index("kanji:木") < ids.index("kanji:休")
    assert ids[-2:] == ["kanji:体", "kanji:一"]         # satu-satunya N4, lalu satu-satunya N1
    assert {"id", "text", "level", "readings", "meaning_en"} <= e["kanji"][0].keys()
    assert any(x["id"] == "component:亻" and x["meaning_en"] == "person" for x in e["component"])


def test_todo_vocab_in_path_first(fixtures):
    d = load_pipeline_data(fixtures)
    ids = [e["id"] for e in todo_entries(d)["vocab"]]
    assert ids[:len(d.vocab_order)] == [f"vocab:{v}" for v in d.vocab_order]
    assert ids.index("vocab:結婚|けっこん") >= len(d.vocab_order)
    assert len(ids) == len(d.vocab) == len(set(ids))
    e = next(e for e in todo_entries(d)["vocab"] if e["id"] == "vocab:行く|いく")
    assert (e["text"], e["readings"], e["meaning_en"]) == ("行く", "いく / ゆく", "to go")


def test_write_all_extra_rows(tmp_path):
    raw = write_all(tmp_path / "raw", extra={4: "大体,だいたい,mostly,JLPT JLPT_N4,x1\n"})
    d = load_pipeline_data(raw)
    assert any(v.id == "大体|だいたい" and v.level == 4 for v in d.vocab)


def test_build_writes_examples_and_distractors(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    assert c.execute("select vocab_id from kanji_example where literal='休'").fetchall() == [("休む|やすむ",)]
    assert c.execute("select kind, count(*) from vocab_distractor where vocab_id='体|からだ' group by kind "
                     "order by kind").fetchall() == [("baca", 3), ("tulis", 3)]
    assert "Kosakata tanpa meaning_id" in r.report_md


def test_distractor_romaji(tmp_path, fixtures, tr_fixture):
    build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    rows = sqlite3.connect(tmp_path / "c.db").execute("SELECT kind, text, romaji FROM vocab_distractor").fetchall()
    assert rows
    assert all(r == to_romaji(plain_reading(t)) and r for k, t, r in rows if k == "baca")
    assert all(r == "" for k, _, r in rows if k == "tulis")


def test_checks_catch_bad_rows(tmp_path, fixtures, tr_fixture):
    build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    c = sqlite3.connect(tmp_path / "c.db")
    with c:
        c.execute("update vocab_distractor set text='からだ' where vocab_id='体|からだ' and kind='baca' and rank=1")
        c.execute("delete from vocab_distractor where vocab_id='休む|やすむ' and kind='tulis' and rank=3")
        c.execute("insert into kanji_example values('休', 9, '体|からだ')")
    v = run_checks(c, LEVELS)
    assert any("体|からだ" in x and "baca" in x for x in v)
    assert any("休む|やすむ" in x and "tulis" in x for x in v)
    assert any("休" in x and "体|からだ" in x for x in v)


def test_all_kanji_and_n1(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    assert c.execute("select level from kanji where literal='一'").fetchone() == (1,)
    last5 = c.execute("select max(learn_order) from kanji where level > 1").fetchone()[0]
    assert c.execute("select learn_order from kanji where literal='一'").fetchone()[0] > last5
    for k in ("凪", "朝", "鬱"):
        assert c.execute("select level, learn_order from kanji where literal=?", (k,)).fetchone() == (0, None)
    assert c.execute("select kana, is_primary from kanji_reading where literal='凪' order by pos").fetchall() == [
        ("なぎ", 1), ("な.ぐ", 0)]
    assert c.execute("select literal from kanji_fts where kanji_fts match 'nagi*'").fetchall() == [("凪",)]
    assert c.execute("select count(*) from kanji_component where literal='凪'").fetchone() == (2,)
    assert c.execute("select count(*) from kanji_similar where literal='凪'").fetchone() == (0,)


def test_build_jmdict_words(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, 1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    assert c.execute("select in_path, level, learn_order, common, romaji from vocab where id='朝凪|あさなぎ'").fetchone() == (0, 0, None, 0, "asanagi")
    assert c.execute("select level, in_path, meaning_en, common from vocab where id='休む|やすむ'").fetchone() == (5, 1, "to rest", 1)
    assert c.execute("select common from vocab where id='ありがとう|ありがとう'").fetchone() == (1,)
    assert c.execute("select count(*) from vocab_kanji where vocab_id='ありがとう|ありがとう'").fetchone() == (0,)
    assert c.execute("select literal from vocab_kanji where vocab_id='朝凪|あさなぎ' order by pos").fetchall() == [("朝",), ("凪",)]
    assert c.execute("select literal from vocab_kanji where vocab_id='鬱々|うつうつ' order by pos").fetchall() == [("鬱",)]
    assert c.execute("select count(*) from vocab_kanji where vocab_id='仝|どう'").fetchone() == (0,)
    assert c.execute("select id from vocab_fts where vocab_fts match 'asanagi*'").fetchall() == [("朝凪|あさなぎ",)]
    assert c.execute("select kana from kanji_reading where literal='一' and is_primary=1").fetchall() == [("ひと.つ",)]
    assert "仝" in r.report_md


def test_distractors_avoid_jmdict_answers(tmp_path):
    raw = write_all(tmp_path / "raw", extra={5: "本,ほん,book,JLPT JLPT_N5,a10\n"})
    r = build_content_db(tmp_path / "c.db", raw, tmp_path / "none", 1)
    assert r.violations == []
    baca = [t for (t,) in sqlite3.connect(tmp_path / "c.db").execute(
        "select text from vocab_distractor where vocab_id='本|ほん' and kind='baca'")]
    assert len(baca) == 3 and "ぼん" not in baca   # 本|ぼん ada di JMdict


def test_build_kanji_strokes(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, content_version=1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    rows = c.execute("SELECT pos, path FROM kanji_stroke WHERE literal='人' ORDER BY pos").fetchall()
    assert rows == [(1, "M10,10 C10,30 10,50 10,70"), (2, "M11,10 C11,30 11,50 11,70")]
    assert c.execute("SELECT count(*) FROM kanji_stroke WHERE literal='凪'").fetchone() == (6,)  # level 0 tetap diisi
    assert c.execute("SELECT count(*) FROM kanji_stroke WHERE literal='鬱'").fetchone() == (0,)
    assert "- Kanji dengan data goresan: 13 (jalur 10)" in r.report_md


def test_checks_path_kanji_without_or_with_wrong_strokes(tmp_path, tr_fixture):
    from make_fixtures import KANJI
    kvg = {k: v[0] for k, v in KANJI.items() if k not in ("鬱", "木")} | {"一": 2}
    raw = write_all(tmp_path / "raw", kanjivg=kvg)
    r = build_content_db(tmp_path / "c.db", raw, tr_fixture, content_version=1)
    assert "木: tidak punya data goresan" in r.violations
    assert "一: goresan KanjiVG 2, KANJIDIC2 1" in r.violations


def test_checks_catch_unnormalized_stroke_path(tmp_path, fixtures, tr_fixture):
    build_content_db(tmp_path / "c.db", fixtures, tr_fixture, content_version=1)
    c = sqlite3.connect(tmp_path / "c.db")
    c.execute("UPDATE kanji_stroke SET path = 'M1,1c0,1 0,2 0,3' WHERE literal='人' AND pos=2")
    assert "人: path goresan 2 tidak dinormalisasi" in run_checks(c, LEVELS)


def _u16(s, start, n):
    return s.encode("utf-16-le")[2 * start:2 * (start + n)].decode("utf-16-le")


def test_build_example_sentences(tmp_path, fixtures, tr_fixture):
    r = build_content_db(tmp_path / "c.db", fixtures, tr_fixture, content_version=1)
    assert r.violations == []
    c = sqlite3.connect(tmp_path / "c.db")
    rows = c.execute("SELECT s.ja, s.ind, vs.start, vs.len FROM vocab_sentence vs JOIN sentence s ON s.id = vs.sentence_id "
                     "WHERE vs.vocab_id = '休む|やすむ' ORDER BY vs.rank").fetchall()
    assert rows and all(_u16(ja, st, n).startswith("休") for ja, _, st, n in rows)
    # kalimat berterjemahan Indonesia didahulukan
    assert rows[0][:2] == ("学校を休んだ。", "Saya tidak masuk sekolah.")
    assert c.execute("SELECT min(rank), min(sentence_id) FROM vocab_sentence").fetchone() == (1, 1)
    assert "- Kata jalur dengan kalimat: " in r.report_md
    assert "- Kalimat: " in r.report_md
    assert "- Kalimat beromaji: 1" in r.report_md
    assert "- Tautan kalimat tanpa romaji: " in r.report_md
    rom = c.execute("SELECT s.romaji, vs.r_start, vs.r_len FROM vocab_sentence vs JOIN sentence s ON s.id = vs.sentence_id "
                    "WHERE vs.vocab_id = '休む|やすむ' ORDER BY vs.rank").fetchall()
    assert rom[0] == ("gakkō o yasunda.", 8, 7)
    assert all(r == (None, None, None) for r in rom[1:])  # tanpa transkripsi furigana
    assert "- Kalimat berfurigana: 1" in r.report_md
    assert c.execute("SELECT ruby FROM sentence WHERE ja = '学校を休んだ。'").fetchone() == ("0,1,がっ;1,1,こう;3,1,やす",)
    assert c.execute("SELECT count(*) FROM sentence WHERE ruby IS NULL").fetchone()[0] == c.execute(
        "SELECT count(*) FROM sentence").fetchone()[0] - 1


def test_checks_catch_bad_sentence_rows(tmp_path, fixtures, tr_fixture):
    build_content_db(tmp_path / "c.db", fixtures, tr_fixture, content_version=1)
    c = sqlite3.connect(tmp_path / "c.db")
    sid = c.execute("SELECT sentence_id FROM vocab_sentence WHERE vocab_id = '休む|やすむ' AND rank = 1").fetchone()[0]
    c.execute("UPDATE vocab_sentence SET start = 99 WHERE vocab_id = '休む|やすむ' AND rank = 1")
    c.execute("UPDATE sentence SET ja = '鬱で休んだ。' WHERE id = ?", (sid,))
    v = run_checks(c, LEVELS)
    assert f"休む|やすむ: posisi kata di kalimat {sid} tidak sah" in v
    assert f"休む|やすむ: kalimat {sid} memuat kanji di luar jalur" in v


def test_romaji_hidden_when_word_reading_differs(tmp_path, tr_fixture):
    raw = write_all(tmp_path / "raw")
    with bz2.open(raw / "jpn_transcriptions.tsv.bz2", "wt", encoding="utf-8") as f:
        f.write("100\tjpn\tHrkt\t\t[学校|がっ|こう]を[休|きゅう]んだ。\n")  # bacaan otomatis yang salah
    build_content_db(tmp_path / "c.db", raw, tr_fixture, content_version=1)
    c = sqlite3.connect(tmp_path / "c.db")
    q = ("SELECT vs.r_start FROM vocab_sentence vs JOIN sentence s ON s.id = vs.sentence_id "
         "WHERE vs.vocab_id = ? AND s.ja = '学校を休んだ。'")
    assert c.execute(q, ("休む|やすむ",)).fetchone() == (None,)
