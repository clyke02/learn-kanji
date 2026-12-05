import 'dart:math' as math;

import '../entities/entities.dart';

const defaultReviewSec = 8.0;
const defaultNewSec = 45.0;

/// Kanji baru berhenti selama antrean kata terbuka yang belum dipelajari mencapai angka ini (spec 8.3).
const vocabQueueLimit = 30;

/// Kartu tulis terbuka setelah kartu baca kata yang sama mencapai stabilitas ini (hari, spec 8.2).
const tulisUnlockStability = 7.0;


class DayPlan {
  const DayPlan({required this.dueCount, required this.newQuota, required this.braked, required this.estimate});

  final int dueCount;
  final int newQuota;

  /// True kalau kuota kanji baru dikurangi karena ulangan menumpuk.
  final bool braked;
  final Duration estimate;
}

/// Rencana hari ini. Rem: ulangan > batas → kuota setengah; > 1,5× batas → 0. Batas 0 = rem mati.
DayPlan planDay({
  required int dueCount,
  required int introducedToday,
  required Settings s,
  int extraNew = 0,
  ({double reviewSec, double newSec})? avg,
}) {
  var quota = math.max(0, s.newPerDay + extraNew - introducedToday);
  var braked = false;
  final limit = s.brakeLimit;
  if (limit > 0 && quota > 0) {
    if (dueCount * 2 > limit * 3) {
      quota = 0;
      braked = true;
    } else if (dueCount > limit) {
      quota = quota ~/ 2;
      braked = true;
    }
  }
  final secs = dueCount * (avg?.reviewSec ?? defaultReviewSec) + quota * (avg?.newSec ?? defaultNewSec);
  return DayPlan(dueCount: dueCount, newQuota: quota, braked: braked, estimate: Duration(seconds: secs.round()));
}
