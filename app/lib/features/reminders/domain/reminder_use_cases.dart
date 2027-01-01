import 'package:mismetas/features/goals/domain/goals_repository.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/reminders/domain/phone_reminders.dart';
import 'package:mismetas/features/reminders/domain/reminder_plan.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/reminders/domain/reminders_repository.dart';

class ReminderUseCases {
  const ReminderUseCases(
    this._repository,
    this._goals,
    this._planner,
    this._phone,
    this._now,
  );

  final RemindersRepository _repository;
  final GoalsRepository _goals;
  final PlannerRepository _planner;
  final PhoneReminders _phone;
  final DateTime Function() _now;

  Stream<List<TrackedGoal>> watchGoals() => _goals.watchGoals();
  Stream<List<SpecialDate>> watchDates() =>
      _planner.watch().map((planner) => planner.dates);
  Stream<ReminderSettings> watchSettings() => _repository.watchSettings();
  Stream<PhoneReminderOptions> watchOptions() => _repository.watchOptions();
  Stream<void> get opened => _phone.opened;

  Future<void> saveSettings(ReminderSettings settings) =>
      _repository.saveSettings(settings);

  Future<void> program(
    List<TrackedGoal> goals,
    List<SpecialDate> dates,
    ReminderSettings settings,
    PhoneReminderOptions options,
  ) async => _phone.replace(
    planReminders(goals, settings, _now(), dates: dates),
    PhoneReminderOptions(
      showGoals: options.showGoals,
      // Android puede retirar el permiso en cualquier momento.
      exact: options.exact && await _phone.isExactAllowed(),
    ),
  );

  Future<void> cancelAll() =>
      _phone.replace(const [], const PhoneReminderOptions());

  Future<bool> isAllowed() => _phone.isAllowed();

  Future<bool> wasOffered() => _repository.wasOffered();

  Future<bool> allow() async {
    final allowed = await _phone.requestPermission();
    await _repository.saveOffered();
    return allowed;
  }

  Future<void> decline() => _repository.saveOffered();

  Future<void> showGoals(PhoneReminderOptions current, {required bool show}) =>
      _repository.saveOptions(
        PhoneReminderOptions(showGoals: show, exact: current.exact),
      );

  /// Falso si se pidió la hora exacta y Android no la permite.
  Future<bool> useExact(
    PhoneReminderOptions current, {
    required bool exact,
  }) async {
    final granted =
        !exact || await _phone.isExactAllowed() || await _phone.requestExact();
    if (granted) {
      await _repository.saveOptions(
        PhoneReminderOptions(showGoals: current.showGoals, exact: exact),
      );
    }
    return granted;
  }
}
