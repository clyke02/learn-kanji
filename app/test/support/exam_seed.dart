import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:kanji_app/data/db/database.dart';
import 'package:kanji_app/data/repositories/drift_user_repository.dart';
import 'package:kanji_app/domain/entities/entities.dart';

/// Kartu tahap review yang belum jatuh tempo.
CardState reviewCard(String id) => CardState(
      cardId: id,
      card: fsrs.Card(cardId: 1, state: fsrs.State.review, stability: 30, difficulty: 5, due: DateTime.utc(2027, 6)),
      introducedAt: DateTime(2026, 11, 1),
    );

/// Semua kanji N5 dan kartu baca untuk 30 kata N5 pertama (urut `learn_order`), ditambah 学校.
Future<List<String>> seedN5(AppDatabase db, DriftUserRepository user) async {
  final kanji = await db.customSelect("SELECT 'kanji:' || literal AS id FROM content.kanji WHERE level = 5").get();
  final words = await db
      .customSelect('SELECT id FROM content.vocab WHERE in_path = 1 AND level = 5 ORDER BY learn_order LIMIT 30')
      .get();
  final ids = {for (final r in words) r.read<String>('id'), '学校|がっこう'}.toList();
  for (final id in [for (final r in kanji) r.read<String>('id'), for (final w in ids) 'baca:$w']) {
    await user.recordReview(reviewCard(id), Grade.ingat, at: DateTime(2026, 11, 1), durationMs: 1, isFirst: true);
  }
  return ids;
}
