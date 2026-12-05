import 'package:drift/drift.dart';

import 'database.dart';

/// Baca-saja ke skema `content` (ATTACH dari content.db).
class ContentRepo {
  ContentRepo(this.db);

  final AppDatabase db;

  Future<Set<String>> _existing(Iterable<String> literals) async {
    final l = literals.toSet().toList();
    if (l.isEmpty) return {};
    final marks = List.filled(l.length, '?').join(',');
    final rows = await db.customSelect(
      "SELECT literal FROM content.kanji WHERE literal IN ($marks) "
      "AND 'kanji:' || literal NOT IN (SELECT card_id FROM card_states)",
      variables: [for (final x in l) Variable.withString(x)],
      readsFrom: {db.cardStates},
    ).get();
    return {for (final r in rows) r.read<String>('literal')};
  }

  /// [n] kanji berikutnya untuk dipelajari: pending, lalu prioritas, lalu `learn_order`.
  /// Kanji yang sudah punya kartu atau tidak ada di content dilewati.
  Future<List<String>> nextNewKanji(int n, {required List<String> priority, required List<String> pending}) async {
    if (n <= 0) return [];
    final ok = await _existing([...pending, ...priority]);
    final out = <String>[];
    for (final k in [...pending, ...priority]) {
      if (out.length == n) return out;
      if (ok.contains(k) && !out.contains(k)) out.add(k);
    }
    final rows = await db.customSelect(
      "SELECT literal FROM content.kanji WHERE 'kanji:' || literal NOT IN (SELECT card_id FROM card_states) "
      'ORDER BY learn_order LIMIT ?',
      variables: [Variable.withInt(n + out.length)],
      readsFrom: {db.cardStates},
    ).get();
    for (final r in rows) {
      if (out.length == n) break;
      final k = r.read<String>('literal');
      if (!out.contains(k)) out.add(k);
    }
    return out;
  }

  Future<Map<int, int>> levelTotals() async {
    final rows = await db.customSelect('SELECT level, COUNT(*) AS n FROM content.kanji GROUP BY level ORDER BY level DESC').get();
    return {for (final r in rows) r.read<int>('level'): r.read<int>('n')};
  }
}
