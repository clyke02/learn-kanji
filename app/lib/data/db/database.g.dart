// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CardStatesTable extends CardStates
    with TableInfo<$CardStatesTable, CardStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fsrsJsonMeta = const VerificationMeta(
    'fsrsJson',
  );
  @override
  late final GeneratedColumn<String> fsrsJson = GeneratedColumn<String>(
    'fsrs_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<int> state = GeneratedColumn<int>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stabilityMeta = const VerificationMeta(
    'stability',
  );
  @override
  late final GeneratedColumn<double> stability = GeneratedColumn<double>(
    'stability',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueUtcMeta = const VerificationMeta('dueUtc');
  @override
  late final GeneratedColumn<DateTime> dueUtc = GeneratedColumn<DateTime>(
    'due_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _introducedAtMeta = const VerificationMeta(
    'introducedAt',
  );
  @override
  late final GeneratedColumn<DateTime> introducedAt = GeneratedColumn<DateTime>(
    'introduced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    cardId,
    fsrsJson,
    state,
    stability,
    dueUtc,
    introducedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'card_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<CardStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('fsrs_json')) {
      context.handle(
        _fsrsJsonMeta,
        fsrsJson.isAcceptableOrUnknown(data['fsrs_json']!, _fsrsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_fsrsJsonMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('stability')) {
      context.handle(
        _stabilityMeta,
        stability.isAcceptableOrUnknown(data['stability']!, _stabilityMeta),
      );
    }
    if (data.containsKey('due_utc')) {
      context.handle(
        _dueUtcMeta,
        dueUtc.isAcceptableOrUnknown(data['due_utc']!, _dueUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_dueUtcMeta);
    }
    if (data.containsKey('introduced_at')) {
      context.handle(
        _introducedAtMeta,
        introducedAt.isAcceptableOrUnknown(
          data['introduced_at']!,
          _introducedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_introducedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cardId};
  @override
  CardStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CardStateRow(
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      fsrsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fsrs_json'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}state'],
      )!,
      stability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stability'],
      ),
      dueUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_utc'],
      )!,
      introducedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}introduced_at'],
      )!,
    );
  }

  @override
  $CardStatesTable createAlias(String alias) {
    return $CardStatesTable(attachedDatabase, alias);
  }
}

class CardStateRow extends DataClass implements Insertable<CardStateRow> {
  final String cardId;
  final String fsrsJson;
  final int state;
  final double? stability;
  final DateTime dueUtc;
  final DateTime introducedAt;
  const CardStateRow({
    required this.cardId,
    required this.fsrsJson,
    required this.state,
    this.stability,
    required this.dueUtc,
    required this.introducedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['card_id'] = Variable<String>(cardId);
    map['fsrs_json'] = Variable<String>(fsrsJson);
    map['state'] = Variable<int>(state);
    if (!nullToAbsent || stability != null) {
      map['stability'] = Variable<double>(stability);
    }
    map['due_utc'] = Variable<DateTime>(dueUtc);
    map['introduced_at'] = Variable<DateTime>(introducedAt);
    return map;
  }

  CardStatesCompanion toCompanion(bool nullToAbsent) {
    return CardStatesCompanion(
      cardId: Value(cardId),
      fsrsJson: Value(fsrsJson),
      state: Value(state),
      stability: stability == null && nullToAbsent
          ? const Value.absent()
          : Value(stability),
      dueUtc: Value(dueUtc),
      introducedAt: Value(introducedAt),
    );
  }

  factory CardStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CardStateRow(
      cardId: serializer.fromJson<String>(json['cardId']),
      fsrsJson: serializer.fromJson<String>(json['fsrsJson']),
      state: serializer.fromJson<int>(json['state']),
      stability: serializer.fromJson<double?>(json['stability']),
      dueUtc: serializer.fromJson<DateTime>(json['dueUtc']),
      introducedAt: serializer.fromJson<DateTime>(json['introducedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cardId': serializer.toJson<String>(cardId),
      'fsrsJson': serializer.toJson<String>(fsrsJson),
      'state': serializer.toJson<int>(state),
      'stability': serializer.toJson<double?>(stability),
      'dueUtc': serializer.toJson<DateTime>(dueUtc),
      'introducedAt': serializer.toJson<DateTime>(introducedAt),
    };
  }

  CardStateRow copyWith({
    String? cardId,
    String? fsrsJson,
    int? state,
    Value<double?> stability = const Value.absent(),
    DateTime? dueUtc,
    DateTime? introducedAt,
  }) => CardStateRow(
    cardId: cardId ?? this.cardId,
    fsrsJson: fsrsJson ?? this.fsrsJson,
    state: state ?? this.state,
    stability: stability.present ? stability.value : this.stability,
    dueUtc: dueUtc ?? this.dueUtc,
    introducedAt: introducedAt ?? this.introducedAt,
  );
  CardStateRow copyWithCompanion(CardStatesCompanion data) {
    return CardStateRow(
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      fsrsJson: data.fsrsJson.present ? data.fsrsJson.value : this.fsrsJson,
      state: data.state.present ? data.state.value : this.state,
      stability: data.stability.present ? data.stability.value : this.stability,
      dueUtc: data.dueUtc.present ? data.dueUtc.value : this.dueUtc,
      introducedAt: data.introducedAt.present
          ? data.introducedAt.value
          : this.introducedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CardStateRow(')
          ..write('cardId: $cardId, ')
          ..write('fsrsJson: $fsrsJson, ')
          ..write('state: $state, ')
          ..write('stability: $stability, ')
          ..write('dueUtc: $dueUtc, ')
          ..write('introducedAt: $introducedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(cardId, fsrsJson, state, stability, dueUtc, introducedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CardStateRow &&
          other.cardId == this.cardId &&
          other.fsrsJson == this.fsrsJson &&
          other.state == this.state &&
          other.stability == this.stability &&
          other.dueUtc == this.dueUtc &&
          other.introducedAt == this.introducedAt);
}

class CardStatesCompanion extends UpdateCompanion<CardStateRow> {
  final Value<String> cardId;
  final Value<String> fsrsJson;
  final Value<int> state;
  final Value<double?> stability;
  final Value<DateTime> dueUtc;
  final Value<DateTime> introducedAt;
  final Value<int> rowid;
  const CardStatesCompanion({
    this.cardId = const Value.absent(),
    this.fsrsJson = const Value.absent(),
    this.state = const Value.absent(),
    this.stability = const Value.absent(),
    this.dueUtc = const Value.absent(),
    this.introducedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CardStatesCompanion.insert({
    required String cardId,
    required String fsrsJson,
    required int state,
    this.stability = const Value.absent(),
    required DateTime dueUtc,
    required DateTime introducedAt,
    this.rowid = const Value.absent(),
  }) : cardId = Value(cardId),
       fsrsJson = Value(fsrsJson),
       state = Value(state),
       dueUtc = Value(dueUtc),
       introducedAt = Value(introducedAt);
  static Insertable<CardStateRow> custom({
    Expression<String>? cardId,
    Expression<String>? fsrsJson,
    Expression<int>? state,
    Expression<double>? stability,
    Expression<DateTime>? dueUtc,
    Expression<DateTime>? introducedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cardId != null) 'card_id': cardId,
      if (fsrsJson != null) 'fsrs_json': fsrsJson,
      if (state != null) 'state': state,
      if (stability != null) 'stability': stability,
      if (dueUtc != null) 'due_utc': dueUtc,
      if (introducedAt != null) 'introduced_at': introducedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CardStatesCompanion copyWith({
    Value<String>? cardId,
    Value<String>? fsrsJson,
    Value<int>? state,
    Value<double?>? stability,
    Value<DateTime>? dueUtc,
    Value<DateTime>? introducedAt,
    Value<int>? rowid,
  }) {
    return CardStatesCompanion(
      cardId: cardId ?? this.cardId,
      fsrsJson: fsrsJson ?? this.fsrsJson,
      state: state ?? this.state,
      stability: stability ?? this.stability,
      dueUtc: dueUtc ?? this.dueUtc,
      introducedAt: introducedAt ?? this.introducedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (fsrsJson.present) {
      map['fsrs_json'] = Variable<String>(fsrsJson.value);
    }
    if (state.present) {
      map['state'] = Variable<int>(state.value);
    }
    if (stability.present) {
      map['stability'] = Variable<double>(stability.value);
    }
    if (dueUtc.present) {
      map['due_utc'] = Variable<DateTime>(dueUtc.value);
    }
    if (introducedAt.present) {
      map['introduced_at'] = Variable<DateTime>(introducedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardStatesCompanion(')
          ..write('cardId: $cardId, ')
          ..write('fsrsJson: $fsrsJson, ')
          ..write('state: $state, ')
          ..write('stability: $stability, ')
          ..write('dueUtc: $dueUtc, ')
          ..write('introducedAt: $introducedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReviewLogsTable extends ReviewLogs
    with TableInfo<$ReviewLogsTable, ReviewLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reviewedAtMeta = const VerificationMeta(
    'reviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> reviewedAt = GeneratedColumn<DateTime>(
    'reviewed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isFirstMeta = const VerificationMeta(
    'isFirst',
  );
  @override
  late final GeneratedColumn<bool> isFirst = GeneratedColumn<bool>(
    'is_first',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_first" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cardId,
    rating,
    reviewedAt,
    durationMs,
    isFirst,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    } else if (isInserting) {
      context.missing(_ratingMeta);
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
        _reviewedAtMeta,
        reviewedAt.isAcceptableOrUnknown(data['reviewed_at']!, _reviewedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_reviewedAtMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('is_first')) {
      context.handle(
        _isFirstMeta,
        isFirst.isAcceptableOrUnknown(data['is_first']!, _isFirstMeta),
      );
    } else if (isInserting) {
      context.missing(_isFirstMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      )!,
      reviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reviewed_at'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      isFirst: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_first'],
      )!,
    );
  }

  @override
  $ReviewLogsTable createAlias(String alias) {
    return $ReviewLogsTable(attachedDatabase, alias);
  }
}

class ReviewLogRow extends DataClass implements Insertable<ReviewLogRow> {
  final int id;
  final String cardId;
  final int rating;
  final DateTime reviewedAt;
  final int durationMs;
  final bool isFirst;
  const ReviewLogRow({
    required this.id,
    required this.cardId,
    required this.rating,
    required this.reviewedAt,
    required this.durationMs,
    required this.isFirst,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['card_id'] = Variable<String>(cardId);
    map['rating'] = Variable<int>(rating);
    map['reviewed_at'] = Variable<DateTime>(reviewedAt);
    map['duration_ms'] = Variable<int>(durationMs);
    map['is_first'] = Variable<bool>(isFirst);
    return map;
  }

  ReviewLogsCompanion toCompanion(bool nullToAbsent) {
    return ReviewLogsCompanion(
      id: Value(id),
      cardId: Value(cardId),
      rating: Value(rating),
      reviewedAt: Value(reviewedAt),
      durationMs: Value(durationMs),
      isFirst: Value(isFirst),
    );
  }

  factory ReviewLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewLogRow(
      id: serializer.fromJson<int>(json['id']),
      cardId: serializer.fromJson<String>(json['cardId']),
      rating: serializer.fromJson<int>(json['rating']),
      reviewedAt: serializer.fromJson<DateTime>(json['reviewedAt']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      isFirst: serializer.fromJson<bool>(json['isFirst']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cardId': serializer.toJson<String>(cardId),
      'rating': serializer.toJson<int>(rating),
      'reviewedAt': serializer.toJson<DateTime>(reviewedAt),
      'durationMs': serializer.toJson<int>(durationMs),
      'isFirst': serializer.toJson<bool>(isFirst),
    };
  }

  ReviewLogRow copyWith({
    int? id,
    String? cardId,
    int? rating,
    DateTime? reviewedAt,
    int? durationMs,
    bool? isFirst,
  }) => ReviewLogRow(
    id: id ?? this.id,
    cardId: cardId ?? this.cardId,
    rating: rating ?? this.rating,
    reviewedAt: reviewedAt ?? this.reviewedAt,
    durationMs: durationMs ?? this.durationMs,
    isFirst: isFirst ?? this.isFirst,
  );
  ReviewLogRow copyWithCompanion(ReviewLogsCompanion data) {
    return ReviewLogRow(
      id: data.id.present ? data.id.value : this.id,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      rating: data.rating.present ? data.rating.value : this.rating,
      reviewedAt: data.reviewedAt.present
          ? data.reviewedAt.value
          : this.reviewedAt,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      isFirst: data.isFirst.present ? data.isFirst.value : this.isFirst,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewLogRow(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('rating: $rating, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('durationMs: $durationMs, ')
          ..write('isFirst: $isFirst')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, cardId, rating, reviewedAt, durationMs, isFirst);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewLogRow &&
          other.id == this.id &&
          other.cardId == this.cardId &&
          other.rating == this.rating &&
          other.reviewedAt == this.reviewedAt &&
          other.durationMs == this.durationMs &&
          other.isFirst == this.isFirst);
}

class ReviewLogsCompanion extends UpdateCompanion<ReviewLogRow> {
  final Value<int> id;
  final Value<String> cardId;
  final Value<int> rating;
  final Value<DateTime> reviewedAt;
  final Value<int> durationMs;
  final Value<bool> isFirst;
  const ReviewLogsCompanion({
    this.id = const Value.absent(),
    this.cardId = const Value.absent(),
    this.rating = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.isFirst = const Value.absent(),
  });
  ReviewLogsCompanion.insert({
    this.id = const Value.absent(),
    required String cardId,
    required int rating,
    required DateTime reviewedAt,
    required int durationMs,
    required bool isFirst,
  }) : cardId = Value(cardId),
       rating = Value(rating),
       reviewedAt = Value(reviewedAt),
       durationMs = Value(durationMs),
       isFirst = Value(isFirst);
  static Insertable<ReviewLogRow> custom({
    Expression<int>? id,
    Expression<String>? cardId,
    Expression<int>? rating,
    Expression<DateTime>? reviewedAt,
    Expression<int>? durationMs,
    Expression<bool>? isFirst,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cardId != null) 'card_id': cardId,
      if (rating != null) 'rating': rating,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
      if (durationMs != null) 'duration_ms': durationMs,
      if (isFirst != null) 'is_first': isFirst,
    });
  }

  ReviewLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? cardId,
    Value<int>? rating,
    Value<DateTime>? reviewedAt,
    Value<int>? durationMs,
    Value<bool>? isFirst,
  }) {
    return ReviewLogsCompanion(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      rating: rating ?? this.rating,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      durationMs: durationMs ?? this.durationMs,
      isFirst: isFirst ?? this.isFirst,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (isFirst.present) {
      map['is_first'] = Variable<bool>(isFirst.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewLogsCompanion(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('rating: $rating, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('durationMs: $durationMs, ')
          ..write('isFirst: $isFirst')
          ..write(')'))
        .toString();
  }
}

class $KanjiNotesTable extends KanjiNotes
    with TableInfo<$KanjiNotesTable, KanjiNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KanjiNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _literalMeta = const VerificationMeta(
    'literal',
  );
  @override
  late final GeneratedColumn<String> literal = GeneratedColumn<String>(
    'literal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mnemonicMeta = const VerificationMeta(
    'mnemonic',
  );
  @override
  late final GeneratedColumn<String> mnemonic = GeneratedColumn<String>(
    'mnemonic',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _meaningOverrideMeta = const VerificationMeta(
    'meaningOverride',
  );
  @override
  late final GeneratedColumn<String> meaningOverride = GeneratedColumn<String>(
    'meaning_override',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readingOverrideMeta = const VerificationMeta(
    'readingOverride',
  );
  @override
  late final GeneratedColumn<String> readingOverride = GeneratedColumn<String>(
    'reading_override',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    literal,
    mnemonic,
    meaningOverride,
    readingOverride,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kanji_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<KanjiNoteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('literal')) {
      context.handle(
        _literalMeta,
        literal.isAcceptableOrUnknown(data['literal']!, _literalMeta),
      );
    } else if (isInserting) {
      context.missing(_literalMeta);
    }
    if (data.containsKey('mnemonic')) {
      context.handle(
        _mnemonicMeta,
        mnemonic.isAcceptableOrUnknown(data['mnemonic']!, _mnemonicMeta),
      );
    }
    if (data.containsKey('meaning_override')) {
      context.handle(
        _meaningOverrideMeta,
        meaningOverride.isAcceptableOrUnknown(
          data['meaning_override']!,
          _meaningOverrideMeta,
        ),
      );
    }
    if (data.containsKey('reading_override')) {
      context.handle(
        _readingOverrideMeta,
        readingOverride.isAcceptableOrUnknown(
          data['reading_override']!,
          _readingOverrideMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {literal};
  @override
  KanjiNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KanjiNoteRow(
      literal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}literal'],
      )!,
      mnemonic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mnemonic'],
      ),
      meaningOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meaning_override'],
      ),
      readingOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading_override'],
      ),
    );
  }

  @override
  $KanjiNotesTable createAlias(String alias) {
    return $KanjiNotesTable(attachedDatabase, alias);
  }
}

class KanjiNoteRow extends DataClass implements Insertable<KanjiNoteRow> {
  final String literal;
  final String? mnemonic;
  final String? meaningOverride;
  final String? readingOverride;
  const KanjiNoteRow({
    required this.literal,
    this.mnemonic,
    this.meaningOverride,
    this.readingOverride,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['literal'] = Variable<String>(literal);
    if (!nullToAbsent || mnemonic != null) {
      map['mnemonic'] = Variable<String>(mnemonic);
    }
    if (!nullToAbsent || meaningOverride != null) {
      map['meaning_override'] = Variable<String>(meaningOverride);
    }
    if (!nullToAbsent || readingOverride != null) {
      map['reading_override'] = Variable<String>(readingOverride);
    }
    return map;
  }

  KanjiNotesCompanion toCompanion(bool nullToAbsent) {
    return KanjiNotesCompanion(
      literal: Value(literal),
      mnemonic: mnemonic == null && nullToAbsent
          ? const Value.absent()
          : Value(mnemonic),
      meaningOverride: meaningOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(meaningOverride),
      readingOverride: readingOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(readingOverride),
    );
  }

  factory KanjiNoteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KanjiNoteRow(
      literal: serializer.fromJson<String>(json['literal']),
      mnemonic: serializer.fromJson<String?>(json['mnemonic']),
      meaningOverride: serializer.fromJson<String?>(json['meaningOverride']),
      readingOverride: serializer.fromJson<String?>(json['readingOverride']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'literal': serializer.toJson<String>(literal),
      'mnemonic': serializer.toJson<String?>(mnemonic),
      'meaningOverride': serializer.toJson<String?>(meaningOverride),
      'readingOverride': serializer.toJson<String?>(readingOverride),
    };
  }

  KanjiNoteRow copyWith({
    String? literal,
    Value<String?> mnemonic = const Value.absent(),
    Value<String?> meaningOverride = const Value.absent(),
    Value<String?> readingOverride = const Value.absent(),
  }) => KanjiNoteRow(
    literal: literal ?? this.literal,
    mnemonic: mnemonic.present ? mnemonic.value : this.mnemonic,
    meaningOverride: meaningOverride.present
        ? meaningOverride.value
        : this.meaningOverride,
    readingOverride: readingOverride.present
        ? readingOverride.value
        : this.readingOverride,
  );
  KanjiNoteRow copyWithCompanion(KanjiNotesCompanion data) {
    return KanjiNoteRow(
      literal: data.literal.present ? data.literal.value : this.literal,
      mnemonic: data.mnemonic.present ? data.mnemonic.value : this.mnemonic,
      meaningOverride: data.meaningOverride.present
          ? data.meaningOverride.value
          : this.meaningOverride,
      readingOverride: data.readingOverride.present
          ? data.readingOverride.value
          : this.readingOverride,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KanjiNoteRow(')
          ..write('literal: $literal, ')
          ..write('mnemonic: $mnemonic, ')
          ..write('meaningOverride: $meaningOverride, ')
          ..write('readingOverride: $readingOverride')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(literal, mnemonic, meaningOverride, readingOverride);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KanjiNoteRow &&
          other.literal == this.literal &&
          other.mnemonic == this.mnemonic &&
          other.meaningOverride == this.meaningOverride &&
          other.readingOverride == this.readingOverride);
}

class KanjiNotesCompanion extends UpdateCompanion<KanjiNoteRow> {
  final Value<String> literal;
  final Value<String?> mnemonic;
  final Value<String?> meaningOverride;
  final Value<String?> readingOverride;
  final Value<int> rowid;
  const KanjiNotesCompanion({
    this.literal = const Value.absent(),
    this.mnemonic = const Value.absent(),
    this.meaningOverride = const Value.absent(),
    this.readingOverride = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KanjiNotesCompanion.insert({
    required String literal,
    this.mnemonic = const Value.absent(),
    this.meaningOverride = const Value.absent(),
    this.readingOverride = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : literal = Value(literal);
  static Insertable<KanjiNoteRow> custom({
    Expression<String>? literal,
    Expression<String>? mnemonic,
    Expression<String>? meaningOverride,
    Expression<String>? readingOverride,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (literal != null) 'literal': literal,
      if (mnemonic != null) 'mnemonic': mnemonic,
      if (meaningOverride != null) 'meaning_override': meaningOverride,
      if (readingOverride != null) 'reading_override': readingOverride,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KanjiNotesCompanion copyWith({
    Value<String>? literal,
    Value<String?>? mnemonic,
    Value<String?>? meaningOverride,
    Value<String?>? readingOverride,
    Value<int>? rowid,
  }) {
    return KanjiNotesCompanion(
      literal: literal ?? this.literal,
      mnemonic: mnemonic ?? this.mnemonic,
      meaningOverride: meaningOverride ?? this.meaningOverride,
      readingOverride: readingOverride ?? this.readingOverride,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (literal.present) {
      map['literal'] = Variable<String>(literal.value);
    }
    if (mnemonic.present) {
      map['mnemonic'] = Variable<String>(mnemonic.value);
    }
    if (meaningOverride.present) {
      map['meaning_override'] = Variable<String>(meaningOverride.value);
    }
    if (readingOverride.present) {
      map['reading_override'] = Variable<String>(readingOverride.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KanjiNotesCompanion(')
          ..write('literal: $literal, ')
          ..write('mnemonic: $mnemonic, ')
          ..write('meaningOverride: $meaningOverride, ')
          ..write('readingOverride: $readingOverride, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PriorityQueueTable extends PriorityQueue
    with TableInfo<$PriorityQueueTable, PriorityRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PriorityQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _literalMeta = const VerificationMeta(
    'literal',
  );
  @override
  late final GeneratedColumn<String> literal = GeneratedColumn<String>(
    'literal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [literal, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'priority_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<PriorityRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('literal')) {
      context.handle(
        _literalMeta,
        literal.isAcceptableOrUnknown(data['literal']!, _literalMeta),
      );
    } else if (isInserting) {
      context.missing(_literalMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {literal};
  @override
  PriorityRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PriorityRow(
      literal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}literal'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $PriorityQueueTable createAlias(String alias) {
    return $PriorityQueueTable(attachedDatabase, alias);
  }
}

class PriorityRow extends DataClass implements Insertable<PriorityRow> {
  final String literal;
  final DateTime addedAt;
  const PriorityRow({required this.literal, required this.addedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['literal'] = Variable<String>(literal);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  PriorityQueueCompanion toCompanion(bool nullToAbsent) {
    return PriorityQueueCompanion(
      literal: Value(literal),
      addedAt: Value(addedAt),
    );
  }

  factory PriorityRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PriorityRow(
      literal: serializer.fromJson<String>(json['literal']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'literal': serializer.toJson<String>(literal),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  PriorityRow copyWith({String? literal, DateTime? addedAt}) => PriorityRow(
    literal: literal ?? this.literal,
    addedAt: addedAt ?? this.addedAt,
  );
  PriorityRow copyWithCompanion(PriorityQueueCompanion data) {
    return PriorityRow(
      literal: data.literal.present ? data.literal.value : this.literal,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PriorityRow(')
          ..write('literal: $literal, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(literal, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PriorityRow &&
          other.literal == this.literal &&
          other.addedAt == this.addedAt);
}

class PriorityQueueCompanion extends UpdateCompanion<PriorityRow> {
  final Value<String> literal;
  final Value<DateTime> addedAt;
  final Value<int> rowid;
  const PriorityQueueCompanion({
    this.literal = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PriorityQueueCompanion.insert({
    required String literal,
    required DateTime addedAt,
    this.rowid = const Value.absent(),
  }) : literal = Value(literal),
       addedAt = Value(addedAt);
  static Insertable<PriorityRow> custom({
    Expression<String>? literal,
    Expression<DateTime>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (literal != null) 'literal': literal,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PriorityQueueCompanion copyWith({
    Value<String>? literal,
    Value<DateTime>? addedAt,
    Value<int>? rowid,
  }) {
    return PriorityQueueCompanion(
      literal: literal ?? this.literal,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (literal.present) {
      map['literal'] = Variable<String>(literal.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PriorityQueueCompanion(')
          ..write('literal: $literal, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PendingIntrosTable extends PendingIntros
    with TableInfo<$PendingIntrosTable, PendingIntroRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingIntrosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<String> cardId = GeneratedColumn<String>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seenAtMeta = const VerificationMeta('seenAt');
  @override
  late final GeneratedColumn<DateTime> seenAt = GeneratedColumn<DateTime>(
    'seen_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [cardId, seenAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_intros';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingIntroRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('seen_at')) {
      context.handle(
        _seenAtMeta,
        seenAt.isAcceptableOrUnknown(data['seen_at']!, _seenAtMeta),
      );
    } else if (isInserting) {
      context.missing(_seenAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cardId};
  @override
  PendingIntroRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingIntroRow(
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}card_id'],
      )!,
      seenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}seen_at'],
      )!,
    );
  }

  @override
  $PendingIntrosTable createAlias(String alias) {
    return $PendingIntrosTable(attachedDatabase, alias);
  }
}

class PendingIntroRow extends DataClass implements Insertable<PendingIntroRow> {
  final String cardId;
  final DateTime seenAt;
  const PendingIntroRow({required this.cardId, required this.seenAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['card_id'] = Variable<String>(cardId);
    map['seen_at'] = Variable<DateTime>(seenAt);
    return map;
  }

  PendingIntrosCompanion toCompanion(bool nullToAbsent) {
    return PendingIntrosCompanion(cardId: Value(cardId), seenAt: Value(seenAt));
  }

  factory PendingIntroRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingIntroRow(
      cardId: serializer.fromJson<String>(json['cardId']),
      seenAt: serializer.fromJson<DateTime>(json['seenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cardId': serializer.toJson<String>(cardId),
      'seenAt': serializer.toJson<DateTime>(seenAt),
    };
  }

  PendingIntroRow copyWith({String? cardId, DateTime? seenAt}) =>
      PendingIntroRow(
        cardId: cardId ?? this.cardId,
        seenAt: seenAt ?? this.seenAt,
      );
  PendingIntroRow copyWithCompanion(PendingIntrosCompanion data) {
    return PendingIntroRow(
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      seenAt: data.seenAt.present ? data.seenAt.value : this.seenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingIntroRow(')
          ..write('cardId: $cardId, ')
          ..write('seenAt: $seenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cardId, seenAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingIntroRow &&
          other.cardId == this.cardId &&
          other.seenAt == this.seenAt);
}

class PendingIntrosCompanion extends UpdateCompanion<PendingIntroRow> {
  final Value<String> cardId;
  final Value<DateTime> seenAt;
  final Value<int> rowid;
  const PendingIntrosCompanion({
    this.cardId = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PendingIntrosCompanion.insert({
    required String cardId,
    required DateTime seenAt,
    this.rowid = const Value.absent(),
  }) : cardId = Value(cardId),
       seenAt = Value(seenAt);
  static Insertable<PendingIntroRow> custom({
    Expression<String>? cardId,
    Expression<DateTime>? seenAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cardId != null) 'card_id': cardId,
      if (seenAt != null) 'seen_at': seenAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PendingIntrosCompanion copyWith({
    Value<String>? cardId,
    Value<DateTime>? seenAt,
    Value<int>? rowid,
  }) {
    return PendingIntrosCompanion(
      cardId: cardId ?? this.cardId,
      seenAt: seenAt ?? this.seenAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cardId.present) {
      map['card_id'] = Variable<String>(cardId.value);
    }
    if (seenAt.present) {
      map['seen_at'] = Variable<DateTime>(seenAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingIntrosCompanion(')
          ..write('cardId: $cardId, ')
          ..write('seenAt: $seenAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VocabNotesTable extends VocabNotes
    with TableInfo<$VocabNotesTable, VocabNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VocabNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _vocabIdMeta = const VerificationMeta(
    'vocabId',
  );
  @override
  late final GeneratedColumn<String> vocabId = GeneratedColumn<String>(
    'vocab_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _meaningOverrideMeta = const VerificationMeta(
    'meaningOverride',
  );
  @override
  late final GeneratedColumn<String> meaningOverride = GeneratedColumn<String>(
    'meaning_override',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readingOverrideMeta = const VerificationMeta(
    'readingOverride',
  );
  @override
  late final GeneratedColumn<String> readingOverride = GeneratedColumn<String>(
    'reading_override',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    vocabId,
    meaningOverride,
    readingOverride,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vocab_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<VocabNoteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('vocab_id')) {
      context.handle(
        _vocabIdMeta,
        vocabId.isAcceptableOrUnknown(data['vocab_id']!, _vocabIdMeta),
      );
    } else if (isInserting) {
      context.missing(_vocabIdMeta);
    }
    if (data.containsKey('meaning_override')) {
      context.handle(
        _meaningOverrideMeta,
        meaningOverride.isAcceptableOrUnknown(
          data['meaning_override']!,
          _meaningOverrideMeta,
        ),
      );
    }
    if (data.containsKey('reading_override')) {
      context.handle(
        _readingOverrideMeta,
        readingOverride.isAcceptableOrUnknown(
          data['reading_override']!,
          _readingOverrideMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {vocabId};
  @override
  VocabNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VocabNoteRow(
      vocabId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vocab_id'],
      )!,
      meaningOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meaning_override'],
      ),
      readingOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading_override'],
      ),
    );
  }

  @override
  $VocabNotesTable createAlias(String alias) {
    return $VocabNotesTable(attachedDatabase, alias);
  }
}

class VocabNoteRow extends DataClass implements Insertable<VocabNoteRow> {
  final String vocabId;
  final String? meaningOverride;
  final String? readingOverride;
  const VocabNoteRow({
    required this.vocabId,
    this.meaningOverride,
    this.readingOverride,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['vocab_id'] = Variable<String>(vocabId);
    if (!nullToAbsent || meaningOverride != null) {
      map['meaning_override'] = Variable<String>(meaningOverride);
    }
    if (!nullToAbsent || readingOverride != null) {
      map['reading_override'] = Variable<String>(readingOverride);
    }
    return map;
  }

  VocabNotesCompanion toCompanion(bool nullToAbsent) {
    return VocabNotesCompanion(
      vocabId: Value(vocabId),
      meaningOverride: meaningOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(meaningOverride),
      readingOverride: readingOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(readingOverride),
    );
  }

  factory VocabNoteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VocabNoteRow(
      vocabId: serializer.fromJson<String>(json['vocabId']),
      meaningOverride: serializer.fromJson<String?>(json['meaningOverride']),
      readingOverride: serializer.fromJson<String?>(json['readingOverride']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'vocabId': serializer.toJson<String>(vocabId),
      'meaningOverride': serializer.toJson<String?>(meaningOverride),
      'readingOverride': serializer.toJson<String?>(readingOverride),
    };
  }

  VocabNoteRow copyWith({
    String? vocabId,
    Value<String?> meaningOverride = const Value.absent(),
    Value<String?> readingOverride = const Value.absent(),
  }) => VocabNoteRow(
    vocabId: vocabId ?? this.vocabId,
    meaningOverride: meaningOverride.present
        ? meaningOverride.value
        : this.meaningOverride,
    readingOverride: readingOverride.present
        ? readingOverride.value
        : this.readingOverride,
  );
  VocabNoteRow copyWithCompanion(VocabNotesCompanion data) {
    return VocabNoteRow(
      vocabId: data.vocabId.present ? data.vocabId.value : this.vocabId,
      meaningOverride: data.meaningOverride.present
          ? data.meaningOverride.value
          : this.meaningOverride,
      readingOverride: data.readingOverride.present
          ? data.readingOverride.value
          : this.readingOverride,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VocabNoteRow(')
          ..write('vocabId: $vocabId, ')
          ..write('meaningOverride: $meaningOverride, ')
          ..write('readingOverride: $readingOverride')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(vocabId, meaningOverride, readingOverride);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VocabNoteRow &&
          other.vocabId == this.vocabId &&
          other.meaningOverride == this.meaningOverride &&
          other.readingOverride == this.readingOverride);
}

class VocabNotesCompanion extends UpdateCompanion<VocabNoteRow> {
  final Value<String> vocabId;
  final Value<String?> meaningOverride;
  final Value<String?> readingOverride;
  final Value<int> rowid;
  const VocabNotesCompanion({
    this.vocabId = const Value.absent(),
    this.meaningOverride = const Value.absent(),
    this.readingOverride = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VocabNotesCompanion.insert({
    required String vocabId,
    this.meaningOverride = const Value.absent(),
    this.readingOverride = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : vocabId = Value(vocabId);
  static Insertable<VocabNoteRow> custom({
    Expression<String>? vocabId,
    Expression<String>? meaningOverride,
    Expression<String>? readingOverride,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (vocabId != null) 'vocab_id': vocabId,
      if (meaningOverride != null) 'meaning_override': meaningOverride,
      if (readingOverride != null) 'reading_override': readingOverride,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VocabNotesCompanion copyWith({
    Value<String>? vocabId,
    Value<String?>? meaningOverride,
    Value<String?>? readingOverride,
    Value<int>? rowid,
  }) {
    return VocabNotesCompanion(
      vocabId: vocabId ?? this.vocabId,
      meaningOverride: meaningOverride ?? this.meaningOverride,
      readingOverride: readingOverride ?? this.readingOverride,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (vocabId.present) {
      map['vocab_id'] = Variable<String>(vocabId.value);
    }
    if (meaningOverride.present) {
      map['meaning_override'] = Variable<String>(meaningOverride.value);
    }
    if (readingOverride.present) {
      map['reading_override'] = Variable<String>(readingOverride.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VocabNotesCompanion(')
          ..write('vocabId: $vocabId, ')
          ..write('meaningOverride: $meaningOverride, ')
          ..write('readingOverride: $readingOverride, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTableTable extends SettingsTable
    with TableInfo<$SettingsTableTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTableTable createAlias(String alias) {
    return $SettingsTableTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsTableCompanion toCompanion(bool nullToAbsent) {
    return SettingsTableCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsTableCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsTableCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsTableCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsTableCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsTableCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExamAttemptsTable extends ExamAttempts
    with TableInfo<$ExamAttemptsTable, ExamAttemptRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExamAttemptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _takenAtMeta = const VerificationMeta(
    'takenAt',
  );
  @override
  late final GeneratedColumn<DateTime> takenAt = GeneratedColumn<DateTime>(
    'taken_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _correctMeta = const VerificationMeta(
    'correct',
  );
  @override
  late final GeneratedColumn<int> correct = GeneratedColumn<int>(
    'correct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _passedMeta = const VerificationMeta('passed');
  @override
  late final GeneratedColumn<bool> passed = GeneratedColumn<bool>(
    'passed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("passed" IN (0, 1))',
    ),
  );
  static const VerificationMeta _lapsedCardsMeta = const VerificationMeta(
    'lapsedCards',
  );
  @override
  late final GeneratedColumn<String> lapsedCards = GeneratedColumn<String>(
    'lapsed_cards',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    level,
    takenAt,
    correct,
    total,
    passed,
    lapsedCards,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exam_attempts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExamAttemptRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    } else if (isInserting) {
      context.missing(_levelMeta);
    }
    if (data.containsKey('taken_at')) {
      context.handle(
        _takenAtMeta,
        takenAt.isAcceptableOrUnknown(data['taken_at']!, _takenAtMeta),
      );
    } else if (isInserting) {
      context.missing(_takenAtMeta);
    }
    if (data.containsKey('correct')) {
      context.handle(
        _correctMeta,
        correct.isAcceptableOrUnknown(data['correct']!, _correctMeta),
      );
    } else if (isInserting) {
      context.missing(_correctMeta);
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMeta);
    }
    if (data.containsKey('passed')) {
      context.handle(
        _passedMeta,
        passed.isAcceptableOrUnknown(data['passed']!, _passedMeta),
      );
    } else if (isInserting) {
      context.missing(_passedMeta);
    }
    if (data.containsKey('lapsed_cards')) {
      context.handle(
        _lapsedCardsMeta,
        lapsedCards.isAcceptableOrUnknown(
          data['lapsed_cards']!,
          _lapsedCardsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lapsedCardsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ExamAttemptRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExamAttemptRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}level'],
      )!,
      takenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}taken_at'],
      )!,
      correct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}correct'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total'],
      )!,
      passed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}passed'],
      )!,
      lapsedCards: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lapsed_cards'],
      )!,
    );
  }

  @override
  $ExamAttemptsTable createAlias(String alias) {
    return $ExamAttemptsTable(attachedDatabase, alias);
  }
}

class ExamAttemptRow extends DataClass implements Insertable<ExamAttemptRow> {
  final int id;
  final int level;
  final DateTime takenAt;
  final int correct;
  final int total;
  final bool passed;
  final String lapsedCards;
  const ExamAttemptRow({
    required this.id,
    required this.level,
    required this.takenAt,
    required this.correct,
    required this.total,
    required this.passed,
    required this.lapsedCards,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['level'] = Variable<int>(level);
    map['taken_at'] = Variable<DateTime>(takenAt);
    map['correct'] = Variable<int>(correct);
    map['total'] = Variable<int>(total);
    map['passed'] = Variable<bool>(passed);
    map['lapsed_cards'] = Variable<String>(lapsedCards);
    return map;
  }

  ExamAttemptsCompanion toCompanion(bool nullToAbsent) {
    return ExamAttemptsCompanion(
      id: Value(id),
      level: Value(level),
      takenAt: Value(takenAt),
      correct: Value(correct),
      total: Value(total),
      passed: Value(passed),
      lapsedCards: Value(lapsedCards),
    );
  }

  factory ExamAttemptRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExamAttemptRow(
      id: serializer.fromJson<int>(json['id']),
      level: serializer.fromJson<int>(json['level']),
      takenAt: serializer.fromJson<DateTime>(json['takenAt']),
      correct: serializer.fromJson<int>(json['correct']),
      total: serializer.fromJson<int>(json['total']),
      passed: serializer.fromJson<bool>(json['passed']),
      lapsedCards: serializer.fromJson<String>(json['lapsedCards']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'level': serializer.toJson<int>(level),
      'takenAt': serializer.toJson<DateTime>(takenAt),
      'correct': serializer.toJson<int>(correct),
      'total': serializer.toJson<int>(total),
      'passed': serializer.toJson<bool>(passed),
      'lapsedCards': serializer.toJson<String>(lapsedCards),
    };
  }

  ExamAttemptRow copyWith({
    int? id,
    int? level,
    DateTime? takenAt,
    int? correct,
    int? total,
    bool? passed,
    String? lapsedCards,
  }) => ExamAttemptRow(
    id: id ?? this.id,
    level: level ?? this.level,
    takenAt: takenAt ?? this.takenAt,
    correct: correct ?? this.correct,
    total: total ?? this.total,
    passed: passed ?? this.passed,
    lapsedCards: lapsedCards ?? this.lapsedCards,
  );
  ExamAttemptRow copyWithCompanion(ExamAttemptsCompanion data) {
    return ExamAttemptRow(
      id: data.id.present ? data.id.value : this.id,
      level: data.level.present ? data.level.value : this.level,
      takenAt: data.takenAt.present ? data.takenAt.value : this.takenAt,
      correct: data.correct.present ? data.correct.value : this.correct,
      total: data.total.present ? data.total.value : this.total,
      passed: data.passed.present ? data.passed.value : this.passed,
      lapsedCards: data.lapsedCards.present
          ? data.lapsedCards.value
          : this.lapsedCards,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExamAttemptRow(')
          ..write('id: $id, ')
          ..write('level: $level, ')
          ..write('takenAt: $takenAt, ')
          ..write('correct: $correct, ')
          ..write('total: $total, ')
          ..write('passed: $passed, ')
          ..write('lapsedCards: $lapsedCards')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, level, takenAt, correct, total, passed, lapsedCards);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExamAttemptRow &&
          other.id == this.id &&
          other.level == this.level &&
          other.takenAt == this.takenAt &&
          other.correct == this.correct &&
          other.total == this.total &&
          other.passed == this.passed &&
          other.lapsedCards == this.lapsedCards);
}

class ExamAttemptsCompanion extends UpdateCompanion<ExamAttemptRow> {
  final Value<int> id;
  final Value<int> level;
  final Value<DateTime> takenAt;
  final Value<int> correct;
  final Value<int> total;
  final Value<bool> passed;
  final Value<String> lapsedCards;
  const ExamAttemptsCompanion({
    this.id = const Value.absent(),
    this.level = const Value.absent(),
    this.takenAt = const Value.absent(),
    this.correct = const Value.absent(),
    this.total = const Value.absent(),
    this.passed = const Value.absent(),
    this.lapsedCards = const Value.absent(),
  });
  ExamAttemptsCompanion.insert({
    this.id = const Value.absent(),
    required int level,
    required DateTime takenAt,
    required int correct,
    required int total,
    required bool passed,
    required String lapsedCards,
  }) : level = Value(level),
       takenAt = Value(takenAt),
       correct = Value(correct),
       total = Value(total),
       passed = Value(passed),
       lapsedCards = Value(lapsedCards);
  static Insertable<ExamAttemptRow> custom({
    Expression<int>? id,
    Expression<int>? level,
    Expression<DateTime>? takenAt,
    Expression<int>? correct,
    Expression<int>? total,
    Expression<bool>? passed,
    Expression<String>? lapsedCards,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (level != null) 'level': level,
      if (takenAt != null) 'taken_at': takenAt,
      if (correct != null) 'correct': correct,
      if (total != null) 'total': total,
      if (passed != null) 'passed': passed,
      if (lapsedCards != null) 'lapsed_cards': lapsedCards,
    });
  }

  ExamAttemptsCompanion copyWith({
    Value<int>? id,
    Value<int>? level,
    Value<DateTime>? takenAt,
    Value<int>? correct,
    Value<int>? total,
    Value<bool>? passed,
    Value<String>? lapsedCards,
  }) {
    return ExamAttemptsCompanion(
      id: id ?? this.id,
      level: level ?? this.level,
      takenAt: takenAt ?? this.takenAt,
      correct: correct ?? this.correct,
      total: total ?? this.total,
      passed: passed ?? this.passed,
      lapsedCards: lapsedCards ?? this.lapsedCards,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (takenAt.present) {
      map['taken_at'] = Variable<DateTime>(takenAt.value);
    }
    if (correct.present) {
      map['correct'] = Variable<int>(correct.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (passed.present) {
      map['passed'] = Variable<bool>(passed.value);
    }
    if (lapsedCards.present) {
      map['lapsed_cards'] = Variable<String>(lapsedCards.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExamAttemptsCompanion(')
          ..write('id: $id, ')
          ..write('level: $level, ')
          ..write('takenAt: $takenAt, ')
          ..write('correct: $correct, ')
          ..write('total: $total, ')
          ..write('passed: $passed, ')
          ..write('lapsedCards: $lapsedCards')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CardStatesTable cardStates = $CardStatesTable(this);
  late final $ReviewLogsTable reviewLogs = $ReviewLogsTable(this);
  late final $KanjiNotesTable kanjiNotes = $KanjiNotesTable(this);
  late final $PriorityQueueTable priorityQueue = $PriorityQueueTable(this);
  late final $PendingIntrosTable pendingIntros = $PendingIntrosTable(this);
  late final $VocabNotesTable vocabNotes = $VocabNotesTable(this);
  late final $SettingsTableTable settingsTable = $SettingsTableTable(this);
  late final $ExamAttemptsTable examAttempts = $ExamAttemptsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cardStates,
    reviewLogs,
    kanjiNotes,
    priorityQueue,
    pendingIntros,
    vocabNotes,
    settingsTable,
    examAttempts,
  ];
}

typedef $$CardStatesTableCreateCompanionBuilder = CardStatesCompanion Function({
  required String cardId,
  required String fsrsJson,
  required int state,
  Value<double?> stability,
  required DateTime dueUtc,
  required DateTime introducedAt,
  Value<int> rowid,
});
typedef $$CardStatesTableUpdateCompanionBuilder = CardStatesCompanion Function({
  Value<String> cardId,
  Value<String> fsrsJson,
  Value<int> state,
  Value<double?> stability,
  Value<DateTime> dueUtc,
  Value<DateTime> introducedAt,
  Value<int> rowid,
});

class $$CardStatesTableFilterComposer
    extends Composer<_$AppDatabase, $CardStatesTable> {
  $$CardStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fsrsJson => $composableBuilder(
    column: $table.fsrsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueUtc => $composableBuilder(
    column: $table.dueUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get introducedAt => $composableBuilder(
    column: $table.introducedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CardStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $CardStatesTable> {
  $$CardStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fsrsJson => $composableBuilder(
    column: $table.fsrsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueUtc => $composableBuilder(
    column: $table.dueUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get introducedAt => $composableBuilder(
    column: $table.introducedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CardStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CardStatesTable> {
  $$CardStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<String> get fsrsJson =>
      $composableBuilder(column: $table.fsrsJson, builder: (column) => column);

  GeneratedColumn<int> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<double> get stability =>
      $composableBuilder(column: $table.stability, builder: (column) => column);

  GeneratedColumn<DateTime> get dueUtc =>
      $composableBuilder(column: $table.dueUtc, builder: (column) => column);

  GeneratedColumn<DateTime> get introducedAt => $composableBuilder(
    column: $table.introducedAt,
    builder: (column) => column,
  );
}

class $$CardStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CardStatesTable,
          CardStateRow,
          $$CardStatesTableFilterComposer,
          $$CardStatesTableOrderingComposer,
          $$CardStatesTableAnnotationComposer,
          $$CardStatesTableCreateCompanionBuilder,
          $$CardStatesTableUpdateCompanionBuilder,
          (
            CardStateRow,
            BaseReferences<_$AppDatabase, $CardStatesTable, CardStateRow>,
          ),
          CardStateRow,
          PrefetchHooks Function()
        > {
  $$CardStatesTableTableManager(_$AppDatabase db, $CardStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CardStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CardStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CardStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cardId = const Value.absent(),
                Value<String> fsrsJson = const Value.absent(),
                Value<int> state = const Value.absent(),
                Value<double?> stability = const Value.absent(),
                Value<DateTime> dueUtc = const Value.absent(),
                Value<DateTime> introducedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CardStatesCompanion(
                cardId: cardId,
                fsrsJson: fsrsJson,
                state: state,
                stability: stability,
                dueUtc: dueUtc,
                introducedAt: introducedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cardId,
                required String fsrsJson,
                required int state,
                Value<double?> stability = const Value.absent(),
                required DateTime dueUtc,
                required DateTime introducedAt,
                Value<int> rowid = const Value.absent(),
              }) => CardStatesCompanion.insert(
                cardId: cardId,
                fsrsJson: fsrsJson,
                state: state,
                stability: stability,
                dueUtc: dueUtc,
                introducedAt: introducedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CardStatesTable, CardStateRow>(table),
                  BaseReferences<_$AppDatabase, $CardStatesTable, CardStateRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CardStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CardStatesTable,
      CardStateRow,
      $$CardStatesTableFilterComposer,
      $$CardStatesTableOrderingComposer,
      $$CardStatesTableAnnotationComposer,
      $$CardStatesTableCreateCompanionBuilder,
      $$CardStatesTableUpdateCompanionBuilder,
      (
        CardStateRow,
        BaseReferences<_$AppDatabase, $CardStatesTable, CardStateRow>,
      ),
      CardStateRow,
      PrefetchHooks Function()
    >;
typedef $$ReviewLogsTableCreateCompanionBuilder = ReviewLogsCompanion Function({
  Value<int> id,
  required String cardId,
  required int rating,
  required DateTime reviewedAt,
  required int durationMs,
  required bool isFirst,
});
typedef $$ReviewLogsTableUpdateCompanionBuilder = ReviewLogsCompanion Function({
  Value<int> id,
  Value<String> cardId,
  Value<int> rating,
  Value<DateTime> reviewedAt,
  Value<int> durationMs,
  Value<bool> isFirst,
});

class $$ReviewLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFirst => $composableBuilder(
    column: $table.isFirst,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReviewLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFirst => $composableBuilder(
    column: $table.isFirst,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReviewLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFirst =>
      $composableBuilder(column: $table.isFirst, builder: (column) => column);
}

class $$ReviewLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReviewLogsTable,
          ReviewLogRow,
          $$ReviewLogsTableFilterComposer,
          $$ReviewLogsTableOrderingComposer,
          $$ReviewLogsTableAnnotationComposer,
          $$ReviewLogsTableCreateCompanionBuilder,
          $$ReviewLogsTableUpdateCompanionBuilder,
          (
            ReviewLogRow,
            BaseReferences<_$AppDatabase, $ReviewLogsTable, ReviewLogRow>,
          ),
          ReviewLogRow,
          PrefetchHooks Function()
        > {
  $$ReviewLogsTableTableManager(_$AppDatabase db, $ReviewLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> cardId = const Value.absent(),
                Value<int> rating = const Value.absent(),
                Value<DateTime> reviewedAt = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<bool> isFirst = const Value.absent(),
              }) => ReviewLogsCompanion(
                id: id,
                cardId: cardId,
                rating: rating,
                reviewedAt: reviewedAt,
                durationMs: durationMs,
                isFirst: isFirst,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String cardId,
                required int rating,
                required DateTime reviewedAt,
                required int durationMs,
                required bool isFirst,
              }) => ReviewLogsCompanion.insert(
                id: id,
                cardId: cardId,
                rating: rating,
                reviewedAt: reviewedAt,
                durationMs: durationMs,
                isFirst: isFirst,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReviewLogsTable, ReviewLogRow>(table),
                  BaseReferences<_$AppDatabase, $ReviewLogsTable, ReviewLogRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReviewLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReviewLogsTable,
      ReviewLogRow,
      $$ReviewLogsTableFilterComposer,
      $$ReviewLogsTableOrderingComposer,
      $$ReviewLogsTableAnnotationComposer,
      $$ReviewLogsTableCreateCompanionBuilder,
      $$ReviewLogsTableUpdateCompanionBuilder,
      (
        ReviewLogRow,
        BaseReferences<_$AppDatabase, $ReviewLogsTable, ReviewLogRow>,
      ),
      ReviewLogRow,
      PrefetchHooks Function()
    >;
typedef $$KanjiNotesTableCreateCompanionBuilder = KanjiNotesCompanion Function({
  required String literal,
  Value<String?> mnemonic,
  Value<String?> meaningOverride,
  Value<String?> readingOverride,
  Value<int> rowid,
});
typedef $$KanjiNotesTableUpdateCompanionBuilder = KanjiNotesCompanion Function({
  Value<String> literal,
  Value<String?> mnemonic,
  Value<String?> meaningOverride,
  Value<String?> readingOverride,
  Value<int> rowid,
});

class $$KanjiNotesTableFilterComposer
    extends Composer<_$AppDatabase, $KanjiNotesTable> {
  $$KanjiNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get literal => $composableBuilder(
    column: $table.literal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mnemonic => $composableBuilder(
    column: $table.mnemonic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meaningOverride => $composableBuilder(
    column: $table.meaningOverride,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readingOverride => $composableBuilder(
    column: $table.readingOverride,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KanjiNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $KanjiNotesTable> {
  $$KanjiNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get literal => $composableBuilder(
    column: $table.literal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mnemonic => $composableBuilder(
    column: $table.mnemonic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meaningOverride => $composableBuilder(
    column: $table.meaningOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readingOverride => $composableBuilder(
    column: $table.readingOverride,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KanjiNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $KanjiNotesTable> {
  $$KanjiNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get literal =>
      $composableBuilder(column: $table.literal, builder: (column) => column);

  GeneratedColumn<String> get mnemonic =>
      $composableBuilder(column: $table.mnemonic, builder: (column) => column);

  GeneratedColumn<String> get meaningOverride => $composableBuilder(
    column: $table.meaningOverride,
    builder: (column) => column,
  );

  GeneratedColumn<String> get readingOverride => $composableBuilder(
    column: $table.readingOverride,
    builder: (column) => column,
  );
}

class $$KanjiNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KanjiNotesTable,
          KanjiNoteRow,
          $$KanjiNotesTableFilterComposer,
          $$KanjiNotesTableOrderingComposer,
          $$KanjiNotesTableAnnotationComposer,
          $$KanjiNotesTableCreateCompanionBuilder,
          $$KanjiNotesTableUpdateCompanionBuilder,
          (
            KanjiNoteRow,
            BaseReferences<_$AppDatabase, $KanjiNotesTable, KanjiNoteRow>,
          ),
          KanjiNoteRow,
          PrefetchHooks Function()
        > {
  $$KanjiNotesTableTableManager(_$AppDatabase db, $KanjiNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KanjiNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KanjiNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KanjiNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> literal = const Value.absent(),
                Value<String?> mnemonic = const Value.absent(),
                Value<String?> meaningOverride = const Value.absent(),
                Value<String?> readingOverride = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KanjiNotesCompanion(
                literal: literal,
                mnemonic: mnemonic,
                meaningOverride: meaningOverride,
                readingOverride: readingOverride,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String literal,
                Value<String?> mnemonic = const Value.absent(),
                Value<String?> meaningOverride = const Value.absent(),
                Value<String?> readingOverride = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KanjiNotesCompanion.insert(
                literal: literal,
                mnemonic: mnemonic,
                meaningOverride: meaningOverride,
                readingOverride: readingOverride,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KanjiNotesTable, KanjiNoteRow>(table),
                  BaseReferences<_$AppDatabase, $KanjiNotesTable, KanjiNoteRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KanjiNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KanjiNotesTable,
      KanjiNoteRow,
      $$KanjiNotesTableFilterComposer,
      $$KanjiNotesTableOrderingComposer,
      $$KanjiNotesTableAnnotationComposer,
      $$KanjiNotesTableCreateCompanionBuilder,
      $$KanjiNotesTableUpdateCompanionBuilder,
      (
        KanjiNoteRow,
        BaseReferences<_$AppDatabase, $KanjiNotesTable, KanjiNoteRow>,
      ),
      KanjiNoteRow,
      PrefetchHooks Function()
    >;
typedef $$PriorityQueueTableCreateCompanionBuilder =
    PriorityQueueCompanion Function({
      required String literal,
      required DateTime addedAt,
      Value<int> rowid,
    });
typedef $$PriorityQueueTableUpdateCompanionBuilder =
    PriorityQueueCompanion Function({
      Value<String> literal,
      Value<DateTime> addedAt,
      Value<int> rowid,
    });

class $$PriorityQueueTableFilterComposer
    extends Composer<_$AppDatabase, $PriorityQueueTable> {
  $$PriorityQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get literal => $composableBuilder(
    column: $table.literal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PriorityQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $PriorityQueueTable> {
  $$PriorityQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get literal => $composableBuilder(
    column: $table.literal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PriorityQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $PriorityQueueTable> {
  $$PriorityQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get literal =>
      $composableBuilder(column: $table.literal, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$PriorityQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PriorityQueueTable,
          PriorityRow,
          $$PriorityQueueTableFilterComposer,
          $$PriorityQueueTableOrderingComposer,
          $$PriorityQueueTableAnnotationComposer,
          $$PriorityQueueTableCreateCompanionBuilder,
          $$PriorityQueueTableUpdateCompanionBuilder,
          (
            PriorityRow,
            BaseReferences<_$AppDatabase, $PriorityQueueTable, PriorityRow>,
          ),
          PriorityRow,
          PrefetchHooks Function()
        > {
  $$PriorityQueueTableTableManager(_$AppDatabase db, $PriorityQueueTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PriorityQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PriorityQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PriorityQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> literal = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PriorityQueueCompanion(
                literal: literal,
                addedAt: addedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String literal,
                required DateTime addedAt,
                Value<int> rowid = const Value.absent(),
              }) => PriorityQueueCompanion.insert(
                literal: literal,
                addedAt: addedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PriorityQueueTable, PriorityRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PriorityQueueTable,
                    PriorityRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PriorityQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PriorityQueueTable,
      PriorityRow,
      $$PriorityQueueTableFilterComposer,
      $$PriorityQueueTableOrderingComposer,
      $$PriorityQueueTableAnnotationComposer,
      $$PriorityQueueTableCreateCompanionBuilder,
      $$PriorityQueueTableUpdateCompanionBuilder,
      (
        PriorityRow,
        BaseReferences<_$AppDatabase, $PriorityQueueTable, PriorityRow>,
      ),
      PriorityRow,
      PrefetchHooks Function()
    >;
typedef $$PendingIntrosTableCreateCompanionBuilder =
    PendingIntrosCompanion Function({
      required String cardId,
      required DateTime seenAt,
      Value<int> rowid,
    });
typedef $$PendingIntrosTableUpdateCompanionBuilder =
    PendingIntrosCompanion Function({
      Value<String> cardId,
      Value<DateTime> seenAt,
      Value<int> rowid,
    });

class $$PendingIntrosTableFilterComposer
    extends Composer<_$AppDatabase, $PendingIntrosTable> {
  $$PendingIntrosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingIntrosTableOrderingComposer
    extends Composer<_$AppDatabase, $PendingIntrosTable> {
  $$PendingIntrosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cardId => $composableBuilder(
    column: $table.cardId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingIntrosTableAnnotationComposer
    extends Composer<_$AppDatabase, $PendingIntrosTable> {
  $$PendingIntrosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cardId =>
      $composableBuilder(column: $table.cardId, builder: (column) => column);

  GeneratedColumn<DateTime> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => column);
}

class $$PendingIntrosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PendingIntrosTable,
          PendingIntroRow,
          $$PendingIntrosTableFilterComposer,
          $$PendingIntrosTableOrderingComposer,
          $$PendingIntrosTableAnnotationComposer,
          $$PendingIntrosTableCreateCompanionBuilder,
          $$PendingIntrosTableUpdateCompanionBuilder,
          (
            PendingIntroRow,
            BaseReferences<_$AppDatabase, $PendingIntrosTable, PendingIntroRow>,
          ),
          PendingIntroRow,
          PrefetchHooks Function()
        > {
  $$PendingIntrosTableTableManager(_$AppDatabase db, $PendingIntrosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingIntrosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingIntrosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingIntrosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cardId = const Value.absent(),
                Value<DateTime> seenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PendingIntrosCompanion(
                cardId: cardId,
                seenAt: seenAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cardId,
                required DateTime seenAt,
                Value<int> rowid = const Value.absent(),
              }) => PendingIntrosCompanion.insert(
                cardId: cardId,
                seenAt: seenAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PendingIntrosTable, PendingIntroRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PendingIntrosTable,
                    PendingIntroRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingIntrosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PendingIntrosTable,
      PendingIntroRow,
      $$PendingIntrosTableFilterComposer,
      $$PendingIntrosTableOrderingComposer,
      $$PendingIntrosTableAnnotationComposer,
      $$PendingIntrosTableCreateCompanionBuilder,
      $$PendingIntrosTableUpdateCompanionBuilder,
      (
        PendingIntroRow,
        BaseReferences<_$AppDatabase, $PendingIntrosTable, PendingIntroRow>,
      ),
      PendingIntroRow,
      PrefetchHooks Function()
    >;
typedef $$VocabNotesTableCreateCompanionBuilder = VocabNotesCompanion Function({
  required String vocabId,
  Value<String?> meaningOverride,
  Value<String?> readingOverride,
  Value<int> rowid,
});
typedef $$VocabNotesTableUpdateCompanionBuilder = VocabNotesCompanion Function({
  Value<String> vocabId,
  Value<String?> meaningOverride,
  Value<String?> readingOverride,
  Value<int> rowid,
});

class $$VocabNotesTableFilterComposer
    extends Composer<_$AppDatabase, $VocabNotesTable> {
  $$VocabNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get vocabId => $composableBuilder(
    column: $table.vocabId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meaningOverride => $composableBuilder(
    column: $table.meaningOverride,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readingOverride => $composableBuilder(
    column: $table.readingOverride,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VocabNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $VocabNotesTable> {
  $$VocabNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get vocabId => $composableBuilder(
    column: $table.vocabId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meaningOverride => $composableBuilder(
    column: $table.meaningOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readingOverride => $composableBuilder(
    column: $table.readingOverride,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VocabNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $VocabNotesTable> {
  $$VocabNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get vocabId =>
      $composableBuilder(column: $table.vocabId, builder: (column) => column);

  GeneratedColumn<String> get meaningOverride => $composableBuilder(
    column: $table.meaningOverride,
    builder: (column) => column,
  );

  GeneratedColumn<String> get readingOverride => $composableBuilder(
    column: $table.readingOverride,
    builder: (column) => column,
  );
}

class $$VocabNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VocabNotesTable,
          VocabNoteRow,
          $$VocabNotesTableFilterComposer,
          $$VocabNotesTableOrderingComposer,
          $$VocabNotesTableAnnotationComposer,
          $$VocabNotesTableCreateCompanionBuilder,
          $$VocabNotesTableUpdateCompanionBuilder,
          (
            VocabNoteRow,
            BaseReferences<_$AppDatabase, $VocabNotesTable, VocabNoteRow>,
          ),
          VocabNoteRow,
          PrefetchHooks Function()
        > {
  $$VocabNotesTableTableManager(_$AppDatabase db, $VocabNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VocabNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VocabNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VocabNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> vocabId = const Value.absent(),
                Value<String?> meaningOverride = const Value.absent(),
                Value<String?> readingOverride = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VocabNotesCompanion(
                vocabId: vocabId,
                meaningOverride: meaningOverride,
                readingOverride: readingOverride,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String vocabId,
                Value<String?> meaningOverride = const Value.absent(),
                Value<String?> readingOverride = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VocabNotesCompanion.insert(
                vocabId: vocabId,
                meaningOverride: meaningOverride,
                readingOverride: readingOverride,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VocabNotesTable, VocabNoteRow>(table),
                  BaseReferences<_$AppDatabase, $VocabNotesTable, VocabNoteRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VocabNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VocabNotesTable,
      VocabNoteRow,
      $$VocabNotesTableFilterComposer,
      $$VocabNotesTableOrderingComposer,
      $$VocabNotesTableAnnotationComposer,
      $$VocabNotesTableCreateCompanionBuilder,
      $$VocabNotesTableUpdateCompanionBuilder,
      (
        VocabNoteRow,
        BaseReferences<_$AppDatabase, $VocabNotesTable, VocabNoteRow>,
      ),
      VocabNoteRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableTableCreateCompanionBuilder =
    SettingsTableCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingsTableTableUpdateCompanionBuilder =
    SettingsTableCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTableTable> {
  $$SettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTableTable,
          SettingRow,
          $$SettingsTableTableFilterComposer,
          $$SettingsTableTableOrderingComposer,
          $$SettingsTableTableAnnotationComposer,
          $$SettingsTableTableCreateCompanionBuilder,
          $$SettingsTableTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTableTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableTableManager(_$AppDatabase db, $SettingsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsTableCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsTableCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTableTable, SettingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SettingsTableTable,
                    SettingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTableTable,
      SettingRow,
      $$SettingsTableTableFilterComposer,
      $$SettingsTableTableOrderingComposer,
      $$SettingsTableTableAnnotationComposer,
      $$SettingsTableTableCreateCompanionBuilder,
      $$SettingsTableTableUpdateCompanionBuilder,
      (
        SettingRow,
        BaseReferences<_$AppDatabase, $SettingsTableTable, SettingRow>,
      ),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$ExamAttemptsTableCreateCompanionBuilder =
    ExamAttemptsCompanion Function({
      Value<int> id,
      required int level,
      required DateTime takenAt,
      required int correct,
      required int total,
      required bool passed,
      required String lapsedCards,
    });
typedef $$ExamAttemptsTableUpdateCompanionBuilder =
    ExamAttemptsCompanion Function({
      Value<int> id,
      Value<int> level,
      Value<DateTime> takenAt,
      Value<int> correct,
      Value<int> total,
      Value<bool> passed,
      Value<String> lapsedCards,
    });

class $$ExamAttemptsTableFilterComposer
    extends Composer<_$AppDatabase, $ExamAttemptsTable> {
  $$ExamAttemptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get correct => $composableBuilder(
    column: $table.correct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get passed => $composableBuilder(
    column: $table.passed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lapsedCards => $composableBuilder(
    column: $table.lapsedCards,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ExamAttemptsTableOrderingComposer
    extends Composer<_$AppDatabase, $ExamAttemptsTable> {
  $$ExamAttemptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get takenAt => $composableBuilder(
    column: $table.takenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get correct => $composableBuilder(
    column: $table.correct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get passed => $composableBuilder(
    column: $table.passed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lapsedCards => $composableBuilder(
    column: $table.lapsedCards,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExamAttemptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExamAttemptsTable> {
  $$ExamAttemptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<DateTime> get takenAt =>
      $composableBuilder(column: $table.takenAt, builder: (column) => column);

  GeneratedColumn<int> get correct =>
      $composableBuilder(column: $table.correct, builder: (column) => column);

  GeneratedColumn<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<bool> get passed =>
      $composableBuilder(column: $table.passed, builder: (column) => column);

  GeneratedColumn<String> get lapsedCards => $composableBuilder(
    column: $table.lapsedCards,
    builder: (column) => column,
  );
}

class $$ExamAttemptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExamAttemptsTable,
          ExamAttemptRow,
          $$ExamAttemptsTableFilterComposer,
          $$ExamAttemptsTableOrderingComposer,
          $$ExamAttemptsTableAnnotationComposer,
          $$ExamAttemptsTableCreateCompanionBuilder,
          $$ExamAttemptsTableUpdateCompanionBuilder,
          (
            ExamAttemptRow,
            BaseReferences<_$AppDatabase, $ExamAttemptsTable, ExamAttemptRow>,
          ),
          ExamAttemptRow,
          PrefetchHooks Function()
        > {
  $$ExamAttemptsTableTableManager(_$AppDatabase db, $ExamAttemptsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExamAttemptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExamAttemptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExamAttemptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> level = const Value.absent(),
                Value<DateTime> takenAt = const Value.absent(),
                Value<int> correct = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<bool> passed = const Value.absent(),
                Value<String> lapsedCards = const Value.absent(),
              }) => ExamAttemptsCompanion(
                id: id,
                level: level,
                takenAt: takenAt,
                correct: correct,
                total: total,
                passed: passed,
                lapsedCards: lapsedCards,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int level,
                required DateTime takenAt,
                required int correct,
                required int total,
                required bool passed,
                required String lapsedCards,
              }) => ExamAttemptsCompanion.insert(
                id: id,
                level: level,
                takenAt: takenAt,
                correct: correct,
                total: total,
                passed: passed,
                lapsedCards: lapsedCards,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExamAttemptsTable, ExamAttemptRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ExamAttemptsTable,
                    ExamAttemptRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ExamAttemptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExamAttemptsTable,
      ExamAttemptRow,
      $$ExamAttemptsTableFilterComposer,
      $$ExamAttemptsTableOrderingComposer,
      $$ExamAttemptsTableAnnotationComposer,
      $$ExamAttemptsTableCreateCompanionBuilder,
      $$ExamAttemptsTableUpdateCompanionBuilder,
      (
        ExamAttemptRow,
        BaseReferences<_$AppDatabase, $ExamAttemptsTable, ExamAttemptRow>,
      ),
      ExamAttemptRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CardStatesTableTableManager get cardStates =>
      $$CardStatesTableTableManager(_db, _db.cardStates);
  $$ReviewLogsTableTableManager get reviewLogs =>
      $$ReviewLogsTableTableManager(_db, _db.reviewLogs);
  $$KanjiNotesTableTableManager get kanjiNotes =>
      $$KanjiNotesTableTableManager(_db, _db.kanjiNotes);
  $$PriorityQueueTableTableManager get priorityQueue =>
      $$PriorityQueueTableTableManager(_db, _db.priorityQueue);
  $$PendingIntrosTableTableManager get pendingIntros =>
      $$PendingIntrosTableTableManager(_db, _db.pendingIntros);
  $$VocabNotesTableTableManager get vocabNotes =>
      $$VocabNotesTableTableManager(_db, _db.vocabNotes);
  $$SettingsTableTableTableManager get settingsTable =>
      $$SettingsTableTableTableManager(_db, _db.settingsTable);
  $$ExamAttemptsTableTableManager get examAttempts =>
      $$ExamAttemptsTableTableManager(_db, _db.examAttempts);
}
