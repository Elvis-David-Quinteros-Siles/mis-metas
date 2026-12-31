import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Regla 2 de la constitución: el dominio es Dart puro.
final _permitidos = RegExp(
  r'''^(import|export)\s+['"](dart:(core|async|collection|convert|math)|package:equatable/|package:mismetas/(core/result|features/\w+/domain/)|(?!dart:|package:)(?!.*\b(data|presentation)/))''',
);

List<String> importacionesProhibidas(String codigo) => codigo
    .split('\n')
    .map((l) => l.trim())
    .where((l) => l.startsWith(RegExp(r'(import|export)\s')))
    .where((l) => !_permitidos.hasMatch(l))
    .toList();

void main() {
  test('t004 el dominio no importa Flutter, Drift, GraphQL ni otras capas', () {
    final dominio = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.replaceAll(r'\', '/').contains('/domain/'))
        .where((f) => f.path.endsWith('.dart'));

    for (final archivo in dominio) {
      expect(
        importacionesProhibidas(archivo.readAsStringSync()),
        isEmpty,
        reason: archivo.path,
      );
    }
  });

  test('rf17.5 el progreso y el mes se calculan sin usar la red', () {
    final red = RegExp('package:(dio|graphql)/|core/network|features/sync/');
    final archivos = [
      for (final carpeta in ['progress', 'month', 'goals/domain'])
        ...Directory('lib/features/$carpeta')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart')),
    ];
    expect(archivos, isNotEmpty);
    for (final archivo in archivos) {
      final importa = archivo.readAsLinesSync().where(
        (l) => l.startsWith('import') && red.hasMatch(l),
      );
      expect(importa, isEmpty, reason: archivo.path);
    }
  });

  test('t004 la regla detecta importaciones incorrectas', () {
    for (final linea in [
      "import 'package:flutter/widgets.dart';",
      "import 'package:drift/drift.dart';",
      "import 'package:graphql/client.dart';",
      "import 'package:injectable/injectable.dart';",
      "import 'package:mismetas/features/goals/data/goal_dto.dart';",
      "import '../data/goal_dto.dart';",
      "import 'dart:io';",
    ]) {
      expect(importacionesProhibidas(linea), hasLength(1), reason: linea);
    }
    for (final linea in [
      "import 'dart:math';",
      "import 'package:equatable/equatable.dart';",
      "import 'package:mismetas/features/goals/domain/goal.dart';",
      "import 'goal.dart';",
    ]) {
      expect(importacionesProhibidas(linea), isEmpty, reason: linea);
    }
  });
}
