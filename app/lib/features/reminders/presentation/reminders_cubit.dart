import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/reminders/domain/reminder_use_cases.dart';

final class RemindersState extends Equatable {
  const RemindersState({
    this.settings = const ReminderSettings(),
    this.options = const PhoneReminderOptions(),
    this.allowed = true,
    this.offer = false,
  });

  final ReminderSettings settings;
  final PhoneReminderOptions options;

  /// Si Android permite mostrar los avisos.
  final bool allowed;

  /// Falta explicar para qué sirven y preguntar (RF-06.2).
  final bool offer;

  RemindersState copyWith({
    ReminderSettings? settings,
    PhoneReminderOptions? options,
    bool? allowed,
    bool? offer,
  }) => RemindersState(
    settings: settings ?? this.settings,
    options: options ?? this.options,
    allowed: allowed ?? this.allowed,
    offer: offer ?? this.offer,
  );

  @override
  List<Object?> get props => [settings, options, allowed, offer];
}

/// Mantiene los avisos del teléfono al día mientras hay una sesión.
class RemindersCubit extends Cubit<RemindersState> {
  RemindersCubit(this._reminders) : super(const RemindersState());

  final ReminderUseCases _reminders;
  final _subscriptions = <StreamSubscription<void>>[];
  List<TrackedGoal>? _goals;
  List<SpecialDate>? _dates;
  bool _active = false;
  bool _running = false;
  bool _again = false;

  Stream<void> get opened => _reminders.opened;

  void start() {
    if (_active) return;
    _active = true;
    _subscriptions
      ..add(
        _reminders.watchSettings().listen((settings) {
          emit(state.copyWith(settings: settings));
          unawaited(_program());
        }),
      )
      ..add(
        _reminders.watchOptions().listen((options) {
          emit(state.copyWith(options: options));
          unawaited(_program());
        }),
      )
      ..add(
        _reminders.watchGoals().listen((goals) {
          _goals = goals;
          unawaited(_program());
        }),
      )
      ..add(
        _reminders.watchDates().listen((dates) {
          _dates = dates;
          unawaited(_program());
        }),
      );
    unawaited(_checkPermission());
  }

  void stop() {
    if (!_active) return;
    _active = false;
    _cancelSubscriptions();
    _goals = null;
    _dates = null;
    emit(const RemindersState());
    unawaited(_program());
  }

  /// Al volver a la app pudo cambiar el día, la zona horaria o el permiso.
  void refresh() {
    if (!_active) return;
    unawaited(_checkPermission());
    unawaited(_program());
  }

  Future<void> save(ReminderSettings settings) =>
      _reminders.saveSettings(settings);

  Future<void> allow() async {
    final allowed = await _reminders.allow();
    if (!isClosed) emit(state.copyWith(allowed: allowed, offer: false));
  }

  Future<void> decline() async {
    await _reminders.decline();
    if (!isClosed) emit(state.copyWith(offer: false));
  }

  Future<void> showGoals({required bool show}) =>
      _reminders.showGoals(state.options, show: show);

  Future<bool> useExact({required bool exact}) =>
      _reminders.useExact(state.options, exact: exact);

  Future<void> _checkPermission() async {
    final allowed = await _reminders.isAllowed();
    final offer = !allowed && !await _reminders.wasOffered();
    if (_active) emit(state.copyWith(allowed: allowed, offer: offer));
  }

  /// Un solo cambio a la vez; si llegan otros mientras tanto, vale el último.
  Future<void> _program() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        if (!_active) {
          await _reminders.cancelAll();
        } else if ((_goals, _dates) case (final goals?, final dates?)) {
          await _reminders.program(goals, dates, state.settings, state.options);
        }
      } while (_again);
    } finally {
      _running = false;
    }
  }

  void _cancelSubscriptions() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }

  @override
  Future<void> close() {
    _active = false;
    _cancelSubscriptions();
    return super.close();
  }
}
