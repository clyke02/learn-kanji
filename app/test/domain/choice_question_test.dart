import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/choice_question.dart';

VocabDetail ichi({String? readingOverride}) => VocabDetail(
      entry: VocabEntry(
        id: '一|いち',
        written: '一',
        reading: readingOverride ?? 'いち',
        romaji: readingOverride == null ? 'ichi' : '',
        meaning: 'satu',
        meaningEn: 'one',
        level: 5,
        inPath: true,
        perluCek: false,
        edited: readingOverride != null,
      ),
      originalReading: 'いち',
      kanji: const [(literal: '一', meaning: 'satu')],
      baca: null,
      tulis: null,
      note: null,
      bacaDistractors: const [(text: 'いつ', romaji: 'itsu'), (text: 'にち', romaji: 'nichi'), (text: 'いく', romaji: 'iku')],
      tulisDistractors: const [(text: '了', romaji: ''), (text: '三', romaji: ''), (text: '上', romaji: '')],
    );

void main() {
  test('baca 一|いち: 4 opsi {いち, いつ, にち, いく}, correct menunjuk いち', () {
    final q = buildQuestion(ichi(), CardKind.baca, Random(1));
    expect(q.prompt, '一');
    expect(q.options.toSet(), {'いち', 'いつ', 'にち', 'いく'});
    expect(q.options[q.correct], 'いち');
    expect(q.romaji[q.options.indexOf('いつ')], 'itsu');
    expect(q.romaji[q.correct], 'ichi');
  });

  test('override bacaan いつ: opsi {いつ, にち, いく}, correct menunjuk いつ, tidak ada duplikat', () {
    final q = buildQuestion(ichi(readingOverride: 'いつ'), CardKind.baca, Random(1));
    expect(q.options, hasLength(3));
    expect(q.options.toSet(), {'いつ', 'にち', 'いく'});
    expect(q.options[q.correct], 'いつ');
  });

  test('tulis 一|いち: prompt いち, meaning satu, opsi {一, 了, 三, 上}, romaji kosong', () {
    final q = buildQuestion(ichi(), CardKind.tulis, Random(1));
    expect(q.kind, CardKind.tulis);
    expect(q.prompt, 'いち');
    expect(q.meaning, 'satu');
    expect(q.options.toSet(), {'一', '了', '三', '上'});
    expect(q.options[q.correct], '一');
    expect(q.romaji.every((r) => r.isEmpty), isTrue);
  });

  test('urutan opsi berubah dengan seed berbeda, isi tetap', () {
    final orders = {for (var s = 0; s < 8; s++) buildQuestion(ichi(), CardKind.baca, Random(s)).options.join()};
    expect(orders.length, greaterThan(1));
    for (var s = 0; s < 8; s++) {
      final q = buildQuestion(ichi(), CardKind.baca, Random(s));
      expect(q.options[q.correct], 'いち');
    }
  });
}
