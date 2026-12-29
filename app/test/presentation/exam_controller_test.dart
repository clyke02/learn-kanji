import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kanji_app/core/state/async_state.dart';
import 'package:kanji_app/core/utils/clock.dart';
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';
import 'package:kanji_app/domain/repositories/content_repository.dart';
import 'package:kanji_app/domain/repositories/user_repository.dart';
import 'package:kanji_app/domain/services/exam_service.dart';
import 'package:kanji_app/domain/services/srs.dart';
import 'package:kanji_app/presentation/exam/exam_controller.dart';

import '../support/exam_seed.dart';
import '../support/pump_app.dart';
import '../support/test_db.dart';

/// Penyimpanan pertama gagal (mis. memori penuh), berikutnya berhasil.
class _FailOnce extends ExamService {
  _FailOnce({required super.user, required super.content, required super.srs, required super.clock});

  var calls = 0;

  @override
  Future<ExamAttempt> submit(int level, List<ExamQuestion> qs, List<int> chosen, List<int> durationsMs) {
    if (calls++ == 0) throw StateError('disk penuh');
    return super.submit(level, qs, chosen, durationsMs);
  }
}

void main() {
  test('simpan hasil gagal: jawaban tetap ada, bisa dicoba lagi', () async {
    final db = await openTestDb();
    addTearDown(db.close);
    registerTestDependencies(db);
    await seedN5(db, DriftUserRepository(db));
    final exams = _FailOnce(
      user: Get.find<UserRepository>(),
      content: Get.find<ContentRepository>(),
      srs: Srs(fuzz: false),
      clock: Get.find<Clock>().now,
    );
    Get.delete<ExamService>(force: true);
    Get.put<ExamService>(exams);
    final c = Get.put(ExamController(5));
    while (c.state.value.valueOrNull == null) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final qs = c.state.value.valueOrNull!;
    for (final q in qs) {
      await c.pick(q.correct);
    }
    expect(c.result.value, isNull);
    expect(c.saveFailed.value, isTrue);
    expect(c.state.value.valueOrNull, same(qs), reason: 'soal dan jawaban tidak dibuang');

    await c.retrySave();
    expect(c.saveFailed.value, isFalse);
    expect(c.result.value!.correct, qs.length);
    expect(exams.calls, 2);
  });
}
