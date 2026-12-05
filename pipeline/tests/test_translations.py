import json

import pytest

from kanjiapp_pipeline.translations import Translation, TranslationError, export_todo, load_translations

T = Translation("x", False)


def E(eid):
    return {"id": eid, "text": "x", "level": 5, "readings": "", "meaning_en": "x"}


def test_batch_numbering_stable(tmp_path):
    entries = [E(f"kanji:{i}") for i in range(450)]
    done = {f"kanji:{i}": T for i in range(200)}
    files = export_todo("kanji", entries, tmp_path, done)
    assert [f.name for f in files] == ["kanji_002.json", "kanji_003.json"]
    assert len(json.loads(files[1].read_text(encoding="utf-8"))) == 50


def test_partial_batch_only_lists_missing(tmp_path):
    entries = [E(f"kanji:{i}") for i in range(10)]
    files = export_todo("kanji", entries, tmp_path, {"kanji:0": T})
    assert [e["id"] for e in json.loads(files[0].read_text(encoding="utf-8"))][0] == "kanji:1"


def test_load_ok(tmp_path):
    (tmp_path / "kanji_001.json").write_text(
        '[{"id":"kanji:休","meaning_id":"istirahat, libur","perlu_cek":true}]', encoding="utf-8")
    assert load_translations(tmp_path, {"kanji:休"}) == {"kanji:休": Translation("istirahat, libur", True)}


@pytest.mark.parametrize("payload,needle", [
    ('[{"id":"kanji:休","meaning_id":"a","perlu_cek":false},{"id":"kanji:休","meaning_id":"b","perlu_cek":false}]', "kanji:休"),
    ('[{"id":"kanji:X","meaning_id":"a","perlu_cek":false}]', "kanji:X"),
    ('[{"id":"kanji:休","meaning_id":"","perlu_cek":false}]', "kanji:休"),
    ('[{"id":"kanji:休","meaning_id":"rehat — libur","perlu_cek":false}]', "kanji:休"),
    ('[{"id":"kanji:休","perlu_cek":false}]', "kanji:休"),
    ('not json', "bad.json"),
])
def test_load_rejects(tmp_path, payload, needle):
    (tmp_path / "bad.json").write_text(payload, encoding="utf-8")
    with pytest.raises(TranslationError, match=needle):
        load_translations(tmp_path, {"kanji:休"})
