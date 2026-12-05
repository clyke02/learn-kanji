import '../entities/entities.dart';
import 'user_repository.dart';

/// Data kanji bawaan (`content.db`, baca-saja).
abstract interface class ContentRepository {
  /// Pending, lalu prioritas, lalu `learn_order`. Kanji yang sudah punya kartu atau hilang dilewati.
  Future<List<String>> nextNewKanji(int n, {required List<String> priority, required List<String> pending});

  /// Per level (5 → 2).
  Future<Map<int, LevelProgress>> levelProgress();
  Future<Map<int, int>> levelTotals();
  Future<String> contentVersion();

  Future<KanjiDetail?> detail(String literal, {required UserRepository user});

  /// Hasil yang cocok lewat bacaan utama didahulukan, lalu `learn_order`.
  Future<List<KanjiDetail>> search(String input, {required UserRepository user, int limit = 50});

  /// Kata dengan arti/bacaan hasil edit, kanji penyusun, status kartu, dan pengecoh. Null kalau ID tidak ada.
  Future<VocabDetail?> vocab(String id, {required UserRepository user});

  /// Contoh kosakata untuk kanji ini (maksimal 3, dari pipeline), urut peringkat.
  Future<List<VocabEntry>> examples(String literal, {required UserRepository user});

}
