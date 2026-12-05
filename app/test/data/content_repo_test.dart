import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/repositories/drift_content_repository.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/search_query.dart';

import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late DriftContentRepository repo;
  late DriftUserRepository u;
  setUp(() async {
    db = await openTestDb();
    repo = DriftContentRepository(db);
    u = DriftUserRepository(db);
  });
  tearDown(() => db.close());

  test('toFtsQuery', () {
    expect(toFtsQuery('yasu'), '"yasu"*');
    expect(toFtsQuery('  Rest  day '), '"rest"* "day"*');
    expect(toFtsQuery('キュウ'), '"きゅう"*');
    expect(toFtsQuery('NOT'), '"not"*');
    expect(toFtsQuery('a"b'), '"a"* "b"*');
    for (final bad in ['', '   ', '"', '*', '-', '(', '😀']) {
      expect(toFtsQuery(bad), isNull, reason: bad);
    }
  });

  test('detail 休', () async {
    final d = await repo.detail('休', user: u);
    expect(d!.meaning, 'istirahat, libur');
    expect(d.meaningEn, contains('rest'));
    expect((d.level, d.strokes, d.edited), (5, 6, false));
    expect(d.components.map((c) => c.char), ['亻', '木']);
    expect(d.components.first.meaning, isNotEmpty);
    expect(d.readings.where((r) => r.isPrimary).map((r) => r.kana), containsAll(['キュウ', 'やす.む']));
    expect(d.readings.where((r) => !r.isPrimary).map((r) => r.kana), contains('やす.める'));
    expect(d.similar, isNotEmpty);
    expect(d.card, isNull);
    expect(await repo.detail('鬱', user: u), isNull);
  });

  test('override arti dan bacaan menang, ditandai edited', () async {
    await u.saveNote(const KanjiNote(literal: '休', meaningOverride: 'rehat', readingOverride: 'キュウ、やす.む'));
    final d = (await repo.detail('休', user: u))!;
    expect((d.meaning, d.edited), ('rehat', true));
    final primary = d.readings.where((r) => r.isPrimary).toList();
    expect(primary.map((r) => r.kana), ['キュウ', 'やす.む']);
    expect(primary.map((r) => r.kind), ['on', 'kun']);
    expect(primary.first.romaji, 'kyū');
    expect((await repo.search('rehat', user: u)).first.literal, '休');
  });

  test('cari romaji/kana/arti/kanji', () async {
    expect((await repo.search('yasu', user: u)).first.literal, anyOf('休', '安'));
    expect((await repo.search('やす', user: u)).map((d) => d.literal), contains('休'));
    expect((await repo.search('ヤスム', user: u)).map((d) => d.literal), contains('休'));
    expect((await repo.search('istirahat', user: u)).first.literal, '休');
    expect((await repo.search('休み', user: u)).first.literal, '休');
    expect((await repo.search('日本', user: u)).map((d) => d.literal), ['日', '本']);
  });

  test('romaji tanpa makron tetap mendahulukan bacaan utama', () async {
    final r = await repo.search('ryo', user: u);
    String fold(String x) => x.replaceAll('ō', 'o').replaceAll('ū', 'u');
    final isPrimary = [for (final d in r) d.primaryReadings.any((x) => fold(x.romaji).startsWith('ryo'))];
    expect(isPrimary, contains(false), reason: 'ada hasil lewat bacaan non-utama');
    expect(isPrimary.indexOf(false), greaterThan(isPrimary.lastIndexOf(true)));
  });

  for (final bad in ['', '   ', '"', '*', '-', '(', 'a"b', '😀', 'NOT', 'AND OR']) {
    test('input aneh "$bad" tidak crash', () async {
      final r = await repo.search(bad, user: u);
      expect(r, isA<List<KanjiDetail>>());
    });
  }
}
