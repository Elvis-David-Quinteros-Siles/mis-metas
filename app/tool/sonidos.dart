// Genera los sonidos de la app: lluvia, mar y la campana del final (P-30).
// Son propios, así que no dependen de ninguna licencia (S-72).
//
//   dart run tool/sonidos.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _rate = 22050;

/// Lo que se mezcla del final con el principio, para que no se note la vuelta.
const _seam = _rate * 2;

void main() {
  _save('assets/sounds/lluvia.wav', _loop(16, _rain));
  _save('assets/sounds/mar.wav', _loop(20, _sea));
  _save('android/app/src/main/res/raw/campana.wav', _bell());
}

typedef _Sound = Float64List Function(int samples, Random random);

/// Siempre el mismo resultado: el archivo solo cambia si cambia este guion.
Float64List _loop(int seconds, _Sound sound) {
  final length = seconds * _rate;
  final long = sound(length + _seam, Random(7));
  return Float64List.fromList([
    for (var i = 0; i < length; i++)
      if (i < _seam)
        // Con seno y coseno el volumen no baja en la unión.
        long[i] * sin(pi / 2 * i / _seam) +
            long[length + i] * cos(pi / 2 * i / _seam)
      else
        long[i],
  ]);
}

/// Un murmullo parejo con gotas sueltas.
Float64List _rain(int samples, Random random) {
  final out = Float64List(samples);
  var low = 0.0;
  var lower = 0.0;
  for (var i = 0; i < samples; i++) {
    final noise = random.nextDouble() * 2 - 1;
    low += 0.35 * (noise - low);
    lower += 0.02 * (noise - lower);
    out[i] = low - lower;
  }
  for (var drop = 0; drop < samples ~/ 500; drop++) {
    final start = random.nextInt(samples);
    final pitch = 900 + random.nextDouble() * 2200;
    final volume = 0.05 + random.nextDouble() * 0.2;
    for (var i = 0; i < 500 && start + i < samples; i++) {
      out[start + i] += volume * exp(-i / 90) * sin(2 * pi * pitch * i / _rate);
    }
  }
  return out;
}

/// Una ola cada 10 segundos, que rompe rápido y se va despacio.
Float64List _sea(int samples, Random random) {
  final out = Float64List(samples);
  var deep = 0.0;
  var foam = 0.0;
  for (var i = 0; i < samples; i++) {
    final noise = random.nextDouble() * 2 - 1;
    deep += 0.03 * (noise - deep);
    foam += 0.25 * (noise - foam);
    final phase = (i / _rate / 10) % 1;
    final wave = phase < 0.35
        ? pow(sin(pi / 2 * phase / 0.35), 2).toDouble()
        : pow(cos(pi / 2 * (phase - 0.35) / 0.65), 2).toDouble();
    out[i] = deep * (1.6 + 2 * wave) + foam * 0.9 * wave * wave;
  }
  return out;
}

/// Tres golpes suaves de campana.
Float64List _bell() {
  final out = Float64List(_rate * 4);
  const partials = [(1.0, 1.0, 1.4), (2.0, 0.5, 0.9), (3.01, 0.28, 0.5)];
  for (final (strike, tone) in [(0.0, 523.25), (0.55, 659.25), (1.1, 783.99)]) {
    final start = (strike * _rate).round();
    for (var i = start; i < out.length; i++) {
      final t = (i - start) / _rate;
      for (final (ratio, volume, life) in partials) {
        out[i] +=
            volume *
            min(1, t / 0.004) *
            exp(-t / life) *
            sin(2 * pi * tone * ratio * t);
      }
    }
  }
  // Se apaga del todo al final.
  for (var i = 0; i < _rate ~/ 2; i++) {
    out[out.length - 1 - i] *= i / (_rate / 2);
  }
  return out;
}

/// WAV de un canal y 16 bits, con el volumen máximo al 70 %.
void _save(String path, Float64List samples) {
  final peak = samples.fold(0.0, (most, s) => max(most, s.abs()));
  final bytes = ByteData(44 + samples.length * 2);
  void text(int at, String value) {
    for (final (i, code) in value.codeUnits.indexed) {
      bytes.setUint8(at + i, code);
    }
  }

  void number(int at, int value) => bytes.setUint32(at, value, Endian.little);
  void short(int at, int value) => bytes.setUint16(at, value, Endian.little);

  text(0, 'RIFF');
  number(4, bytes.lengthInBytes - 8);
  text(8, 'WAVEfmt ');
  number(16, 16);
  short(20, 1);
  short(22, 1);
  number(24, _rate);
  number(28, _rate * 2);
  short(32, 2);
  short(34, 16);
  text(36, 'data');
  number(40, samples.length * 2);
  for (final (i, sample) in samples.indexed) {
    bytes.setInt16(
      44 + i * 2,
      (sample / peak * 0.7 * 32767).round(),
      Endian.little,
    );
  }
  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
  stdout.writeln('$path: ${bytes.lengthInBytes ~/ 1024} KB');
}
