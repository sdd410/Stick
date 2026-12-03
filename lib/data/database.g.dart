// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $HabitsTable extends Habits with TableInfo<$HabitsTable, Habit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HabitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tinyMeta = const VerificationMeta('tiny');
  @override
  late final GeneratedColumn<String> tiny = GeneratedColumn<String>(
    'tiny',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _whyMeta = const VerificationMeta('why');
  @override
  late final GeneratedColumn<String> why = GeneratedColumn<String>(
    'why',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reminderMinutesMeta = const VerificationMeta(
    'reminderMinutes',
  );
  @override
  late final GeneratedColumn<int> reminderMinutes = GeneratedColumn<int>(
    'reminder_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emojiMeta = const VerificationMeta('emoji');
  @override
  late final GeneratedColumn<String> emoji = GeneratedColumn<String>(
    'emoji',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(defaultEmoji),
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<QuitDayAnswer?, String>
  quizQuitDay = GeneratedColumn<String>(
    'quiz_quit_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<QuitDayAnswer?>($HabitsTable.$converterquizQuitDayn);
  @override
  late final GeneratedColumnWithTypeConverter<QuitReason?, String> quizReason =
      GeneratedColumn<String>(
        'quiz_reason',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<QuitReason?>($HabitsTable.$converterquizReasonn);
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastWeeklyReplayDayNumberMeta =
      const VerificationMeta('lastWeeklyReplayDayNumber');
  @override
  late final GeneratedColumn<int> lastWeeklyReplayDayNumber =
      GeneratedColumn<int>(
        'last_weekly_replay_day_number',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _dayFourteenShownMeta = const VerificationMeta(
    'dayFourteenShown',
  );
  @override
  late final GeneratedColumn<bool> dayFourteenShown = GeneratedColumn<bool>(
    'day_fourteen_shown',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("day_fourteen_shown" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    tiny,
    why,
    reminderMinutes,
    createdAt,
    emoji,
    templateId,
    quizQuitDay,
    quizReason,
    archived,
    position,
    lastWeeklyReplayDayNumber,
    dayFourteenShown,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'habits';
  @override
  VerificationContext validateIntegrity(
    Insertable<Habit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('tiny')) {
      context.handle(
        _tinyMeta,
        tiny.isAcceptableOrUnknown(data['tiny']!, _tinyMeta),
      );
    }
    if (data.containsKey('why')) {
      context.handle(
        _whyMeta,
        why.isAcceptableOrUnknown(data['why']!, _whyMeta),
      );
    } else if (isInserting) {
      context.missing(_whyMeta);
    }
    if (data.containsKey('reminder_minutes')) {
      context.handle(
        _reminderMinutesMeta,
        reminderMinutes.isAcceptableOrUnknown(
          data['reminder_minutes']!,
          _reminderMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reminderMinutesMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('emoji')) {
      context.handle(
        _emojiMeta,
        emoji.isAcceptableOrUnknown(data['emoji']!, _emojiMeta),
      );
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('last_weekly_replay_day_number')) {
      context.handle(
        _lastWeeklyReplayDayNumberMeta,
        lastWeeklyReplayDayNumber.isAcceptableOrUnknown(
          data['last_weekly_replay_day_number']!,
          _lastWeeklyReplayDayNumberMeta,
        ),
      );
    }
    if (data.containsKey('day_fourteen_shown')) {
      context.handle(
        _dayFourteenShownMeta,
        dayFourteenShown.isAcceptableOrUnknown(
          data['day_fourteen_shown']!,
          _dayFourteenShownMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Habit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Habit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      tiny: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tiny'],
      ),
      why: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}why'],
      )!,
      reminderMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_minutes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      emoji: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}emoji'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      ),
      quizQuitDay: $HabitsTable.$converterquizQuitDayn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}quiz_quit_day'],
        ),
      ),
      quizReason: $HabitsTable.$converterquizReasonn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}quiz_reason'],
        ),
      ),
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      lastWeeklyReplayDayNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_weekly_replay_day_number'],
      ),
      dayFourteenShown: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}day_fourteen_shown'],
      )!,
    );
  }

  @override
  $HabitsTable createAlias(String alias) {
    return $HabitsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<QuitDayAnswer, String, String>
  $converterquizQuitDay = const EnumNameConverter<QuitDayAnswer>(
    QuitDayAnswer.values,
  );
  static JsonTypeConverter2<QuitDayAnswer?, String?, String?>
  $converterquizQuitDayn = JsonTypeConverter2.asNullable($converterquizQuitDay);
  static JsonTypeConverter2<QuitReason, String, String> $converterquizReason =
      const EnumNameConverter<QuitReason>(QuitReason.values);
  static JsonTypeConverter2<QuitReason?, String?, String?>
  $converterquizReasonn = JsonTypeConverter2.asNullable($converterquizReason);
}

class Habit extends DataClass implements Insertable<Habit> {
  final int id;
  final String name;
  final String? tiny;
  final String why;
  final int reminderMinutes;
  final DateTime createdAt;
  final String emoji;
  final String? templateId;
  final QuitDayAnswer? quizQuitDay;
  final QuitReason? quizReason;
  final bool archived;
  final int position;
  final int? lastWeeklyReplayDayNumber;
  final bool dayFourteenShown;
  const Habit({
    required this.id,
    required this.name,
    this.tiny,
    required this.why,
    required this.reminderMinutes,
    required this.createdAt,
    required this.emoji,
    this.templateId,
    this.quizQuitDay,
    this.quizReason,
    required this.archived,
    required this.position,
    this.lastWeeklyReplayDayNumber,
    required this.dayFourteenShown,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || tiny != null) {
      map['tiny'] = Variable<String>(tiny);
    }
    map['why'] = Variable<String>(why);
    map['reminder_minutes'] = Variable<int>(reminderMinutes);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['emoji'] = Variable<String>(emoji);
    if (!nullToAbsent || templateId != null) {
      map['template_id'] = Variable<String>(templateId);
    }
    if (!nullToAbsent || quizQuitDay != null) {
      map['quiz_quit_day'] = Variable<String>(
        $HabitsTable.$converterquizQuitDayn.toSql(quizQuitDay),
      );
    }
    if (!nullToAbsent || quizReason != null) {
      map['quiz_reason'] = Variable<String>(
        $HabitsTable.$converterquizReasonn.toSql(quizReason),
      );
    }
    map['archived'] = Variable<bool>(archived);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || lastWeeklyReplayDayNumber != null) {
      map['last_weekly_replay_day_number'] = Variable<int>(
        lastWeeklyReplayDayNumber,
      );
    }
    map['day_fourteen_shown'] = Variable<bool>(dayFourteenShown);
    return map;
  }

  HabitsCompanion toCompanion(bool nullToAbsent) {
    return HabitsCompanion(
      id: Value(id),
      name: Value(name),
      tiny: tiny == null && nullToAbsent ? const Value.absent() : Value(tiny),
      why: Value(why),
      reminderMinutes: Value(reminderMinutes),
      createdAt: Value(createdAt),
      emoji: Value(emoji),
      templateId: templateId == null && nullToAbsent
          ? const Value.absent()
          : Value(templateId),
      quizQuitDay: quizQuitDay == null && nullToAbsent
          ? const Value.absent()
          : Value(quizQuitDay),
      quizReason: quizReason == null && nullToAbsent
          ? const Value.absent()
          : Value(quizReason),
      archived: Value(archived),
      position: Value(position),
      lastWeeklyReplayDayNumber:
          lastWeeklyReplayDayNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(lastWeeklyReplayDayNumber),
      dayFourteenShown: Value(dayFourteenShown),
    );
  }

  factory Habit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Habit(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      tiny: serializer.fromJson<String?>(json['tiny']),
      why: serializer.fromJson<String>(json['why']),
      reminderMinutes: serializer.fromJson<int>(json['reminderMinutes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      emoji: serializer.fromJson<String>(json['emoji']),
      templateId: serializer.fromJson<String?>(json['templateId']),
      quizQuitDay: $HabitsTable.$converterquizQuitDayn.fromJson(
        serializer.fromJson<String?>(json['quizQuitDay']),
      ),
      quizReason: $HabitsTable.$converterquizReasonn.fromJson(
        serializer.fromJson<String?>(json['quizReason']),
      ),
      archived: serializer.fromJson<bool>(json['archived']),
      position: serializer.fromJson<int>(json['position']),
      lastWeeklyReplayDayNumber: serializer.fromJson<int?>(
        json['lastWeeklyReplayDayNumber'],
      ),
      dayFourteenShown: serializer.fromJson<bool>(json['dayFourteenShown']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'tiny': serializer.toJson<String?>(tiny),
      'why': serializer.toJson<String>(why),
      'reminderMinutes': serializer.toJson<int>(reminderMinutes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'emoji': serializer.toJson<String>(emoji),
      'templateId': serializer.toJson<String?>(templateId),
      'quizQuitDay': serializer.toJson<String?>(
        $HabitsTable.$converterquizQuitDayn.toJson(quizQuitDay),
      ),
      'quizReason': serializer.toJson<String?>(
        $HabitsTable.$converterquizReasonn.toJson(quizReason),
      ),
      'archived': serializer.toJson<bool>(archived),
      'position': serializer.toJson<int>(position),
      'lastWeeklyReplayDayNumber': serializer.toJson<int?>(
        lastWeeklyReplayDayNumber,
      ),
      'dayFourteenShown': serializer.toJson<bool>(dayFourteenShown),
    };
  }

  Habit copyWith({
    int? id,
    String? name,
    Value<String?> tiny = const Value.absent(),
    String? why,
    int? reminderMinutes,
    DateTime? createdAt,
    String? emoji,
    Value<String?> templateId = const Value.absent(),
    Value<QuitDayAnswer?> quizQuitDay = const Value.absent(),
    Value<QuitReason?> quizReason = const Value.absent(),
    bool? archived,
    int? position,
    Value<int?> lastWeeklyReplayDayNumber = const Value.absent(),
    bool? dayFourteenShown,
  }) => Habit(
    id: id ?? this.id,
    name: name ?? this.name,
    tiny: tiny.present ? tiny.value : this.tiny,
    why: why ?? this.why,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    createdAt: createdAt ?? this.createdAt,
    emoji: emoji ?? this.emoji,
    templateId: templateId.present ? templateId.value : this.templateId,
    quizQuitDay: quizQuitDay.present ? quizQuitDay.value : this.quizQuitDay,
    quizReason: quizReason.present ? quizReason.value : this.quizReason,
    archived: archived ?? this.archived,
    position: position ?? this.position,
    lastWeeklyReplayDayNumber: lastWeeklyReplayDayNumber.present
        ? lastWeeklyReplayDayNumber.value
        : this.lastWeeklyReplayDayNumber,
    dayFourteenShown: dayFourteenShown ?? this.dayFourteenShown,
  );
  Habit copyWithCompanion(HabitsCompanion data) {
    return Habit(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      tiny: data.tiny.present ? data.tiny.value : this.tiny,
      why: data.why.present ? data.why.value : this.why,
      reminderMinutes: data.reminderMinutes.present
          ? data.reminderMinutes.value
          : this.reminderMinutes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      emoji: data.emoji.present ? data.emoji.value : this.emoji,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      quizQuitDay: data.quizQuitDay.present
          ? data.quizQuitDay.value
          : this.quizQuitDay,
      quizReason: data.quizReason.present
          ? data.quizReason.value
          : this.quizReason,
      archived: data.archived.present ? data.archived.value : this.archived,
      position: data.position.present ? data.position.value : this.position,
      lastWeeklyReplayDayNumber: data.lastWeeklyReplayDayNumber.present
          ? data.lastWeeklyReplayDayNumber.value
          : this.lastWeeklyReplayDayNumber,
      dayFourteenShown: data.dayFourteenShown.present
          ? data.dayFourteenShown.value
          : this.dayFourteenShown,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Habit(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('tiny: $tiny, ')
          ..write('why: $why, ')
          ..write('reminderMinutes: $reminderMinutes, ')
          ..write('createdAt: $createdAt, ')
          ..write('emoji: $emoji, ')
          ..write('templateId: $templateId, ')
          ..write('quizQuitDay: $quizQuitDay, ')
          ..write('quizReason: $quizReason, ')
          ..write('archived: $archived, ')
          ..write('position: $position, ')
          ..write('lastWeeklyReplayDayNumber: $lastWeeklyReplayDayNumber, ')
          ..write('dayFourteenShown: $dayFourteenShown')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    tiny,
    why,
    reminderMinutes,
    createdAt,
    emoji,
    templateId,
    quizQuitDay,
    quizReason,
    archived,
    position,
    lastWeeklyReplayDayNumber,
    dayFourteenShown,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Habit &&
          other.id == this.id &&
          other.name == this.name &&
          other.tiny == this.tiny &&
          other.why == this.why &&
          other.reminderMinutes == this.reminderMinutes &&
          other.createdAt == this.createdAt &&
          other.emoji == this.emoji &&
          other.templateId == this.templateId &&
          other.quizQuitDay == this.quizQuitDay &&
          other.quizReason == this.quizReason &&
          other.archived == this.archived &&
          other.position == this.position &&
          other.lastWeeklyReplayDayNumber == this.lastWeeklyReplayDayNumber &&
          other.dayFourteenShown == this.dayFourteenShown);
}

class HabitsCompanion extends UpdateCompanion<Habit> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> tiny;
  final Value<String> why;
  final Value<int> reminderMinutes;
  final Value<DateTime> createdAt;
  final Value<String> emoji;
  final Value<String?> templateId;
  final Value<QuitDayAnswer?> quizQuitDay;
  final Value<QuitReason?> quizReason;
  final Value<bool> archived;
  final Value<int> position;
  final Value<int?> lastWeeklyReplayDayNumber;
  final Value<bool> dayFourteenShown;
  const HabitsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.tiny = const Value.absent(),
    this.why = const Value.absent(),
    this.reminderMinutes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.emoji = const Value.absent(),
    this.templateId = const Value.absent(),
    this.quizQuitDay = const Value.absent(),
    this.quizReason = const Value.absent(),
    this.archived = const Value.absent(),
    this.position = const Value.absent(),
    this.lastWeeklyReplayDayNumber = const Value.absent(),
    this.dayFourteenShown = const Value.absent(),
  });
  HabitsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.tiny = const Value.absent(),
    required String why,
    required int reminderMinutes,
    required DateTime createdAt,
    this.emoji = const Value.absent(),
    this.templateId = const Value.absent(),
    this.quizQuitDay = const Value.absent(),
    this.quizReason = const Value.absent(),
    this.archived = const Value.absent(),
    this.position = const Value.absent(),
    this.lastWeeklyReplayDayNumber = const Value.absent(),
    this.dayFourteenShown = const Value.absent(),
  }) : name = Value(name),
       why = Value(why),
       reminderMinutes = Value(reminderMinutes),
       createdAt = Value(createdAt);
  static Insertable<Habit> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? tiny,
    Expression<String>? why,
    Expression<int>? reminderMinutes,
    Expression<DateTime>? createdAt,
    Expression<String>? emoji,
    Expression<String>? templateId,
    Expression<String>? quizQuitDay,
    Expression<String>? quizReason,
    Expression<bool>? archived,
    Expression<int>? position,
    Expression<int>? lastWeeklyReplayDayNumber,
    Expression<bool>? dayFourteenShown,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (tiny != null) 'tiny': tiny,
      if (why != null) 'why': why,
      if (reminderMinutes != null) 'reminder_minutes': reminderMinutes,
      if (createdAt != null) 'created_at': createdAt,
      if (emoji != null) 'emoji': emoji,
      if (templateId != null) 'template_id': templateId,
      if (quizQuitDay != null) 'quiz_quit_day': quizQuitDay,
      if (quizReason != null) 'quiz_reason': quizReason,
      if (archived != null) 'archived': archived,
      if (position != null) 'position': position,
      if (lastWeeklyReplayDayNumber != null)
        'last_weekly_replay_day_number': lastWeeklyReplayDayNumber,
      if (dayFourteenShown != null) 'day_fourteen_shown': dayFourteenShown,
    });
  }

  HabitsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? tiny,
    Value<String>? why,
    Value<int>? reminderMinutes,
    Value<DateTime>? createdAt,
    Value<String>? emoji,
    Value<String?>? templateId,
    Value<QuitDayAnswer?>? quizQuitDay,
    Value<QuitReason?>? quizReason,
    Value<bool>? archived,
    Value<int>? position,
    Value<int?>? lastWeeklyReplayDayNumber,
    Value<bool>? dayFourteenShown,
  }) {
    return HabitsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      tiny: tiny ?? this.tiny,
      why: why ?? this.why,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      createdAt: createdAt ?? this.createdAt,
      emoji: emoji ?? this.emoji,
      templateId: templateId ?? this.templateId,
      quizQuitDay: quizQuitDay ?? this.quizQuitDay,
      quizReason: quizReason ?? this.quizReason,
      archived: archived ?? this.archived,
      position: position ?? this.position,
      lastWeeklyReplayDayNumber:
          lastWeeklyReplayDayNumber ?? this.lastWeeklyReplayDayNumber,
      dayFourteenShown: dayFourteenShown ?? this.dayFourteenShown,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (tiny.present) {
      map['tiny'] = Variable<String>(tiny.value);
    }
    if (why.present) {
      map['why'] = Variable<String>(why.value);
    }
    if (reminderMinutes.present) {
      map['reminder_minutes'] = Variable<int>(reminderMinutes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (emoji.present) {
      map['emoji'] = Variable<String>(emoji.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (quizQuitDay.present) {
      map['quiz_quit_day'] = Variable<String>(
        $HabitsTable.$converterquizQuitDayn.toSql(quizQuitDay.value),
      );
    }
    if (quizReason.present) {
      map['quiz_reason'] = Variable<String>(
        $HabitsTable.$converterquizReasonn.toSql(quizReason.value),
      );
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (lastWeeklyReplayDayNumber.present) {
      map['last_weekly_replay_day_number'] = Variable<int>(
        lastWeeklyReplayDayNumber.value,
      );
    }
    if (dayFourteenShown.present) {
      map['day_fourteen_shown'] = Variable<bool>(dayFourteenShown.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HabitsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('tiny: $tiny, ')
          ..write('why: $why, ')
          ..write('reminderMinutes: $reminderMinutes, ')
          ..write('createdAt: $createdAt, ')
          ..write('emoji: $emoji, ')
          ..write('templateId: $templateId, ')
          ..write('quizQuitDay: $quizQuitDay, ')
          ..write('quizReason: $quizReason, ')
          ..write('archived: $archived, ')
          ..write('position: $position, ')
          ..write('lastWeeklyReplayDayNumber: $lastWeeklyReplayDayNumber, ')
          ..write('dayFourteenShown: $dayFourteenShown')
          ..write(')'))
        .toString();
  }
}

class $AttemptsTable extends Attempts with TableInfo<$AttemptsTable, Attempt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttemptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _habitIdMeta = const VerificationMeta(
    'habitId',
  );
  @override
  late final GeneratedColumn<int> habitId = GeneratedColumn<int>(
    'habit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startDayMeta = const VerificationMeta(
    'startDay',
  );
  @override
  late final GeneratedColumn<String> startDay = GeneratedColumn<String>(
    'start_day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quitTargetMeta = const VerificationMeta(
    'quitTarget',
  );
  @override
  late final GeneratedColumn<int> quitTarget = GeneratedColumn<int>(
    'quit_target',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstMissDayMeta = const VerificationMeta(
    'firstMissDay',
  );
  @override
  late final GeneratedColumn<int> firstMissDay = GeneratedColumn<int>(
    'first_miss_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resumedDayMeta = const VerificationMeta(
    'resumedDay',
  );
  @override
  late final GeneratedColumn<String> resumedDay = GeneratedColumn<String>(
    'resumed_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finalDayMeta = const VerificationMeta(
    'finalDay',
  );
  @override
  late final GeneratedColumn<int> finalDay = GeneratedColumn<int>(
    'final_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endedDayMeta = const VerificationMeta(
    'endedDay',
  );
  @override
  late final GeneratedColumn<String> endedDay = GeneratedColumn<String>(
    'ended_day',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wallCelebratedMeta = const VerificationMeta(
    'wallCelebrated',
  );
  @override
  late final GeneratedColumn<bool> wallCelebrated = GeneratedColumn<bool>(
    'wall_celebrated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("wall_celebrated" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    habitId,
    number,
    startDay,
    quitTarget,
    firstMissDay,
    resumedDay,
    finalDay,
    endedDay,
    wallCelebrated,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attempts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Attempt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('habit_id')) {
      context.handle(
        _habitIdMeta,
        habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('start_day')) {
      context.handle(
        _startDayMeta,
        startDay.isAcceptableOrUnknown(data['start_day']!, _startDayMeta),
      );
    } else if (isInserting) {
      context.missing(_startDayMeta);
    }
    if (data.containsKey('quit_target')) {
      context.handle(
        _quitTargetMeta,
        quitTarget.isAcceptableOrUnknown(data['quit_target']!, _quitTargetMeta),
      );
    } else if (isInserting) {
      context.missing(_quitTargetMeta);
    }
    if (data.containsKey('first_miss_day')) {
      context.handle(
        _firstMissDayMeta,
        firstMissDay.isAcceptableOrUnknown(
          data['first_miss_day']!,
          _firstMissDayMeta,
        ),
      );
    }
    if (data.containsKey('resumed_day')) {
      context.handle(
        _resumedDayMeta,
        resumedDay.isAcceptableOrUnknown(data['resumed_day']!, _resumedDayMeta),
      );
    }
    if (data.containsKey('final_day')) {
      context.handle(
        _finalDayMeta,
        finalDay.isAcceptableOrUnknown(data['final_day']!, _finalDayMeta),
      );
    }
    if (data.containsKey('ended_day')) {
      context.handle(
        _endedDayMeta,
        endedDay.isAcceptableOrUnknown(data['ended_day']!, _endedDayMeta),
      );
    }
    if (data.containsKey('wall_celebrated')) {
      context.handle(
        _wallCelebratedMeta,
        wallCelebrated.isAcceptableOrUnknown(
          data['wall_celebrated']!,
          _wallCelebratedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {habitId, number};
  @override
  Attempt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Attempt(
      habitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}habit_id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      startDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_day'],
      )!,
      quitTarget: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quit_target'],
      )!,
      firstMissDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_miss_day'],
      ),
      resumedDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}resumed_day'],
      ),
      finalDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}final_day'],
      ),
      endedDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ended_day'],
      ),
      wallCelebrated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}wall_celebrated'],
      )!,
    );
  }

  @override
  $AttemptsTable createAlias(String alias) {
    return $AttemptsTable(attachedDatabase, alias);
  }
}

class Attempt extends DataClass implements Insertable<Attempt> {
  final int habitId;
  final int number;
  final String startDay;
  final int quitTarget;
  final int? firstMissDay;
  final String? resumedDay;
  final int? finalDay;
  final String? endedDay;
  final bool wallCelebrated;
  const Attempt({
    required this.habitId,
    required this.number,
    required this.startDay,
    required this.quitTarget,
    this.firstMissDay,
    this.resumedDay,
    this.finalDay,
    this.endedDay,
    required this.wallCelebrated,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['habit_id'] = Variable<int>(habitId);
    map['number'] = Variable<int>(number);
    map['start_day'] = Variable<String>(startDay);
    map['quit_target'] = Variable<int>(quitTarget);
    if (!nullToAbsent || firstMissDay != null) {
      map['first_miss_day'] = Variable<int>(firstMissDay);
    }
    if (!nullToAbsent || resumedDay != null) {
      map['resumed_day'] = Variable<String>(resumedDay);
    }
    if (!nullToAbsent || finalDay != null) {
      map['final_day'] = Variable<int>(finalDay);
    }
    if (!nullToAbsent || endedDay != null) {
      map['ended_day'] = Variable<String>(endedDay);
    }
    map['wall_celebrated'] = Variable<bool>(wallCelebrated);
    return map;
  }

  AttemptsCompanion toCompanion(bool nullToAbsent) {
    return AttemptsCompanion(
      habitId: Value(habitId),
      number: Value(number),
      startDay: Value(startDay),
      quitTarget: Value(quitTarget),
      firstMissDay: firstMissDay == null && nullToAbsent
          ? const Value.absent()
          : Value(firstMissDay),
      resumedDay: resumedDay == null && nullToAbsent
          ? const Value.absent()
          : Value(resumedDay),
      finalDay: finalDay == null && nullToAbsent
          ? const Value.absent()
          : Value(finalDay),
      endedDay: endedDay == null && nullToAbsent
          ? const Value.absent()
          : Value(endedDay),
      wallCelebrated: Value(wallCelebrated),
    );
  }

  factory Attempt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Attempt(
      habitId: serializer.fromJson<int>(json['habitId']),
      number: serializer.fromJson<int>(json['number']),
      startDay: serializer.fromJson<String>(json['startDay']),
      quitTarget: serializer.fromJson<int>(json['quitTarget']),
      firstMissDay: serializer.fromJson<int?>(json['firstMissDay']),
      resumedDay: serializer.fromJson<String?>(json['resumedDay']),
      finalDay: serializer.fromJson<int?>(json['finalDay']),
      endedDay: serializer.fromJson<String?>(json['endedDay']),
      wallCelebrated: serializer.fromJson<bool>(json['wallCelebrated']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'habitId': serializer.toJson<int>(habitId),
      'number': serializer.toJson<int>(number),
      'startDay': serializer.toJson<String>(startDay),
      'quitTarget': serializer.toJson<int>(quitTarget),
      'firstMissDay': serializer.toJson<int?>(firstMissDay),
      'resumedDay': serializer.toJson<String?>(resumedDay),
      'finalDay': serializer.toJson<int?>(finalDay),
      'endedDay': serializer.toJson<String?>(endedDay),
      'wallCelebrated': serializer.toJson<bool>(wallCelebrated),
    };
  }

  Attempt copyWith({
    int? habitId,
    int? number,
    String? startDay,
    int? quitTarget,
    Value<int?> firstMissDay = const Value.absent(),
    Value<String?> resumedDay = const Value.absent(),
    Value<int?> finalDay = const Value.absent(),
    Value<String?> endedDay = const Value.absent(),
    bool? wallCelebrated,
  }) => Attempt(
    habitId: habitId ?? this.habitId,
    number: number ?? this.number,
    startDay: startDay ?? this.startDay,
    quitTarget: quitTarget ?? this.quitTarget,
    firstMissDay: firstMissDay.present ? firstMissDay.value : this.firstMissDay,
    resumedDay: resumedDay.present ? resumedDay.value : this.resumedDay,
    finalDay: finalDay.present ? finalDay.value : this.finalDay,
    endedDay: endedDay.present ? endedDay.value : this.endedDay,
    wallCelebrated: wallCelebrated ?? this.wallCelebrated,
  );
  Attempt copyWithCompanion(AttemptsCompanion data) {
    return Attempt(
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      number: data.number.present ? data.number.value : this.number,
      startDay: data.startDay.present ? data.startDay.value : this.startDay,
      quitTarget: data.quitTarget.present
          ? data.quitTarget.value
          : this.quitTarget,
      firstMissDay: data.firstMissDay.present
          ? data.firstMissDay.value
          : this.firstMissDay,
      resumedDay: data.resumedDay.present
          ? data.resumedDay.value
          : this.resumedDay,
      finalDay: data.finalDay.present ? data.finalDay.value : this.finalDay,
      endedDay: data.endedDay.present ? data.endedDay.value : this.endedDay,
      wallCelebrated: data.wallCelebrated.present
          ? data.wallCelebrated.value
          : this.wallCelebrated,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Attempt(')
          ..write('habitId: $habitId, ')
          ..write('number: $number, ')
          ..write('startDay: $startDay, ')
          ..write('quitTarget: $quitTarget, ')
          ..write('firstMissDay: $firstMissDay, ')
          ..write('resumedDay: $resumedDay, ')
          ..write('finalDay: $finalDay, ')
          ..write('endedDay: $endedDay, ')
          ..write('wallCelebrated: $wallCelebrated')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    habitId,
    number,
    startDay,
    quitTarget,
    firstMissDay,
    resumedDay,
    finalDay,
    endedDay,
    wallCelebrated,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Attempt &&
          other.habitId == this.habitId &&
          other.number == this.number &&
          other.startDay == this.startDay &&
          other.quitTarget == this.quitTarget &&
          other.firstMissDay == this.firstMissDay &&
          other.resumedDay == this.resumedDay &&
          other.finalDay == this.finalDay &&
          other.endedDay == this.endedDay &&
          other.wallCelebrated == this.wallCelebrated);
}

class AttemptsCompanion extends UpdateCompanion<Attempt> {
  final Value<int> habitId;
  final Value<int> number;
  final Value<String> startDay;
  final Value<int> quitTarget;
  final Value<int?> firstMissDay;
  final Value<String?> resumedDay;
  final Value<int?> finalDay;
  final Value<String?> endedDay;
  final Value<bool> wallCelebrated;
  final Value<int> rowid;
  const AttemptsCompanion({
    this.habitId = const Value.absent(),
    this.number = const Value.absent(),
    this.startDay = const Value.absent(),
    this.quitTarget = const Value.absent(),
    this.firstMissDay = const Value.absent(),
    this.resumedDay = const Value.absent(),
    this.finalDay = const Value.absent(),
    this.endedDay = const Value.absent(),
    this.wallCelebrated = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AttemptsCompanion.insert({
    required int habitId,
    required int number,
    required String startDay,
    required int quitTarget,
    this.firstMissDay = const Value.absent(),
    this.resumedDay = const Value.absent(),
    this.finalDay = const Value.absent(),
    this.endedDay = const Value.absent(),
    this.wallCelebrated = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : habitId = Value(habitId),
       number = Value(number),
       startDay = Value(startDay),
       quitTarget = Value(quitTarget);
  static Insertable<Attempt> custom({
    Expression<int>? habitId,
    Expression<int>? number,
    Expression<String>? startDay,
    Expression<int>? quitTarget,
    Expression<int>? firstMissDay,
    Expression<String>? resumedDay,
    Expression<int>? finalDay,
    Expression<String>? endedDay,
    Expression<bool>? wallCelebrated,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (habitId != null) 'habit_id': habitId,
      if (number != null) 'number': number,
      if (startDay != null) 'start_day': startDay,
      if (quitTarget != null) 'quit_target': quitTarget,
      if (firstMissDay != null) 'first_miss_day': firstMissDay,
      if (resumedDay != null) 'resumed_day': resumedDay,
      if (finalDay != null) 'final_day': finalDay,
      if (endedDay != null) 'ended_day': endedDay,
      if (wallCelebrated != null) 'wall_celebrated': wallCelebrated,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AttemptsCompanion copyWith({
    Value<int>? habitId,
    Value<int>? number,
    Value<String>? startDay,
    Value<int>? quitTarget,
    Value<int?>? firstMissDay,
    Value<String?>? resumedDay,
    Value<int?>? finalDay,
    Value<String?>? endedDay,
    Value<bool>? wallCelebrated,
    Value<int>? rowid,
  }) {
    return AttemptsCompanion(
      habitId: habitId ?? this.habitId,
      number: number ?? this.number,
      startDay: startDay ?? this.startDay,
      quitTarget: quitTarget ?? this.quitTarget,
      firstMissDay: firstMissDay ?? this.firstMissDay,
      resumedDay: resumedDay ?? this.resumedDay,
      finalDay: finalDay ?? this.finalDay,
      endedDay: endedDay ?? this.endedDay,
      wallCelebrated: wallCelebrated ?? this.wallCelebrated,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (habitId.present) {
      map['habit_id'] = Variable<int>(habitId.value);
    }
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (startDay.present) {
      map['start_day'] = Variable<String>(startDay.value);
    }
    if (quitTarget.present) {
      map['quit_target'] = Variable<int>(quitTarget.value);
    }
    if (firstMissDay.present) {
      map['first_miss_day'] = Variable<int>(firstMissDay.value);
    }
    if (resumedDay.present) {
      map['resumed_day'] = Variable<String>(resumedDay.value);
    }
    if (finalDay.present) {
      map['final_day'] = Variable<int>(finalDay.value);
    }
    if (endedDay.present) {
      map['ended_day'] = Variable<String>(endedDay.value);
    }
    if (wallCelebrated.present) {
      map['wall_celebrated'] = Variable<bool>(wallCelebrated.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttemptsCompanion(')
          ..write('habitId: $habitId, ')
          ..write('number: $number, ')
          ..write('startDay: $startDay, ')
          ..write('quitTarget: $quitTarget, ')
          ..write('firstMissDay: $firstMissDay, ')
          ..write('resumedDay: $resumedDay, ')
          ..write('finalDay: $finalDay, ')
          ..write('endedDay: $endedDay, ')
          ..write('wallCelebrated: $wallCelebrated, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CheckInsTable extends CheckIns with TableInfo<$CheckInsTable, CheckIn> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckInsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _habitIdMeta = const VerificationMeta(
    'habitId',
  );
  @override
  late final GeneratedColumn<int> habitId = GeneratedColumn<int>(
    'habit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptMeta = const VerificationMeta(
    'attempt',
  );
  @override
  late final GeneratedColumn<int> attempt = GeneratedColumn<int>(
    'attempt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tinyMeta = const VerificationMeta('tiny');
  @override
  late final GeneratedColumn<bool> tiny = GeneratedColumn<bool>(
    'tiny',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("tiny" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [id, habitId, day, attempt, tiny];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'check_ins';
  @override
  VerificationContext validateIntegrity(
    Insertable<CheckIn> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('habit_id')) {
      context.handle(
        _habitIdMeta,
        habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('attempt')) {
      context.handle(
        _attemptMeta,
        attempt.isAcceptableOrUnknown(data['attempt']!, _attemptMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptMeta);
    }
    if (data.containsKey('tiny')) {
      context.handle(
        _tinyMeta,
        tiny.isAcceptableOrUnknown(data['tiny']!, _tinyMeta),
      );
    } else if (isInserting) {
      context.missing(_tinyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {habitId, attempt, day},
  ];
  @override
  CheckIn map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CheckIn(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      habitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}habit_id'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      attempt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt'],
      )!,
      tiny: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tiny'],
      )!,
    );
  }

  @override
  $CheckInsTable createAlias(String alias) {
    return $CheckInsTable(attachedDatabase, alias);
  }
}

class CheckIn extends DataClass implements Insertable<CheckIn> {
  final int id;
  final int habitId;
  final String day;
  final int attempt;
  final bool tiny;
  const CheckIn({
    required this.id,
    required this.habitId,
    required this.day,
    required this.attempt,
    required this.tiny,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['habit_id'] = Variable<int>(habitId);
    map['day'] = Variable<String>(day);
    map['attempt'] = Variable<int>(attempt);
    map['tiny'] = Variable<bool>(tiny);
    return map;
  }

  CheckInsCompanion toCompanion(bool nullToAbsent) {
    return CheckInsCompanion(
      id: Value(id),
      habitId: Value(habitId),
      day: Value(day),
      attempt: Value(attempt),
      tiny: Value(tiny),
    );
  }

  factory CheckIn.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CheckIn(
      id: serializer.fromJson<int>(json['id']),
      habitId: serializer.fromJson<int>(json['habitId']),
      day: serializer.fromJson<String>(json['day']),
      attempt: serializer.fromJson<int>(json['attempt']),
      tiny: serializer.fromJson<bool>(json['tiny']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'habitId': serializer.toJson<int>(habitId),
      'day': serializer.toJson<String>(day),
      'attempt': serializer.toJson<int>(attempt),
      'tiny': serializer.toJson<bool>(tiny),
    };
  }

  CheckIn copyWith({
    int? id,
    int? habitId,
    String? day,
    int? attempt,
    bool? tiny,
  }) => CheckIn(
    id: id ?? this.id,
    habitId: habitId ?? this.habitId,
    day: day ?? this.day,
    attempt: attempt ?? this.attempt,
    tiny: tiny ?? this.tiny,
  );
  CheckIn copyWithCompanion(CheckInsCompanion data) {
    return CheckIn(
      id: data.id.present ? data.id.value : this.id,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      day: data.day.present ? data.day.value : this.day,
      attempt: data.attempt.present ? data.attempt.value : this.attempt,
      tiny: data.tiny.present ? data.tiny.value : this.tiny,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CheckIn(')
          ..write('id: $id, ')
          ..write('habitId: $habitId, ')
          ..write('day: $day, ')
          ..write('attempt: $attempt, ')
          ..write('tiny: $tiny')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, habitId, day, attempt, tiny);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CheckIn &&
          other.id == this.id &&
          other.habitId == this.habitId &&
          other.day == this.day &&
          other.attempt == this.attempt &&
          other.tiny == this.tiny);
}

class CheckInsCompanion extends UpdateCompanion<CheckIn> {
  final Value<int> id;
  final Value<int> habitId;
  final Value<String> day;
  final Value<int> attempt;
  final Value<bool> tiny;
  const CheckInsCompanion({
    this.id = const Value.absent(),
    this.habitId = const Value.absent(),
    this.day = const Value.absent(),
    this.attempt = const Value.absent(),
    this.tiny = const Value.absent(),
  });
  CheckInsCompanion.insert({
    this.id = const Value.absent(),
    required int habitId,
    required String day,
    required int attempt,
    required bool tiny,
  }) : habitId = Value(habitId),
       day = Value(day),
       attempt = Value(attempt),
       tiny = Value(tiny);
  static Insertable<CheckIn> custom({
    Expression<int>? id,
    Expression<int>? habitId,
    Expression<String>? day,
    Expression<int>? attempt,
    Expression<bool>? tiny,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (habitId != null) 'habit_id': habitId,
      if (day != null) 'day': day,
      if (attempt != null) 'attempt': attempt,
      if (tiny != null) 'tiny': tiny,
    });
  }

  CheckInsCompanion copyWith({
    Value<int>? id,
    Value<int>? habitId,
    Value<String>? day,
    Value<int>? attempt,
    Value<bool>? tiny,
  }) {
    return CheckInsCompanion(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      day: day ?? this.day,
      attempt: attempt ?? this.attempt,
      tiny: tiny ?? this.tiny,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<int>(habitId.value);
    }
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (attempt.present) {
      map['attempt'] = Variable<int>(attempt.value);
    }
    if (tiny.present) {
      map['tiny'] = Variable<bool>(tiny.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckInsCompanion(')
          ..write('id: $id, ')
          ..write('habitId: $habitId, ')
          ..write('day: $day, ')
          ..write('attempt: $attempt, ')
          ..write('tiny: $tiny')
          ..write(')'))
        .toString();
  }
}

class $ClipsTable extends Clips with TableInfo<$ClipsTable, Clip> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClipsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _habitIdMeta = const VerificationMeta(
    'habitId',
  );
  @override
  late final GeneratedColumn<int> habitId = GeneratedColumn<int>(
    'habit_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ClipType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ClipType>($ClipsTable.$convertertype);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptMeta = const VerificationMeta(
    'attempt',
  );
  @override
  late final GeneratedColumn<int> attempt = GeneratedColumn<int>(
    'attempt',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayNumberMeta = const VerificationMeta(
    'dayNumber',
  );
  @override
  late final GeneratedColumn<int> dayNumber = GeneratedColumn<int>(
    'day_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    habitId,
    type,
    path,
    attempt,
    recordedAt,
    dayNumber,
    durationMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'clips';
  @override
  VerificationContext validateIntegrity(
    Insertable<Clip> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('habit_id')) {
      context.handle(
        _habitIdMeta,
        habitId.isAcceptableOrUnknown(data['habit_id']!, _habitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_habitIdMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('attempt')) {
      context.handle(
        _attemptMeta,
        attempt.isAcceptableOrUnknown(data['attempt']!, _attemptMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('day_number')) {
      context.handle(
        _dayNumberMeta,
        dayNumber.isAcceptableOrUnknown(data['day_number']!, _dayNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_dayNumberMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Clip map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Clip(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      habitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}habit_id'],
      )!,
      type: $ClipsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      attempt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
      dayNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_number'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
    );
  }

  @override
  $ClipsTable createAlias(String alias) {
    return $ClipsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ClipType, String, String> $convertertype =
      const EnumNameConverter<ClipType>(ClipType.values);
}

class Clip extends DataClass implements Insertable<Clip> {
  final int id;

  /// The habit it belongs to (0 = kept across a fresh start, owned by none).
  final int habitId;
  final ClipType type;

  /// Relative to the clip root (`clips/<millis>.m4a`), so a moved app
  /// directory does not break rows.
  final String path;

  /// The attempt this clip was recorded in (0 = kept across a fresh start).
  final int attempt;
  final DateTime recordedAt;
  final int dayNumber;
  final int durationMs;
  const Clip({
    required this.id,
    required this.habitId,
    required this.type,
    required this.path,
    required this.attempt,
    required this.recordedAt,
    required this.dayNumber,
    required this.durationMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['habit_id'] = Variable<int>(habitId);
    {
      map['type'] = Variable<String>($ClipsTable.$convertertype.toSql(type));
    }
    map['path'] = Variable<String>(path);
    map['attempt'] = Variable<int>(attempt);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    map['day_number'] = Variable<int>(dayNumber);
    map['duration_ms'] = Variable<int>(durationMs);
    return map;
  }

  ClipsCompanion toCompanion(bool nullToAbsent) {
    return ClipsCompanion(
      id: Value(id),
      habitId: Value(habitId),
      type: Value(type),
      path: Value(path),
      attempt: Value(attempt),
      recordedAt: Value(recordedAt),
      dayNumber: Value(dayNumber),
      durationMs: Value(durationMs),
    );
  }

  factory Clip.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Clip(
      id: serializer.fromJson<int>(json['id']),
      habitId: serializer.fromJson<int>(json['habitId']),
      type: $ClipsTable.$convertertype.fromJson(
        serializer.fromJson<String>(json['type']),
      ),
      path: serializer.fromJson<String>(json['path']),
      attempt: serializer.fromJson<int>(json['attempt']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
      dayNumber: serializer.fromJson<int>(json['dayNumber']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'habitId': serializer.toJson<int>(habitId),
      'type': serializer.toJson<String>(
        $ClipsTable.$convertertype.toJson(type),
      ),
      'path': serializer.toJson<String>(path),
      'attempt': serializer.toJson<int>(attempt),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
      'dayNumber': serializer.toJson<int>(dayNumber),
      'durationMs': serializer.toJson<int>(durationMs),
    };
  }

  Clip copyWith({
    int? id,
    int? habitId,
    ClipType? type,
    String? path,
    int? attempt,
    DateTime? recordedAt,
    int? dayNumber,
    int? durationMs,
  }) => Clip(
    id: id ?? this.id,
    habitId: habitId ?? this.habitId,
    type: type ?? this.type,
    path: path ?? this.path,
    attempt: attempt ?? this.attempt,
    recordedAt: recordedAt ?? this.recordedAt,
    dayNumber: dayNumber ?? this.dayNumber,
    durationMs: durationMs ?? this.durationMs,
  );
  Clip copyWithCompanion(ClipsCompanion data) {
    return Clip(
      id: data.id.present ? data.id.value : this.id,
      habitId: data.habitId.present ? data.habitId.value : this.habitId,
      type: data.type.present ? data.type.value : this.type,
      path: data.path.present ? data.path.value : this.path,
      attempt: data.attempt.present ? data.attempt.value : this.attempt,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      dayNumber: data.dayNumber.present ? data.dayNumber.value : this.dayNumber,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Clip(')
          ..write('id: $id, ')
          ..write('habitId: $habitId, ')
          ..write('type: $type, ')
          ..write('path: $path, ')
          ..write('attempt: $attempt, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('dayNumber: $dayNumber, ')
          ..write('durationMs: $durationMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    habitId,
    type,
    path,
    attempt,
    recordedAt,
    dayNumber,
    durationMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Clip &&
          other.id == this.id &&
          other.habitId == this.habitId &&
          other.type == this.type &&
          other.path == this.path &&
          other.attempt == this.attempt &&
          other.recordedAt == this.recordedAt &&
          other.dayNumber == this.dayNumber &&
          other.durationMs == this.durationMs);
}

class ClipsCompanion extends UpdateCompanion<Clip> {
  final Value<int> id;
  final Value<int> habitId;
  final Value<ClipType> type;
  final Value<String> path;
  final Value<int> attempt;
  final Value<DateTime> recordedAt;
  final Value<int> dayNumber;
  final Value<int> durationMs;
  const ClipsCompanion({
    this.id = const Value.absent(),
    this.habitId = const Value.absent(),
    this.type = const Value.absent(),
    this.path = const Value.absent(),
    this.attempt = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.dayNumber = const Value.absent(),
    this.durationMs = const Value.absent(),
  });
  ClipsCompanion.insert({
    this.id = const Value.absent(),
    required int habitId,
    required ClipType type,
    required String path,
    required int attempt,
    required DateTime recordedAt,
    required int dayNumber,
    required int durationMs,
  }) : habitId = Value(habitId),
       type = Value(type),
       path = Value(path),
       attempt = Value(attempt),
       recordedAt = Value(recordedAt),
       dayNumber = Value(dayNumber),
       durationMs = Value(durationMs);
  static Insertable<Clip> custom({
    Expression<int>? id,
    Expression<int>? habitId,
    Expression<String>? type,
    Expression<String>? path,
    Expression<int>? attempt,
    Expression<DateTime>? recordedAt,
    Expression<int>? dayNumber,
    Expression<int>? durationMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (habitId != null) 'habit_id': habitId,
      if (type != null) 'type': type,
      if (path != null) 'path': path,
      if (attempt != null) 'attempt': attempt,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (dayNumber != null) 'day_number': dayNumber,
      if (durationMs != null) 'duration_ms': durationMs,
    });
  }

  ClipsCompanion copyWith({
    Value<int>? id,
    Value<int>? habitId,
    Value<ClipType>? type,
    Value<String>? path,
    Value<int>? attempt,
    Value<DateTime>? recordedAt,
    Value<int>? dayNumber,
    Value<int>? durationMs,
  }) {
    return ClipsCompanion(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      type: type ?? this.type,
      path: path ?? this.path,
      attempt: attempt ?? this.attempt,
      recordedAt: recordedAt ?? this.recordedAt,
      dayNumber: dayNumber ?? this.dayNumber,
      durationMs: durationMs ?? this.durationMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (habitId.present) {
      map['habit_id'] = Variable<int>(habitId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $ClipsTable.$convertertype.toSql(type.value),
      );
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (attempt.present) {
      map['attempt'] = Variable<int>(attempt.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (dayNumber.present) {
      map['day_number'] = Variable<int>(dayNumber.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClipsCompanion(')
          ..write('id: $id, ')
          ..write('habitId: $habitId, ')
          ..write('type: $type, ')
          ..write('path: $path, ')
          ..write('attempt: $attempt, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('dayNumber: $dayNumber, ')
          ..write('durationMs: $durationMs')
          ..write(')'))
        .toString();
  }
}

class $FlagsTable extends Flags with TableInfo<$FlagsTable, Flag> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FlagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<HomeStyle, String> homeStyle =
      GeneratedColumn<String>(
        'home_style',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('bigNumber'),
      ).withConverter<HomeStyle>($FlagsTable.$converterhomeStyle);
  @override
  late final GeneratedColumnWithTypeConverter<CheckInMode, String> checkInMode =
      GeneratedColumn<String>(
        'check_in_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('slide'),
      ).withConverter<CheckInMode>($FlagsTable.$convertercheckInMode);
  static const VerificationMeta _tipsSeenMeta = const VerificationMeta(
    'tipsSeen',
  );
  @override
  late final GeneratedColumn<bool> tipsSeen = GeneratedColumn<bool>(
    'tips_seen',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("tips_seen" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _selectedHabitIdMeta = const VerificationMeta(
    'selectedHabitId',
  );
  @override
  late final GeneratedColumn<int> selectedHabitId = GeneratedColumn<int>(
    'selected_habit_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _freeHabitIdMeta = const VerificationMeta(
    'freeHabitId',
  );
  @override
  late final GeneratedColumn<int> freeHabitId = GeneratedColumn<int>(
    'free_habit_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _freeSwitchUsedMeta = const VerificationMeta(
    'freeSwitchUsed',
  );
  @override
  late final GeneratedColumn<bool> freeSwitchUsed = GeneratedColumn<bool>(
    'free_switch_used',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("free_switch_used" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ProSource?, String> proSource =
      GeneratedColumn<String>(
        'pro_source',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<ProSource?>($FlagsTable.$converterproSourcen);
  static const VerificationMeta _proCheckedAtMeta = const VerificationMeta(
    'proCheckedAt',
  );
  @override
  late final GeneratedColumn<DateTime> proCheckedAt = GeneratedColumn<DateTime>(
    'pro_checked_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shareUsageMeta = const VerificationMeta(
    'shareUsage',
  );
  @override
  late final GeneratedColumn<bool> shareUsage = GeneratedColumn<bool>(
    'share_usage',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("share_usage" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _analyticsIdMeta = const VerificationMeta(
    'analyticsId',
  );
  @override
  late final GeneratedColumn<String> analyticsId = GeneratedColumn<String>(
    'analytics_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _analyticsResetPendingMeta =
      const VerificationMeta('analyticsResetPending');
  @override
  late final GeneratedColumn<bool> analyticsResetPending =
      GeneratedColumn<bool>(
        'analytics_reset_pending',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("analytics_reset_pending" IN (0, 1))',
        ),
        defaultValue: const Constant(false),
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    homeStyle,
    checkInMode,
    tipsSeen,
    selectedHabitId,
    freeHabitId,
    freeSwitchUsed,
    proSource,
    proCheckedAt,
    shareUsage,
    analyticsId,
    analyticsResetPending,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'flags';
  @override
  VerificationContext validateIntegrity(
    Insertable<Flag> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('tips_seen')) {
      context.handle(
        _tipsSeenMeta,
        tipsSeen.isAcceptableOrUnknown(data['tips_seen']!, _tipsSeenMeta),
      );
    }
    if (data.containsKey('selected_habit_id')) {
      context.handle(
        _selectedHabitIdMeta,
        selectedHabitId.isAcceptableOrUnknown(
          data['selected_habit_id']!,
          _selectedHabitIdMeta,
        ),
      );
    }
    if (data.containsKey('free_habit_id')) {
      context.handle(
        _freeHabitIdMeta,
        freeHabitId.isAcceptableOrUnknown(
          data['free_habit_id']!,
          _freeHabitIdMeta,
        ),
      );
    }
    if (data.containsKey('free_switch_used')) {
      context.handle(
        _freeSwitchUsedMeta,
        freeSwitchUsed.isAcceptableOrUnknown(
          data['free_switch_used']!,
          _freeSwitchUsedMeta,
        ),
      );
    }
    if (data.containsKey('pro_checked_at')) {
      context.handle(
        _proCheckedAtMeta,
        proCheckedAt.isAcceptableOrUnknown(
          data['pro_checked_at']!,
          _proCheckedAtMeta,
        ),
      );
    }
    if (data.containsKey('share_usage')) {
      context.handle(
        _shareUsageMeta,
        shareUsage.isAcceptableOrUnknown(data['share_usage']!, _shareUsageMeta),
      );
    }
    if (data.containsKey('analytics_id')) {
      context.handle(
        _analyticsIdMeta,
        analyticsId.isAcceptableOrUnknown(
          data['analytics_id']!,
          _analyticsIdMeta,
        ),
      );
    }
    if (data.containsKey('analytics_reset_pending')) {
      context.handle(
        _analyticsResetPendingMeta,
        analyticsResetPending.isAcceptableOrUnknown(
          data['analytics_reset_pending']!,
          _analyticsResetPendingMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Flag map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Flag(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      homeStyle: $FlagsTable.$converterhomeStyle.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}home_style'],
        )!,
      ),
      checkInMode: $FlagsTable.$convertercheckInMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}check_in_mode'],
        )!,
      ),
      tipsSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}tips_seen'],
      )!,
      selectedHabitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}selected_habit_id'],
      ),
      freeHabitId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}free_habit_id'],
      ),
      freeSwitchUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}free_switch_used'],
      )!,
      proSource: $FlagsTable.$converterproSourcen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}pro_source'],
        ),
      ),
      proCheckedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}pro_checked_at'],
      ),
      shareUsage: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}share_usage'],
      )!,
      analyticsId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}analytics_id'],
      ),
      analyticsResetPending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}analytics_reset_pending'],
      )!,
    );
  }

  @override
  $FlagsTable createAlias(String alias) {
    return $FlagsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<HomeStyle, String, String> $converterhomeStyle =
      const EnumNameConverter<HomeStyle>(HomeStyle.values);
  static JsonTypeConverter2<CheckInMode, String, String> $convertercheckInMode =
      const EnumNameConverter<CheckInMode>(CheckInMode.values);
  static JsonTypeConverter2<ProSource, String, String> $converterproSource =
      const EnumNameConverter<ProSource>(ProSource.values);
  static JsonTypeConverter2<ProSource?, String?, String?> $converterproSourcen =
      JsonTypeConverter2.asNullable($converterproSource);
}

class Flag extends DataClass implements Insertable<Flag> {
  final int id;
  final HomeStyle homeStyle;
  final CheckInMode checkInMode;
  final bool tipsSeen;
  final int? selectedHabitId;
  final int? freeHabitId;
  final bool freeSwitchUsed;
  final ProSource? proSource;
  final DateTime? proCheckedAt;
  final bool shareUsage;
  final String? analyticsId;
  final bool analyticsResetPending;
  const Flag({
    required this.id,
    required this.homeStyle,
    required this.checkInMode,
    required this.tipsSeen,
    this.selectedHabitId,
    this.freeHabitId,
    required this.freeSwitchUsed,
    this.proSource,
    this.proCheckedAt,
    required this.shareUsage,
    this.analyticsId,
    required this.analyticsResetPending,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['home_style'] = Variable<String>(
        $FlagsTable.$converterhomeStyle.toSql(homeStyle),
      );
    }
    {
      map['check_in_mode'] = Variable<String>(
        $FlagsTable.$convertercheckInMode.toSql(checkInMode),
      );
    }
    map['tips_seen'] = Variable<bool>(tipsSeen);
    if (!nullToAbsent || selectedHabitId != null) {
      map['selected_habit_id'] = Variable<int>(selectedHabitId);
    }
    if (!nullToAbsent || freeHabitId != null) {
      map['free_habit_id'] = Variable<int>(freeHabitId);
    }
    map['free_switch_used'] = Variable<bool>(freeSwitchUsed);
    if (!nullToAbsent || proSource != null) {
      map['pro_source'] = Variable<String>(
        $FlagsTable.$converterproSourcen.toSql(proSource),
      );
    }
    if (!nullToAbsent || proCheckedAt != null) {
      map['pro_checked_at'] = Variable<DateTime>(proCheckedAt);
    }
    map['share_usage'] = Variable<bool>(shareUsage);
    if (!nullToAbsent || analyticsId != null) {
      map['analytics_id'] = Variable<String>(analyticsId);
    }
    map['analytics_reset_pending'] = Variable<bool>(analyticsResetPending);
    return map;
  }

  FlagsCompanion toCompanion(bool nullToAbsent) {
    return FlagsCompanion(
      id: Value(id),
      homeStyle: Value(homeStyle),
      checkInMode: Value(checkInMode),
      tipsSeen: Value(tipsSeen),
      selectedHabitId: selectedHabitId == null && nullToAbsent
          ? const Value.absent()
          : Value(selectedHabitId),
      freeHabitId: freeHabitId == null && nullToAbsent
          ? const Value.absent()
          : Value(freeHabitId),
      freeSwitchUsed: Value(freeSwitchUsed),
      proSource: proSource == null && nullToAbsent
          ? const Value.absent()
          : Value(proSource),
      proCheckedAt: proCheckedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(proCheckedAt),
      shareUsage: Value(shareUsage),
      analyticsId: analyticsId == null && nullToAbsent
          ? const Value.absent()
          : Value(analyticsId),
      analyticsResetPending: Value(analyticsResetPending),
    );
  }

  factory Flag.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Flag(
      id: serializer.fromJson<int>(json['id']),
      homeStyle: $FlagsTable.$converterhomeStyle.fromJson(
        serializer.fromJson<String>(json['homeStyle']),
      ),
      checkInMode: $FlagsTable.$convertercheckInMode.fromJson(
        serializer.fromJson<String>(json['checkInMode']),
      ),
      tipsSeen: serializer.fromJson<bool>(json['tipsSeen']),
      selectedHabitId: serializer.fromJson<int?>(json['selectedHabitId']),
      freeHabitId: serializer.fromJson<int?>(json['freeHabitId']),
      freeSwitchUsed: serializer.fromJson<bool>(json['freeSwitchUsed']),
      proSource: $FlagsTable.$converterproSourcen.fromJson(
        serializer.fromJson<String?>(json['proSource']),
      ),
      proCheckedAt: serializer.fromJson<DateTime?>(json['proCheckedAt']),
      shareUsage: serializer.fromJson<bool>(json['shareUsage']),
      analyticsId: serializer.fromJson<String?>(json['analyticsId']),
      analyticsResetPending: serializer.fromJson<bool>(
        json['analyticsResetPending'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'homeStyle': serializer.toJson<String>(
        $FlagsTable.$converterhomeStyle.toJson(homeStyle),
      ),
      'checkInMode': serializer.toJson<String>(
        $FlagsTable.$convertercheckInMode.toJson(checkInMode),
      ),
      'tipsSeen': serializer.toJson<bool>(tipsSeen),
      'selectedHabitId': serializer.toJson<int?>(selectedHabitId),
      'freeHabitId': serializer.toJson<int?>(freeHabitId),
      'freeSwitchUsed': serializer.toJson<bool>(freeSwitchUsed),
      'proSource': serializer.toJson<String?>(
        $FlagsTable.$converterproSourcen.toJson(proSource),
      ),
      'proCheckedAt': serializer.toJson<DateTime?>(proCheckedAt),
      'shareUsage': serializer.toJson<bool>(shareUsage),
      'analyticsId': serializer.toJson<String?>(analyticsId),
      'analyticsResetPending': serializer.toJson<bool>(analyticsResetPending),
    };
  }

  Flag copyWith({
    int? id,
    HomeStyle? homeStyle,
    CheckInMode? checkInMode,
    bool? tipsSeen,
    Value<int?> selectedHabitId = const Value.absent(),
    Value<int?> freeHabitId = const Value.absent(),
    bool? freeSwitchUsed,
    Value<ProSource?> proSource = const Value.absent(),
    Value<DateTime?> proCheckedAt = const Value.absent(),
    bool? shareUsage,
    Value<String?> analyticsId = const Value.absent(),
    bool? analyticsResetPending,
  }) => Flag(
    id: id ?? this.id,
    homeStyle: homeStyle ?? this.homeStyle,
    checkInMode: checkInMode ?? this.checkInMode,
    tipsSeen: tipsSeen ?? this.tipsSeen,
    selectedHabitId: selectedHabitId.present
        ? selectedHabitId.value
        : this.selectedHabitId,
    freeHabitId: freeHabitId.present ? freeHabitId.value : this.freeHabitId,
    freeSwitchUsed: freeSwitchUsed ?? this.freeSwitchUsed,
    proSource: proSource.present ? proSource.value : this.proSource,
    proCheckedAt: proCheckedAt.present ? proCheckedAt.value : this.proCheckedAt,
    shareUsage: shareUsage ?? this.shareUsage,
    analyticsId: analyticsId.present ? analyticsId.value : this.analyticsId,
    analyticsResetPending: analyticsResetPending ?? this.analyticsResetPending,
  );
  Flag copyWithCompanion(FlagsCompanion data) {
    return Flag(
      id: data.id.present ? data.id.value : this.id,
      homeStyle: data.homeStyle.present ? data.homeStyle.value : this.homeStyle,
      checkInMode: data.checkInMode.present
          ? data.checkInMode.value
          : this.checkInMode,
      tipsSeen: data.tipsSeen.present ? data.tipsSeen.value : this.tipsSeen,
      selectedHabitId: data.selectedHabitId.present
          ? data.selectedHabitId.value
          : this.selectedHabitId,
      freeHabitId: data.freeHabitId.present
          ? data.freeHabitId.value
          : this.freeHabitId,
      freeSwitchUsed: data.freeSwitchUsed.present
          ? data.freeSwitchUsed.value
          : this.freeSwitchUsed,
      proSource: data.proSource.present ? data.proSource.value : this.proSource,
      proCheckedAt: data.proCheckedAt.present
          ? data.proCheckedAt.value
          : this.proCheckedAt,
      shareUsage: data.shareUsage.present
          ? data.shareUsage.value
          : this.shareUsage,
      analyticsId: data.analyticsId.present
          ? data.analyticsId.value
          : this.analyticsId,
      analyticsResetPending: data.analyticsResetPending.present
          ? data.analyticsResetPending.value
          : this.analyticsResetPending,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Flag(')
          ..write('id: $id, ')
          ..write('homeStyle: $homeStyle, ')
          ..write('checkInMode: $checkInMode, ')
          ..write('tipsSeen: $tipsSeen, ')
          ..write('selectedHabitId: $selectedHabitId, ')
          ..write('freeHabitId: $freeHabitId, ')
          ..write('freeSwitchUsed: $freeSwitchUsed, ')
          ..write('proSource: $proSource, ')
          ..write('proCheckedAt: $proCheckedAt, ')
          ..write('shareUsage: $shareUsage, ')
          ..write('analyticsId: $analyticsId, ')
          ..write('analyticsResetPending: $analyticsResetPending')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    homeStyle,
    checkInMode,
    tipsSeen,
    selectedHabitId,
    freeHabitId,
    freeSwitchUsed,
    proSource,
    proCheckedAt,
    shareUsage,
    analyticsId,
    analyticsResetPending,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Flag &&
          other.id == this.id &&
          other.homeStyle == this.homeStyle &&
          other.checkInMode == this.checkInMode &&
          other.tipsSeen == this.tipsSeen &&
          other.selectedHabitId == this.selectedHabitId &&
          other.freeHabitId == this.freeHabitId &&
          other.freeSwitchUsed == this.freeSwitchUsed &&
          other.proSource == this.proSource &&
          other.proCheckedAt == this.proCheckedAt &&
          other.shareUsage == this.shareUsage &&
          other.analyticsId == this.analyticsId &&
          other.analyticsResetPending == this.analyticsResetPending);
}

class FlagsCompanion extends UpdateCompanion<Flag> {
  final Value<int> id;
  final Value<HomeStyle> homeStyle;
  final Value<CheckInMode> checkInMode;
  final Value<bool> tipsSeen;
  final Value<int?> selectedHabitId;
  final Value<int?> freeHabitId;
  final Value<bool> freeSwitchUsed;
  final Value<ProSource?> proSource;
  final Value<DateTime?> proCheckedAt;
  final Value<bool> shareUsage;
  final Value<String?> analyticsId;
  final Value<bool> analyticsResetPending;
  const FlagsCompanion({
    this.id = const Value.absent(),
    this.homeStyle = const Value.absent(),
    this.checkInMode = const Value.absent(),
    this.tipsSeen = const Value.absent(),
    this.selectedHabitId = const Value.absent(),
    this.freeHabitId = const Value.absent(),
    this.freeSwitchUsed = const Value.absent(),
    this.proSource = const Value.absent(),
    this.proCheckedAt = const Value.absent(),
    this.shareUsage = const Value.absent(),
    this.analyticsId = const Value.absent(),
    this.analyticsResetPending = const Value.absent(),
  });
  FlagsCompanion.insert({
    this.id = const Value.absent(),
    this.homeStyle = const Value.absent(),
    this.checkInMode = const Value.absent(),
    this.tipsSeen = const Value.absent(),
    this.selectedHabitId = const Value.absent(),
    this.freeHabitId = const Value.absent(),
    this.freeSwitchUsed = const Value.absent(),
    this.proSource = const Value.absent(),
    this.proCheckedAt = const Value.absent(),
    this.shareUsage = const Value.absent(),
    this.analyticsId = const Value.absent(),
    this.analyticsResetPending = const Value.absent(),
  });
  static Insertable<Flag> custom({
    Expression<int>? id,
    Expression<String>? homeStyle,
    Expression<String>? checkInMode,
    Expression<bool>? tipsSeen,
    Expression<int>? selectedHabitId,
    Expression<int>? freeHabitId,
    Expression<bool>? freeSwitchUsed,
    Expression<String>? proSource,
    Expression<DateTime>? proCheckedAt,
    Expression<bool>? shareUsage,
    Expression<String>? analyticsId,
    Expression<bool>? analyticsResetPending,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (homeStyle != null) 'home_style': homeStyle,
      if (checkInMode != null) 'check_in_mode': checkInMode,
      if (tipsSeen != null) 'tips_seen': tipsSeen,
      if (selectedHabitId != null) 'selected_habit_id': selectedHabitId,
      if (freeHabitId != null) 'free_habit_id': freeHabitId,
      if (freeSwitchUsed != null) 'free_switch_used': freeSwitchUsed,
      if (proSource != null) 'pro_source': proSource,
      if (proCheckedAt != null) 'pro_checked_at': proCheckedAt,
      if (shareUsage != null) 'share_usage': shareUsage,
      if (analyticsId != null) 'analytics_id': analyticsId,
      if (analyticsResetPending != null)
        'analytics_reset_pending': analyticsResetPending,
    });
  }

  FlagsCompanion copyWith({
    Value<int>? id,
    Value<HomeStyle>? homeStyle,
    Value<CheckInMode>? checkInMode,
    Value<bool>? tipsSeen,
    Value<int?>? selectedHabitId,
    Value<int?>? freeHabitId,
    Value<bool>? freeSwitchUsed,
    Value<ProSource?>? proSource,
    Value<DateTime?>? proCheckedAt,
    Value<bool>? shareUsage,
    Value<String?>? analyticsId,
    Value<bool>? analyticsResetPending,
  }) {
    return FlagsCompanion(
      id: id ?? this.id,
      homeStyle: homeStyle ?? this.homeStyle,
      checkInMode: checkInMode ?? this.checkInMode,
      tipsSeen: tipsSeen ?? this.tipsSeen,
      selectedHabitId: selectedHabitId ?? this.selectedHabitId,
      freeHabitId: freeHabitId ?? this.freeHabitId,
      freeSwitchUsed: freeSwitchUsed ?? this.freeSwitchUsed,
      proSource: proSource ?? this.proSource,
      proCheckedAt: proCheckedAt ?? this.proCheckedAt,
      shareUsage: shareUsage ?? this.shareUsage,
      analyticsId: analyticsId ?? this.analyticsId,
      analyticsResetPending:
          analyticsResetPending ?? this.analyticsResetPending,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (homeStyle.present) {
      map['home_style'] = Variable<String>(
        $FlagsTable.$converterhomeStyle.toSql(homeStyle.value),
      );
    }
    if (checkInMode.present) {
      map['check_in_mode'] = Variable<String>(
        $FlagsTable.$convertercheckInMode.toSql(checkInMode.value),
      );
    }
    if (tipsSeen.present) {
      map['tips_seen'] = Variable<bool>(tipsSeen.value);
    }
    if (selectedHabitId.present) {
      map['selected_habit_id'] = Variable<int>(selectedHabitId.value);
    }
    if (freeHabitId.present) {
      map['free_habit_id'] = Variable<int>(freeHabitId.value);
    }
    if (freeSwitchUsed.present) {
      map['free_switch_used'] = Variable<bool>(freeSwitchUsed.value);
    }
    if (proSource.present) {
      map['pro_source'] = Variable<String>(
        $FlagsTable.$converterproSourcen.toSql(proSource.value),
      );
    }
    if (proCheckedAt.present) {
      map['pro_checked_at'] = Variable<DateTime>(proCheckedAt.value);
    }
    if (shareUsage.present) {
      map['share_usage'] = Variable<bool>(shareUsage.value);
    }
    if (analyticsId.present) {
      map['analytics_id'] = Variable<String>(analyticsId.value);
    }
    if (analyticsResetPending.present) {
      map['analytics_reset_pending'] = Variable<bool>(
        analyticsResetPending.value,
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FlagsCompanion(')
          ..write('id: $id, ')
          ..write('homeStyle: $homeStyle, ')
          ..write('checkInMode: $checkInMode, ')
          ..write('tipsSeen: $tipsSeen, ')
          ..write('selectedHabitId: $selectedHabitId, ')
          ..write('freeHabitId: $freeHabitId, ')
          ..write('freeSwitchUsed: $freeSwitchUsed, ')
          ..write('proSource: $proSource, ')
          ..write('proCheckedAt: $proCheckedAt, ')
          ..write('shareUsage: $shareUsage, ')
          ..write('analyticsId: $analyticsId, ')
          ..write('analyticsResetPending: $analyticsResetPending')
          ..write(')'))
        .toString();
  }
}

abstract class _$StickDatabase extends GeneratedDatabase {
  _$StickDatabase(QueryExecutor e) : super(e);
  $StickDatabaseManager get managers => $StickDatabaseManager(this);
  late final $HabitsTable habits = $HabitsTable(this);
  late final $AttemptsTable attempts = $AttemptsTable(this);
  late final $CheckInsTable checkIns = $CheckInsTable(this);
  late final $ClipsTable clips = $ClipsTable(this);
  late final $FlagsTable flags = $FlagsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    habits,
    attempts,
    checkIns,
    clips,
    flags,
  ];
}

typedef $$HabitsTableCreateCompanionBuilder = HabitsCompanion Function({
  Value<int> id,
  required String name,
  Value<String?> tiny,
  required String why,
  required int reminderMinutes,
  required DateTime createdAt,
  Value<String> emoji,
  Value<String?> templateId,
  Value<QuitDayAnswer?> quizQuitDay,
  Value<QuitReason?> quizReason,
  Value<bool> archived,
  Value<int> position,
  Value<int?> lastWeeklyReplayDayNumber,
  Value<bool> dayFourteenShown,
});
typedef $$HabitsTableUpdateCompanionBuilder = HabitsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String?> tiny,
  Value<String> why,
  Value<int> reminderMinutes,
  Value<DateTime> createdAt,
  Value<String> emoji,
  Value<String?> templateId,
  Value<QuitDayAnswer?> quizQuitDay,
  Value<QuitReason?> quizReason,
  Value<bool> archived,
  Value<int> position,
  Value<int?> lastWeeklyReplayDayNumber,
  Value<bool> dayFourteenShown,
});

class $$HabitsTableFilterComposer
    extends Composer<_$StickDatabase, $HabitsTable> {
  $$HabitsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tiny => $composableBuilder(
    column: $table.tiny,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get why => $composableBuilder(
    column: $table.why,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get emoji => $composableBuilder(
    column: $table.emoji,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<QuitDayAnswer?, QuitDayAnswer, String>
  get quizQuitDay => $composableBuilder(
    column: $table.quizQuitDay,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<QuitReason?, QuitReason, String>
  get quizReason => $composableBuilder(
    column: $table.quizReason,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastWeeklyReplayDayNumber => $composableBuilder(
    column: $table.lastWeeklyReplayDayNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dayFourteenShown => $composableBuilder(
    column: $table.dayFourteenShown,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HabitsTableOrderingComposer
    extends Composer<_$StickDatabase, $HabitsTable> {
  $$HabitsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tiny => $composableBuilder(
    column: $table.tiny,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get why => $composableBuilder(
    column: $table.why,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get emoji => $composableBuilder(
    column: $table.emoji,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quizQuitDay => $composableBuilder(
    column: $table.quizQuitDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quizReason => $composableBuilder(
    column: $table.quizReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastWeeklyReplayDayNumber => $composableBuilder(
    column: $table.lastWeeklyReplayDayNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dayFourteenShown => $composableBuilder(
    column: $table.dayFourteenShown,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HabitsTableAnnotationComposer
    extends Composer<_$StickDatabase, $HabitsTable> {
  $$HabitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get tiny =>
      $composableBuilder(column: $table.tiny, builder: (column) => column);

  GeneratedColumn<String> get why =>
      $composableBuilder(column: $table.why, builder: (column) => column);

  GeneratedColumn<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get emoji =>
      $composableBuilder(column: $table.emoji, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<QuitDayAnswer?, String> get quizQuitDay =>
      $composableBuilder(
        column: $table.quizQuitDay,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<QuitReason?, String> get quizReason =>
      $composableBuilder(
        column: $table.quizReason,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get lastWeeklyReplayDayNumber => $composableBuilder(
    column: $table.lastWeeklyReplayDayNumber,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get dayFourteenShown => $composableBuilder(
    column: $table.dayFourteenShown,
    builder: (column) => column,
  );
}

class $$HabitsTableTableManager
    extends
        RootTableManager<
          _$StickDatabase,
          $HabitsTable,
          Habit,
          $$HabitsTableFilterComposer,
          $$HabitsTableOrderingComposer,
          $$HabitsTableAnnotationComposer,
          $$HabitsTableCreateCompanionBuilder,
          $$HabitsTableUpdateCompanionBuilder,
          (Habit, BaseReferences<_$StickDatabase, $HabitsTable, Habit>),
          Habit,
          PrefetchHooks Function()
        > {
  $$HabitsTableTableManager(_$StickDatabase db, $HabitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HabitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HabitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HabitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> tiny = const Value.absent(),
                Value<String> why = const Value.absent(),
                Value<int> reminderMinutes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> emoji = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<QuitDayAnswer?> quizQuitDay = const Value.absent(),
                Value<QuitReason?> quizReason = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int?> lastWeeklyReplayDayNumber = const Value.absent(),
                Value<bool> dayFourteenShown = const Value.absent(),
              }) => HabitsCompanion(
                id: id,
                name: name,
                tiny: tiny,
                why: why,
                reminderMinutes: reminderMinutes,
                createdAt: createdAt,
                emoji: emoji,
                templateId: templateId,
                quizQuitDay: quizQuitDay,
                quizReason: quizReason,
                archived: archived,
                position: position,
                lastWeeklyReplayDayNumber: lastWeeklyReplayDayNumber,
                dayFourteenShown: dayFourteenShown,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> tiny = const Value.absent(),
                required String why,
                required int reminderMinutes,
                required DateTime createdAt,
                Value<String> emoji = const Value.absent(),
                Value<String?> templateId = const Value.absent(),
                Value<QuitDayAnswer?> quizQuitDay = const Value.absent(),
                Value<QuitReason?> quizReason = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int?> lastWeeklyReplayDayNumber = const Value.absent(),
                Value<bool> dayFourteenShown = const Value.absent(),
              }) => HabitsCompanion.insert(
                id: id,
                name: name,
                tiny: tiny,
                why: why,
                reminderMinutes: reminderMinutes,
                createdAt: createdAt,
                emoji: emoji,
                templateId: templateId,
                quizQuitDay: quizQuitDay,
                quizReason: quizReason,
                archived: archived,
                position: position,
                lastWeeklyReplayDayNumber: lastWeeklyReplayDayNumber,
                dayFourteenShown: dayFourteenShown,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HabitsTable, Habit>(table),
                  BaseReferences<_$StickDatabase, $HabitsTable, Habit>(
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

typedef $$HabitsTableProcessedTableManager =
    ProcessedTableManager<
      _$StickDatabase,
      $HabitsTable,
      Habit,
      $$HabitsTableFilterComposer,
      $$HabitsTableOrderingComposer,
      $$HabitsTableAnnotationComposer,
      $$HabitsTableCreateCompanionBuilder,
      $$HabitsTableUpdateCompanionBuilder,
      (Habit, BaseReferences<_$StickDatabase, $HabitsTable, Habit>),
      Habit,
      PrefetchHooks Function()
    >;
typedef $$AttemptsTableCreateCompanionBuilder = AttemptsCompanion Function({
  required int habitId,
  required int number,
  required String startDay,
  required int quitTarget,
  Value<int?> firstMissDay,
  Value<String?> resumedDay,
  Value<int?> finalDay,
  Value<String?> endedDay,
  Value<bool> wallCelebrated,
  Value<int> rowid,
});
typedef $$AttemptsTableUpdateCompanionBuilder = AttemptsCompanion Function({
  Value<int> habitId,
  Value<int> number,
  Value<String> startDay,
  Value<int> quitTarget,
  Value<int?> firstMissDay,
  Value<String?> resumedDay,
  Value<int?> finalDay,
  Value<String?> endedDay,
  Value<bool> wallCelebrated,
  Value<int> rowid,
});

class $$AttemptsTableFilterComposer
    extends Composer<_$StickDatabase, $AttemptsTable> {
  $$AttemptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startDay => $composableBuilder(
    column: $table.startDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quitTarget => $composableBuilder(
    column: $table.quitTarget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firstMissDay => $composableBuilder(
    column: $table.firstMissDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resumedDay => $composableBuilder(
    column: $table.resumedDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get finalDay => $composableBuilder(
    column: $table.finalDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endedDay => $composableBuilder(
    column: $table.endedDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wallCelebrated => $composableBuilder(
    column: $table.wallCelebrated,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AttemptsTableOrderingComposer
    extends Composer<_$StickDatabase, $AttemptsTable> {
  $$AttemptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startDay => $composableBuilder(
    column: $table.startDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quitTarget => $composableBuilder(
    column: $table.quitTarget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firstMissDay => $composableBuilder(
    column: $table.firstMissDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resumedDay => $composableBuilder(
    column: $table.resumedDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get finalDay => $composableBuilder(
    column: $table.finalDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endedDay => $composableBuilder(
    column: $table.endedDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wallCelebrated => $composableBuilder(
    column: $table.wallCelebrated,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AttemptsTableAnnotationComposer
    extends Composer<_$StickDatabase, $AttemptsTable> {
  $$AttemptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get habitId =>
      $composableBuilder(column: $table.habitId, builder: (column) => column);

  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get startDay =>
      $composableBuilder(column: $table.startDay, builder: (column) => column);

  GeneratedColumn<int> get quitTarget => $composableBuilder(
    column: $table.quitTarget,
    builder: (column) => column,
  );

  GeneratedColumn<int> get firstMissDay => $composableBuilder(
    column: $table.firstMissDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resumedDay => $composableBuilder(
    column: $table.resumedDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get finalDay =>
      $composableBuilder(column: $table.finalDay, builder: (column) => column);

  GeneratedColumn<String> get endedDay =>
      $composableBuilder(column: $table.endedDay, builder: (column) => column);

  GeneratedColumn<bool> get wallCelebrated => $composableBuilder(
    column: $table.wallCelebrated,
    builder: (column) => column,
  );
}

class $$AttemptsTableTableManager
    extends
        RootTableManager<
          _$StickDatabase,
          $AttemptsTable,
          Attempt,
          $$AttemptsTableFilterComposer,
          $$AttemptsTableOrderingComposer,
          $$AttemptsTableAnnotationComposer,
          $$AttemptsTableCreateCompanionBuilder,
          $$AttemptsTableUpdateCompanionBuilder,
          (Attempt, BaseReferences<_$StickDatabase, $AttemptsTable, Attempt>),
          Attempt,
          PrefetchHooks Function()
        > {
  $$AttemptsTableTableManager(_$StickDatabase db, $AttemptsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttemptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttemptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttemptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> habitId = const Value.absent(),
                Value<int> number = const Value.absent(),
                Value<String> startDay = const Value.absent(),
                Value<int> quitTarget = const Value.absent(),
                Value<int?> firstMissDay = const Value.absent(),
                Value<String?> resumedDay = const Value.absent(),
                Value<int?> finalDay = const Value.absent(),
                Value<String?> endedDay = const Value.absent(),
                Value<bool> wallCelebrated = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttemptsCompanion(
                habitId: habitId,
                number: number,
                startDay: startDay,
                quitTarget: quitTarget,
                firstMissDay: firstMissDay,
                resumedDay: resumedDay,
                finalDay: finalDay,
                endedDay: endedDay,
                wallCelebrated: wallCelebrated,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int habitId,
                required int number,
                required String startDay,
                required int quitTarget,
                Value<int?> firstMissDay = const Value.absent(),
                Value<String?> resumedDay = const Value.absent(),
                Value<int?> finalDay = const Value.absent(),
                Value<String?> endedDay = const Value.absent(),
                Value<bool> wallCelebrated = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttemptsCompanion.insert(
                habitId: habitId,
                number: number,
                startDay: startDay,
                quitTarget: quitTarget,
                firstMissDay: firstMissDay,
                resumedDay: resumedDay,
                finalDay: finalDay,
                endedDay: endedDay,
                wallCelebrated: wallCelebrated,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AttemptsTable, Attempt>(table),
                  BaseReferences<_$StickDatabase, $AttemptsTable, Attempt>(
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

typedef $$AttemptsTableProcessedTableManager =
    ProcessedTableManager<
      _$StickDatabase,
      $AttemptsTable,
      Attempt,
      $$AttemptsTableFilterComposer,
      $$AttemptsTableOrderingComposer,
      $$AttemptsTableAnnotationComposer,
      $$AttemptsTableCreateCompanionBuilder,
      $$AttemptsTableUpdateCompanionBuilder,
      (Attempt, BaseReferences<_$StickDatabase, $AttemptsTable, Attempt>),
      Attempt,
      PrefetchHooks Function()
    >;
typedef $$CheckInsTableCreateCompanionBuilder = CheckInsCompanion Function({
  Value<int> id,
  required int habitId,
  required String day,
  required int attempt,
  required bool tiny,
});
typedef $$CheckInsTableUpdateCompanionBuilder = CheckInsCompanion Function({
  Value<int> id,
  Value<int> habitId,
  Value<String> day,
  Value<int> attempt,
  Value<bool> tiny,
});

class $$CheckInsTableFilterComposer
    extends Composer<_$StickDatabase, $CheckInsTable> {
  $$CheckInsTableFilterComposer({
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

  ColumnFilters<int> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempt => $composableBuilder(
    column: $table.attempt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get tiny => $composableBuilder(
    column: $table.tiny,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckInsTableOrderingComposer
    extends Composer<_$StickDatabase, $CheckInsTable> {
  $$CheckInsTableOrderingComposer({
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

  ColumnOrderings<int> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempt => $composableBuilder(
    column: $table.attempt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get tiny => $composableBuilder(
    column: $table.tiny,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckInsTableAnnotationComposer
    extends Composer<_$StickDatabase, $CheckInsTable> {
  $$CheckInsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get habitId =>
      $composableBuilder(column: $table.habitId, builder: (column) => column);

  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get attempt =>
      $composableBuilder(column: $table.attempt, builder: (column) => column);

  GeneratedColumn<bool> get tiny =>
      $composableBuilder(column: $table.tiny, builder: (column) => column);
}

class $$CheckInsTableTableManager
    extends
        RootTableManager<
          _$StickDatabase,
          $CheckInsTable,
          CheckIn,
          $$CheckInsTableFilterComposer,
          $$CheckInsTableOrderingComposer,
          $$CheckInsTableAnnotationComposer,
          $$CheckInsTableCreateCompanionBuilder,
          $$CheckInsTableUpdateCompanionBuilder,
          (CheckIn, BaseReferences<_$StickDatabase, $CheckInsTable, CheckIn>),
          CheckIn,
          PrefetchHooks Function()
        > {
  $$CheckInsTableTableManager(_$StickDatabase db, $CheckInsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckInsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckInsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckInsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> habitId = const Value.absent(),
                Value<String> day = const Value.absent(),
                Value<int> attempt = const Value.absent(),
                Value<bool> tiny = const Value.absent(),
              }) => CheckInsCompanion(
                id: id,
                habitId: habitId,
                day: day,
                attempt: attempt,
                tiny: tiny,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int habitId,
                required String day,
                required int attempt,
                required bool tiny,
              }) => CheckInsCompanion.insert(
                id: id,
                habitId: habitId,
                day: day,
                attempt: attempt,
                tiny: tiny,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CheckInsTable, CheckIn>(table),
                  BaseReferences<_$StickDatabase, $CheckInsTable, CheckIn>(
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

typedef $$CheckInsTableProcessedTableManager =
    ProcessedTableManager<
      _$StickDatabase,
      $CheckInsTable,
      CheckIn,
      $$CheckInsTableFilterComposer,
      $$CheckInsTableOrderingComposer,
      $$CheckInsTableAnnotationComposer,
      $$CheckInsTableCreateCompanionBuilder,
      $$CheckInsTableUpdateCompanionBuilder,
      (CheckIn, BaseReferences<_$StickDatabase, $CheckInsTable, CheckIn>),
      CheckIn,
      PrefetchHooks Function()
    >;
typedef $$ClipsTableCreateCompanionBuilder = ClipsCompanion Function({
  Value<int> id,
  required int habitId,
  required ClipType type,
  required String path,
  required int attempt,
  required DateTime recordedAt,
  required int dayNumber,
  required int durationMs,
});
typedef $$ClipsTableUpdateCompanionBuilder = ClipsCompanion Function({
  Value<int> id,
  Value<int> habitId,
  Value<ClipType> type,
  Value<String> path,
  Value<int> attempt,
  Value<DateTime> recordedAt,
  Value<int> dayNumber,
  Value<int> durationMs,
});

class $$ClipsTableFilterComposer
    extends Composer<_$StickDatabase, $ClipsTable> {
  $$ClipsTableFilterComposer({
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

  ColumnFilters<int> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ClipType, ClipType, String> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempt => $composableBuilder(
    column: $table.attempt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayNumber => $composableBuilder(
    column: $table.dayNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ClipsTableOrderingComposer
    extends Composer<_$StickDatabase, $ClipsTable> {
  $$ClipsTableOrderingComposer({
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

  ColumnOrderings<int> get habitId => $composableBuilder(
    column: $table.habitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempt => $composableBuilder(
    column: $table.attempt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayNumber => $composableBuilder(
    column: $table.dayNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ClipsTableAnnotationComposer
    extends Composer<_$StickDatabase, $ClipsTable> {
  $$ClipsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get habitId =>
      $composableBuilder(column: $table.habitId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ClipType, String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<int> get attempt =>
      $composableBuilder(column: $table.attempt, builder: (column) => column);

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dayNumber =>
      $composableBuilder(column: $table.dayNumber, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );
}

class $$ClipsTableTableManager
    extends
        RootTableManager<
          _$StickDatabase,
          $ClipsTable,
          Clip,
          $$ClipsTableFilterComposer,
          $$ClipsTableOrderingComposer,
          $$ClipsTableAnnotationComposer,
          $$ClipsTableCreateCompanionBuilder,
          $$ClipsTableUpdateCompanionBuilder,
          (Clip, BaseReferences<_$StickDatabase, $ClipsTable, Clip>),
          Clip,
          PrefetchHooks Function()
        > {
  $$ClipsTableTableManager(_$StickDatabase db, $ClipsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClipsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClipsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClipsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> habitId = const Value.absent(),
                Value<ClipType> type = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<int> attempt = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
                Value<int> dayNumber = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
              }) => ClipsCompanion(
                id: id,
                habitId: habitId,
                type: type,
                path: path,
                attempt: attempt,
                recordedAt: recordedAt,
                dayNumber: dayNumber,
                durationMs: durationMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int habitId,
                required ClipType type,
                required String path,
                required int attempt,
                required DateTime recordedAt,
                required int dayNumber,
                required int durationMs,
              }) => ClipsCompanion.insert(
                id: id,
                habitId: habitId,
                type: type,
                path: path,
                attempt: attempt,
                recordedAt: recordedAt,
                dayNumber: dayNumber,
                durationMs: durationMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClipsTable, Clip>(table),
                  BaseReferences<_$StickDatabase, $ClipsTable, Clip>(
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

typedef $$ClipsTableProcessedTableManager =
    ProcessedTableManager<
      _$StickDatabase,
      $ClipsTable,
      Clip,
      $$ClipsTableFilterComposer,
      $$ClipsTableOrderingComposer,
      $$ClipsTableAnnotationComposer,
      $$ClipsTableCreateCompanionBuilder,
      $$ClipsTableUpdateCompanionBuilder,
      (Clip, BaseReferences<_$StickDatabase, $ClipsTable, Clip>),
      Clip,
      PrefetchHooks Function()
    >;
typedef $$FlagsTableCreateCompanionBuilder = FlagsCompanion Function({
  Value<int> id,
  Value<HomeStyle> homeStyle,
  Value<CheckInMode> checkInMode,
  Value<bool> tipsSeen,
  Value<int?> selectedHabitId,
  Value<int?> freeHabitId,
  Value<bool> freeSwitchUsed,
  Value<ProSource?> proSource,
  Value<DateTime?> proCheckedAt,
  Value<bool> shareUsage,
  Value<String?> analyticsId,
  Value<bool> analyticsResetPending,
});
typedef $$FlagsTableUpdateCompanionBuilder = FlagsCompanion Function({
  Value<int> id,
  Value<HomeStyle> homeStyle,
  Value<CheckInMode> checkInMode,
  Value<bool> tipsSeen,
  Value<int?> selectedHabitId,
  Value<int?> freeHabitId,
  Value<bool> freeSwitchUsed,
  Value<ProSource?> proSource,
  Value<DateTime?> proCheckedAt,
  Value<bool> shareUsage,
  Value<String?> analyticsId,
  Value<bool> analyticsResetPending,
});

class $$FlagsTableFilterComposer
    extends Composer<_$StickDatabase, $FlagsTable> {
  $$FlagsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<HomeStyle, HomeStyle, String> get homeStyle =>
      $composableBuilder(
        column: $table.homeStyle,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<CheckInMode, CheckInMode, String>
  get checkInMode => $composableBuilder(
    column: $table.checkInMode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get tipsSeen => $composableBuilder(
    column: $table.tipsSeen,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get selectedHabitId => $composableBuilder(
    column: $table.selectedHabitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get freeHabitId => $composableBuilder(
    column: $table.freeHabitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get freeSwitchUsed => $composableBuilder(
    column: $table.freeSwitchUsed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ProSource?, ProSource, String> get proSource =>
      $composableBuilder(
        column: $table.proSource,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get proCheckedAt => $composableBuilder(
    column: $table.proCheckedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shareUsage => $composableBuilder(
    column: $table.shareUsage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get analyticsId => $composableBuilder(
    column: $table.analyticsId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get analyticsResetPending => $composableBuilder(
    column: $table.analyticsResetPending,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FlagsTableOrderingComposer
    extends Composer<_$StickDatabase, $FlagsTable> {
  $$FlagsTableOrderingComposer({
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

  ColumnOrderings<String> get homeStyle => $composableBuilder(
    column: $table.homeStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checkInMode => $composableBuilder(
    column: $table.checkInMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get tipsSeen => $composableBuilder(
    column: $table.tipsSeen,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get selectedHabitId => $composableBuilder(
    column: $table.selectedHabitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get freeHabitId => $composableBuilder(
    column: $table.freeHabitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get freeSwitchUsed => $composableBuilder(
    column: $table.freeSwitchUsed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get proSource => $composableBuilder(
    column: $table.proSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get proCheckedAt => $composableBuilder(
    column: $table.proCheckedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shareUsage => $composableBuilder(
    column: $table.shareUsage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get analyticsId => $composableBuilder(
    column: $table.analyticsId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get analyticsResetPending => $composableBuilder(
    column: $table.analyticsResetPending,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FlagsTableAnnotationComposer
    extends Composer<_$StickDatabase, $FlagsTable> {
  $$FlagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<HomeStyle, String> get homeStyle =>
      $composableBuilder(column: $table.homeStyle, builder: (column) => column);

  GeneratedColumnWithTypeConverter<CheckInMode, String> get checkInMode =>
      $composableBuilder(
        column: $table.checkInMode,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get tipsSeen =>
      $composableBuilder(column: $table.tipsSeen, builder: (column) => column);

  GeneratedColumn<int> get selectedHabitId => $composableBuilder(
    column: $table.selectedHabitId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get freeHabitId => $composableBuilder(
    column: $table.freeHabitId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get freeSwitchUsed => $composableBuilder(
    column: $table.freeSwitchUsed,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ProSource?, String> get proSource =>
      $composableBuilder(column: $table.proSource, builder: (column) => column);

  GeneratedColumn<DateTime> get proCheckedAt => $composableBuilder(
    column: $table.proCheckedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get shareUsage => $composableBuilder(
    column: $table.shareUsage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get analyticsId => $composableBuilder(
    column: $table.analyticsId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get analyticsResetPending => $composableBuilder(
    column: $table.analyticsResetPending,
    builder: (column) => column,
  );
}

class $$FlagsTableTableManager
    extends
        RootTableManager<
          _$StickDatabase,
          $FlagsTable,
          Flag,
          $$FlagsTableFilterComposer,
          $$FlagsTableOrderingComposer,
          $$FlagsTableAnnotationComposer,
          $$FlagsTableCreateCompanionBuilder,
          $$FlagsTableUpdateCompanionBuilder,
          (Flag, BaseReferences<_$StickDatabase, $FlagsTable, Flag>),
          Flag,
          PrefetchHooks Function()
        > {
  $$FlagsTableTableManager(_$StickDatabase db, $FlagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FlagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FlagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FlagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<HomeStyle> homeStyle = const Value.absent(),
                Value<CheckInMode> checkInMode = const Value.absent(),
                Value<bool> tipsSeen = const Value.absent(),
                Value<int?> selectedHabitId = const Value.absent(),
                Value<int?> freeHabitId = const Value.absent(),
                Value<bool> freeSwitchUsed = const Value.absent(),
                Value<ProSource?> proSource = const Value.absent(),
                Value<DateTime?> proCheckedAt = const Value.absent(),
                Value<bool> shareUsage = const Value.absent(),
                Value<String?> analyticsId = const Value.absent(),
                Value<bool> analyticsResetPending = const Value.absent(),
              }) => FlagsCompanion(
                id: id,
                homeStyle: homeStyle,
                checkInMode: checkInMode,
                tipsSeen: tipsSeen,
                selectedHabitId: selectedHabitId,
                freeHabitId: freeHabitId,
                freeSwitchUsed: freeSwitchUsed,
                proSource: proSource,
                proCheckedAt: proCheckedAt,
                shareUsage: shareUsage,
                analyticsId: analyticsId,
                analyticsResetPending: analyticsResetPending,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<HomeStyle> homeStyle = const Value.absent(),
                Value<CheckInMode> checkInMode = const Value.absent(),
                Value<bool> tipsSeen = const Value.absent(),
                Value<int?> selectedHabitId = const Value.absent(),
                Value<int?> freeHabitId = const Value.absent(),
                Value<bool> freeSwitchUsed = const Value.absent(),
                Value<ProSource?> proSource = const Value.absent(),
                Value<DateTime?> proCheckedAt = const Value.absent(),
                Value<bool> shareUsage = const Value.absent(),
                Value<String?> analyticsId = const Value.absent(),
                Value<bool> analyticsResetPending = const Value.absent(),
              }) => FlagsCompanion.insert(
                id: id,
                homeStyle: homeStyle,
                checkInMode: checkInMode,
                tipsSeen: tipsSeen,
                selectedHabitId: selectedHabitId,
                freeHabitId: freeHabitId,
                freeSwitchUsed: freeSwitchUsed,
                proSource: proSource,
                proCheckedAt: proCheckedAt,
                shareUsage: shareUsage,
                analyticsId: analyticsId,
                analyticsResetPending: analyticsResetPending,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FlagsTable, Flag>(table),
                  BaseReferences<_$StickDatabase, $FlagsTable, Flag>(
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

typedef $$FlagsTableProcessedTableManager =
    ProcessedTableManager<
      _$StickDatabase,
      $FlagsTable,
      Flag,
      $$FlagsTableFilterComposer,
      $$FlagsTableOrderingComposer,
      $$FlagsTableAnnotationComposer,
      $$FlagsTableCreateCompanionBuilder,
      $$FlagsTableUpdateCompanionBuilder,
      (Flag, BaseReferences<_$StickDatabase, $FlagsTable, Flag>),
      Flag,
      PrefetchHooks Function()
    >;

class $StickDatabaseManager {
  final _$StickDatabase _db;
  $StickDatabaseManager(this._db);
  $$HabitsTableTableManager get habits =>
      $$HabitsTableTableManager(_db, _db.habits);
  $$AttemptsTableTableManager get attempts =>
      $$AttemptsTableTableManager(_db, _db.attempts);
  $$CheckInsTableTableManager get checkIns =>
      $$CheckInsTableTableManager(_db, _db.checkIns);
  $$ClipsTableTableManager get clips =>
      $$ClipsTableTableManager(_db, _db.clips);
  $$FlagsTableTableManager get flags =>
      $$FlagsTableTableManager(_db, _db.flags);
}
