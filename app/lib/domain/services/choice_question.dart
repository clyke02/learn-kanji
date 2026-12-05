import 'dart:math';

import '../entities/entities.dart';

/// Soal pilihan ganda untuk kartu baca (tulisan → bacaan) atau tulis (bacaan + arti → tulisan).
class ChoiceQuestion {
  const ChoiceQuestion({
    required this.kind,
    required this.prompt,
    required this.meaning,
    required this.options,
    required this.romaji,
    required this.correct,
  });

  final CardKind kind;

  /// Baca: tulisan kata. Tulis: bacaan yang tampil.
  final String prompt;
  final String meaning;
  final List<String> options;

  /// Sejajar dengan [options]; kosong untuk kartu tulis atau bacaan hasil edit.
  final List<String> romaji;
  final int correct;
}

/// Jawaban benar + pengecoh dari pipeline, diacak. Pengecoh yang sama dengan jawaban benar
/// (mis. setelah bacaan di-override) dibuang, jadi soal bisa hanya punya 3 opsi.
ChoiceQuestion buildQuestion(VocabDetail d, CardKind kind, Random random) {
  final e = d.entry;
  final baca = kind == CardKind.baca;
  final answer = baca ? e.reading : e.written;
  final opts = <({String text, String romaji})>[(text: answer, romaji: baca ? e.romaji : '')];
  for (final x in baca ? d.bacaDistractors : d.tulisDistractors) {
    if (opts.every((o) => o.text != x.text)) opts.add((text: x.text, romaji: baca ? x.romaji : ''));
  }
  opts.shuffle(random);
  return ChoiceQuestion(
    kind: kind,
    prompt: baca ? e.written : e.reading,
    meaning: e.meaning,
    options: [for (final o in opts) o.text],
    romaji: [for (final o in opts) o.romaji],
    correct: opts.indexWhere((o) => o.text == answer),
  );
}
