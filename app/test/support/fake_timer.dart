import 'dart:async';

import 'package:mismetas/features/timer/domain/focus_sound.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';
import 'package:mismetas/features/timer/domain/timer_alarm.dart';
import 'package:mismetas/features/timer/domain/timer_repository.dart';

class FakeTimerRepository implements TimerRepository {
  GoalTimer? saved;

  @override
  Future<GoalTimer?> current() async => saved;

  @override
  Future<void> save(GoalTimer timer) async => saved = timer;

  bool explained = false;
  FocusSound chosen = FocusSound.silence;

  @override
  Future<FocusSound> sound() async => chosen;

  @override
  Future<void> saveSound(FocusSound sound) async => chosen = sound;

  @override
  Future<bool> delayExplained() async => explained;

  @override
  Future<void> saveDelayExplained() async => explained = true;

  @override
  Future<void> clear() async => saved = null;
}

class FakeTimerAlarm implements TimerAlarm {
  /// Cuándo avisará Android, o nulo.
  DateTime? scheduled;
  int rings = 0;
  int requests = 0;
  bool punctual = true;
  final taps = StreamController<void>.broadcast(sync: true);

  @override
  Future<void> schedule(GoalTimer timer) async => scheduled = timer.endsAt;

  @override
  Future<void> cancel() async => scheduled = null;

  @override
  Future<void> ring() async => rings++;

  @override
  Future<void> askToNotify() async => requests++;

  @override
  Future<bool> isPunctual() async => punctual;

  @override
  Future<void> askToBePunctual() async => punctual = true;

  @override
  Stream<void> get opened => taps.stream;
}

class FakeSoundPlayer implements SoundPlayer {
  FocusSound playing = FocusSound.silence;
  bool disposed = false;

  @override
  Future<void> play(FocusSound sound) async => playing = sound;

  @override
  Future<void> stop() async => playing = FocusSound.silence;

  @override
  Future<void> dispose() async {
    disposed = true;
    playing = FocusSound.silence;
  }
}
