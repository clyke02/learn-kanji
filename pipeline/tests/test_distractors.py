import pytest

from make_fixtures import KANJI
from kanjiapp_pipeline.distractors import pick, reading_mutations, reading_swaps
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
    assert reading_swaps("学校", "がっこう", CANDS, INFO) == ["がくこう", "まなこう", "がっきょう"]
    assert reading_swaps("大人", "おとな", CANDS, INFO) == []


def test_pick():
    assert pick([["a", "b"], ["c"], ["d", "e"]], [], {"b"}) == ["a", "c", "d"]
    assert pick([["x", "x"], []], ["y", "z", "w"], set()) == ["x", "y", "z"]
    assert pick([[]], ["y"], set()) == ["y"]
