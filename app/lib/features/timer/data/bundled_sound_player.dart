import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:mismetas/features/timer/domain/focus_sound.dart';

class BundledSoundPlayer implements SoundPlayer {
  final _player = AudioPlayer();

  @override
  Future<void> play(FocusSound sound) async {
    final file = switch (sound) {
      FocusSound.silence => null,
      FocusSound.rain => 'lluvia',
      FocusSound.sea => 'mar',
    };
    if (file == null) return stop();
    await _player.setLoopMode(LoopMode.one);
    await _player.setAsset('assets/sounds/$file.wav');
    // Termina cuando deja de sonar: no se espera.
    unawaited(_player.play());
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}
