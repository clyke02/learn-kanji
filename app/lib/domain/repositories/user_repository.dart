import '../entities/entities.dart';

/// Data milik pengguna (`user.db`): kartu, log review, catatan, antrean, pengaturan.
abstract interface class UserRepository {
  Future<CardState?> card(String cardId);

  /// Review: jatuh tempo sebelum awal besok (lokal). Learning/Relearning: jatuh tempo <= sekarang.
  /// Kartu yang kanjinya tidak ada di content disembunyikan.
  Future<List<CardState>> dueCards(DateTime nowLocal);

  Future<void> recordReview(CardState updated, Grade g,
      {required DateTime at, required int durationMs, required bool isFirst});

  /// Kanji yang diperkenalkan pada hari lokal itu (kartu baru + pelajaran tertunda).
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

  /// `seenAt` pertama dipertahankan.
  Future<void> markLessonSeen(String literal, DateTime at);
  Future<List<String>> pendingLessons();
  Future<Map<String, DateTime>> pendingSeenAt();

  /// Null kalau log masih < 50.
  Future<({double reviewSec, double newSec})?> avgDurations();

  Future<bool> backupDue(DateTime now);
}
