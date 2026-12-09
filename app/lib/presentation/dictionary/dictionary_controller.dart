import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';

/// Hasil kamus: kanji dan kata, masing-masing sudah terurut.
class DictionaryResults {
  const DictionaryResults({required this.kanji, required this.vocab});

  final List<KanjiDetail> kanji;
  final List<VocabEntry> vocab;

  bool get isEmpty => kanji.isEmpty && vocab.isEmpty;
}

class DictionaryController extends GetxController {
  final UserRepository _user = Get.find();
  final ContentRepository _content = Get.find();
  final DataChanges _changes = Get.find();

  final input = TextEditingController();
  final query = ''.obs;

  /// Null selama belum ada yang diketik.
  final results = Rxn<AsyncState<DictionaryResults>>();

  @override
  void onInit() {
    super.onInit();
    debounce(query, (_) => search(), time: const Duration(milliseconds: 200));
    // Status dan arti bisa berubah di detail atau sesi; segarkan hasil yang sedang tampil.
    ever(_changes.version, (_) {
      if (query.value.trim().isNotEmpty) search();
    });
  }

  @override
  void onClose() {
    input.dispose();
    super.onClose();
  }

  void onChanged(String text) => query.value = text;

  Future<void> search() async {
    final q = query.value.trim();
    if (q.isEmpty) {
      results.value = null;
      return;
    }
    results.value ??= const AsyncLoading();
    try {
      // Ditunggu bersama: kalau keduanya gagal, galat kedua tidak lolos sebagai galat async tak tertangani.
      final (kanji, vocab) = await (_content.search(q, user: _user), _content.searchVocab(q, user: _user)).wait;
      final found = DictionaryResults(kanji: kanji, vocab: vocab);
      if (q == query.value.trim()) results.value = AsyncData(found);
    } catch (e) {
      if (q == query.value.trim()) results.value = AsyncFailure(e);
    }
  }
}
