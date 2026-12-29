import '../entities/entities.dart';
import 'user_repository.dart';

/// Data kanji bawaan (`content.db`, baca-saja).
abstract interface class ContentRepository {
  /// Maksimal [n] ID kartu baru (spec 8.3): pending yang masih sah, lalu `baca:` kata yang terbuka,
  /// lalu `tulis:` yang kartu bacanya stabil >= 7 hari, lalu `kanji:` (prioritas dulu) hanya kalau
  /// [vocabQueue] < 30. Item yang sudah punya kartu atau hilang dari konten dilewati.
  /// [lockedBelow] > 0 (ujian gagal): kanji jalur dan kata dengan level di bawah angka itu tidak diberikan.
  Future<List<String>> nextNewCards(int n,
      {required List<String> priority, required List<String> pending, int lockedBelow = 0});

  /// Kata di jalur belajar yang sudah terbuka (semua kanjinya dikenal, level tidak di atas level aktif
  /// dan tidak di bawah [lockedBelow]) tapi belum punya kartu baca.
  Future<int> vocabQueue({int lockedBelow = 0});

  /// ID kata soal ujian level itu: kata jalur berkanji yang sudah punya kartu baca, urut `learn_order`.
  Future<List<String>> examWords(int level);


  /// Semua kata berkartu baca (tanpa ganda, urutan bebas) beserta kalimat contoh pertama yang memuat tulisannya
  /// persis tepat sekali dan semua kanjinya sudah punya kartu. Kata tanpa kalimat seperti itu dilewati.
  Future<List<QuizItem>> quizItems();

  /// Tulisan unik semua kata yang sudah punya kartu baca.
  Future<List<String>> learnedWritten();

  /// Per level (5 → 2).
  Future<Map<int, LevelProgress>> levelProgress();

  /// Kata di jalur belajar per level: diperkenalkan = punya kartu baca, dikuasai = stabilitas baca >= 21.
  Future<Map<int, LevelProgress>> vocabLevelProgress();
  Future<Map<int, int>> levelTotals();
  Future<String> contentVersion();

  Future<KanjiDetail?> detail(String literal, {required UserRepository user});

  /// Path goresan KanjiVG urut nomor goresan; kosong kalau kanji tidak punya data.
  Future<List<String>> strokePaths(String literal);

  /// Hasil yang cocok lewat bacaan utama didahulukan, lalu `learn_order`.
  Future<List<KanjiDetail>> search(String input, {required UserRepository user, int limit = 50});

  /// Input berkanji dicari di tulisan; input lain lewat FTS (tulisan, bacaan, romaji, arti) dan arti hasil edit.
  /// Kata di jalur belajar didahulukan, lalu `learn_order`, level, ID.
  Future<List<VocabEntry>> searchVocab(String input, {required UserRepository user, int limit = 50});

  /// Kata dengan arti/bacaan hasil edit, kanji penyusun, status kartu, dan pengecoh. Null kalau ID tidak ada.
  Future<VocabDetail?> vocab(String id, {required UserRepository user});

  /// Contoh kosakata untuk kanji ini (maksimal 3, dari pipeline), urut peringkat.
  Future<List<VocabEntry>> examples(String literal, {required UserRepository user});

}
