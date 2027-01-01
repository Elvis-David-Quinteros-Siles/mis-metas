import 'dart:convert';

import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/planner/data/planner_store.dart';

/// Una operación de la cola, con sus datos ya leídos.
class PendingOperation {
  PendingOperation(this.row)
    : payload = jsonDecode(row.payload) as Map<String, dynamic>;

  final PendingOperationRow row;

  /// Con los nombres del esquema GraphQL.
  final Map<String, dynamic> payload;

  /// Si cambia un día de una meta: marcarlo o sumar.
  bool get isCheckIn => row.type == 'recordCheckIn' || isAmount;

  bool get isAmount => row.type == 'addAmount';

  bool get isCreation => row.type == 'createGoal';

  bool get isReminders => row.type == 'updateReminders';

  bool get isRestDay => row.type == 'setRestDay';

  bool get isArea => row.type == 'saveArea';

  bool get isReward => row.type == 'saveReward';

  bool get isChallengeStart => row.type == 'startChallenge';

  bool get isChallengeEnd => row.type == 'endChallenge';

  bool get isNote => row.type == 'saveDayNote';

  bool get isReview => row.type == 'saveMonthReview';

  /// Escribir, abrir o quitar una carta.
  bool get isLetter => row.type.endsWith('Letter');

  bool get isWin => row.type == 'saveWin';

  /// Nulo si no es algo planeado.
  PlannerKind? get planned =>
      PlannerKind.values.where((k) => k.operation == row.type).firstOrNull;

  /// La meta grande que esta operación cambia, o la de su paso.
  String? get projectId => switch (planned) {
    PlannerKind.project => row.entityId,
    PlannerKind.step => payload['projectId'] as String,
    _ => null,
  };

  /// Si cambia la meta misma, y no algo suyo.
  bool get isGoal => row.type.endsWith('Goal');

  /// La foto, ya subida, que esta operación pone en la meta.
  String? get photoId => payload['photoId'] as String?;

  /// Lo que detiene si el servidor la rechaza: los cambios de la misma meta,
  /// de la misma meta grande, del mismo descanso, de la misma área o de los
  /// avisos.
  String get subject => goalId ?? projectId ?? row.entityId;

  /// El área que esta operación pone en la meta o en la meta grande.
  String? get areaId => payload['areaId'] as String?;

  /// Nulo en los horarios de los avisos, los descansos, las áreas, las notas, las
  /// revisiones, las cartas, «Lo logré» y lo planeado.
  String? get goalId => switch (row.type) {
    _ when planned != null || isLetter || isWin => null,
    'recordCheckIn' ||
    'addAmount' ||
    'saveReward' ||
    'startChallenge' => payload['goalId'] as String,
    'endChallenge' => row.entityId,
    'saveArea' => null,
    _ => payload['id'] as String?,
  };
}
