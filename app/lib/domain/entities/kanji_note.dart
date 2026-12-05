/// Catatan pribadi untuk satu kanji: mnemonik dan koreksi arti/bacaan.
class KanjiNote {
  const KanjiNote({required this.literal, this.mnemonic, this.meaningOverride, this.readingOverride});

  final String literal;
  final String? mnemonic, meaningOverride, readingOverride;

  bool get isEmpty => mnemonic == null && meaningOverride == null && readingOverride == null;

  KanjiNote withMnemonic(String? m) =>
      KanjiNote(literal: literal, mnemonic: m, meaningOverride: meaningOverride, readingOverride: readingOverride);

  KanjiNote withOverrides({String? meaning, String? reading}) =>
      KanjiNote(literal: literal, mnemonic: mnemonic, meaningOverride: meaning, readingOverride: reading);
}
