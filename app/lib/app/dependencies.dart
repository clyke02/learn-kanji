import 'package:get/get.dart';

import '../core/utils/clock.dart';
import '../core/utils/data_changes.dart';
import '../data/db/database.dart';
import '../data/notifications/local_reminder_scheduler.dart';
import '../data/repositories/drift_content_repository.dart';
import '../data/repositories/drift_user_repository.dart';
import '../domain/repositories/content_repository.dart';
import '../domain/repositories/user_repository.dart';
import '../domain/services/exam_service.dart';
import '../domain/services/quiz_service.dart';
import '../domain/services/reminders.dart';
import '../domain/services/srs.dart';
import '../presentation/dictionary/dictionary_controller.dart';
import '../presentation/home/home_controller.dart';
import '../presentation/progress/progress_controller.dart';
import '../presentation/settings/settings_controller.dart';
import '../presentation/shell/shell_controller.dart';
import 'app_env.dart';

/// Daftarkan semua dependensi ke GetX. Dipakai oleh `main` dan oleh test.
void registerDependencies({
  required AppDatabase db,
  Clock? clock,
  Srs? srs,
  AppEnv? env,
  ReminderScheduler? reminders,
}) {
  final user = DriftUserRepository(db);
  final content = DriftContentRepository(db);
  final srsService = srs ?? Srs();
  final changes = DataChanges();
  final scheduler = reminders ?? LocalReminderScheduler();
  final reminderService = ReminderService(user, scheduler, clock ??= Clock());
  Get
    ..put<AppDatabase>(db, permanent: true)
    ..put<Clock>(clock, permanent: true)
    ..put<Srs>(srsService, permanent: true)
    ..put<UserRepository>(user, permanent: true)
    ..put<ContentRepository>(content, permanent: true)
    ..put(ExamService(user: user, content: content, srs: srsService, clock: clock.now), permanent: true)
    ..put(QuizService(content), permanent: true)
    ..put(changes, permanent: true)
    ..put<ReminderScheduler>(scheduler, permanent: true)
    ..put(reminderService, permanent: true);
  if (env != null) Get.put<AppEnv>(env, permanent: true);
  // Belajar hari ini atau mengubah jam pengingat menjadwalkan ulang. Galat penjadwal tidak boleh
  // mengganggu aplikasi.
  ever(changes.version, (_) => reminderService.refresh().ignore());
  Get
    ..put(SettingsController(), permanent: true)
    ..put(HomeController(), permanent: true)
    ..put(DictionaryController(), permanent: true)
    ..put(ProgressController(), permanent: true)
    ..put(ShellController(), permanent: true);
}
