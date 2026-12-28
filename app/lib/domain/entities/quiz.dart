import 'vocab.dart';

/// Bahan satu soal latihan: kata yang sudah punya kartu baca dan kalimat yang memuat tulisannya persis.
class QuizItem {
  const QuizItem({required this.vocabId, required this.written, required this.reading, required this.sentence});

  final String vocabId, written, reading;
  final ExampleSentence sentence;
}

/// Soal "lengkapi kalimat": kata di [item] dikosongkan, [options] berisi tulisan kata, [correct] indeks jawaban.
class QuizQuestion {
  const QuizQuestion({required this.item, required this.options, required this.correct});

  final QuizItem item;
  final List<String> options;
  final int correct;
}
