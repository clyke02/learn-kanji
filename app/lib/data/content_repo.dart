import 'package:drift/drift.dart';

import '../domain/models.dart';
import '../domain/search_query.dart';
import '../domain/srs.dart' show masteredStability;
import 'database.dart';
import 'user_repo.dart';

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

  /// Per level (5 → 2): kanji yang sudah diperkenalkan (punya kartu), dikuasai (stabilitas >= 21), dan total.
  Future<Map<int, ({int introduced, int mastered, int total})>> levelProgress() async {
    final rows = await db.customSelect(
      'SELECT k.level AS level, COUNT(*) AS total, COUNT(cs.card_id) AS introduced, '
      'COALESCE(SUM(cs.stability >= ?), 0) AS mastered '
      "FROM content.kanji k LEFT JOIN card_states cs ON cs.card_id = 'kanji:' || k.literal "
      'GROUP BY k.level ORDER BY k.level DESC',
      variables: [Variable.withReal(masteredStability)],
      readsFrom: {db.cardStates},
    ).get();
    return {
      for (final r in rows)
        r.read<int>('level'): (
          introduced: r.read<int>('introduced'),
          mastered: r.read<int>('mastered'),
          total: r.read<int>('total'),
        ),
    };
  }

  Future<String> contentVersion() async {
    final r = await db.customSelect("SELECT value FROM content.meta WHERE key = 'content_version'").getSingleOrNull();
    return r?.read<String>('value') ?? '-';
  }

  Future<Map<int, int>> levelTotals() async {
    final rows = await db.customSelect('SELECT level, COUNT(*) AS n FROM content.kanji GROUP BY level ORDER BY level DESC').get();
    return {for (final r in rows) r.read<int>('level'): r.read<int>('n')};
  }
}

class Reading {
  const Reading({required this.kind, required this.kana, required this.romaji, required this.isPrimary});
  final String kind, kana, romaji;
  final bool isPrimary;
}

class Component {
  const Component(this.char, this.meaning);
  final String char;
  final String meaning;
}

class KanjiDetail {
  const KanjiDetail({
    required this.literal,
    required this.level,
    required this.learnOrder,
    required this.strokes,
    required this.meaning,
    required this.meaningEn,
    required this.perluCek,
    required this.edited,
    required this.readings,
    required this.components,
    required this.similar,
    required this.note,
    required this.card,
  });

  final String literal;
  final int level, learnOrder, strokes;

  /// Arti yang ditampilkan: override ?? Indonesia ?? Inggris.
  final String meaning;
  final String meaningEn;
  final bool perluCek, edited;
  final List<Reading> readings;
  final List<Component> components;
  final List<String> similar;
  final KanjiNote? note;
  final CardState? card;

  List<Reading> get primaryReadings => readings.where((r) => r.isPrimary).toList();
  List<Reading> get otherReadings => readings.where((r) => !r.isPrimary).toList();
}

extension ContentDetail on ContentRepo {
  Future<KanjiDetail?> detail(String literal, {required UserRepo user}) async {
    final k = await db.customSelect(
      'SELECT level, learn_order, strokes, meaning_en, meaning_id, perlu_cek FROM content.kanji WHERE literal = ?',
      variables: [Variable.withString(literal)],
    ).getSingleOrNull();
    if (k == null) return null;
    final note = await user.note(literal);
    final rows = await db.customSelect(
      'SELECT kind, kana, romaji, is_primary FROM content.kanji_reading WHERE literal = ? ORDER BY is_primary DESC, pos',
      variables: [Variable.withString(literal)],
    ).get();
    var readings = [
      for (final r in rows)
        Reading(
          kind: r.read<String>('kind'),
          kana: r.read<String>('kana'),
          romaji: r.read<String>('romaji'),
          isPrimary: r.read<int>('is_primary') == 1,
        ),
    ];
    if (note?.readingOverride case final o?) {
      final byKana = {for (final r in readings) r.kana: r};
      final custom = [
        for (final kana in o.split(RegExp(r'[、,，]')).map((x) => x.trim()).where((x) => x.isNotEmpty))
          Reading(
            kind: kataToHira(kana) == kana ? 'kun' : 'on',
            kana: kana,
            romaji: byKana[kana]?.romaji ?? '',
            isPrimary: true,
          ),
      ];
      final kept = {for (final r in custom) r.kana};
      readings = [
        ...custom,
        for (final r in readings)
          if (!kept.contains(r.kana)) Reading(kind: r.kind, kana: r.kana, romaji: r.romaji, isPrimary: false),
      ];
    }
    final comps = await db.customSelect(
      'SELECT kc.component AS c, COALESCE(c.meaning_id, c.meaning_en, \'\') AS m '
      'FROM content.kanji_component kc LEFT JOIN content.component c ON c.char = kc.component '
      'WHERE kc.literal = ? ORDER BY kc.pos',
      variables: [Variable.withString(literal)],
    ).get();
    final similar = await db.customSelect(
      'SELECT similar FROM content.kanji_similar WHERE literal = ? ORDER BY rank',
      variables: [Variable.withString(literal)],
    ).get();
    final idMeaning = k.readNullable<String>('meaning_id');
    final enMeaning = k.read<String>('meaning_en');
    return KanjiDetail(
      literal: literal,
      level: k.read<int>('level'),
      learnOrder: k.read<int>('learn_order'),
      strokes: k.read<int>('strokes'),
      meaning: note?.meaningOverride ?? (idMeaning?.isNotEmpty == true ? idMeaning! : enMeaning),
      meaningEn: enMeaning,
      perluCek: k.read<int>('perlu_cek') == 1,
      edited: note?.meaningOverride != null || note?.readingOverride != null,
      readings: readings,
      components: [for (final c in comps) Component(c.read<String>('c'), c.read<String>('m'))],
      similar: [for (final s in similar) s.read<String>('similar')],
      note: note,
      card: await user.card(CardState.idFor(literal)),
    );
  }

  /// Cari kanji. Input berisi kanji dicocokkan per karakter; selain itu FTS (arti ID/EN, kana, romaji)
  /// ditambah arti hasil edit. Hasil yang cocok lewat bacaan utama didahulukan, lalu `learn_order`.
  Future<List<KanjiDetail>> search(String input, {required UserRepo user, int limit = 50}) async {
    final List<String> literals;
    if (hasKanji(input)) {
      literals = kanjiChars(input).toSet().toList();
    } else {
      final q = toFtsQuery(input);
      if (q == null) return [];
      final fts = await db.customSelect(
        'SELECT f.literal AS l FROM content.kanji_fts f JOIN content.kanji k ON k.literal = f.literal '
        'WHERE kanji_fts MATCH ? ORDER BY k.learn_order LIMIT 300',
        variables: [Variable.withString(q)],
      ).get();
      final edited = await db.customSelect(
        "SELECT literal AS l FROM kanji_notes WHERE meaning_override LIKE '%' || ? || '%'",
        variables: [Variable.withString(input.trim())],
        readsFrom: {db.kanjiNotes},
      ).get();
      literals = {
        if (input.trim().isNotEmpty) ...edited.map((r) => r.read<String>('l')),
        ...fts.map((r) => r.read<String>('l')),
      }.toList();
    }
    final out = <KanjiDetail>[];
    for (final l in literals) {
      final d = await detail(l, user: user);
      if (d != null) out.add(d);
    }
    if (!hasKanji(input)) {
      final tokens = searchTokens(input).map(foldRomaji).toList();
      bool viaPrimary(KanjiDetail d) => d.primaryReadings.any((r) {
            final kana = kataToHira(r.kana).replaceAll('.', '');
            final romaji = foldRomaji(r.romaji.replaceAll('.', ''));
            return tokens.any((t) => kana.startsWith(t) || romaji.startsWith(t));
          });
      out.sort((a, b) {
        final pa = viaPrimary(a) ? 0 : 1, pb = viaPrimary(b) ? 0 : 1;
        return pa != pb ? pa - pb : a.learnOrder - b.learnOrder;
      });
    }
    return out.take(limit).toList();
  }
}
