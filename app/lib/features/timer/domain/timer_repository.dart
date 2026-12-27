import 'package:mismetas/features/timer/domain/focus_sound.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';

/// El único temporizador, que vive solo en este teléfono (RF-21.8).
abstract interface class TimerRepository {
  Future<GoalTimer?> current();

  Future<void> save(GoalTimer timer);

  Future<void> clear();

  /// Si ya se explicó que el aviso puede llegar tarde (S-80).
  Future<bool> delayExplained();

  Future<void> saveDelayExplained();

  /// El último sonido de fondo elegido (RF-21.7).
  Future<FocusSound> sound();

  Future<void> saveSound(FocusSound sound);
}
