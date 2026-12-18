import 'dart:math';

import '../entities/entities.dart';
import 'choice_question.dart';

/// Soal ujian dari satu kata (spec bagian 5, 3.1–3.2). Opsi dan jawaban benar sama dengan soal pilihan
/// ganda di sesi. Konteks: kalimat pertama yang memuat tulisan kata itu persis; untuk 表記, tulisan itu
/// juga tidak boleh muncul lagi di kalimat, dan diganti bacaannya. Tanpa kalimat seperti itu: kata saja.
ExamQuestion buildExamQuestion(VocabDetail d, CardKind kind, Random random) {
  final c = buildQuestion(d, kind, random);
  final e = d.entry;
  final baca = kind == CardKind.baca;
  final s = d.sentences
      .where((s) => s.word == e.written && (baca || s.ja.indexOf(e.written) == s.ja.lastIndexOf(e.written)))
      .firstOrNull;
  return ExamQuestion(
    kind: kind,
    vocabId: e.id,
    written: e.written,
    reading: e.reading,
    before: s?.before ?? '',
    target: baca ? e.written : e.reading,
    after: s?.after ?? '',
    options: c.options,
    correct: c.correct,
  );
}
