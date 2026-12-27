enum FocusSound { silence, rain, sea }

/// El sonido de fondo, en bucle y sin internet (RF-21.7).
abstract interface class SoundPlayer {
  Future<void> play(FocusSound sound);

  Future<void> stop();

  Future<void> dispose();
}
