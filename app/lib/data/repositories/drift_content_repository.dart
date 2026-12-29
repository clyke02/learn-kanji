import 'dart:math' show max;

import 'package:drift/drift.dart';

import '../../domain/entities/entities.dart';
import '../../domain/repositories/content_repository.dart';
import '../../domain/repositories/user_repository.dart';
import '../../domain/services/search_query.dart';
import '../../domain/services/planner.dart' show tulisUnlockStability, vocabQueueLimit;
import '../../domain/services/srs.dart' show masteredStability;
import '../db/database.dart';

/// Baca-saja ke skema `content` (ATTACH dari content.db).
class DriftContentRepository implements ContentRepository {
  DriftContentRepository(this.db);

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

  /// [n] kanji berikutnya: prioritas yang sah (boleh level 0), lalu `learn_order` jalur belajar.
  /// Kanji yang sudah punya kartu dilewati.
  Future<List<String>> _nextKanji(int n, List<String> priority, int lockedBelow) async {
    if (n <= 0) return [];
    final ok = await _existing(priority);
    final out = <String>[];
    for (final k in priority) {
      if (out.length == n) return out;
      if (ok.contains(k) && !out.contains(k)) out.add(k);
    }
    final rows = await db.customSelect(
      'SELECT literal FROM content.kanji WHERE learn_order IS NOT NULL AND level >= ? '
      "AND 'kanji:' || literal NOT IN (SELECT card_id FROM card_states) ORDER BY learn_order LIMIT ?",
      variables: [Variable.withInt(lockedBelow), Variable.withInt(n + out.length)],
      readsFrom: {db.cardStates},
    ).get();
    for (final r in rows) {
      if (out.length == n) break;
      final k = r.read<String>('literal');
      if (!out.contains(k)) out.add(k);
    }
    return out;
  }

  static const _unlockedVocab = 'FROM content.vocab v WHERE v.in_path = 1 AND v.level >= ? '
      "AND 'baca:' || v.id NOT IN (SELECT card_id FROM card_states) "
      'AND NOT EXISTS (SELECT 1 FROM content.vocab_kanji vk WHERE vk.vocab_id = v.id '
      "AND 'kanji:' || vk.literal NOT IN (SELECT card_id FROM card_states))";

  /// Level kanji yang sedang diperkenalkan (angka terbesar yang masih punya kanji tanpa kartu); 0 = semua dikenal.
  Future<int> _activeLevel() async {
    final r = await db.customSelect(
      'SELECT COALESCE(MAX(level), 0) AS a FROM content.kanji '
      "WHERE level > 0 AND 'kanji:' || literal NOT IN (SELECT card_id FROM card_states)",
      readsFrom: {db.cardStates},
    ).getSingle();
    return r.read<int>('a');
  }

  /// Batas bawah level kata yang terbuka: level aktif, atau level kunci ujian kalau lebih tinggi.
  Future<int> _vocabFloor(int lockedBelow) async => max(await _activeLevel(), lockedBelow);

  @override
  Future<int> vocabQueue({int lockedBelow = 0}) async {
    final r = await db.customSelect('SELECT COUNT(*) AS n $_unlockedVocab',
        variables: [Variable.withInt(await _vocabFloor(lockedBelow))], readsFrom: {db.cardStates}).getSingle();
    return r.read<int>('n');
  }

  @override
  Future<List<String>> examWords(int level) async {
    final rows = await db.customSelect(
      'SELECT v.id, v.written FROM content.vocab v WHERE v.in_path = 1 AND v.level = ? '
      "AND 'baca:' || v.id IN (SELECT card_id FROM card_states) ORDER BY v.learn_order",
      variables: [Variable.withInt(level)],
      readsFrom: {db.cardStates},
    ).get();
    return [for (final r in rows) if (hasKanji(r.read<String>('written'))) r.read<String>('id')];
  }

  /// ID kartu pending yang itemnya masih ada di konten dan kartunya belum ada.
  Future<Set<String>> _validPending(List<String> ids) async {
    if (ids.isEmpty) return {};
    final marks = List.filled(ids.length, '(?)').join(',');
    final rows = await db.customSelect(
      'WITH p(id) AS (VALUES $marks) SELECT id FROM p '
      'WHERE id NOT IN (SELECT card_id FROM card_states) AND ('
      "(id LIKE 'kanji:%' AND substr(id, 7) IN (SELECT literal FROM content.kanji)) OR "
      "(id NOT LIKE 'kanji:%' AND substr(id, instr(id, ':') + 1) IN (SELECT id FROM content.vocab)))",
      variables: [for (final x in ids) Variable.withString(x)],
      readsFrom: {db.cardStates},
    ).get();
    return {for (final r in rows) r.read<String>('id')};
  }

  @override
  Future<List<String>> nextNewCards(int n,
      {required List<String> priority, required List<String> pending, int lockedBelow = 0}) async {
    if (n <= 0) return [];
    final out = <String>[];
    void add(String id) {
      if (out.length < n && !out.contains(id)) out.add(id);
    }

    final ok = await _validPending(pending);
    pending.where(ok.contains).forEach(add);
    final limit = Variable.withInt(n + out.length);
    final baca = await db.customSelect("SELECT 'baca:' || v.id AS id $_unlockedVocab ORDER BY v.learn_order LIMIT ?",
        variables: [Variable.withInt(await _vocabFloor(lockedBelow)), limit], readsFrom: {db.cardStates}).get();
    baca.map((r) => r.read<String>('id')).forEach(add);
    final tulis = await db.customSelect(
      "SELECT 'tulis:' || v.id AS id FROM content.vocab v JOIN card_states b ON b.card_id = 'baca:' || v.id "
      "WHERE b.stability >= ? AND v.level >= ? AND 'tulis:' || v.id NOT IN (SELECT card_id FROM card_states) "
      'ORDER BY v.learn_order LIMIT ?',
      variables: [Variable.withReal(tulisUnlockStability), Variable.withInt(lockedBelow), limit],
      readsFrom: {db.cardStates},
    ).get();
    tulis.map((r) => r.read<String>('id')).forEach(add);
    if (out.length < n && await vocabQueue(lockedBelow: lockedBelow) < vocabQueueLimit) {
      for (final k in await _nextKanji(n - out.length + pending.length, priority, lockedBelow)) {
        add(CardState.idFor(k));
      }
    }
    return out;
  }

  /// Per level (5 → 1): kanji yang sudah diperkenalkan (punya kartu), dikuasai (stabilitas >= 21), dan total.
  @override
  Future<Map<int, LevelProgress>> levelProgress() async {
    final rows = await db.customSelect(
      'SELECT k.level AS level, COUNT(*) AS total, COUNT(cs.card_id) AS introduced, '
      'COALESCE(SUM(cs.stability >= ?), 0) AS mastered '
      "FROM content.kanji k LEFT JOIN card_states cs ON cs.card_id = 'kanji:' || k.literal "
      'WHERE k.level > 0 GROUP BY k.level ORDER BY k.level DESC',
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

  @override
  Future<Map<int, LevelProgress>> vocabLevelProgress() async {
    final rows = await db.customSelect(
      'SELECT v.level AS level, COUNT(*) AS total, COUNT(cs.card_id) AS introduced, '
      'COALESCE(SUM(cs.stability >= ?), 0) AS mastered '
      "FROM content.vocab v LEFT JOIN card_states cs ON cs.card_id = 'baca:' || v.id "
      'WHERE v.in_path = 1 GROUP BY v.level ORDER BY v.level DESC',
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

  @override
  Future<String> contentVersion() async {
    final r = await db.customSelect("SELECT value FROM content.meta WHERE key = 'content_version'").getSingleOrNull();
    return r?.read<String>('value') ?? '-';
  }

  @override
  Future<Map<int, int>> levelTotals() async {
    final rows = await db.customSelect('SELECT level, COUNT(*) AS n FROM content.kanji WHERE level > 0 GROUP BY level ORDER BY level DESC').get();
    return {for (final r in rows) r.read<int>('level'): r.read<int>('n')};
  }

  @override
  Future<KanjiDetail?> detail(String literal, {required UserRepository user}) async {
    final k = await db.customSelect(
      'SELECT level, learn_order, strokes, meaning_en, meaning_id, perlu_cek, '
      'EXISTS(SELECT 1 FROM content.kanji_stroke s WHERE s.literal = kanji.literal) AS has_strokes '
      'FROM content.kanji WHERE literal = ?',
      variables: [Variable.withString(literal)],
    ).getSingleOrNull();
    if (k == null) return null;
    final note = await user.note(literal);
    final rows = await db.customSelect(
      'SELECT kind, kana, romaji, is_primary FROM content.kanji_reading WHERE literal = ? ORDER BY is_primary DESC, pos',
      variables: [Variable.withString(literal)],
    ).get();
    final readings = _withOverride([for (final r in rows) _reading(r)], note?.readingOverride);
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
      learnOrder: k.readNullable<int>('learn_order'),
      strokes: k.read<int>('strokes'),
      hasStrokes: k.read<int>('has_strokes') == 1,
      meaning: note?.meaningOverride ?? (idMeaning?.isNotEmpty == true ? idMeaning! : enMeaning),
      meaningEn: enMeaning,
      perluCek: k.read<int>('perlu_cek') == 1,
      edited: note?.meaningOverride != null || note?.readingOverride != null,
      readings: readings,
      components: [for (final c in comps) KanjiComponent(c.read<String>('c'), c.read<String>('m'))],
      similar: [for (final s in similar) s.read<String>('similar')],
      note: note,
      card: await user.card(CardState.idFor(literal)),
    );
  }

  @override
  Future<List<String>> strokePaths(String literal) async => [
        for (final r in await db.customSelect(
          'SELECT path FROM content.kanji_stroke WHERE literal = ? ORDER BY pos',
          variables: [Variable.withString(literal)],
        ).get())
          r.read<String>('path'),
      ];

  static Reading _reading(QueryRow r) => Reading(
        kind: r.read<String>('kind'),
        kana: r.read<String>('kana'),
        romaji: r.read<String>('romaji'),
        isPrimary: r.read<int>('is_primary') == 1,
      );

  /// Bacaan hasil edit menjadi bacaan utama (urut ketikan); bacaan lain turun jadi bukan utama.
  static List<Reading> _withOverride(List<Reading> readings, String? override) {
    if (override == null) return readings;
    final byKana = {for (final r in readings) r.kana: r};
    final custom = [
      for (final kana in override.split(RegExp(r'[、,，]')).map((x) => x.trim()).where((x) => x.isNotEmpty))
        Reading(
          kind: kataToHira(kana) == kana ? 'kun' : 'on',
          kana: kana,
          romaji: byKana[kana]?.romaji ?? '',
          isPrimary: true,
        ),
    ];
    final kept = {for (final r in custom) r.kana};
    return [
      ...custom,
      for (final r in readings)
        if (!kept.contains(r.kana)) Reading(kind: r.kind, kana: r.kana, romaji: r.romaji, isPrimary: false),
    ];
  }

  /// Urutkan [literals]: yang cocok lewat bacaan utama (termasuk hasil edit) dulu, lalu `learn_order`
  /// (jalur belajar sebelum level 0), lalu frekuensi KANJIDIC.
  /// Memakai dua query ringan, bukan detail lengkap per kanji. Kanji yang tidak ada di konten dibuang.
  Future<List<String>> _rankByPrimary(List<String> literals, List<String> tokens) async {
    if (literals.isEmpty) return [];
    final marks = List.filled(literals.length, '?').join(',');
    final vars = [for (final l in literals) Variable.withString(l)];
    final heads = await db.customSelect(
      'SELECT k.literal AS l, k.learn_order AS o, k.freq AS f, n.reading_override AS ro FROM content.kanji k '
      'LEFT JOIN kanji_notes n ON n.literal = k.literal WHERE k.literal IN ($marks)',
      variables: vars,
      readsFrom: {db.kanjiNotes},
    ).get();
    final rows = await db.customSelect(
      'SELECT literal, kind, kana, romaji, is_primary FROM content.kanji_reading '
      'WHERE literal IN ($marks) ORDER BY is_primary DESC, pos',
      variables: vars,
    ).get();
    final readings = <String, List<Reading>>{};
    for (final r in rows) {
      (readings[r.read<String>('literal')] ??= []).add(_reading(r));
    }
    bool viaPrimary(String l, String? override) =>
        _withOverride(readings[l] ?? const [], override).where((r) => r.isPrimary).any((r) {
          final kana = kataToHira(r.kana).replaceAll('.', '');
          final romaji = foldRomaji(r.romaji.replaceAll('.', ''));
          return tokens.any((t) => kana.startsWith(t) || romaji.startsWith(t));
        });
    const last = 1 << 30; // null diurutkan paling akhir
    final ranked = [
      for (final h in heads)
        (
          literal: h.read<String>('l'),
          primary: viaPrimary(h.read<String>('l'), h.readNullable<String>('ro')) ? 0 : 1,
          order: h.readNullable<int>('o') ?? last,
          freq: h.readNullable<int>('f') ?? last,
        ),
    ]..sort((a, b) => a.primary != b.primary
        ? a.primary - b.primary
        : a.order != b.order
            ? a.order - b.order
            : a.freq != b.freq
                ? a.freq - b.freq
                : a.literal.compareTo(b.literal));
    return [for (final r in ranked) r.literal];
  }

  /// Cari kanji. Input berisi kanji dicocokkan per karakter; selain itu FTS (arti ID/EN, kana, romaji)
  /// ditambah arti hasil edit. Hasil yang cocok lewat bacaan utama didahulukan, lalu `learn_order`.
  @override
  Future<List<KanjiDetail>> search(String input, {required UserRepository user, int limit = 50}) async {
    List<String> literals;
    if (hasKanji(input)) {
      literals = kanjiChars(input).toSet().toList();
    } else {
      final q = toFtsQuery(input);
      if (q == null) return [];
      final fts = await db.customSelect(
        'SELECT f.literal AS l FROM content.kanji_fts f JOIN content.kanji k ON k.literal = f.literal '
        'WHERE kanji_fts MATCH ? ORDER BY k.learn_order IS NULL, k.learn_order, k.freq IS NULL, k.freq LIMIT 300',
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
      literals = await _rankByPrimary(literals, searchTokens(input).map(foldRomaji).toList());
    }
    final out = <KanjiDetail>[];
    for (final l in literals) {
      if (out.length == limit) break;
      final d = await detail(l, user: user);
      if (d != null) out.add(d);
    }
    return out;
  }
  static const _vocabCols = 'v.id, v.written, v.reading, v.romaji, v.level, v.meaning_en, v.meaning_id, '
      'v.perlu_cek, v.in_path, n.meaning_override AS mo, n.reading_override AS ro';
  static const _vocabFrom = 'FROM content.vocab v LEFT JOIN vocab_notes n ON n.vocab_id = v.id';

  VocabEntry _entry(QueryRow r) {
    final mo = r.readNullable<String>('mo'), ro = r.readNullable<String>('ro');
    final id = r.readNullable<String>('meaning_id');
    return VocabEntry(
      id: r.read<String>('id'),
      written: r.read<String>('written'),
      reading: ro ?? r.read<String>('reading'),
      romaji: ro == null ? r.read<String>('romaji') : '',
      meaning: mo ?? (id?.isNotEmpty == true ? id! : r.read<String>('meaning_en')),
      meaningEn: r.read<String>('meaning_en'),
      level: r.read<int>('level'),
      inPath: r.read<int>('in_path') == 1,
      perluCek: r.read<int>('perlu_cek') == 1,
      edited: mo != null || ro != null,
    );
  }

  @override
  Future<VocabDetail?> vocab(String id, {required UserRepository user}) async {
    final r = await db.customSelect('SELECT $_vocabCols $_vocabFrom WHERE v.id = ?',
        variables: [Variable.withString(id)], readsFrom: {db.vocabNotes}).getSingleOrNull();
    if (r == null) return null;
    final kanji = await db.customSelect(
      'SELECT vk.literal AS l, COALESCE(kn.meaning_override, NULLIF(k.meaning_id, \'\'), k.meaning_en, \'\') AS m '
      'FROM content.vocab_kanji vk LEFT JOIN content.kanji k ON k.literal = vk.literal '
      'LEFT JOIN kanji_notes kn ON kn.literal = vk.literal WHERE vk.vocab_id = ? ORDER BY vk.pos',
      variables: [Variable.withString(id)],
      readsFrom: {db.kanjiNotes},
    ).get();
    final distractors = await db.customSelect(
      'SELECT kind, text, romaji FROM content.vocab_distractor WHERE vocab_id = ? ORDER BY kind, rank',
      variables: [Variable.withString(id)],
    ).get();
    final sentences = await db.customSelect(
      'SELECT s.ja, COALESCE(s.ind, s.en) AS tr, vs.start, vs.len, s.romaji, vs.r_start, vs.r_len, s.ruby '
      'FROM content.vocab_sentence vs '
      'JOIN content.sentence s ON s.id = vs.sentence_id WHERE vs.vocab_id = ? ORDER BY vs.rank',
      variables: [Variable.withString(id)],
    ).get();
    List<Distractor> of(String kind) => [
          for (final d in distractors)
            if (d.read<String>('kind') == kind) (text: d.read<String>('text'), romaji: d.read<String>('romaji')),
        ];
    return VocabDetail(
      entry: _entry(r),
      originalReading: r.read<String>('reading'),
      kanji: [for (final k in kanji) (literal: k.read<String>('l'), meaning: k.read<String>('m'))],
      baca: await user.card(CardState.vocabCardId(CardKind.baca, id)),
      tulis: await user.card(CardState.vocabCardId(CardKind.tulis, id)),
      note: await user.vocabNote(id),
      bacaDistractors: of('baca'),
      tulisDistractors: of('tulis'),
      sentences: [for (final s in sentences) _sentence(s)],
    );
  }

  /// Baris dengan kolom ja, tr, start, len, romaji, r_start, r_len, ruby.
  static ExampleSentence _sentence(QueryRow s) {
    final start = s.read<int>('start'), len = s.read<int>('len');
    // Romaji dan furigana kata itu hanya kalau bacaannya cocok kamus (r_start terisi): bacaan otomatis bisa salah.
    final trusted = s.read<int?>('r_start') != null;
    return ExampleSentence(
      ja: s.read<String>('ja'),
      translation: s.read<String>('tr'),
      start: start,
      length: len,
      romaji: trusted ? s.read<String>('romaji') : null,
      romajiStart: s.read<int?>('r_start') ?? 0,
      romajiLength: s.read<int?>('r_len') ?? 0,
      ruby: [
        for (final g in (s.read<String?>('ruby') ?? '').split(';'))
          if (g.split(',') case [final a, final n, final text])
            if (trusted || int.parse(a) + int.parse(n) <= start || int.parse(a) >= start + len)
              (start: int.parse(a), length: int.parse(n), text: text),
      ],
    );
  }

  @override
  Future<List<QuizItem>> quizItems() async {
    final rows = await db.customSelect(
      'SELECT v.id, v.written, v.reading, s.ja, COALESCE(s.ind, s.en) AS tr, vs.start, vs.len, s.romaji, '
      'vs.r_start, vs.r_len, s.ruby FROM content.vocab v '
      'JOIN content.vocab_sentence vs ON vs.vocab_id = v.id JOIN content.sentence s ON s.id = vs.sentence_id '
      "WHERE 'baca:' || v.id IN (SELECT card_id FROM card_states) ORDER BY v.id, vs.rank",
      readsFrom: {db.cardStates},
    ).get();
    final known = {
      for (final r in await db.customSelect(
        "SELECT substr(card_id, 7) AS k FROM card_states WHERE card_id LIKE 'kanji:%'",
        readsFrom: {db.cardStates},
      ).get())
        r.read<String>('k'),
    };
    final out = <String, QuizItem>{};
    for (final r in rows) {
      final id = r.read<String>('id'), written = r.read<String>('written'), s = _sentence(r);
      if (out.containsKey(id) || s.word != written) continue;
      // Jawaban tidak boleh terlihat di bagian lain kalimat, dan kanji yang belum dipelajari menghambat.
      if (s.ja.indexOf(written) != s.ja.lastIndexOf(written) || !kanjiChars(s.ja).every(known.contains)) continue;
      out[id] = QuizItem(vocabId: id, written: written, reading: r.read<String>('reading'), sentence: s);
    }
    return out.values.toList();
  }

  @override
  Future<List<String>> learnedWritten() async {
    final rows = await db.customSelect(
      'SELECT DISTINCT written FROM content.vocab WHERE \'baca:\' || id IN (SELECT card_id FROM card_states)',
      readsFrom: {db.cardStates},
    ).get();
    return [for (final r in rows) r.read<String>('written')];
  }

  @override
  Future<List<VocabEntry>> searchVocab(String input, {required UserRepository user, int limit = 50}) async {
    final text = input.trim();
    if (text.isEmpty) return [];
    final String where;
    final List<Variable> vars;
    if (hasKanji(text)) {
      // Indeks vocab_kanji(literal) menyempitkan kandidat dulu; LIKE penuh di 200 ribu kata terlalu lambat.
      where = "v.id IN (SELECT vocab_id FROM content.vocab_kanji WHERE literal = ?) AND v.written LIKE '%' || ? || '%'";
      vars = [Variable.withString(kanjiChars(text).first), Variable.withString(text)];
    } else {
      final q = toFtsQuery(text);
      if (q == null) return [];
      where = 'v.id IN (SELECT id FROM content.vocab_fts WHERE vocab_fts MATCH ?) '
          "OR n.meaning_override LIKE '%' || ? || '%'";
      vars = [Variable.withString(q), Variable.withString(text)];
    }
    final rows = await db.customSelect(
      'SELECT $_vocabCols $_vocabFrom WHERE $where '
      'ORDER BY v.in_path DESC, v.learn_order, v.common DESC, v.level DESC, v.id LIMIT ?',
      variables: [...vars, Variable.withInt(limit)],
      readsFrom: {db.vocabNotes},
    ).get();
    return [for (final r in rows) _entry(r)];
  }

  @override
  Future<List<VocabEntry>> examples(String literal, {required UserRepository user}) async {
    final rows = await db.customSelect(
      'SELECT $_vocabCols FROM content.kanji_example e JOIN content.vocab v ON v.id = e.vocab_id '
      'LEFT JOIN vocab_notes n ON n.vocab_id = v.id WHERE e.literal = ? ORDER BY e.rank',
      variables: [Variable.withString(literal)],
      readsFrom: {db.vocabNotes},
    ).get();
    return [for (final r in rows) _entry(r)];
  }
}
