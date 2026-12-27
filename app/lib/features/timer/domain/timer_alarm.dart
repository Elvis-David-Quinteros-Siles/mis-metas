import 'package:mismetas/features/timer/domain/goal_timer.dart';

/// Los avisos de Android para el temporizador.
abstract interface class TimerAlarm {
  /// Programa el aviso final y muestra la cuenta atrás.
  Future<void> schedule(GoalTimer timer, String goal);

  /// Quita la cuenta atrás y el aviso final.
  Future<void> cancel();

  /// Avisa ahora del final, si Android no lo hizo ya.
  Future<void> ring(String goal);
}
