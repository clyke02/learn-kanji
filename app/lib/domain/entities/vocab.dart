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
  });

  final VocabEntry entry;
  final String originalReading;

  /// Kanji penyusun, urut posisi, dengan arti kanji yang tampil.
  final List<({String literal, String meaning})> kanji;
  final CardState? baca, tulis;
  final VocabNote? note;
  final List<Distractor> bacaDistractors, tulisDistractors;

  VocabNote get noteOrEmpty => note ?? VocabNote(vocabId: entry.id);
}
