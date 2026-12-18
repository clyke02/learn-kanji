import 'card_state.dart';
import 'kanji_note.dart';

class Reading {
  const Reading({required this.kind, required this.kana, required this.romaji, required this.isPrimary});

  /// `on` atau `kun`.
  final String kind;
  final String kana, romaji;
  final bool isPrimary;
}

class KanjiComponent {
  const KanjiComponent(this.char, this.meaning);
  final String char;
  final String meaning;
}

class KanjiDetail {
  const KanjiDetail({
    required this.literal,
    required this.level,
    required this.learnOrder,
    required this.strokes,
    required this.hasStrokes,
    required this.meaning,
    required this.meaningEn,
    required this.perluCek,
    required this.edited,
    required this.readings,
    required this.components,
    required this.similar,
    required this.note,
    required this.card,
  });

  final String literal;
  final int level, strokes;

  /// Ada data goresan KanjiVG untuk latihan menulis.
  final bool hasStrokes;

  /// Null untuk kanji di luar jalur belajar (level 0).
  final int? learnOrder;

  /// Arti yang ditampilkan: override ?? Indonesia ?? Inggris.
  final String meaning;
  final String meaningEn;
  final bool perluCek, edited;
  final List<Reading> readings;
  final List<KanjiComponent> components;
  final List<String> similar;
  final KanjiNote? note;
  final CardState? card;

  List<Reading> get primaryReadings => readings.where((r) => r.isPrimary).toList();
  List<Reading> get otherReadings => readings.where((r) => !r.isPrimary).toList();

  /// Catatan yang ada, atau catatan kosong untuk kanji ini.
  KanjiNote get noteOrEmpty => note ?? KanjiNote(literal: literal);
}
