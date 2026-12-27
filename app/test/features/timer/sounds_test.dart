import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final sonido in ['lluvia', 'mar']) {
    test('rf21.7 «$sonido» viene en la app y se repite sin cortes', () {
      final bytes = File('assets/sounds/$sonido.wav').readAsBytesSync();
      final muestras = Int16List.sublistView(bytes, 44);
      final saltos = [
        for (var i = 1; i < muestras.length; i++)
          (muestras[i] - muestras[i - 1]).abs(),
      ];
      final mayor = saltos.reduce((a, b) => a > b ? a : b);
      // De la última a la primera no hay más salto que dentro del sonido.
      expect((muestras.first - muestras.last).abs(), lessThanOrEqualTo(mayor));
      double fuerza(int desde) {
        final parte = muestras.sublist(desde, desde + 11025);
        return parte.fold<double>(0, (s, m) => s + m.abs()) / parte.length;
      }

      final union = fuerza(0) / fuerza(muestras.length - 11025);
      expect(union, inInclusiveRange(0.7, 1.4));
    });
  }
}
