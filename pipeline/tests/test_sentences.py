import bz2
import gzip

from kanjiapp_pipeline.sentences import (Example, ExWord, VocabRow, load_furigana, load_ind, load_jpn, parse_examples, ruby_groups,
                                         pick_sentences, romaji_span, romanize, sentence_level, span_reading,
                                         utf16_span)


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
    ja = load_jpn(tmp_path / "jpn.tsv.bz2")
    assert ja == {1: "休む。", 2: "食べる。"}
    assert load_ind(ja, tmp_path / "ind.tsv.bz2", tmp_path / "links.tsv.bz2") == {"休む。": "Rehat."}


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


def test_load_furigana_prefers_reviewed_and_matching(tmp_path):
    def bz(name, text):
        with bz2.open(tmp_path / name, "wt", encoding="utf-8") as f:
            f.write(text)
    bz("jpn.tsv.bz2", "1\tjpn\t金を稼ぐ。\n2\tjpn\t本だ。\n3\tjpn\t金を稼ぐ。\n")
    bz("tr.tsv.bz2", "1\tjpn\tHrkt\t\t[金|きん]を[稼|かせ]ぐ。\n"
                     "3\tjpn\tHrkt\tbob\t[金|かね]を[稼|かせ]ぐ。\n"
                     "2\tjpn\tHrkt\tbob\t[本|ほん]です。\n")  # teks lama, tidak cocok lagi
    assert load_furigana(load_jpn(tmp_path / "jpn.tsv.bz2"), tmp_path / "tr.tsv.bz2") == {"金を稼ぐ。": "[金|かね]を[稼|かせ]ぐ。"}


def _rom(ja, fur, words):
    r = romanize(ja, fur, tuple(words))
    return r and r[0]


def test_romanize_spaces_words_and_particles():
    words = [_w("彼"), _w("は"), _w("帽子"), _w("を"), _w("斜め"), _w("に"), _w("被る", "かぶっていた")]
    assert _rom("彼は帽子を斜めにかぶっていた。", "[彼|かれ]は[帽子|ぼう|し]を[斜|なな]めにかぶっていた。", words) == \
        "kare wa bōshi o naname ni kabutteita."
    assert _rom("東京へ行く。", "[東京|とう|きょう]へ[行|い]く。", [_w("東京"), _w("へ"), _w("行く")]) == "tōkyō e iku."
    assert _rom("今日は「雨」だ、", "[今日|きょう]は「[雨|あめ]」だ、", [_w("今日"), _w("は"), _w("雨"), _w("だ")]) == \
        "kyō wa “ame” da,"


def test_romanize_gap_and_missing_form():
    # サミは tidak punya token: jadi segmen sendiri, は di akhir segmen tetap partikel; 無い tidak ada di kalimat
    words = [_w("迚も", "とても"), _w("無い", "ない"), _w("シャイ", "シャイだ")]
    assert _rom("サミはとてもシャイだ。", "サミはとてもシャイだ。", words) == "samiwa totemo shaida."
    assert _rom("見たのでは、ない。", "[見|み]たのでは、ない。", [_w("見る", "見た")]) == "mita nodewa, nai."


def test_romanize_none():
    assert romanize("本だ。", None, (_w("本"),)) is None
    assert romanize("本だ。", "本だ。", (_w("本"),)) is None  # kanji tanpa bacaan


def test_romaji_span():
    ja = "彼は帽子を斜めにかぶっていた。"
    rom, segs = romanize(ja, "[彼|かれ]は[帽子|ぼう|し]を[斜|なな]めにかぶっていた。",
                         (_w("彼"), _w("は"), _w("帽子"), _w("を"), _w("斜め"), _w("に"), _w("被る", "かぶっていた")))
    assert romaji_span(ja, rom, segs, *utf16_span(ja, "帽子")) == (8, 5)  # "bōshi"
    ja2 = "𠮟る人は叱る。"
    rom2, segs2 = romanize(ja2, "[𠮟|しか]る[人|ひと]は[叱|しか]る。", (_w("𠮟る"), _w("人"), _w("は"), _w("叱る")))
    assert rom2 == "shikaru hito wa shikaru."
    s, n = romaji_span(ja2, rom2, segs2, *utf16_span(ja2, "叱る"))
    assert rom2[s:s + n] == "shikaru" and s == 16
    assert romaji_span(ja2, rom2, segs2, 99, 1) is None


def test_romanize_fullwidth_digit_without_reading():
    assert _rom("１ヶ月だ。", "[１|][ヶ月|か|げつ]だ。", [_w("ヶ月"), _w("だ")]) == "1 kagetsu da."


def test_span_reading_up_to_last_kanji():
    fur = "[何|なん][回|かい][位|い][手紙|て|がみ]を[書|か]きますか。"
    ja = "何回位手紙を書きますか。"
    assert span_reading(ja, fur, *utf16_span(ja, "位")) == "い"
    assert span_reading(ja, fur, *utf16_span(ja, "書きます")) == "か"
    assert span_reading("早いね。", "[早|はや]いね。", 0, 2) == "はや"
    assert span_reading("はやいね。", "はやいね。", 0, 3) == ""
    assert span_reading(ja, None, 0, 1) is None


def test_romanize_no_space_for_empty_piece_or_before_ellipsis():
    # bacaan seluruh grup menempel di ３, jadi segmen 年間 kosong
    assert _rom("３００年間、", "[３００年間|さんびゃくねんかん]、", [_w("年間")]) == "sanbyakunenkan,"
    assert _rom("気になる…まで。", "[気|き]になる…まで。", [_w("気になる")]) == "kininaru... made."
    # spasi di kalimat asli (biasa atau lebar) tidak menambah spasi
    assert _rom("本だ、 本だ？\u3000本, 本。", "[本|ほん]だ、 [本|ほん]だ？\u3000[本|ほん], [本|ほん]。",
                [_w("本"), _w("だ"), _w("本"), _w("だ"), _w("本"), _w("本")]) == "hon da, hon da? hon, hon."
    # tanda baca di awal potongan tanpa token (", クローン") atau berulang (......)
    assert _rom("本だ, クローン。", "[本|ほん]だ, クローン。", [_w("本"), _w("だ")]) == "hon da, kurōn."
    assert _rom("本だ......", "[本|ほん]だ......", [_w("本"), _w("だ")]) == "hon da......"


def test_span_reading_none_when_reading_belongs_to_previous_char():
    assert span_reading("２月だ。", "[２月|にがつ]だ。", 1, 1) is None  # bacaan 月 menempel di ２
    assert span_reading("今日だ。", "[今日|きょう]だ。", 0, 2) == "きょう"  # grup utuh di dalam rentang


def test_ruby_groups_per_kanji_when_split():
    assert ruby_groups("学校を休んだ。", "[学校|がっ|こう]を[休|やす]んだ。") == "0,1,がっ;1,1,こう;3,1,やす"


def test_ruby_groups_whole_group_and_skips():
    # bacaan tak terpecah: satu kelompok; bacaan kosong dan katakana = tulisannya dilewati
    assert ruby_groups("今日は１つ。", "[今日|きょう]は[１|]つ。") == "0,2,きょう"
    assert ruby_groups("パンを食べる", "[パン|ぱん]を[食|た]べる") == "3,1,た"


def test_ruby_groups_utf16_offsets_and_none():
    assert ruby_groups("𠮟る人", "[𠮟|しか]る[人|ひと]") == "0,2,しか;3,1,ひと"
    assert ruby_groups("休む", None) is None
    assert ruby_groups("休む", "[休|やす]め") is None  # transkripsi tidak cocok teks
    assert ruby_groups("です。", "です。") is None
