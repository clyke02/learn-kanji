import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/exam_rules.dart';

void main() {
  final t = DateTime(2026, 12, 18, 10);
  ExamAttempt attempt(int level, int correct, {List<String> lapsed = const []}) =>
      ExamAttempt(level: level, takenAt: t, correct: correct, total: 20, lapsedCards: lapsed);
  const allKanji = (introduced: 79, mastered: 0, total: 79);

  test('lulus kalau benar >= 70%', () {
    expect(examPassed(14, 20), isTrue);
    expect(examPassed(13, 20), isFalse);
  });

  test('status: terbuka kalau semua kanji diperkenalkan dan kata soal >= 20', () {
    expect(examStatus(level: 5, kanji: (introduced: 78, mastered: 0, total: 79), words: 30).unlocked, isFalse);
    expect(examStatus(level: 5, kanji: allKanji, words: 19).unlocked, isFalse);
    expect(examStatus(level: 5, kanji: allKanji, words: 20).unlocked, isTrue);
    final waiting = examStatus(level: 5, kanji: allKanji, words: 20, last: attempt(5, 10), remaining: 3);
    expect(waiting.failed, isTrue);
    expect(waiting.canStart, isFalse);
    expect(examStatus(level: 5, kanji: allKanji, words: 20, last: attempt(5, 10)).canStart, isTrue);
    expect(examStatus(level: 5, kanji: allKanji, words: 20, last: attempt(5, 15)).failed, isFalse);
  });

  test('level kunci: level gagal dengan angka terbesar', () {
    expect(examLockLevel([]), 0);
    expect(examLockLevel([attempt(5, 15)]), 0);
    expect(examLockLevel([attempt(5, 3), attempt(4, 3)]), 5);
    expect(examLockLevel([attempt(5, 15), attempt(4, 3)]), 4);
  });

  group('blok beranda', () {
    ExamStatus open(int level, {ExamAttempt? last, int remaining = 0}) =>
        examStatus(level: level, kanji: allKanji, words: 30, last: last, remaining: remaining);
    ExamStatus closed(int level) => examStatus(level: level, kanji: allKanji, words: 0);

    test('gagal menang atas terbuka, dan level gagal termudah dipilih', () {
      expect(homeExam([open(5), open(4, last: attempt(4, 3), remaining: 2)])!.level, 4);
      expect(homeExam([open(5, last: attempt(5, 3)), open(4, last: attempt(4, 3))])!.level, 5);
    });

    test('tanpa gagal: level termudah yang terbuka dan belum lulus', () {
      expect(homeExam([open(5, last: attempt(5, 18)), open(4), closed(3)])!.level, 4);
      expect(homeExam([open(5, last: attempt(5, 18)), closed(4)]), isNull);
      expect(homeExam([closed(5)]), isNull);
    });
  });

  group('kartu yang dijadwalkan ulang', () {
    ExamQuestion q(CardKind kind, String id, String written, List<String> options) => ExamQuestion(
          kind: kind,
          vocabId: id,
          written: written,
          reading: id.split('|')[1],
          before: '',
          target: written,
          after: '',
          options: options,
          correct: 0,
        );
    final kyujitsu = q(CardKind.tulis, '休日|きゅうじつ', '休日', ['休日', '体日', '休目', '木日']);
    final yasumi = q(CardKind.tulis, '休み|やすみ', '休み', ['休み', '体み', '休むみ', '本み']);

    test('baca salah: kartu baca kata itu', () {
      final baca = q(CardKind.baca, '休む|やすむ', '休む', ['やすむ', 'やむ', 'のむ', 'よむ']);
      expect(lapsedCards([(q: baca, chosen: 1)], (_) => true), ['baca:休む|やすむ']);
    });

    test('tulis salah: kartu tulis kalau ada, kalau tidak baca; kanji yang tertukar ikut', () {
      expect(lapsedCards([(q: kyujitsu, chosen: 1)], (id) => id != 'tulis:休日|きゅうじつ'),
          ['baca:休日|きゅうじつ', 'kanji:休']);
      expect(lapsedCards([(q: kyujitsu, chosen: 1)], (_) => true), ['tulis:休日|きゅうじつ', 'kanji:休']);
    });

    test('panjang opsi berbeda: tanpa kanji; kanji tanpa kartu tidak masuk', () {
      expect(lapsedCards([(q: yasumi, chosen: 2)], (_) => true), ['tulis:休み|やすみ']);
      expect(lapsedCards([(q: kyujitsu, chosen: 1)], (id) => !id.startsWith('kanji:')), ['tulis:休日|きゅうじつ']);
    });

    test('kanji yang sama dari dua soal hanya sekali', () {
      expect(lapsedCards([(q: kyujitsu, chosen: 1), (q: yasumi, chosen: 1)], (_) => true),
          ['tulis:休日|きゅうじつ', 'kanji:休', 'tulis:休み|やすみ']);
    });
  });
}
