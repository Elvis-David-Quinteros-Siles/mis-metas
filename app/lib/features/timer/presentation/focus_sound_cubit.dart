import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/features/timer/domain/focus_sound.dart';
import 'package:mismetas/features/timer/domain/timer_repository.dart';

/// El sonido elegido. Suena mientras el tiempo corre y el modo enfoque está a
/// la vista (S-81).
class FocusSoundCubit extends Cubit<FocusSound> {
  FocusSoundCubit(this._repository, this._player) : super(FocusSound.silence);

  final TimerRepository _repository;
  final SoundPlayer _player;
  FocusSound _playing = FocusSound.silence;
  bool _running = false;
  bool _visible = true;
  bool _applying = false;

  Future<void> load() async {
    final sound = await _repository.sound();
    if (isClosed) return;
    emit(sound);
    await _apply();
  }

  Future<void> choose(FocusSound sound) async {
    emit(sound);
    await _apply();
    await _repository.saveSound(sound);
  }

  Future<void> setRunning({required bool running}) {
    _running = running;
    return _apply();
  }

  Future<void> setVisible({required bool visible}) {
    _visible = visible;
    return _apply();
  }

  FocusSound get _wanted =>
      _running && _visible && !isClosed ? state : FocusSound.silence;

  /// Un cambio a la vez; si llegan otros mientras tanto, vale el último.
  Future<void> _apply() async {
    if (_applying) return;
    _applying = true;
    try {
      while (_playing != _wanted) {
        final next = _playing = _wanted;
        if (next == FocusSound.silence) {
          await _player.stop();
        } else {
          await _player.play(next);
        }
      }
    } on Exception {
      // Sin sonido, el tiempo sigue igual.
      _playing = FocusSound.silence;
    } finally {
      _applying = false;
    }
  }

  @override
  Future<void> close() async {
    await super.close();
    await _player.dispose();
  }
}
