import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kanji_app/core/state/async_state.dart';
import 'package:kanji_app/core/utils/data_changes.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/repositories/content_repository.dart';
import 'package:kanji_app/domain/repositories/user_repository.dart';
import 'package:kanji_app/presentation/dictionary/dictionary_controller.dart';

/// Konten yang pencariannya selalu gagal. Metode lain tidak dipakai controller kamus.
class _FailingContent implements ContentRepository {
  @override
  Future<List<KanjiDetail>> search(String input, {required UserRepository user, int limit = 50}) =>
      Future.error(StateError('kanji'));

  @override
  Future<List<VocabEntry>> searchVocab(String input, {required UserRepository user, int limit = 50}) =>
      Future.error(StateError('kosakata'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoUser implements UserRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    Get
      ..reset()
      ..put<UserRepository>(_NoUser())
      ..put<ContentRepository>(_FailingContent())
      ..put(DataChanges());
  });
  tearDown(Get.reset);

  test('kanji dan kosakata sama-sama gagal: galat tampil, tanpa galat async tak tertangani', () async {
    final c = DictionaryController();
    c.query.value = '休';
    await c.search();
    expect(c.results.value, isA<AsyncFailure<DictionaryResults>>());
    await Future<void>.delayed(Duration.zero);
    c.onClose();
  });
}
