import 'dart:async';

import 'package:mismetas/features/reminders/domain/phone_reminders.dart';
import 'package:mismetas/features/reminders/domain/reminder_plan.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/reminders/domain/reminders_repository.dart';

class FakePhoneReminders implements PhoneReminders {
  List<PlannedReminder> plan = const [];
  PhoneReminderOptions? options;
  int replacements = 0;
  bool allowed = true;
  bool exactAllowed = false;

  /// Lo que responde la persona cuando Android pregunta.
  bool answer = true;
  int requests = 0;
  final taps = StreamController<void>.broadcast(sync: true);

  @override
  Future<void> replace(
    List<PlannedReminder> plan,
    PhoneReminderOptions options,
  ) async {
    replacements++;
    this.plan = plan;
    this.options = options;
  }

  @override
  Future<bool> isAllowed() async => allowed;

  @override
  Future<bool> requestPermission() async {
    requests++;
    return allowed = answer;
  }

  @override
  Future<bool> isExactAllowed() async => exactAllowed;

  @override
  Future<bool> requestExact() async => exactAllowed = answer;

  @override
  Stream<void> get opened => taps.stream;
}

class FakeReminders implements RemindersRepository {
  ReminderSettings settings = const ReminderSettings();
  PhoneReminderOptions options = const PhoneReminderOptions();
  bool offered = false;
  final _changes = StreamController<void>.broadcast(sync: true);

  Stream<T> _watch<T>(T Function() read) => Stream.multi((listener) {
    listener.add(read());
    final changes = _changes.stream.listen((_) => listener.add(read()));
    listener.onCancel = () => unawaited(changes.cancel());
  });

  @override
  Stream<ReminderSettings> watchSettings() => _watch(() => settings);

  @override
  Future<void> saveSettings(ReminderSettings value) async {
    settings = value;
    _changes.add(null);
  }

  @override
  Stream<PhoneReminderOptions> watchOptions() => _watch(() => options);

  @override
  Future<void> saveOptions(PhoneReminderOptions value) async {
    options = value;
    _changes.add(null);
  }

  @override
  Future<bool> wasOffered() async => offered;

  @override
  Future<void> saveOffered() async => offered = true;
}
