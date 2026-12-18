import '../services/exam_rules.dart' show examPassed;
import 'card_state.dart';

/// Satu percobaan ujian yang selesai. [lapsedCards]: kartu yang dijadwalkan ulang karena jawaban salah.
class ExamAttempt {
  const ExamAttempt({
    required this.level,
    required this.takenAt,
    required this.correct,
    required this.total,
    required this.lapsedCards,
  });

  final int level;
  final DateTime takenAt;
  final int correct, total;
  final List<String> lapsedCards;

  bool get passed => examPassed(correct, total);
}

/// Satu soal ujian. [kind] baca = 漢字読み, tulis = 表記. Kalimat dipecah menjadi [before], [target]
/// (digarisbawahi), dan [after]; tanpa kalimat, [before] dan [after] kosong.
class ExamQuestion {
  const ExamQuestion({
    required this.kind,
    required this.vocabId,
    required this.written,
    required this.reading,
    required this.before,
    required this.target,
    required this.after,
    required this.options,
    required this.correct,
  });

  final CardKind kind;
  final String vocabId, written, reading, before, target, after;
  final List<String> options;
  final int correct;
}
