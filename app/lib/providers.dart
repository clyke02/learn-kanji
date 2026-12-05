import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/content_repo.dart';
import 'data/database.dart';
import 'data/user_repo.dart';
import 'domain/models.dart';
import 'domain/planner.dart';
import 'domain/srs.dart';

/// Diisi di `main` (dan di test) lewat override.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('databaseProvider belum diisi'));

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final srsProvider = Provider<Srs>((ref) => Srs());
final userRepoProvider = Provider<UserRepo>((ref) => UserRepo(ref.watch(databaseProvider)));
final contentRepoProvider = Provider<ContentRepo>((ref) => ContentRepo(ref.watch(databaseProvider)));

final settingsProvider = FutureProvider<Settings>((ref) => ref.watch(userRepoProvider).settings());

typedef LevelProgress = ({int introduced, int mastered, int total});

class TodayData {
  const TodayData({required this.now, required this.plan, required this.levels, required this.backupDue});

  final DateTime now;
  final DayPlan plan;

  /// Level 5 (N5) sampai 2 (N2).
  final Map<int, LevelProgress> levels;
  final bool backupDue;

  /// Level aktif: level pertama yang belum semua kanjinya diperkenalkan.
  int? get activeLevel {
    for (final e in levels.entries) {
      if (e.value.introduced < e.value.total) return e.key;
    }
    return null;
  }
}

final todayProvider = FutureProvider<TodayData>((ref) async {
  final user = ref.watch(userRepoProvider);
  final content = ref.watch(contentRepoProvider);
  final now = ref.watch(clockProvider)();
  final s = await ref.watch(settingsProvider.future);
  final due = await user.dueCards(now);
  final plan = planDay(
    dueCount: due.length,
    introducedToday: await user.introducedOn(now),
    s: s,
    avg: await user.avgDurations(),
  );
  return TodayData(
    now: now,
    plan: plan,
    levels: await content.levelProgress(),
    backupDue: await user.backupDue(now),
  );
});

typedef ProgressData = ({Map<int, LevelProgress> levels, int reviewsToday});

final progressProvider = FutureProvider<ProgressData>((ref) async {
  final now = ref.watch(clockProvider)();
  return (
    levels: await ref.watch(contentRepoProvider).levelProgress(),
    reviewsToday: await ref.watch(userRepoProvider).reviewsOn(now),
  );
});

/// Lokasi data aplikasi dan cara membuka ulang DB (dipakai setelah restore). Diisi di `main`.
class AppEnv {
  const AppEnv({required this.dir, required this.restart});
  final Directory dir;
  final Future<void> Function() restart;
}

final appEnvProvider = Provider<AppEnv>((ref) => throw UnimplementedError('appEnvProvider belum diisi'));

/// Muat ulang semua data turunan setelah progres berubah.
void refreshAll(WidgetRef ref) {
  ref.invalidate(settingsProvider);
  ref.invalidate(todayProvider);
  ref.invalidate(progressProvider);
}

typedef DetailData = ({KanjiDetail? detail, bool queued});

final detailProvider = FutureProvider.family<DetailData, String>((ref, literal) async {
  final user = ref.watch(userRepoProvider);
  final d = await ref.watch(contentRepoProvider).detail(literal, user: user);
  return (detail: d, queued: (await user.priorityQueue()).contains(literal));
});
