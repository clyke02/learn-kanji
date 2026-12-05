"""Konversi kana dan romaji (Hepburn termodifikasi, vokal panjang bermakron)."""

_KATA_START, _KATA_END = 0x30A1, 0x30F6
_OFFSET = 0x60

_BASE = {
    "あ": "a", "い": "i", "う": "u", "え": "e", "お": "o",
    "か": "ka", "き": "ki", "く": "ku", "け": "ke", "こ": "ko",
    "が": "ga", "ぎ": "gi", "ぐ": "gu", "げ": "ge", "ご": "go",
    "さ": "sa", "し": "shi", "す": "su", "せ": "se", "そ": "so",
    "ざ": "za", "じ": "ji", "ず": "zu", "ぜ": "ze", "ぞ": "zo",
    "た": "ta", "ち": "chi", "つ": "tsu", "て": "te", "と": "to",
    "だ": "da", "ぢ": "ji", "づ": "zu", "で": "de", "ど": "do",
    "な": "na", "に": "ni", "ぬ": "nu", "ね": "ne", "の": "no",
    "は": "ha", "ひ": "hi", "ふ": "fu", "へ": "he", "ほ": "ho",
    "ば": "ba", "び": "bi", "ぶ": "bu", "べ": "be", "ぼ": "bo",
    "ぱ": "pa", "ぴ": "pi", "ぷ": "pu", "ぺ": "pe", "ぽ": "po",
    "ま": "ma", "み": "mi", "む": "mu", "め": "me", "も": "mo",
    "や": "ya", "ゆ": "yu", "よ": "yo",
    "ら": "ra", "り": "ri", "る": "ru", "れ": "re", "ろ": "ro",
    "わ": "wa", "ゐ": "i", "ゑ": "e", "を": "o", "ゔ": "vu",
    "ぁ": "a", "ぃ": "i", "ぅ": "u", "ぇ": "e", "ぉ": "o",
    "ゃ": "ya", "ゅ": "yu", "ょ": "yo", "ゎ": "wa",
}
_SPECIAL_DIGRAPHS = {
    "しゃ": "sha", "しゅ": "shu", "しょ": "sho", "しぇ": "she",
    "じゃ": "ja", "じゅ": "ju", "じょ": "jo", "じぇ": "je",
    "ちゃ": "cha", "ちゅ": "chu", "ちょ": "cho", "ちぇ": "che",
    "ぢゃ": "ja", "ぢゅ": "ju", "ぢょ": "jo",
    "ふぁ": "fa", "ふぃ": "fi", "ふぇ": "fe", "ふぉ": "fo",
    "てぃ": "ti", "でぃ": "di", "とぅ": "tu", "どぅ": "du",
    "うぃ": "wi", "うぇ": "we", "うぉ": "wo",
}
_MACRON = {"a": "ā", "i": "ī", "u": "ū", "e": "ē", "o": "ō"}
_VOWELS = set("aiueo")


def kata_to_hira(s: str) -> str:
    return "".join(
        chr(ord(c) - _OFFSET) if _KATA_START <= ord(c) <= _KATA_END else c for c in s
    )


def hira_to_kata(s: str) -> str:
    return "".join(
        chr(ord(c) + _OFFSET) if _KATA_START - _OFFSET <= ord(c) <= _KATA_END - _OFFSET else c
        for c in s
    )


def has_kanji(s: str) -> bool:
    return any("一" <= c <= "鿿" or c == "々" for c in s)


def _syllables(h: str) -> list[str]:
    """Pecah hiragana jadi suku kata romaji; tanda lain diteruskan apa adanya."""
    out: list[str] = []
    i = 0
    while i < len(h):
        pair = h[i:i + 2]
        if pair in _SPECIAL_DIGRAPHS:
            out.append(_SPECIAL_DIGRAPHS[pair])
            i += 2
        elif len(pair) == 2 and pair[1] in "ゃゅょ" and pair[0] in _BASE and _BASE[pair[0]].endswith("i"):
            out.append(_BASE[pair[0]][:-1] + _BASE[pair[1]])
            i += 2
        else:
            out.append(_BASE.get(h[i], h[i]))
            i += 1
    return out


def to_romaji(kana: str) -> str:
    sylls = _syllables(kata_to_hira(kana))
    out: list[str] = []
    double_next = False
    for idx, s in enumerate(sylls):
        if s == "っ":
            double_next = True
            continue
        if s == "ん":
            nxt = sylls[idx + 1] if idx + 1 < len(sylls) else ""
            out.append("n'" if nxt[:1] in _VOWELS or nxt[:1] == "y" else "n")
            continue
        if s == "ー":
            if out and out[-1][-1:] in _MACRON:
                out[-1] = out[-1][:-1] + _MACRON[out[-1][-1]]
            continue
        prev = out[-1] if out else ""
        long_o = prev.endswith("o") and s in ("u", "o")
        long_u = prev.endswith("u") and s == "u"
        if (long_o or long_u) and not double_next:
            out[-1] = prev[:-1] + _MACRON[prev[-1]]
            continue
        if double_next:
            s = ("t" + s) if s.startswith("ch") else (s[0] + s if s[:1].isalpha() and s[0] not in _VOWELS else s)
            double_next = False
        out.append(s)
    return "".join(out)
