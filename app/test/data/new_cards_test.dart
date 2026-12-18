import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_content_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';

import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late DriftContentRepository repo;

  setUp(() async {
    db = await openTestDb();
    repo = DriftContentRepository(db);
  });
  tearDown(() => db.close());

  /// Kartu tiruan: hanya ID dan stabilitas yang dibaca oleh antrean.
  Future<void> seed(String cardId, {double stability = 1}) => db.customStatement(
        'INSERT INTO card_states (card_id, fsrs_json, state, stability, due_utc, introduced_at) '
        "VALUES (?, '{}', 2, ?, 1764900000, 1764900000)",
        [cardId, stability],
      );

  Future<void> seedKanji(String where) => db.customStatement(
        "INSERT INTO card_states (card_id, fsrs_json, state, stability, due_utc, introduced_at) "
        "SELECT 'kanji:' || literal, '{}', 2, 1, 1764900000, 1764900000 FROM content.kanji WHERE $where",
      );

  Future<List<String>> next(int n, {List<String> priority = const [], List<String> pending = const []}) =>
      repo.nextNewCards(n, priority: priority, pending: pending);

  test('DB kosong: lima kanji pertama, kanji:日 dulu', () async {
    expect(await next(5), ['kanji:日', 'kanji:一', 'kanji:国', 'kanji:人', 'kanji:年']);
    expect(await repo.vocabQueue(), 0);
  });

  test('setelah 日 dan 一 dikenal: kata N5 terbuka dulu, lalu kanji', () async {
    await seed('kanji:日');
    await seed('kanji:一');
    final out = await next(8);
    expect(out, [
      'baca:～日|～にち',
      'baca:一|いち',
      'baca:一つ|ひとつ',
      'baca:一日|いちにち',
      'baca:一日|ついたち',
      'kanji:国',
      'kanji:人',
      'kanji:年',
    ]);
    expect(out, isNot(contains('baca:日|ひ'))); // N4, level aktif masih N5
    expect(await repo.vocabQueue(), 5);
  });

  test('semua kanji N5 dikenal: kata N4 日|ひ terbuka', () async {
    await seedKanji('level = 5');
    expect(await next(2000), contains('baca:日|ひ'));
  });

  test('antrean kosakata >= 30: tidak ada kanji baru', () async {
    await seedKanji('learn_order <= 15');
    expect(await repo.vocabQueue(), greaterThanOrEqualTo(30));
    final out = await next(60, priority: ['休']);
    expect(out, isNotEmpty);
    expect(out.where((id) => id.startsWith('kanji:')), isEmpty);
  });

  test('kartu tulis terbuka setelah stabilitas baca >= 7', () async {
    await seed('kanji:一');
    await seed('baca:一|いち', stability: 6.9);
    expect(await next(10), isNot(contains('tulis:一|いち')));
    await db.customStatement("UPDATE card_states SET stability = 7.0 WHERE card_id = 'baca:一|いち'");
    final out = await next(10);
    expect(out.indexOf('tulis:一|いち'), greaterThan(out.indexOf('baca:一つ|ひとつ')));
    expect(out.indexOf('tulis:一|いち'), lessThan(out.indexOf('kanji:日')));
    await seed('tulis:一|いち');
    expect(await next(10), isNot(contains('tulis:一|いち')));
  });

  test('pending lebih dulu; pending yang hilang dari konten atau sudah punya kartu dilewati', () async {
    await seed('kanji:一');
    await seed('baca:一つ|ひとつ');
    final out = await next(3, pending: ['baca:運転|うんてんする', 'baca:一つ|ひとつ', 'kanji:仝', 'baca:一日|いちにち']);
    expect(out, ['baca:一日|いちにち', 'baca:一|いち', 'kanji:日']);
  });

  test('prioritas kanji dari kamus didahulukan di antara kanji baru', () async {
    expect(await next(2, priority: ['休']), ['kanji:休', 'kanji:日']);
  });

  group('kunci ujian (lockedBelow)', () {
    Future<int> levelOf(String id) async {
      final kanji = id.startsWith('kanji:');
      final r = await db.customSelect(
        kanji ? 'SELECT level FROM content.kanji WHERE literal = ?' : 'SELECT level FROM content.vocab WHERE id = ?',
        variables: [Variable.withString(CardState.keyOf(id))],
      ).getSingle();
      return r.read<int>('level');
    }

    test('kanji dan kata level di bawah 5 tidak diberikan, kanji prioritas tetap', () async {
      await seedKanji('level = 5');
      expect([for (final id in await next(2000)) await levelOf(id)], contains(4)); // tanpa kunci
      final locked = await repo.nextNewCards(2000, priority: const [], pending: const [], lockedBelow: 5);
      expect(locked, isNotEmpty);
      for (final id in locked) {
        expect(await levelOf(id), greaterThanOrEqualTo(5), reason: id);
      }
      expect(await repo.vocabQueue(lockedBelow: 5), lessThan(await repo.vocabQueue()));
      await db.customStatement(
        "INSERT INTO card_states (card_id, fsrs_json, state, stability, due_utc, introduced_at) "
        "SELECT 'baca:' || id, '{}', 2, 1, 1764900000, 1764900000 FROM content.vocab WHERE in_path = 1 AND level = 5",
      );
      expect(await repo.vocabQueue(lockedBelow: 5), 0);
      final withPriority = await repo.nextNewCards(10, priority: ['凪'], pending: const [], lockedBelow: 5);
      expect(withPriority, ['kanji:凪']);
    });

    test('lockedBelow 0 sama dengan tanpa kunci', () async {
      await seedKanji('level = 5');
      expect(await repo.nextNewCards(50, priority: const [], pending: const [], lockedBelow: 0), await next(50));
    });
  });
}
