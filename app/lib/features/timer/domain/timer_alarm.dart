import 'package:mismetas/features/timer/domain/goal_timer.dart';

/// Los avisos de Android para el temporizador. No dicen de qué meta se trata
/// (RF-06.8).
abstract interface class TimerAlarm {
  /// Programa el aviso final y muestra la cuenta atrás.
  Future<void> schedule(GoalTimer timer);

  /// Quita la cuenta atrás y el aviso final.
  Future<void> cancel();

  /// Avisa ahora del final, si Android no lo hizo ya.
  Future<void> ring();

  /// Pide mostrar avisos si aún no se puede.
  Future<void> askToNotify();

  /// Si Android permite avisar a la hora exacta (S-80).
  Future<bool> isPunctual();

  Future<void> askToBePunctual();

  /// La persona tocó un aviso del temporizador con la app abierta.
  Stream<void> get opened;
}
