import 'dart:math';

import '../entities/entities.dart';
import '../repositories/content_repository.dart';

const quizSize = 10;

/// Opsi soal latihan: jawaban + 3 tulisan kata lain dari [pool] yang tidak muncul di kalimat.
/// Yang huruf terakhirnya sama dengan jawaban didahulukan, supaya bentuk kata tidak langsung membuang opsi.
/// Null kalau pengecoh kurang dari 3.
QuizQuestion? buildQuizQuestion(QuizItem item, List<String> pool, Random random) {
  final answer = item.written, ja = item.sentence.ja;
  final candidates = {for (final w in pool) if (w != answer && !ja.contains(w)) w}.toList()..shuffle(random);
  final last = answer.substring(answer.length - 1);
  final same = candidates.where((w) => w.endsWith(last));
  final picked = [...same, ...candidates.where((w) => !w.endsWith(last))].take(3).toList();
  if (picked.length < 3) return null;
  final options = [answer, ...picked]..shuffle(random);
  return QuizQuestion(item: item, options: options, correct: options.indexOf(answer));
}

/// Latihan lengkapi kalimat: sampai [quizSize] soal dari kata yang sudah dipelajari. Tidak menyimpan apa pun.
class QuizService {
  QuizService(this.content, {Random? random}) : _random = random ?? Random();

  final ContentRepository content;
  final Random _random;

  Future<List<QuizQuestion>> build() async {
    final items = (await content.quizItems(quizSize * 2))..shuffle(_random);
    final pool = await content.learnedWritten();
    return [for (final i in items) ?buildQuizQuestion(i, pool, _random)].take(quizSize).toList();
  }
}
