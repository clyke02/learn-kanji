import 'card_state.dart';
import 'vocab_note.dart';

/// Satu kata untuk daftar (kamus, contoh di detail kanji).
class VocabEntry {
  const VocabEntry({
    required this.id,
    required this.written,
    required this.reading,
    required this.romaji,
    required this.meaning,
    required this.meaningEn,
    required this.level,
    required this.inPath,
    required this.perluCek,
    required this.edited,
  });

  final String id, written;

  /// Bacaan yang tampil: override ?? bacaan pipeline (dengan ～ kalau ada).
  final String reading;

  /// Romaji bacaan pipeline; kosong kalau bacaan di-override.
  final String romaji;

  /// Arti yang tampil: override ?? Indonesia ?? Inggris.
  final String meaning;
  final String meaningEn;
  final int level;
  final bool inPath, perluCek, edited;
}

typedef Distractor = ({String text, String romaji});

/// Kalimat contoh dari Tanaka Corpus; [start] dan [length] menandai kata itu di [ja] (satuan UTF-16).
class ExampleSentence {
  const ExampleSentence({required this.ja, required this.translation, required this.start, required this.length});

  final String ja;

  /// Terjemahan Indonesia kalau ada, kalau tidak Inggris.
  final String translation;
  final int start, length;

  String get before => ja.substring(0, start);
  String get word => ja.substring(start, start + length);
  String get after => ja.substring(start + length);
}

class VocabDetail {
  const VocabDetail({
    required this.entry,
    required this.originalReading,
    required this.kanji,
    required this.baca,
    required this.tulis,
    required this.note,
    required this.bacaDistractors,
    required this.tulisDistractors,
    this.sentences = const [],
  });

  final VocabEntry entry;
  final String originalReading;

  /// Kanji penyusun, urut posisi, dengan arti kanji yang tampil.
  final List<({String literal, String meaning})> kanji;
  final CardState? baca, tulis;
  final VocabNote? note;
  final List<Distractor> bacaDistractors, tulisDistractors;

  /// Sampai tiga kalimat contoh, urut peringkat pipeline.
  final List<ExampleSentence> sentences;

  VocabNote get noteOrEmpty => note ?? VocabNote(vocabId: entry.id);
}
