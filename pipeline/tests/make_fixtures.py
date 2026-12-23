"""Membuat file sumber mini (format sama dengan aslinya) untuk test."""
import bz2
import gzip
import json
import zipfile
from pathlib import Path

# literal: (strokes, freq, grade, on, kun, meanings)
KANJI = {
    "休": (6, 642, 1, ["キュウ"], ["やす.む", "やす.まる", "やす.める"], ["rest", "day off", "retire", "sleep"]),
    "木": (4, 317, 1, ["ボク", "モク"], ["き", "こ-"], ["tree", "wood"]),
    "体": (7, 88, 2, ["タイ", "テイ"], ["からだ", "かたち"], ["body", "substance"]),
    "本": (5, 10, 1, ["ホン"], ["もと"], ["book", "present", "main"]),
    "学": (8, 63, 1, ["ガク"], ["まな.ぶ"], ["study", "learning"]),
    "校": (10, 294, 1, ["コウ", "キョウ"], [], ["exam", "school"]),
    "時": (10, 16, 2, ["ジ"], ["とき", "-どき"], ["time", "hour"]),
    "大": (3, 7, 1, ["ダイ", "タイ"], ["おお-", "おお.きい", "おお.いに"], ["large", "big"]),
    "人": (2, 5, 1, ["ジン", "ニン"], ["ひと", "-り", "-と"], ["person"]),
    "一": (1, 2, 1, ["イチ", "イツ"], ["ひと-", "ひと.つ"], ["one"]),
    "朝": (12, 492, 2, ["チョウ"], ["あさ"], ["morning"]),
    "凪": (6, None, None, [], ["なぎ", "な.ぐ"], ["lull", "calm"]),
    "鬱": (29, None, None, ["ウツ"], ["ふさ.ぐ"], ["gloom"]),
    "亀": (11, None, None, ["キ"], ["かめ"], ["turtle"]),
}
KRAD = ["休 : 化 木", "木 : 木", "体 : 木 一 化", "本 : 一 木", "学 : ツ 冖 子",
        "校 : 亠 父 木", "時 : 寸 土 日", "大 : 大", "人 : 人",
        "一 : 一", "朝 : 十 日 月", "凪 : 几 止", "鬱 : 木 缶", "亀 : 亀"]
LEVELS = {"休": 5, "木": 5, "体": 4, "本": 5, "学": 5, "校": 5, "時": 5, "大": 5, "人": 5}
N5_CSV = """expression,reading,meaning,tags,guid
足; 脚,あし,"leg, foot",JLPT JLPT_N5,a1
いい; よい,いい; よい,good,JLPT JLPT_N5,a2
行く,いく; ゆく,to go,JLPT JLPT_N5,a3
～円,～えん,yen,JLPT JLPT_N5,a4
結婚,けっこん (する),marriage,JLPT JLPT_N5,a5
会う,あう,"to meet, to see",JLPT JLPT_N5,a6
じゃ; じゃあ,じゃ; じゃあ,well then,JLPT JLPT_N5,a7
休む,やすむ,to rest,JLPT JLPT_N5,a8
〜 式,～ しき,ceremony,JLPT JLPT_N5,a9
"""
N4_CSV = """expression,reading,meaning,tags,guid
会う,あう,"to meet, to see",JLPT JLPT_N4,b1
体,からだ,body,JLPT JLPT_N4,b2
"""

# (keb, reb, gloss per sense, ke_pri/re_pri), urut ent_seq
JMDICT = [
    (["朝凪", "朝なぎ"], ["あさなぎ"], ["morning calm (over the ocean)"], None),
    (["休む"], ["やすむ"], ["to rest"], "ke"),
    ([], ["ありがとう"], ["thank you"], "re"),
    (["本"], ["もと"], ["origin"], None),
    (["本"], ["もと"], ["base"], None),
    (["一つ"], ["ひとつ"], ["one"], "ke"),
    (["仝"], ["どう"], ["ditto mark"], None),
    (["鬱々"], ["うつうつ"], ["gloomy", "melancholy"], None),
    (["本"], ["ぼん"], ["counter for long objects"], None),
]


def _jmdict_xml() -> str:
    parts = ['<?xml version="1.0" encoding="UTF-8"?>',
             '<!DOCTYPE JMdict [<!ENTITY n "noun (common) (futsuumeishi)">]>', "<JMdict>"]
    for seq, (kebs, rebs, senses, pri) in enumerate(JMDICT, start=1000001):
        k = "".join(f"<k_ele><keb>{x}</keb>{'<ke_pri>ichi1</ke_pri>' if pri == 'ke' else ''}</k_ele>" for x in kebs)
        r = "".join(f"<r_ele><reb>{x}</reb>{'<re_pri>ichi1</re_pri>' if pri == 're' else ''}</r_ele>" for x in rebs)
        s = "".join(f"<sense><pos>&n;</pos><gloss>{g}</gloss></sense>" for g in senses)
        parts.append(f"<entry><ent_seq>{seq}</ent_seq>{k}{r}{s}</entry>")
    parts.append("</JMdict>")
    return "\n".join(parts)


def _kanjidic_xml(kanji: dict) -> str:
    parts = ['<?xml version="1.0" encoding="UTF-8"?>\n<kanjidic2>']
    for lit, (strokes, freq, grade, on, kun, meanings) in kanji.items():
        rd = "".join(f'<reading r_type="ja_on">{r}</reading>' for r in on)
        rd += "".join(f'<reading r_type="ja_kun">{r}</reading>' for r in kun)
        rd += '<reading r_type="pinyin">x</reading>'
        mn = "".join(f"<meaning>{m}</meaning>" for m in meanings) + '<meaning m_lang="fr">fr</meaning>'
        parts.append(
            f"<character><literal>{lit}</literal><misc>{f'<grade>{grade}</grade>' if grade else ''}"
            f"<stroke_count>{strokes}</stroke_count><stroke_count>{strokes + 1}</stroke_count>"
            f"{f'<freq>{freq}</freq>' if freq else ''}</misc><reading_meaning><rmgroup>{rd}{mn}</rmgroup>"
            f"<nanori>なのり</nanori></reading_meaning></character>"
        )
    parts.append("</kanjidic2>")
    return "\n".join(parts)


def _kanjivg_xml(kanjivg: dict[str, int]) -> str:
    """Path sintetis ke-i: garis tegak relatif di x = 10 + i (format KanjiVG, huruf kecil)."""
    parts = ["<?xml version=\"1.0\" encoding=\"UTF-8\"?>", "<kanjivg xmlns:kvg='http://kanjivg.tagaini.net'>"]
    for k, n in kanjivg.items():
        code = f"{ord(k):05x}"
        parts.append(f'<kanji id="kvg:kanji_{code}"><g id="kvg:{code}">')
        parts += [f'<path id="kvg:{code}-s{i + 1}" d="M{10 + i},10c0,20 0,40 0,60"/>' for i in range(n)]
        parts.append("</g></kanji>")
    parts.append("</kanjivg>")
    return "\n".join(parts)


# Tanaka Corpus mini: kalimat hanya memakai kanji jalur fixture
EXAMPLES = """A: 学校を休んだ。\tI was absent from school.#ID=1_2
B: 学校 を 休む{休んだ}
A: 体が大きい人だから休む。\tHe is big, so he rests.#ID=3_4
B: 体(からだ) が 大きい 人(ひと) だから 休む~
A: 「休むよ」と人がいった。\t"I'll rest," the person said.#ID=5_6
B: 休む 人(ひと) が(#2028930) 言う{いった}
"""


def write_all(d: Path, kanji: dict = KANJI, levels: dict = LEVELS, extra: dict[int, str] | None = None,
              kanjivg: dict[str, int] | None = None) -> Path:
    d.mkdir(parents=True, exist_ok=True)
    if kanjivg is None:  # semua kanji fixture kecuali 鬱 (level 0 tanpa data goresan)
        kanjivg = {k: v[0] for k, v in kanji.items() if k != "鬱"}
    with gzip.open(d / "examples.utf.gz", "wt", encoding="utf-8") as f:
        f.write(EXAMPLES)
    for name, text in (("jpn_sentences.tsv.bz2", "100\tjpn\t学校を休んだ。\n"),
                       ("ind_sentences.tsv.bz2", "200\tind\tSaya tidak masuk sekolah.\n"),
                       ("jpn-ind_links.tsv.bz2", "100\t200\n"),
                       ("jpn_transcriptions.tsv.bz2", "100\tjpn\tHrkt\tbob\t[学校|がっ|こう]を[休|やす]んだ。\n")):
        with bz2.open(d / name, "wt", encoding="utf-8") as f:
            f.write(text)
    with gzip.open(d / "kanjivg.xml.gz", "wt", encoding="utf-8") as f:
        f.write(_kanjivg_xml(kanjivg))
    with gzip.open(d / "kanjidic2.xml.gz", "wt", encoding="utf-8") as f:
        f.write(_kanjidic_xml(kanji))
    with gzip.open(d / "JMdict_e.gz", "wt", encoding="utf-8") as f:
        f.write(_jmdict_xml())
    with zipfile.ZipFile(d / "kradzip.zip", "w") as z:
        z.writestr("kradfile", ("# comment\n" + "\n".join(KRAD) + "\n").encode("euc-jp"))
    data = {k: {"jlpt_new": v, "wk_level": 1, "wk_meanings": ["X"]} for k, v in levels.items()}
    data["鬱"] = {"jlpt_new": None}
    data["一"] = {"jlpt_new": 1}
    (d / "kanji.json").write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    header = "expression,reading,meaning,tags,guid\n"
    for level, base in ((5, N5_CSV), (4, N4_CSV), (3, header), (2, header)):
        (d / f"n{level}.csv").write_text(base + (extra or {}).get(level, ""), encoding="utf-8")
    return d
