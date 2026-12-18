import bz2
import gzip

from kanjiapp_pipeline.sentences import (Example, ExWord, VocabRow, load_ind, parse_examples, pick_sentences,
                                         sentence_level, utf16_span)


def test_parse_examples(tmp_path):
    p = tmp_path / "examples.utf.gz"
    with gzip.open(p, "wt", encoding="utf-8") as f:
        f.write("A: 彼は休んだ。\tHe rested.#ID=1_2\n"
                "B: 彼(かれ)[01] は 休む{休んだ}~ が(#2028930) ((rusak\n"
                "A: 本だ。\tIt's a book.#ID=3_4\n"
                "B: 本 だ\n")
    ex = parse_examples(p)
    assert ex[0] == Example("彼は休んだ。", "He rested.", (
        ExWord("彼", "かれ", "彼", False), ExWord("は", None, "は", False), ExWord("休む", None, "休んだ", True)))
    assert ex[1].en == "It's a book."
    assert [w.headword for w in ex[1].words] == ["本", "だ"]


def test_load_ind_matches_text_and_takes_smallest_ind_id(tmp_path):
    def bz(name, text):
        with bz2.open(tmp_path / name, "wt", encoding="utf-8") as f:
            f.write(text)
    bz("jpn.tsv.bz2", "1\tjpn\t休む。\n2\tjpn\t食べる。\n")
    bz("ind.tsv.bz2", "10\tind\tIstirahat.\n9\tind\tRehat.\n")
    bz("links.tsv.bz2", "1\t10\n1\t9\n2\t99\n")
    assert load_ind(tmp_path / "jpn.tsv.bz2", tmp_path / "ind.tsv.bz2", tmp_path / "links.tsv.bz2") == \
        {"休む。": "Rehat."}


def test_sentence_level():
    lv = {"休": 5, "体": 4, "凪": 1, "嘘": 0}
    assert sentence_level("休む", lv) == 5
    assert sentence_level("体を休む", lv) == 4
    assert sentence_level("すみません。", lv) == 6
    assert sentence_level("凪だ", lv) == 1
    assert sentence_level("嘘だ", lv) == 0
    assert sentence_level("鬱だ", lv) == 0  # kanji tak dikenal
    assert sentence_level("休み々", lv) == 5  # 々 bukan kanji


def test_utf16_span():
    assert utf16_span("𠮟る人が叱る", "叱る") == (5, 2)  # 𠮟 = 2 unit UTF-16
    assert utf16_span("休んで、休んでね", "休んで") == (0, 3)  # kemunculan pertama
    assert utf16_span("abc", "x") is None


def _w(hw, form=None, reading=None, good=False):
    return ExWord(hw, reading, form or hw, good)


def test_pick_sentences():
    lv = {"休": 5, "体": 4, "凪": 1, "嘘": 0, "本": 5}
    vocab = [
        VocabRow("休む|やすむ", "休む", ("やすむ",), 5, True, True),
        VocabRow("体|からだ", "体", ("からだ",), 4, True, True),
        VocabRow("嘘|うそ", "嘘", ("うそ",), 0, False, False),
        VocabRow("本|もと", "本", ("もと",), 0, False, False),
        VocabRow("本|ほん", "本", ("ほん",), 5, True, True),
    ]
    ex = [
        Example("きのうは休んだよね。", "e0", (_w("休む", "休んだ"),)),
        Example("体のために休んだよ。", "e1", (_w("体"), _w("休む", "休んだ"))),
        Example("嘘をついて休んだの。", "e2", (_w("嘘"), _w("休む", "休んだ"))),
        Example("もう休むことにした。", "e3", (_w("休む", good=True),)),
        Example("じゃあ休んで、休んでね。", "e4", (_w("休む", "休んで"), _w("休む", "休んで"))),
        Example("凪のときは体を休める。", "e5", (_w("体"),)),
        Example("休んだ。", "e6", (_w("休む", "休んだ"),)),
        Example("OKなので休んだよね。", "e7", (_w("休む", "休んだ"),)),
        Example("本をよみたいですね。", "e8", (_w("本"),)),
        Example("ないものは、ない。", "e9", (_w("無い", "ない"),)),
    ]
    used, links = pick_sentences(ex, vocab, lv, {"じゃあ休んで、休んでね。": "Istirahat saja."}, per_word=3)
    texts = [s[0] for s in used]
    assert texts == sorted(texts, key=[e.ja for e in ex].index)  # urutan korpus
    assert "休んだ。" not in texts and "OKなので休んだよね。" not in texts and "ないものは、ない。" not in texts
    assert ("じゃあ休んで、休んでね。", "e4", "Istirahat saja.") in used

    def picked(vid):
        return [(texts[i], s, n) for i, s, n in links[vid]]
    # ~ dulu, lalu yang berterjemahan Indonesia; kalimat berkanji di luar jalur (e2) dan lapis 2 (e1) tersisih
    assert picked("休む|やすむ") == [("もう休むことにした。", 2, 2), ("じゃあ休んで、休んでね。", 3, 3),
                                    ("きのうは休んだよね。", 4, 3)]
    assert picked("体|からだ") == [("体のために休んだよ。", 0, 1), ("凪のときは体を休める。", 5, 1)]  # setara level dulu
    assert picked("嘘|うそ") == [("嘘をついて休んだの。", 0, 1)]  # kata di luar jalur boleh kanji level 0
    assert picked("本|ほん") == [("本をよみたいですね。", 0, 1)] and "本|もと" not in links
