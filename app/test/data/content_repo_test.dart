import 'package:drift/drift.dart' show QueryExecutor, QueryInterceptor;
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

  test('bacaan hasil edit ikut dihitung sebagai bacaan utama saat mengurutkan', () async {
    String fold(String x) => x.replaceAll('ō', 'o').replaceAll('ū', 'u');
    bool viaPrimary(KanjiDetail d) => d.primaryReadings.any((x) => fold(x.romaji).startsWith('ryo'));
    final before = await repo.search('ryo', user: u);
    final other = before.firstWhere((d) => !viaPrimary(d));
    final reading = other.otherReadings.firstWhere((x) => fold(x.romaji).startsWith('ryo'));
    await u.saveNote(KanjiNote(literal: other.literal, readingOverride: reading.kana));
    final after = await repo.search('ryo', user: u);
    final firstOther = after.indexWhere((d) => !viaPrimary(d));
    expect(after.indexWhere((d) => d.literal == other.literal), lessThan(firstOther));
  });

  test('satu huruf: detail lengkap hanya dimuat untuk hasil yang tampil', () async {
    final counter = _SelectCounter();
    final counted = await openTestDb(interceptor: counter);
    addTearDown(counted.close);
    final r = await DriftContentRepository(counted).search('k', user: DriftUserRepository(counted), limit: 50);
    expect(r, hasLength(50));
    // Sebelumnya ~300 kandidat × 6 query detail. Sekarang beberapa query ringan + 50 detail.
    expect(counter.selects, lessThan(50 * 7 + 10));
  });

  for (final bad in ['', '   ', '"', '*', '-', '(', 'a"b', '😀', 'NOT', 'AND OR']) {
    test('input aneh "$bad" tidak crash', () async {
      final r = await repo.search(bad, user: u);
      expect(r, isA<List<KanjiDetail>>());
    });
  }

  test('vocab 一|いち: arti satu, kanji [一], pengecoh baca いつ/にち/いく, tulis 了/三/上', () async {
    final d = (await repo.vocab('一|いち', user: u))!;
    expect(d.entry.written, '一');
    expect(d.entry.reading, 'いち');
    expect(d.entry.romaji, 'ichi');
    expect(d.entry.meaning, 'satu');
    expect(d.entry.level, 5);
    expect(d.entry.inPath, isTrue);
    expect(d.entry.edited, isFalse);
    expect(d.kanji.map((k) => k.literal), ['一']);
    expect(d.bacaDistractors.map((x) => x.text), ['いつ', 'にち', 'いく']);
    expect(d.bacaDistractors.first.romaji, 'itsu');
    expect(d.tulisDistractors.map((x) => x.text), ['了', '三', '上']);
    expect(d.baca, isNull);
    expect(d.tulis, isNull);
  });

  test('examples 休: 休み|やすみ, 休む|やすむ, 夏休み|なつやすみ', () async {
    final ex = await repo.examples('休', user: u);
    expect(ex.map((e) => e.id), ['休み|やすみ', '休む|やすむ', '夏休み|なつやすみ']);
  });

  test('override arti dan bacaan kosakata tampil, edited true, romaji kosong', () async {
    await u.saveVocabNote(const VocabNote(vocabId: '一|いち', meaningOverride: 'satu buah', readingOverride: 'いつ'));
    final d = (await repo.vocab('一|いち', user: u))!;
    expect(d.entry.meaning, 'satu buah');
    expect(d.entry.reading, 'いつ');
    expect(d.originalReading, 'いち');
    expect(d.entry.romaji, '');
    expect(d.entry.edited, isTrue);
    expect(d.note!.readingOverride, 'いつ');
  });

  test('vocab ID tidak dikenal → null', () async {
    expect(await repo.vocab('運転|うんてんする', user: u), isNull);
  });

  test('vocabLevelProgress N5: total 510', () async {
    final p = await repo.vocabLevelProgress();
    expect(p[5], (introduced: 0, mastered: 0, total: 510));
    expect(p.keys, [5, 4, 3, 2]);
  });

  test('searchVocab taberu → 食べる|たべる paling atas', () async {
    final r = await repo.searchVocab('taberu', user: u);
    expect(r.first.id, '食べる|たべる');
  });

  test('searchVocab 休 memuat 休む|やすむ dan 休み|やすみ', () async {
    final ids = (await repo.searchVocab('休', user: u)).map((e) => e.id);
    expect(ids, containsAll(['休む|やすむ', '休み|やすみ']));
  });

  test('searchVocab menemukan override arti kosakata', () async {
    await u.saveVocabNote(const VocabNote(vocabId: '休む|やすむ', meaningOverride: 'rehat zzkata'));
    final r = await repo.searchVocab('zzkata', user: u);
    expect(r.map((e) => e.id), ['休む|やすむ']);
    expect(r.single.meaning, 'rehat zzkata');
  });

  test('searchVocab: urutan jalur belajar dulu, input aneh tidak crash', () async {
    final r = await repo.searchVocab('yasu', user: u);
    final firstOut = r.indexWhere((e) => !e.inPath);
    if (firstOut >= 0) expect(r.skip(firstOut).every((e) => !e.inPath), isTrue);
    for (final bad in ['', '"', '*', '😀']) {
      expect(await repo.searchVocab(bad, user: u), isEmpty, reason: bad);
    }
  });
}

class _SelectCounter extends QueryInterceptor {
  int selects = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) {
    selects++;
    return super.runSelect(executor, statement, args);
  }
}
