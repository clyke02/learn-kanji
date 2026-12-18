import 'package:get/get.dart';

import '../../core/state/async_state.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/data_changes.dart';
import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/services/exam_rules.dart';
import '../../domain/services/exam_service.dart';
import '../../domain/services/planner.dart';

class TodayData {
  const TodayData({required this.now, required this.plan, required this.levels, required this.backupDue, this.exam});

  final DateTime now;
  final DayPlan plan;

  /// Level 5 (N5) sampai 1 (N1).
  final Map<int, LevelProgress> levels;
  final bool backupDue;

  /// Ujian yang ditampilkan di beranda; null kalau tidak ada.
  final ExamStatus? exam;

  bool get nothingLeft => plan.dueCount == 0 && plan.newQuota == 0;

  /// Level pertama yang belum semua kanjinya diperkenalkan.
  int? get activeLevel {
    for (final e in levels.entries) {
      if (e.value.introduced < e.value.total) return e.key;
    }
    return null;
  }
}

class HomeController extends GetxController with AsyncLoader {
  final UserRepository _user = Get.find();
  final ContentRepository _content = Get.find();
  final Clock _clock = Get.find();
  final DataChanges _changes = Get.find();
  final ExamService _exams = Get.find();

  final state = Rx<AsyncState<TodayData>>(const AsyncLoading());

  @override
  void onInit() {
    super.onInit();
    load();
    ever(_changes.version, (_) => load());
  }

  Future<void> load() => loadInto(state, () async {
        final now = _clock.now();
        final due = await _user.dueCards(now);
        final plan = planDay(
          dueCount: due.length,
          introducedToday: await _user.introducedOn(now),
          s: await _user.settings(),
          avg: await _user.avgDurations(),
        );
        return TodayData(
          now: now,
          plan: plan,
          levels: await _content.levelProgress(),
          backupDue: await _user.backupDue(now),
          exam: homeExam(await _exams.statuses()),
        );
      });
}
