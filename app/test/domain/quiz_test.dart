import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/services/quiz_service.dart';

QuizItem item(String written, String ja) => QuizItem(
      vocabId: '$written|x',
      written: written,
      reading: 'x',
      sentence: ExampleSentence(ja: ja, translation: 't', start: ja.indexOf(written), length: written.length),
    );

void main() {
  test('4 opsi berisi jawaban di indeks correct, tanpa ganda', () {
    for (var seed = 0; seed < 20; seed++) {
      final q = buildQuizQuestion(item('休む', '今日は休む。'), ['休む', '読む', '学校', '先生', '先生'], Random(seed))!;
      expect(q.options, hasLength(4));
      expect(q.options[q.correct], '休む');
      expect(q.options.toSet(), hasLength(4));
    }
  });

  test('pengecoh berakhiran sama didahulukan', () {
    for (var seed = 0; seed < 20; seed++) {
      final q = buildQuizQuestion(item('休む', '今日は休む。'), ['読む', '学校', '住む', '先生', '飲む', '大きい'], Random(seed))!;
      expect(q.options.every((o) => o.endsWith('む')), isTrue, reason: '${q.options}');
    }
  });

  test('pengecoh tidak muncul di kalimat', () {
    for (var seed = 0; seed < 20; seed++) {
      final q = buildQuizQuestion(item('休む', '学校を休む。'), ['学校', '読む', '住む', '先生'], Random(seed))!;
      expect(q.options, isNot(contains('学校')));
    }
  });

  test('null kalau pengecoh kurang dari 3', () {
    expect(buildQuizQuestion(item('休む', '休む。'), ['休む', '読む', '住む'], Random(1)), isNull);
  });
}
