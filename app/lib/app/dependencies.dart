import 'package:get/get.dart';

import '../core/utils/clock.dart';
import '../core/utils/data_changes.dart';
import '../data/db/database.dart';
import '../data/repositories/drift_content_repository.dart';
import '../data/repositories/drift_user_repository.dart';
import '../domain/repositories/content_repository.dart';
import '../domain/repositories/user_repository.dart';
import '../domain/services/srs.dart';
import '../presentation/dictionary/dictionary_controller.dart';
import '../presentation/home/home_controller.dart';
import '../presentation/progress/progress_controller.dart';
import '../presentation/settings/settings_controller.dart';
import '../presentation/shell/shell_controller.dart';
import 'app_env.dart';

/// Daftarkan semua dependensi ke GetX. Dipakai oleh `main` dan oleh test.
void registerDependencies({required AppDatabase db, Clock? clock, Srs? srs, AppEnv? env}) {
  Get
    ..put<AppDatabase>(db, permanent: true)
    ..put<Clock>(clock ?? Clock(), permanent: true)
    ..put<Srs>(srs ?? Srs(), permanent: true)
    ..put<UserRepository>(DriftUserRepository(db), permanent: true)
    ..put<ContentRepository>(DriftContentRepository(db), permanent: true)
    ..put(DataChanges(), permanent: true);
  if (env != null) Get.put<AppEnv>(env, permanent: true);
  Get
    ..put(SettingsController(), permanent: true)
    ..put(HomeController(), permanent: true)
    ..put(DictionaryController(), permanent: true)
    ..put(ProgressController(), permanent: true)
    ..put(ShellController(), permanent: true);
}
