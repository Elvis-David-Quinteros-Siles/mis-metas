import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/reminders/domain/reminders_repository.dart';

class RemindersRepositoryImpl implements RemindersRepository {
  const RemindersRepositoryImpl(this._db, this._newId);

  final AppDatabase _db;
  final String Function() _newId;

  @override
  Stream<ReminderSettings> watchSettings() => _db
      .select(_db.reminderRows)
      .watchSingleOrNull()
      .map((row) => row?.toDomain() ?? const ReminderSettings())
      .distinct();

  @override
  Future<void> saveSettings(ReminderSettings settings) => _db.transaction(
    () async {
      await _db.into(_db.reminderRows).insertOnConflictUpdate(settings.toRow());
      await _db
          .into(_db.pendingOperations)
          .insert(
            PendingOperationsCompanion.insert(
              operationId: _newId(),
              type: 'updateReminders',
              entityId: 'reminders',
              payload: jsonEncode(settings.toInput()),
            ),
          );
    },
  );

  @override
  Stream<PhoneReminderOptions> watchOptions() =>
      _db.select(_db.appStates).watch().map((rows) {
        bool isOn(StateKey key) =>
            rows.any((r) => r.key == key.name && r.value == 'true');
        return PhoneReminderOptions(
          showGoals: isOn(StateKey.reminderGoals),
          exact: isOn(StateKey.reminderExact),
        );
      }).distinct();

  @override
  Future<void> saveOptions(PhoneReminderOptions options) =>
      _db.transaction(() async {
        await _db.writeState(StateKey.reminderGoals, '${options.showGoals}');
        await _db.writeState(StateKey.reminderExact, '${options.exact}');
      });

  @override
  Future<bool> wasOffered() async =>
      await _db.readState(StateKey.reminderOffered) != null;

  @override
  Future<void> saveOffered() =>
      _db.writeState(StateKey.reminderOffered, 'true');
}

extension ReminderRowToDomain on ReminderRow {
  ReminderSettings toDomain() => ReminderSettings(
    morningTime: ReminderTime.parse(morningTime),
    morningEnabled: morningEnabled,
    eveningTime: ReminderTime.parse(eveningTime),
    eveningEnabled: eveningEnabled,
  );
}

extension ReminderSettingsToData on ReminderSettings {
  ReminderRowsCompanion toRow() => ReminderRowsCompanion.insert(
    id: const Value(0),
    morningTime: '$morningTime',
    morningEnabled: morningEnabled,
    eveningTime: '$eveningTime',
    eveningEnabled: eveningEnabled,
  );

  Map<String, Object?> toInput() => {
    'morningTime': '$morningTime',
    'morningEnabled': morningEnabled,
    'eveningTime': '$eveningTime',
    'eveningEnabled': eveningEnabled,
  };
}

ReminderSettings remindersOfJson(Map<String, dynamic> json) => ReminderSettings(
  morningTime: ReminderTime.parse(json['morningTime'] as String),
  morningEnabled: json['morningEnabled'] as bool,
  eveningTime: ReminderTime.parse(json['eveningTime'] as String),
  eveningEnabled: json['eveningEnabled'] as bool,
);
