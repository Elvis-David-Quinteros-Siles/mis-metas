import 'dart:convert';

import 'package:mismetas/core/database/app_database.dart';

/// Una operación de la cola, con sus datos ya leídos.
class PendingOperation {
  PendingOperation(this.row)
    : payload = jsonDecode(row.payload) as Map<String, dynamic>;

  final PendingOperationRow row;

  /// Con los nombres del esquema GraphQL.
  final Map<String, dynamic> payload;

  bool get isCheckIn => row.type == 'recordCheckIn';

  bool get isCreation => row.type == 'createGoal';

  bool get isReminders => row.type == 'updateReminders';

  /// La foto, ya subida, que esta operación pone en la meta.
  String? get photoId => payload['photoId'] as String?;

  /// Nulo en los horarios de los avisos.
  String? get goalId => payload[isCheckIn ? 'goalId' : 'id'] as String?;
}
