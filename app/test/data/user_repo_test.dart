import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';

import '../support/test_db.dart';

CardState cs(String id, {fsrs.State state = fsrs.State.review, required DateTime due, DateTime? introduced, double? stability}) =>
    CardState(
      cardId: id,
      card: fsrs.Card(cardId: 1, state: state, step: state == fsrs.State.review ? null : 0, stability: stability ?? 5, difficulty: 5, due: due.toUtc()),
      introducedAt: introduced ?? DateTime(2026, 12, 1, 9),
    );

void main() {
  late AppDatabase db;
  late DriftUserRepository repo;
  setUp(() async {
    db = await openTestDb();
    repo = DriftUserRepository(db);
  });
  tearDown(() => db.close());

  final now = DateTime(2026, 12, 5, 14, 0); // lokal

  test('review tersimpan dan terbaca kembali sama persis', () async {
    final c = cs('kanji:休', due: DateTime(2026, 12, 8, 10));
    await repo.recordReview(c, Grade.ingat, at: now, durationMs: 4200, isFirst: true);
    final back = await repo.card('kanji:休');
    expect(back!.card, c.card);
    expect(back.literal, '休');
    expect(back.introducedAt, c.introducedAt);
  });

  test('dueCards mengikuti batas hari lokal', () async {
    await repo.recordReview(cs('kanji:日', due: DateTime(2026, 12, 5, 23)), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('kanji:一', due: DateTime(2026, 12, 6, 0, 30)), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('kanji:国', state: fsrs.State.learning, due: now.add(const Duration(minutes: 5))), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('kanji:人', state: fsrs.State.relearning, due: now.subtract(const Duration(minutes: 1))), Grade.lupa, at: now, durationMs: 1, isFirst: false);
    final due = (await repo.dueCards(now)).map((c) => c.literal).toSet();
    expect(due, {'日', '人'});
  });

  test('kartu yang kanjinya hilang dari content disembunyikan, barisnya tetap', () async {
    await repo.recordReview(cs('kanji:鬱', due: DateTime(2026, 12, 1)), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    expect(await repo.dueCards(now), isEmpty);
    expect(await repo.card('kanji:鬱'), isNotNull);
  });

  test('introducedOn menghitung kartu dan pelajaran tertunda hari itu', () async {
    await repo.recordReview(cs('kanji:日', due: now, introduced: DateTime(2026, 12, 5, 8)), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    await repo.recordReview(cs('kanji:一', due: now, introduced: DateTime(2026, 12, 4, 23, 59)), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    await repo.markIntroSeen('kanji:国', DateTime(2026, 12, 5, 9));
    await repo.markIntroSeen('kanji:国', DateTime(2026, 12, 6, 9)); // seenAt pertama dipertahankan
    expect(await repo.pendingIntros(), ['kanji:国']);
    expect(await repo.introducedOn(DateTime(2026, 12, 5)), 2);
    expect(await repo.introducedOn(DateTime(2026, 12, 6)), 0);
  });

  test('recordReview menghapus dari pending dan antrean prioritas', () async {
    await repo.markIntroSeen('kanji:休', now);
    await repo.markIntroSeen('baca:休む|やすむ', now);
    await repo.enqueuePriority('休');
    await repo.enqueuePriority('木');
    expect(await repo.priorityQueue(), ['休', '木']);
    await repo.recordReview(cs('kanji:休', due: now), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    expect(await repo.pendingIntros(), ['baca:休む|やすむ']);
    expect(await repo.priorityQueue(), ['木']);
  });

  test('saveNote dengan semua field null menghapus baris', () async {
    await repo.saveNote(const KanjiNote(literal: '休', mnemonic: 'orang bersandar di pohon'));
    expect((await repo.note('休'))!.mnemonic, 'orang bersandar di pohon');
    await repo.saveNote(const KanjiNote(literal: '休'));
    expect(await repo.note('休'), isNull);
  });

  test('settings default lalu tersimpan', () async {
    final s = await repo.settings();
    expect((s.newPerDay, s.romaji, s.brakeLimit, s.themeMode, s.lastBackupAt), (25, true, 200, AppThemeMode.system, null));
    await repo.saveSettings(s
      ..newPerDay = 10
      ..romaji = false
      ..brakeLimit = 0
      ..themeMode = AppThemeMode.dark
      ..lastBackupAt = DateTime(2026, 12, 5, 10));
    final t = await repo.settings();
    expect((t.newPerDay, t.romaji, t.brakeLimit, t.themeMode, t.lastBackupAt), (10, false, 0, AppThemeMode.dark, DateTime(2026, 12, 5, 10)));
  });

  test('kunci lama newPerDay=15 tidak memengaruhi default 25', () async {
    await db.customStatement("INSERT INTO settings(key, value) VALUES ('newPerDay', '15')");
    expect((await repo.settings()).newPerDay, 25);
    await repo.saveSettings((await repo.settings())..newPerDay = 30);
    final rows = await db.customSelect("SELECT value FROM settings WHERE key = 'newCardsPerDay'").get();
    expect(rows.single.read<String>('value'), '30');
  });

  test('avgDurations null kalau log < 50, lalu rata-rata nyata', () async {
    for (var i = 0; i < 49; i++) {
      await repo.recordReview(cs('kanji:日', due: now), Grade.ingat, at: now, durationMs: 6000, isFirst: false);
    }
    expect(await repo.avgDurations(), isNull);
    await repo.recordReview(cs('kanji:一', due: now), Grade.ingat, at: now, durationMs: 30000, isFirst: true);
    expect(await repo.avgDurations(), (reviewSec: 6.0, newSec: 30.0));
  });

  test('backupDue: tanpa kartu false, 15 hari setelah kartu pertama true, setelah backup false', () async {
    expect(await repo.backupDue(now), isFalse);
    await repo.recordReview(cs('kanji:日', due: now, introduced: DateTime(2026, 11, 20, 9)), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    expect(await repo.backupDue(DateTime(2026, 12, 2, 9)), isFalse);
    expect(await repo.backupDue(DateTime(2026, 12, 5, 9)), isTrue);
    await repo.saveSettings((await repo.settings())..lastBackupAt = DateTime(2026, 12, 5, 9));
    expect(await repo.backupDue(DateTime(2026, 12, 6)), isFalse);
  });

  test('kartu kata yang hilang dari konten disembunyikan dari ulangan', () async {
    final due = DateTime(2026, 12, 1, 9);
    await repo.recordReview(cs('baca:運転|うんてんする', due: due), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('baca:休む|やすむ', due: due), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    await repo.recordReview(cs('tulis:休む|やすむ', due: due), Grade.ingat, at: now, durationMs: 1, isFirst: false);
    final ids = (await repo.dueCards(now)).map((c) => c.cardId).toList();
    expect(ids, unorderedEquals(['baca:休む|やすむ', 'tulis:休む|やすむ']));
    expect(await repo.card('baca:運転|うんてんする'), isNotNull); // disembunyikan, tidak dihapus
  });

  test('kartu kosakata tidak menghapus antrean prioritas kanji', () async {
    await repo.enqueuePriority('休');
    await repo.recordReview(cs('baca:休|きゅう', due: now), Grade.ingat, at: now, durationMs: 1, isFirst: true);
    expect(await repo.priorityQueue(), ['休']);
  });

  test('ID kartu ber-jenis', () {
    final c = cs('tulis:一日|ついたち', due: now);
    expect(c.kind, CardKind.tulis);
    expect(c.key, '一日|ついたち');
    expect(CardState.vocabCardId(CardKind.baca, '一|いち'), 'baca:一|いち');
    expect(cs('kanji:日', due: now).kind, CardKind.kanji);
  });

  test('catatan kosakata: simpan, baca, kosong menghapus', () async {
    await repo.saveVocabNote(const VocabNote(vocabId: '一|いち', meaningOverride: 'satu buah'));
    expect((await repo.vocabNote('一|いち'))!.meaningOverride, 'satu buah');
    await repo.saveVocabNote(const VocabNote(vocabId: '一|いち'));
    expect(await repo.vocabNote('一|いち'), isNull);
  });
}
