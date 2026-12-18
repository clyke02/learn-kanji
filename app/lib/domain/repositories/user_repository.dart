import '../entities/entities.dart';

/// Data milik pengguna (`user.db`): kartu, log review, catatan, antrean, pengaturan.
abstract interface class UserRepository {
  Future<CardState?> card(String cardId);

  /// Review: jatuh tempo sebelum awal besok (lokal). Learning/Relearning: jatuh tempo <= sekarang.
  /// Kartu yang kanji atau katanya tidak ada di content disembunyikan.
  Future<List<CardState>> dueCards(DateTime nowLocal);

  Future<void> recordReview(CardState updated, Grade g,
      {required DateTime at, required int durationMs, required bool isFirst});

  /// Kartu yang diperkenalkan pada hari lokal itu (kartu baru + pengenalan tertunda).
  Future<int> introducedOn(DateTime localDay);

  /// Jumlah penilaian pada hari lokal itu.
  Future<int> reviewsOn(DateTime localDay);

  Future<KanjiNote?> note(String literal);

  /// Catatan tanpa isi menghapus baris.
  Future<void> saveNote(KanjiNote n);

  Future<Settings> settings();
  Future<void> saveSettings(Settings s);

  Future<void> enqueuePriority(String literal);
  Future<List<String>> priorityQueue();

  /// Catat bahwa halaman pengenalan kartu ini sudah dilihat. `seenAt` pertama dipertahankan.
  Future<void> markIntroSeen(String cardId, DateTime at);

  /// Kartu yang sudah dikenalkan tapi belum dites, dengan waktu pertama dilihat; urut waktu dilihat.
  Future<Map<String, DateTime>> pendingSeenAt();

  Future<VocabNote?> vocabNote(String vocabId);

  /// Catatan tanpa isi menghapus baris.
  Future<void> saveVocabNote(VocabNote n);

  /// Null kalau log masih < 50.
  Future<({double reviewSec, double newSec})?> avgDurations();

  Future<bool> backupDue(DateTime now);

  /// Percobaan ujian terakhir per level.
  Future<Map<int, ExamAttempt>> latestExams();

  /// Kartu di [cardIds] yang masih ada dan belum dinilai lagi setelah [at].
  Future<int> unreviewedSince(List<String> cardIds, DateTime at);

  /// Simpan percobaan dan nilai setiap kartu di [lapses] dengan Lupa pada waktu ujian, dalam satu transaksi.
  Future<void> recordExam(ExamAttempt a, List<({CardState card, int durationMs})> lapses);

  /// Akurasi 30 hari, streak, dan jumlah penilaian 14 hari terakhir, per hari lokal [nowLocal].
  Future<StudyStats> stats(DateTime nowLocal);
}
