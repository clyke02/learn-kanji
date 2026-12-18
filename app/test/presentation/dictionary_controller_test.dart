import 'dart:async';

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

/// Pencarian 'a' gagal setelah [failA] diselesaikan; pencarian lain langsung kosong.
class _SlowFailContent implements ContentRepository {
  final failA = Completer<void>();

  Future<List<T>> _run<T>(String input) async {
    if (input != 'a') return [];
    await failA.future;
    throw StateError('lama');
  }

  @override
  Future<List<KanjiDetail>> search(String input, {required UserRepository user, int limit = 50}) => _run(input);

  @override
  Future<List<VocabEntry>> searchVocab(String input, {required UserRepository user, int limit = 50}) => _run(input);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Pencarian selalu kosong, seperti input yang kanjinya tidak ada di data.
class _EmptyContent implements ContentRepository {
  @override
  Future<List<KanjiDetail>> search(String input, {required UserRepository user, int limit = 50}) async => [];

  @override
  Future<List<VocabEntry>> searchVocab(String input, {required UserRepository user, int limit = 50}) async => [];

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

  test('galat pencarian lama tidak menimpa hasil ketikan terbaru', () async {
    final content = _SlowFailContent();
    Get.replace<ContentRepository>(content);
    final c = DictionaryController();
    c.query.value = 'a';
    final old = c.search();
    c.query.value = 'ab';
    await c.search();
    content.failA.complete();
    await old;
    expect(c.results.value, isA<AsyncData<DictionaryResults>>());
    c.onClose();
  });

  test('kanji tanpa hasil masuk missing sekali per karakter; hasil itu tidak dianggap kosong', () async {
    Get.replace<ContentRepository>(_EmptyContent());
    final c = DictionaryController();
    c.query.value = '仝a仝';
    await c.search();
    final found = (c.results.value! as AsyncData<DictionaryResults>).value;
    expect(found.missing, ['仝']);
    expect(found.isEmpty, isFalse);
    expect(const DictionaryResults(kanji: [], vocab: []).isEmpty, isTrue);
    c.onClose();
  });
}
