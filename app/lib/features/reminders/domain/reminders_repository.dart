import 'package:mismetas/features/reminders/domain/reminder_settings.dart';

abstract interface class RemindersRepository {
  Stream<ReminderSettings> watchSettings();

  /// Guarda el horario y lo deja listo para enviar al servidor.
  Future<void> saveSettings(ReminderSettings settings);

  Stream<PhoneReminderOptions> watchOptions();

  Future<void> saveOptions(PhoneReminderOptions options);

  /// Si la persona ya respondió a la explicación de los avisos (RF-06.2).
  Future<bool> wasOffered();

  Future<void> saveOffered();
}
