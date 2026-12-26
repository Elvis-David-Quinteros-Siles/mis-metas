import 'package:mismetas/features/reminders/domain/reminder_plan.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';

/// Los avisos del teléfono y sus permisos.
abstract interface class PhoneReminders {
  /// Deja programado solo lo que está en [plan].
  Future<void> replace(
    List<PlannedReminder> plan,
    PhoneReminderOptions options,
  );

  Future<bool> isAllowed();

  Future<bool> requestPermission();

  Future<bool> isExactAllowed();

  Future<bool> requestExact();

  /// La persona tocó un aviso con la app abierta.
  Stream<void> get opened;
}
