import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';

import '../support/fake_goals_repository.dart';
import '../support/fake_preferences.dart';
import '../support/goals.dart';
import '../support/pump_app.dart';

/// Cada sistema suaviza las letras un poco distinto.
class _Tolerant extends LocalFileComparator {
  _Tolerant(super.testFile);

  static const _allowed = 0.01;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _allowed) return true;
    throw FlutterError(await generateFailureOutput(result, golden, basedir));
  }
}

FakeGoalsRepository _metas() {
  final hoy = d('2026-12-25');
  return FakeGoalsRepository([
    TrackedGoal(
      goalOf(
        dayPart: DayPart.night,
        cue: 'Después de cenar',
        why: 'Me relaja antes de dormir',
        minimalVersion: '1 página',
      ),
      {d('2026-12-20'): CheckInStatus.done},
    ),
    TrackedGoal(
      goalOf(
        id: 'agua',
        text: 'Tomar un vaso de agua al despertar',
        dayPart: DayPart.morning,
      ),
      {
        for (var atras = 0; atras < 5; atras++)
          hoy.addDays(-atras): CheckInStatus.done,
      },
    ),
    TrackedGoal(
      goalOf(id: 'caminar', text: 'Caminar', createdOn: '2026-12-25'),
      const {},
    ),
  ]);
}

void main() {
  setUpAll(() async {
    goldenFileComparator = _Tolerant(
      (goldenFileComparator as LocalFileComparator).basedir.resolve(
        'accessibility_test.dart',
      ),
    );
    for (final (familia, archivo) in [
      ('Baloo 2', 'assets/fonts/Baloo2.ttf'),
      ('Nunito', 'assets/fonts/Nunito.ttf'),
    ]) {
      await (FontLoader(familia)..addFont(rootBundle.load(archivo))).load();
    }
    final iconos = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    );
    await (FontLoader(
      'MaterialIcons',
    )..addFont(iconos.readAsBytes().then(ByteData.sublistView))).load();
  });

  void pantallaPequena(WidgetTester tester, double texto) {
    tester.view
      ..physicalSize = const Size(720, 1440)
      ..devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = texto;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> cumpleLasGuias(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    // Con letra pequeña mide el borde suavizado y no su color. Los colores son
    // los mismos en cualquier tamaño, así que se mide al 200 %.
    if (tester.platformDispatcher.textScaleFactor == 2) {
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
  }

  for (final (nombre, tema, texto) in [
    ('claro', ThemeChoice.light, 1.0),
    ('oscuro', ThemeChoice.dark, 1.0),
    ('texto_200', ThemeChoice.light, 2.0),
    ('texto_200_oscuro', ThemeChoice.dark, 2.0),
  ]) {
    testWidgets('rnf03 las pantallas de metas son accesibles: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        _metas(),
        preferences: FakePreferences()..choice = tema,
      );
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('hoy_$nombre.png'),
      );

      await tester.tap(find.byTooltip('Ver «Leer»'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('detalle_$nombre.png'),
      );

      await tester.tap(find.byTooltip('Editar'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('formulario_$nombre.png'),
      );
      handle.dispose();
    });

    testWidgets('rnf03 vacío, regreso y Ajustes son accesibles: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        FakeGoalsRepository(),
        preferences: FakePreferences()..choice = tema,
      );
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('vacio_$nombre.png'),
      );
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('ajustes_$nombre.png'),
      );
      handle.dispose();
    });

    testWidgets('rnf03 el regreso es accesible: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        _metas(),
        preferences: FakePreferences()
          ..choice = tema
          ..opening = d('2026-12-20'),
      );
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('regreso_$nombre.png'),
      );
      handle.dispose();
    });
  }
}
