import 'package:drift/drift.dart' show QueryExecutor, QueryInterceptor, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/data/repositories/drift_content_repository.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/search_query.dart';
import 'package:kanji_app/domain/services/srs.dart';

import '../support/exam_seed.dart';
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

  test('bahan latihan: kalimat bentuk persis, kata muncul sekali, semua kanjinya sudah dipelajari', () async {
    expect(await repo.quizItems(), isEmpty);
    expect(await repo.learnedWritten(), isEmpty);
    final ids = (await seedN5(db, u)).toSet();
    final known = {
      for (final r in await db.customSelect('SELECT literal FROM content.kanji WHERE level = 5').get())
        r.read<String>('literal'),
    };
    final items = await repo.quizItems();
    expect(items, isNotEmpty);
    expect({for (final i in items) i.vocabId}, hasLength(items.length));
    for (final i in items) {
      final ja = i.sentence.ja;
      expect(ids, contains(i.vocabId));
      expect(i.sentence.word, i.written);
      expect(ja.indexOf(i.written), ja.lastIndexOf(i.written), reason: 'jawaban tidak boleh terlihat di kalimat: $ja');
      for (final ch in ja.split('')) {
        if (hasKanji(ch)) expect(known, contains(ch), reason: 'kanji belum dipelajari di $ja');
      }
    }
    expect(await repo.learnedWritten(), contains('学校'));
  });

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

  test('kalimat contoh 休む: 1–3 kalimat, kata yang ditandai adalah bentuk 休…', () async {
    final s = (await repo.vocab('休む|やすむ', user: u))!.sentences;
    expect(s.length, inInclusiveRange(1, 3));
    for (final x in s) {
      expect(x.word, startsWith('休'));
      expect(x.before + x.word + x.after, x.ja);
      expect(x.translation, isNotEmpty);
    }
  });

  test('romaji kalimat 休む: berspasi per kata, kata yang dipelajari ditandai', () async {
    final s = (await repo.vocab('休む|やすむ', user: u))!.sentences.first;
    expect(s.romaji, 'koko de yasumimashō.');
    expect(s.romajiWord, 'yasumimashō');
    expect(s.romajiBefore + s.romajiWord + s.romajiAfter, s.romaji);
  });

  test('tautan tanpa rentang romaji (bacaan tidak cocok kamus): romaji null', () async {
    final r = (await db.customSelect(
      'SELECT vs.vocab_id, vs.rank FROM content.vocab_sentence vs JOIN content.vocab v ON v.id = vs.vocab_id '
      'WHERE vs.r_start IS NULL AND v.in_path = 1 LIMIT 1',
    ).get()).single;
    final s = (await repo.vocab(r.read<String>('vocab_id'), user: u))!.sentences[r.read<int>('rank') - 1];
    expect(s.romaji, isNull);
    // bacaan otomatis kata itu bisa salah: furigana yang menimpa kata ikut disembunyikan
    expect(s.ruby.where((g) => g.start < s.start + s.length && g.start + g.length > s.start), isEmpty);
  });

  test('furigana kalimat 休む: kelompok per kanji di posisi UTF-16, bacaan hiragana', () async {
    final s = (await repo.vocab('休む|やすむ', user: u))!.sentences.first;
    expect(s.ruby, contains((start: s.start, length: 1, text: 'やす')));
    for (final g in s.ruby) {
      expect(g.start + g.length, lessThanOrEqualTo(s.ja.length));
      expect(g.text, isNotEmpty);
    }
  });

  test('kata tanpa kalimat (～日|～にち): daftar kosong', () async {
    expect((await repo.vocab('～日|～にち', user: u))!.sentences, isEmpty);
  });

  test('kata N5: kalimat setara level didahulukan (20 kata jalur pertama yang punya kalimat)', () async {
    final harder = {
      for (final r in await db.customSelect('SELECT literal FROM content.kanji WHERE level BETWEEN 1 AND 4').get())
        r.read<String>('literal'),
    };
    final ids = await db.customSelect(
      'SELECT v.id FROM content.vocab v WHERE v.in_path = 1 AND v.level = 5 '
      'AND v.id IN (SELECT vocab_id FROM content.vocab_sentence) ORDER BY v.learn_order LIMIT 20',
    ).get();
    expect(ids, hasLength(20));
    bool isHarder(ExampleSentence s) => s.ja.split('').any(harder.contains);
    var equal = 0;
    for (final r in ids) {
      final id = r.read<String>('id');
      final s = (await repo.vocab(id, user: u))!.sentences;
      // Kalimat pertama lebih sulit hanya kalau tidak ada kalimat setara level sama sekali (lapis kedua).
      if (isHarder(s.first)) {
        expect(s.every(isHarder), isTrue, reason: '$id: ${s.map((x) => x.ja)}');
      } else {
        equal++;
      }
    }
    expect(equal, greaterThanOrEqualTo(15));
  });

  test('semua offset kalimat sah sebagai indeks UTF-16 Dart', () async {
    final rows = await db.customSelect(
      'SELECT s.ja, vs.start, vs.len FROM content.vocab_sentence vs JOIN content.sentence s ON s.id = vs.sentence_id',
    ).get();
    expect(rows.length, greaterThan(10000));
    for (final r in rows) {
      final ja = r.read<String>('ja'), start = r.read<int>('start'), n = r.read<int>('len');
      expect(ja.substring(start, start + n).trim(), isNotEmpty);
    }
  });

  test('path goresan 十: 2 goresan berurutan, detail hasStrokes', () async {
    final p = await repo.strokePaths('十');
    expect(p, hasLength(2));
    expect(p.every((s) => s.startsWith('M') && s.contains(' C')), isTrue);
    expect(Stroke.parse(p.first).start.y, closeTo(51, 1)); // goresan 1 mendatar
    expect((await repo.detail('十', user: u))!.hasStrokes, isTrue);
  });

  test('kanji level 0 tanpa data KanjiVG (咖): path kosong, hasStrokes false', () async {
    expect(await repo.strokePaths('咖'), isEmpty);
    expect((await repo.detail('咖', user: u))!.hasStrokes, isFalse);
    expect(await repo.strokePaths('仝'), isEmpty); // tidak ada di data sama sekali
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
    expect(await repo.detail('仝', user: u), isNull); // tidak ada di KANJIDIC2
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
    final r = await repo.search('ryo', user: u, limit: 300); // 50 teratas kini semuanya lewat bacaan utama
    String fold(String x) => x.replaceAll('ō', 'o').replaceAll('ū', 'u');
    final isPrimary = [for (final d in r) d.primaryReadings.any((x) => fold(x.romaji).startsWith('ryo'))];
    expect(isPrimary, contains(false), reason: 'ada hasil lewat bacaan non-utama');
    expect(isPrimary.indexOf(false), greaterThan(isPrimary.lastIndexOf(true)));
  });

  test('bacaan hasil edit ikut dihitung sebagai bacaan utama saat mengurutkan', () async {
    String fold(String x) => x.replaceAll('ō', 'o').replaceAll('ū', 'u');
    bool viaPrimary(KanjiDetail d) => d.primaryReadings.any((x) => fold(x.romaji).startsWith('ryo'));
    final before = await repo.search('ryo', user: u, limit: 300);
    final other = before.firstWhere((d) => !viaPrimary(d));
    final reading = other.otherReadings.firstWhere((x) => fold(x.romaji).startsWith('ryo'));
    await u.saveNote(KanjiNote(literal: other.literal, readingOverride: reading.kana));
    final after = await repo.search('ryo', user: u, limit: 300);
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

  test('vocab 一|いち: arti satu, kanji [一], pengecoh baca にち/いく/いま, tulis 了/丁/三', () async {
    final d = (await repo.vocab('一|いち', user: u))!;
    expect(d.entry.written, '一');
    expect(d.entry.reading, 'いち');
    expect(d.entry.romaji, 'ichi');
    expect(d.entry.meaning, 'satu');
    expect(d.entry.level, 5);
    expect(d.entry.inPath, isTrue);
    expect(d.entry.edited, isFalse);
    expect(d.kanji.map((k) => k.literal), ['一']);
    expect(d.bacaDistractors.map((x) => x.text), ['にち', 'いく', 'いま']); // いつ sah menurut JMdict (一|いつ)
    expect(d.bacaDistractors.first.romaji, 'nichi');
    expect(d.tulisDistractors.map((x) => x.text), ['了', '丁', '三']); // kandidat berubah karena jalur kini memuat N1 (R3)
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

  test('vocabLevelProgress N5: total 544', () async {
    final p = await repo.vocabLevelProgress();
    expect(p[5], (introduced: 0, mastered: 0, total: 544));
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

  test('kanji level 0 tidak pernah jadi kartu baru sendiri, tapi bisa lewat prioritas', () async {
    final all = await repo.nextNewCards(5000, priority: const [], pending: const []);
    expect(all, hasLength(2211)); // N5–N1
    expect(all, isNot(contains('kanji:嘘'))); // 嘘 level 0 di data asli (凪 ternyata N1)
    expect(await repo.nextNewCards(1, priority: const ['嘘'], pending: const []), ['kanji:嘘']);
  });

  test('progres level hanya N5–N1 dan tidak menghitung kartu kanji level 0', () async {
    final srs = Srs(fuzz: false), now = DateTime(2026, 12, 18, 10);
    final c = srs.newCard('kanji:嘘', now.toUtc());
    await u.recordReview(srs.review(c, Grade.ingat, now).card, Grade.ingat, at: now, durationMs: 1, isFirst: true);
    final p = await repo.levelProgress();
    expect(p.keys, [5, 4, 3, 2, 1]);
    expect(p.values.fold(0, (a, l) => a + l.introduced), 0);
    expect((await u.dueCards(now.add(const Duration(days: 30)))).map((c) => c.cardId), contains('kanji:嘘'));
  });

  test('detail 嘘: level 0, learnOrder null, arti Inggris', () async {
    final d = (await repo.detail('嘘', user: u))!;
    expect((d.level, d.learnOrder), (0, null));
    expect(d.meaning, d.meaningEn);
    expect(d.meaningEn, contains('lie'));
  });

  test('kamus menemukan 凪 dan 朝凪', () async {
    expect((await repo.search('凪', user: u)).map((d) => d.literal), ['凪']);
    expect((await repo.search('嘘', user: u)).map((d) => d.literal), ['嘘']);
    expect((await repo.searchVocab('朝凪', user: u)).first.id, '朝凪|あさなぎ');
    expect((await repo.searchVocab('asanagi', user: u)).map((e) => e.id), contains('朝凪|あさなぎ'));
  });

  test('人: tetap 50 hasil dengan kata jalur di depan', () async {
    final ids = (await repo.searchVocab('人', user: u)).map((e) => e.id).toList();
    expect(ids, hasLength(50));
    expect((await repo.vocab(ids.first, user: u))!.entry.inPath, isTrue);
  });

  test('urutan kata: jalur dulu, lalu kata umum (加: 10 jalur, 30 umum, ratusan tidak umum)', () async {
    final ids = (await repo.searchVocab('加', user: u)).map((e) => e.id).toList();
    expect(ids, hasLength(50));
    final rows = await db.customSelect(
      'SELECT id, in_path, common FROM content.vocab WHERE id IN (${List.filled(ids.length, '?').join(',')})',
      variables: [for (final i in ids) Variable.withString(i)],
    ).get();
    final key = {for (final r in rows) r.read<String>('id'): (r.read<int>('in_path'), r.read<int>('common'))};
    final keys = [for (final i in ids) key[i]!];
    expect(keys.first.$1, 1);
    for (var i = 1; i < keys.length; i++) {
      final (a, b) = (keys[i - 1], keys[i]);
      expect(a.$1 >= b.$1, isTrue, reason: 'jalur dulu: $i');
      if (a.$1 == 0 && b.$1 == 0) expect(a.$2 >= b.$2, isTrue, reason: 'kata umum dulu: $i');
    }
  });

  test('kecepatan pencarian di PC (R2)', () async {
    for (final q in ['人', 'k', 'a', '休み', 'asa']) {
      var best = 1 << 30; // terbaik dari 3: proses test lain berjalan paralel dan merebut CPU
      for (var i = 0; i < 3; i++) {
        final sw = Stopwatch()..start();
        await (repo.search(q, user: u), repo.searchVocab(q, user: u)).wait;
        if (sw.elapsedMilliseconds < best) best = sw.elapsedMilliseconds;
      }
      // ignore: avoid_print
      print('cari "$q": $best ms');
      expect(best, lessThan(1000)); // plafon kasar; jaminan sebenarnya ada di test rencana kueri di bawah
    }
  });

  test('pencarian kata memakai indeks, bukan memindai 200 ribu kata (R2)', () async {
    final rec = _SqlRecorder();
    final recorded = await openTestDb(interceptor: rec);
    final r = DriftContentRepository(recorded), ru = DriftUserRepository(recorded);
    Future<String> plan(String input) async {
      rec.selects.clear();
      await r.searchVocab(input, user: ru);
      final (sql, args) = rec.selects.firstWhere((s) => s.$1.contains('FROM content.vocab v'));
      final rows = await recorded.customSelect('EXPLAIN QUERY PLAN $sql', variables: [for (final a in args) Variable(a)]).get();
      return rows.map((x) => x.read<String>('detail')).join(' | ');
    }

    expect(await plan('a'), contains('vocab_rank'));
    expect(await plan('人'), contains('vocab_kanji_literal'));
    await recorded.close();
  });

  test('kata soal ujian: kata jalur berkanji level itu yang punya kartu baca', () async {
    Future<void> seed(String id) => db.customStatement(
          'INSERT INTO card_states (card_id, fsrs_json, state, stability, due_utc, introduced_at) '
          "VALUES (?, '{}', 2, 1, 1764900000, 1764900000)",
          [id],
        );
    for (final id in ['kanji:一', 'kanji:日', 'kanji:本', 'baca:一日|いちにち', 'baca:日本|にほん']) {
      await seed(id);
    }
    expect(await repo.examWords(5), ['一日|いちにち']); // 本|ほん belum punya kartu baca
    expect(await repo.examWords(3), ['日本|にほん']);
    expect(await repo.examWords(1), isEmpty);
  });
}

class _SqlRecorder extends QueryInterceptor {
  final selects = <(String, List<Object?>)>[];

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) {
    selects.add((statement, args));
    return super.runSelect(executor, statement, args);
  }
}

class _SelectCounter extends QueryInterceptor {
  int selects = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) {
    selects++;
    return super.runSelect(executor, statement, args);
  }
}
