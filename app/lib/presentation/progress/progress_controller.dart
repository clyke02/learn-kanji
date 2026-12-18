import 'package:get/get.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/services/exam_rules.dart';
import '../../domain/services/exam_service.dart';

typedef ProgressData = ({
  Map<int, LevelProgress> levels,
  Map<int, LevelProgress> vocabLevels,
  int reviewsToday,
  StudyStats stats,
  Map<int, ExamStatus> exams,
});

class ProgressController extends GetxController with AsyncLoader {
  final UserRepository _user = Get.find();
  final ContentRepository _content = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();
  final ExamService _exams = Get.find();

  final state = Rx<AsyncState<ProgressData>>(const AsyncLoading());

  @override
  void onInit() {
    super.onInit();
    load();
    ever(_changes.version, (_) => load());
  }

  Future<void> load() => loadInto(state, () async {
        final now = _clock.now();
        return (
          levels: await _content.levelProgress(),
          vocabLevels: await _content.vocabLevelProgress(),
          reviewsToday: await _user.reviewsOn(now),
          stats: await _user.stats(now),
          exams: {for (final s in await _exams.statuses()) s.level: s},
        );
      });
}
