import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

import 'fake_http.dart';

/// Un servidor en memoria con las mismas reglas de sincronización que el real.
/// Varios teléfonos pueden usarlo a la vez.
class FakeServer {
  FakeServer(this.now);

  final DateTime Function() now;
  final goals = <String, Map<String, dynamic>>{};
  final checkIns = <String, Map<String, dynamic>>{};
  final restDays = <String, Map<String, dynamic>>{};
  final areas = <String, Map<String, dynamic>>{};
  final projects = <String, Map<String, dynamic>>{};
  final projectSteps = <String, Map<String, dynamic>>{};
  final tasks = <String, Map<String, dynamic>>{};
  final specialDates = <String, Map<String, dynamic>>{};
  final dayFocus = <String, Map<String, dynamic>>{};
  final dayNotes = <String, Map<String, dynamic>>{};
  final monthReviews = <String, Map<String, dynamic>>{};
  final letters = <String, Map<String, dynamic>>{};
  final wins = <String, Map<String, dynamic>>{};
  final purged = <String, int>{};
  final challenges = <String, Map<String, dynamic>>{};
  final rewards = <String, Map<String, dynamic>>{};
  Map<String, dynamic>? garden;
  final timeZones = <String>[];

  /// Operaciones recibidas, también las repetidas.
  final received = <({String id, String type})>[];
  final _applied = <String>{};
  Map<String, dynamic>? reminders;
  int revision = 0;
  int pageSize = 200;

  /// Aplica la próxima operación, pero su respuesta no llega.
  bool loseNextAnswer = false;

  /// Lo que responde a una operación, en lugar de aplicarla.
  final forced = <String, Map<String, dynamic>>{};

  /// Ocurre justo antes de responder.
  Future<void> Function(String type)? beforeAnswer;

  void forgetOperations() => _applied.clear();

  void connect(FakeHttp phone) => phone.routes
    ..['/graphql'] = _answer
    ..['/media'] = _upload
    ..['/media/'] = _photo;

  /// Fotos recibidas. [uploadStatus] permite rechazarlas.
  final photos = <String, Uint8List>{};
  int uploadStatus = 201;

  Future<(int, Object?)> _upload(RequestOptions request) async {
    if (uploadStatus != 201) return (uploadStatus, null);
    final body = latin1.decode(request.extra['body'] as List<int>);
    final start = body.indexOf('\r\n\r\n') + 4;
    final id = 'servidor-${photos.length + 1}';
    photos[id] = latin1.encode(
      body.substring(start, body.indexOf('\r\n--', start)),
    );
    await beforeAnswer?.call('media');
    if (loseNextAnswer) {
      loseNextAnswer = false;
      throw DioException.connectionError(
        requestOptions: request,
        reason: 'respuesta perdida',
      );
    }
    return (201, {'id': id});
  }

  Future<(int, Object?)> _photo(RequestOptions request) async {
    final photo = photos[request.path.split('/').last];
    return photo == null ? (404, null) : (200, photo);
  }

  void purge(String goalId) {
    goals.remove(goalId);
    challenges.removeWhere((_, c) => c['goalId'] == goalId);
    rewards.removeWhere((_, r) => r['goalId'] == goalId);
    final days = checkIns.values
        .where((c) => c['goalId'] == goalId && c['status'] != 'NONE')
        .length;
    checkIns.removeWhere((_, c) => c['goalId'] == goalId);
    purged[goalId] = ++revision;
    if (days == 0) return;
    garden = {
      'purgedDays': (garden?['purgedDays'] as int? ?? 0) + days,
      'revision': revision,
    };
  }

  Future<(int, Object?)> _answer(RequestOptions request) async {
    // Como en la red: solo viaja lo que se puede escribir en JSON.
    final body = jsonDecode(jsonEncode(request.data)) as Map<String, dynamic>;
    final query = body['query'] as String;
    final variables = body['variables'] as Map<String, dynamic>;
    final type = RegExp(r'\{\s*(\w+)').firstMatch(query)!.group(1)!;
    final result = switch (type) {
      'changes' => {
        'data': {type: _changes(variables['since'] as int)},
      },
      'updateTimeZone' => {
        'data': {type: _timeZone(variables['timeZone'] as String)},
      },
      _ => _operation(type, variables),
    };
    // Se escribe ahora: lo que cambie después no está en la respuesta.
    final text = jsonEncode(result);
    if (loseNextAnswer && type != 'updateTimeZone') {
      loseNextAnswer = false;
      throw DioException.connectionError(
        requestOptions: request,
        reason: 'respuesta perdida',
      );
    }
    await beforeAnswer?.call(type);
    return (200, jsonDecode(text));
  }

  Map<String, dynamic> _timeZone(String zone) {
    timeZones.add(zone);
    return {'timeZone': zone};
  }

  Map<String, dynamic> _operation(String type, Map<String, dynamic> variables) {
    final operationId = variables['operationId'] as String;
    received.add((id: operationId, type: type));
    if (forced[type] case final answer?) return answer;
    final input = (variables['input'] ?? variables) as Map<String, dynamic>;
    if (type == 'updateReminders') {
      if (_applied.add(operationId)) {
        reminders = {...input, 'revision': ++revision};
      }
      return {
        'data': {
          type: {'reminders': reminders, 'errors': <Object>[]},
        },
      };
    }
    if (type == 'setRestDay') {
      final date = input['localDate'] as String;
      if (_applied.add(operationId)) {
        restDays[date] = {...input, 'revision': ++revision};
      }
      return {
        'data': {
          type: {'restDay': restDays[date], 'errors': <Object>[]},
        },
      };
    }
    if (type == 'saveDayNote') {
      final date = input['localDate'] as String;
      final before = dayNotes[date];
      final isSame =
          before?['text'] == input['text'] && before?['mood'] == input['mood'];
      final isConflict =
          !_applied.contains(operationId) &&
          before != null &&
          !isSame &&
          before['revision'] != input['baseRevision'];
      if (!isConflict && !isSame && _applied.add(operationId)) {
        dayNotes[date] = {
          'localDate': date,
          'text': input['text'],
          'mood': input['mood'],
          'revision': ++revision,
        };
      }
      return {
        'data': {
          type: {
            'note': dayNotes[date],
            'errors': [
              if (isConflict) {'code': 'CONFLICT'},
            ],
          },
        },
      };
    }
    if (type == 'saveMonthReview') {
      final month = input['month'] as String;
      if (_applied.add(operationId)) {
        monthReviews[month] = {...input, 'revision': ++revision};
      }
      return {
        'data': {
          type: {'review': monthReviews[month], 'errors': <Object>[]},
        },
      };
    }
    if (type.endsWith('Letter')) {
      final (letter, error) = _letter(
        type,
        input,
        repeats: !_applied.add(operationId),
      );
      return {
        'data': {
          type: {
            'letter': letter,
            'errors': [
              if (error != null) {'code': error},
            ],
          },
        },
      };
    }
    if (type == 'saveWin') {
      final id = input['id'] as String;
      if (_applied.add(operationId)) {
        wins[id] = {
          ...input,
          if (input['removed'] == true) 'text': '',
          'revision': ++revision,
        };
      }
      return {
        'data': {
          type: {'win': wins[id], 'errors': <Object>[]},
        },
      };
    }
    if (type == 'saveArea') {
      final id = input['id'] as String;
      if (_applied.add(operationId)) {
        areas[id] = {...input, 'revision': ++revision};
      }
      return {
        'data': {
          type: {'area': areas[id], 'errors': <Object>[]},
        },
      };
    }
    if (_plannerTypes[type] case final name?) {
      final entity = _planner(type, input, repeats: !_applied.add(operationId));
      return {
        'data': {
          type: {
            name: entity,
            'errors': [
              if (entity == null) {'code': 'NOT_FOUND'},
            ],
          },
        },
      };
    }
    if (const {'saveReward', 'startChallenge', 'endChallenge'}.contains(type)) {
      final isReward = type == 'saveReward';
      final entity = _progress(
        type,
        input,
        repeats: !_applied.add(operationId),
      );
      return {
        'data': {
          type: {
            isReward ? 'reward' : 'challenge': entity,
            'errors': [
              if (entity == null) {'code': 'NOT_FOUND'},
            ],
          },
        },
      };
    }
    final isCheckIn = type == 'recordCheckIn' || type == 'addAmount';
    final goal = goals[isCheckIn ? input['goalId'] : input['id']];
    final repeated = _applied.contains(operationId);
    Map<String, dynamic> payload(
      Map<String, dynamic>? entity, [
      String? error,
    ]) => {
      'data': {
        type: {
          isCheckIn ? 'checkIn' : 'goal': entity,
          'errors': [
            if (error != null) {'code': error},
          ],
        },
      },
    };
    final areaId = input['areaId'] as String?;
    if (areaId != null &&
        !areas.containsKey(areaId) &&
        !Area.builtIn.any((a) => a.id == areaId)) {
      return payload(null, 'VALIDATION');
    }
    if (type == 'createGoal' && goal == null) {
      _applied.add(operationId);
      return payload(
        goals[input['id'] as String] = {
          for (final field in [
            'id', 'text', 'dayPart', 'cue', 'why', 'minimalVersion', //
          ])
            field: input[field],
          'photoId': null,
          'schedules': [
            {
              'effectiveFrom': input['effectiveFrom'],
              'days': input['days'],
              'weeklyTimes': input['weeklyTimes'],
            },
          ],
          'createdOn': input['effectiveFrom'],
          'deletedAt': null,
          'restartedOn': null,
          for (final field in ['target', 'unit', 'durationMinutes'])
            field: input[field],
          'important': input['important'] ?? false,
          'areaId': input['areaId'],
          'quitting': input['quitting'] ?? false,
          'ramp': input['ramp'],
          'revision': ++revision,
        },
      );
    }
    if (goal == null) return payload(null, 'NOT_FOUND');
    if ((input['quitting'] ?? goal['quitting']) == true &&
        [
          'target',
          'durationMinutes',
          'minimalVersion',
        ].any((f) => (input.containsKey(f) ? input[f] : goal[f]) != null)) {
      return payload(null, 'VALIDATION');
    }
    if (isCheckIn) {
      final key = '${input['goalId']} ${input['localDate']}';
      if (!repeated) {
        final before = checkIns[key];
        final record = _day(type, input, before, goal['target'] as int?);
        if (record == null) return payload(null, 'VALIDATION');
        checkIns[key] = {
          'goalId': input['goalId'],
          'localDate': input['localDate'],
          'status': record.status.name.toUpperCase(),
          'skipped': record.skipped,
          'amount': record.amount,
          'target': record.target,
          'reason': record.reason?.reason.wireName,
          'reasonText': record.reason?.text,
          'doneHour': record.hour,
          'id': before?['id'] ?? input['id'],
          'revision': ++revision,
        };
        _applied.add(operationId);
      }
      return payload(checkIns[key]);
    }
    if (repeated) return payload(goal);
    if (type == 'createGoal') return payload(goal, 'CONFLICT');
    if (type == 'updateGoal' && input['baseRevision'] != goal['revision']) {
      return payload(goal, 'CONFLICT');
    }
    if (input['photoId'] case final String id when !photos.containsKey(id)) {
      return payload(null, 'VALIDATION');
    }
    switch (type) {
      case 'updateGoal':
        if (input.containsKey('days')) {
          final from = input['effectiveFrom'] as String;
          final today = LocalDate.of(now());
          (goal['schedules'] as List)
            ..removeWhere((s) {
              final date = (s as Map)['effectiveFrom'] as String;
              return date == from || LocalDate.parse(date) > today;
            })
            ..add({
              'effectiveFrom': from,
              'days': input['days'],
              'weeklyTimes': input['weeklyTimes'],
            });
        }
        if (input['pause'] case final Map<String, dynamic> pause) {
          _pause(goal['schedules'] as List, pause);
        }
        for (final field in [
          'text',
          'dayPart',
          'cue',
          'why',
          'minimalVersion',
          'photoId',
          'restartedOn',
          'target',
          'unit',
          'durationMinutes',
          'important',
          'areaId',
          'quitting',
          'ramp',
        ]) {
          if (input.containsKey(field)) goal[field] = input[field];
        }
        final value = goal['target'] ?? goal['durationMinutes'];
        if (goal['ramp'] case {'to': final int to}
            when value == null || to <= (value as int)) {
          goal['ramp'] = null;
        }
      case 'deleteGoal':
        goal['deletedAt'] ??= now().toUtc().toIso8601String();
      case 'restoreGoal':
        goal['deletedAt'] = null;
    }
    goal['revision'] = ++revision;
    _applied.add(operationId);
    return payload(goal);
  }

  /// Las reglas del día son las de la app; las del servidor real se prueban en
  /// el servidor y en `test_servidor`.
  DayRecord? _day(
    String type,
    Map<String, dynamic> input,
    Map<String, dynamic>? before,
    int? goalTarget,
  ) {
    final record = before == null
        ? const DayRecord()
        : DayRecord(
            status: CheckInStatus.values.byName(
              (before['status'] as String).toLowerCase(),
            ),
            skipped: before['skipped'] as bool,
            amount: before['amount'] as int,
            target: before['target'] as int?,
            reason: reasonOf(
              before['reason'] as String?,
              before['reasonText'] as String?,
            ),
            hour: before['doneHour'] as int?,
          );
    final isPast =
        LocalDate.parse(input['localDate'] as String) < LocalDate.of(now());
    final target = isPast ? record.target ?? goalTarget : goalTarget;
    final hour = input['doneHour'] as int?;
    if (type == 'recordCheckIn') {
      return record.mark(
        CheckInStatus.values.byName((input['status'] as String).toLowerCase()),
        skipped: input['skipped'] as bool? ?? false,
        target: target,
        reason: reasonOf(
          input['reason'] as String?,
          input['reasonText'] as String?,
        ),
        hour: hour,
      );
    }
    return target == null
        ? null
        : record.add(input['delta'] as int, target, hour: hour);
  }

  /// Escribir no cambia una que ya existe; abrir y quitar no tienen vuelta atrás.
  (Map<String, dynamic>?, String?) _letter(
    String type,
    Map<String, dynamic> input, {
    required bool repeats,
  }) {
    final id = input['id'] as String;
    final letter = letters[id];
    if (type == 'writeLetter') {
      if (letter != null) return (letter, repeats ? null : 'CONFLICT');
      return (
        letters[id] = {
          ...input,
          'openedOn': null,
          'removed': false,
          'revision': ++revision,
        },
        null,
      );
    }
    if (letter == null) return (null, 'NOT_FOUND');
    if (repeats || letter['removed'] == true) return (letter, null);
    if (type == 'removeLetter') {
      letter
        ..['text'] = ''
        ..['removed'] = true
        ..['revision'] = ++revision;
    } else if (letter['openedOn'] == null) {
      final openedOn = input['openedOn'] as String;
      if (openedOn.compareTo(letter['openOn'] as String) < 0) {
        return (null, 'VALIDATION');
      }
      letter
        ..['openedOn'] = openedOn
        ..['revision'] = ++revision;
    }
    return (letter, null);
  }

  static const _plannerTypes = {
    'saveProject': 'project',
    'saveProjectStep': 'step',
    'saveTask': 'task',
    'saveSpecialDate': 'specialDate',
    'setDayFocus': 'dayFocus',
  };

  Map<String, dynamic>? _planner(
    String type,
    Map<String, dynamic> input, {
    required bool repeats,
  }) {
    final (table, field) = switch (type) {
      'saveProject' => (projects, 'id'),
      'saveProjectStep' => (projectSteps, 'id'),
      'saveTask' => (tasks, 'id'),
      'saveSpecialDate' => (specialDates, 'id'),
      _ => (dayFocus, 'localDate'),
    };
    final key = input[field] as String;
    // Una meta grande quitada no vuelve (S-133).
    if (repeats || (type == 'saveProject' && table[key]?['removed'] == true)) {
      return table[key];
    }
    if (type == 'saveProjectStep' &&
        projects[input['projectId']]?['removed'] != false) {
      return null;
    }
    Map<String, dynamic> emptied(Map<String, dynamic> row) => {
      ...row,
      if (row.containsKey('name')) 'name': '',
      if (row.containsKey('why')) 'why': null,
      if (row.containsKey('text')) 'text': '',
    };
    table[key] = {
      if (input['removed'] == true) ...emptied(input) else ...input,
      'revision': ++revision,
    };
    if (type == 'saveProject' && input['removed'] == true) {
      for (final step in projectSteps.values.where(
        (s) => s['projectId'] == key && s['removed'] == false,
      )) {
        step
          ..['text'] = ''
          ..['removed'] = true
          ..['revision'] = ++revision;
      }
    }
    return table[key];
  }

  Map<String, dynamic>? _progress(
    String type,
    Map<String, dynamic> input, {
    required bool repeats,
  }) {
    if (type == 'endChallenge') {
      final challenge = challenges[input['id']];
      if (challenge != null && challenge['end'] == null && !repeats) {
        challenge
          ..['end'] = input['end']
          ..['endedOn'] = input['endedOn']
          ..['revision'] = ++revision;
      }
      return challenge;
    }
    if (!goals.containsKey(input['goalId'])) return null;
    if (type == 'startChallenge') {
      final active = challenges.values
          .where((c) => c['goalId'] == input['goalId'] && c['end'] == null)
          .firstOrNull;
      if (active != null) return active..['revision'] = ++revision;
      return challenges[input['id'] as String] = {
        ...input,
        'endedOn': null,
        'end': null,
        'revision': ++revision,
      };
    }
    final challengeId = input['challengeId'];
    if (challengeId != null && !challenges.containsKey(challengeId)) {
      return null;
    }
    final key = '${challengeId ?? '${input['goalId']} ${input['milestone']}'}';
    if (repeats) return rewards[key];
    return rewards[key] = {
      ...input,
      'id': rewards[key]?['id'] ?? input['id'],
      'revision': ++revision,
    };
  }

  Map<String, Map<String, Map<String, dynamic>>> get _simpleTables => {
    'projects': projects,
    'projectSteps': projectSteps,
    'tasks': tasks,
    'specialDates': specialDates,
    'dayFocus': dayFocus,
    'dayNotes': dayNotes,
    'monthReviews': monthReviews,
    'letters': letters,
    'wins': wins,
  };

  Map<String, dynamic> _changes(int since) {
    final revisions = [
      ...goals.values.map((g) => g['revision'] as int),
      ...checkIns.values.map((c) => c['revision'] as int),
      ...restDays.values.map((r) => r['revision'] as int),
      ...areas.values.map((a) => a['revision'] as int),
      for (final table in _simpleTables.values)
        ...table.values.map((p) => p['revision'] as int),
      ...challenges.values.map((c) => c['revision'] as int),
      ...rewards.values.map((r) => r['revision'] as int),
      ...purged.values,
      ?reminders?['revision'] as int?,
    ].where((r) => r > since).toList()..sort();
    final page = revisions.take(pageSize);
    final last = page.isEmpty ? since : page.last;
    bool isIn(int r) => r > since && r <= last;
    return {
      'goals': [...goals.values.where((g) => isIn(g['revision'] as int))],
      'checkIns': [...checkIns.values.where((c) => isIn(c['revision'] as int))],
      'restDays': [...restDays.values.where((r) => isIn(r['revision'] as int))],
      'areas': [...areas.values.where((a) => isIn(a['revision'] as int))],
      for (final MapEntry(:key, :value) in _simpleTables.entries)
        key: [...value.values.where((p) => isIn(p['revision'] as int))],
      'challenges': [
        ...challenges.values.where((c) => isIn(c['revision'] as int)),
      ],
      'rewards': [...rewards.values.where((r) => isIn(r['revision'] as int))],
      'garden': isIn(garden?['revision'] as int? ?? 0) ? garden : null,
      'reminders': isIn(reminders?['revision'] as int? ?? 0) ? reminders : null,
      'purgedGoalIds': [
        for (final MapEntry(:key, :value) in purged.entries)
          if (isIn(value)) key,
      ],
      'nextRevision': last,
      'hasMore': revisions.length > pageSize,
    };
  }

  /// La misma regla que el servidor, con sus propias palabras.
  static void _pause(List<dynamic> schedules, Map<String, dynamic> pause) {
    final from = LocalDate.parse(pause['from'] as String);
    LocalDate dateOf(Object? s) =>
        LocalDate.parse((s! as Map)['effectiveFrom'] as String);
    List<dynamic> daysOf(Object? s) => (s! as Map)['days'] as List;
    final planned =
        ([...schedules]..sort((a, b) => dateOf(a).compareTo(dateOf(b))))
                .lastWhere((s) => daysOf(s).isNotEmpty)
            as Map<String, dynamic>;
    final until = pause['until'] as String?;
    final back = until == null
        ? '9999-12-31'
        : '${LocalDate.parse(until).addDays(1)}';
    schedules
      ..removeWhere((s) => dateOf(s) >= from)
      ..add({'effectiveFrom': '$from', 'days': <String>[]})
      ..add({...planned, 'effectiveFrom': back});
  }
}
