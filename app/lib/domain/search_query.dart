final _token = RegExp(r'[\p{L}\p{N}]+', unicode: true);
final _kanji = RegExp(r'[\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF]');

/// Katakana → hiragana (FTS menyimpan kana dalam hiragana).
String kataToHira(String s) => String.fromCharCodes(
      s.runes.map((r) => r >= 0x30A1 && r <= 0x30F6 ? r - 0x60 : r),
    );

bool hasKanji(String s) => _kanji.hasMatch(s);

Iterable<String> kanjiChars(String s) => _kanji.allMatches(s).map((m) => m[0]!);

/// Ubah input bebas jadi kueri FTS5 yang aman: setiap token huruf/angka/kana dikutip dan diberi `*`.
/// Null kalau tidak ada token sama sekali.
String? toFtsQuery(String input) {
  final tokens = _token.allMatches(kataToHira(input.toLowerCase())).map((m) => m[0]!).toList();
  if (tokens.isEmpty) return null;
  return tokens.map((t) => '"$t"*').join(' ');
}

/// Token pencarian yang sudah dinormalkan (untuk mengurutkan hasil yang cocok lewat bacaan utama).
List<String> searchTokens(String input) =>
    _token.allMatches(kataToHira(input.toLowerCase())).map((m) => m[0]!).toList();

const _macrons = {'ā': 'a', 'ī': 'i', 'ū': 'u', 'ē': 'e', 'ō': 'o', 'â': 'a', 'î': 'i', 'û': 'u', 'ê': 'e', 'ô': 'o'};

/// Hapus makron dari romaji (`kyū` → `kyu`) supaya cocok dengan ketikan biasa.
String foldRomaji(String s) => s.split('').map((c) => _macrons[c] ?? c).join();
