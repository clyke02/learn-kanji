import '../entities/entities.dart';
import 'search_query.dart' show hasKanji;

/// Jumlah soal per bagian (漢字読み, lalu 表記) dan kata soal minimal agar ujian terbuka.
const examPartSize = 10;
const examMinWords = 20;

/// Lulus kalau benar >= 70%.
bool examPassed(int correct, int total) => correct * 10 >= total * 7;

/// Keadaan ujian satu level (spec 2 dan 4.3).
class ExamStatus {
  const ExamStatus({required this.level, required this.unlocked, this.last, this.remaining = 0});

  final int level;

  /// Semua kanji level ini diperkenalkan dan kata soal cukup.
  final bool unlocked;

  /// Percobaan terakhir.
  final ExamAttempt? last;

  /// Kartu dari percobaan gagal terakhir yang belum dinilai lagi.
  final int remaining;

  bool get failed => last != null && !last!.passed;
  bool get canStart => unlocked && remaining == 0;
}

ExamStatus examStatus({
  required int level,
  required LevelProgress kanji,
  required int words,
  ExamAttempt? last,
  int remaining = 0,
}) =>
    ExamStatus(
      level: level,
      unlocked: kanji.total > 0 && kanji.introduced == kanji.total && words >= examMinWords,
      last: last,
      remaining: remaining,
    );

/// Kartu baru dengan level di bawah angka ini terkunci; 0 = tidak ada kunci.
int examLockLevel(Iterable<ExamAttempt> latest) =>
    latest.where((a) => !a.passed).fold(0, (m, a) => a.level > m ? a.level : m);

/// Ujian yang ditampilkan di beranda (spec 5.1): level gagal yang mengunci, lalu level termudah
/// yang terbuka dan belum pernah lulus.
ExamStatus? homeExam(List<ExamStatus> all) {
  final failed = all.where((s) => s.failed).toList()..sort((a, b) => b.level.compareTo(a.level));
  if (failed.isNotEmpty) return failed.first;
  final open = all.where((s) => s.unlocked && s.last == null).toList()..sort((a, b) => b.level.compareTo(a.level));
  return open.firstOrNull;
}

/// Kartu yang dijadwalkan ulang dari jawaban salah (spec 4.2), urut soal, tanpa duplikat.
List<String> lapsedCards(List<({ExamQuestion q, int chosen})> wrong, bool Function(String cardId) hasCard) {
  final out = <String>[];
  void add(String id) {
    if (!out.contains(id)) out.add(id);
  }

  for (final (:q, :chosen) in wrong) {
    final tulis = CardState.vocabCardId(CardKind.tulis, q.vocabId);
    if (q.kind == CardKind.tulis && hasCard(tulis)) {
      add(tulis);
    } else {
      add(CardState.vocabCardId(CardKind.baca, q.vocabId));
    }
    if (q.kind != CardKind.tulis) continue;
    final right = q.written.runes.toList(), picked = q.options[chosen].runes.toList();
    if (right.length != picked.length) continue;
    for (var i = 0; i < right.length; i++) {
      final c = String.fromCharCode(right[i]);
      if (right[i] != picked[i] && hasKanji(c) && hasCard(CardState.idFor(c))) add(CardState.idFor(c));
    }
  }
  return out;
}
