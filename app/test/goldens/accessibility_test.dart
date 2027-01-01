import 'dart:io';
import 'dart:ui' show instantiateImageCodec;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/app.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/plant.dart';
import 'package:mismetas/features/progress/domain/reward.dart';
import 'package:mismetas/features/progress/presentation/progress_widgets.dart';
import 'package:mismetas/features/settings/domain/theme_choice.dart';

import '../support/fake_auth_repository.dart';
import '../support/fake_coach.dart';
import '../support/fake_companion.dart';
import '../support/fake_goals_repository.dart';
import '../support/fake_journal.dart';
import '../support/fake_planner.dart';
import '../support/fake_preferences.dart';
import '../support/fake_progress_repository.dart';
import '../support/fake_timer.dart';
import '../support/goals.dart';
import '../support/pump_app.dart';

typedef _Pixels = ({int width, Uint8List bytes});

/// Cada sistema suaviza los bordes de las letras un poco distinto. Solo cuentan
/// las manchas de 3 × 3 píxeles que cambian mucho: los bordes son más finos, y
/// un cambio de color, de lugar o de tamaño sí las deja.
class _Tolerant extends LocalFileComparator {
  _Tolerant(super.testFile);

  static const _strong = 48;

  /// Entre Windows y Linux se midió 0; un cuadro de 20 × 20 da 0,03 %.
  static const _allowed = 0.0002;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final expected = Uint8List.fromList(await getGoldenBytes(golden));
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      expected,
    );
    if (result.passed) return true;
    final a = await _pixels(imageBytes);
    final b = await _pixels(expected);
    if (a.bytes.length == b.bytes.length) {
      final share = _spots(a, b);
      if (share <= _allowed) return true;
      debugPrint('$golden: ${(share * 100).toStringAsFixed(3)} % muy distinto');
    }
    throw FlutterError(await generateFailureOutput(result, golden, basedir));
  }

  /// Parte de la imagen que ocupan los centros de esas manchas.
  static double _spots(_Pixels a, _Pixels b) {
    final width = a.width;
    final count = a.bytes.length ~/ 4;
    final strong = List.generate(count, (pixel) {
      final i = pixel * 4;
      return [0, 1, 2].any(
        (channel) =>
            (a.bytes[i + channel] - b.bytes[i + channel]).abs() > _strong,
      );
    });
    var spots = 0;
    for (var pixel = width; pixel < count - width; pixel++) {
      final column = pixel % width;
      if (!strong[pixel] || column == 0 || column == width - 1) continue;
      final isSpot = [
        -width,
        0,
        width,
      ].every((row) => [-1, 0, 1].every((side) => strong[pixel + row + side]));
      if (isSpot) spots++;
    }
    return spots / count;
  }

  static Future<_Pixels> _pixels(Uint8List png) async {
    final codec = await instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    final width = image.width;
    image.dispose();
    codec.dispose();
    return (width: width, bytes: data!.buffer.asUint8List());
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

List<PlannerItem> _planes() => [
  for (final (meta, nombre, area, fin, hechos, pasos) in [
    (
      'tesis',
      'Escribir mi tesis',
      1,
      d('2026-12-20'),
      3,
      [
        'Elegir el tema',
        'Hablar con mi tutora',
        'Buscar 10 libros',
        'Reunir las notas',
        'Escribir el primer capítulo',
      ],
    ),
    (
      'cuarto',
      'Arreglar el cuarto',
      4,
      null,
      1,
      ['Ordenar', 'Elegir la pintura', 'Pintar', 'Poner las cortinas'],
    ),
    ('carnet', 'Sacar el carnet', null, null, 1, ['Inscribirme']),
  ]) ...[
    Project(
      id: meta,
      name: nombre,
      areaId: area == null ? null : Area.builtIn[area].id,
      dueOn: fin,
      finishedOn: meta == 'carnet' ? d('2026-12-10') : null,
    ),
    for (final (i, paso) in pasos.indexed)
      ProjectStep(
        id: '$meta-$i',
        projectId: meta,
        text: paso,
        position: (i + 1) * 1024,
        plannedOn: switch (paso) {
          'Reunir las notas' => d('2026-12-25'),
          'Escribir el primer capítulo' => d('2027-01-15'),
          _ => null,
        },
        doneOn: i < hechos ? d('2026-12-10') : null,
      ),
  ],
];

/// Ocho metas con algunos días sueltos sin marcar.
FakeGoalsRepository _mes() {
  final hoy = d('2026-12-25');
  const metas = [
    ('Ahorrar 5 USD', {1, 2, 3, 4, 5, 6, 7}, 9),
    ('Leer 10 páginas', {1, 2, 3, 4, 5, 6, 7}, 11),
    ('Levantarme a las 6', {1, 2, 3, 4, 5}, 7),
    ('Entrenar', {1, 3, 5}, 8),
    ('Meditar', {1, 2, 3, 4, 5, 6, 7}, 5),
    ('Estudiar inglés', {1, 2, 3, 4, 5}, 9),
    ('Tomar agua', {1, 2, 3, 4, 5, 6, 7}, 40),
    ('Dormir temprano', {1, 2, 3, 4, 5, 6, 7}, 7),
  ];
  return FakeGoalsRepository([
    for (final (i, (texto, dias, cada)) in metas.indexed)
      TrackedGoal(
        goalOf(id: 'mes-$i', text: texto, days: dias),
        {
          for (var atras = i == 7 ? 1 : 0; atras < 25; atras++)
            if ((atras + i) % cada != 3)
              hoy.addDays(-atras): (atras + i) % 10 == 6
                  ? CheckInStatus.minimal
                  : CheckInStatus.done,
        },
        restDays: {d('2026-12-10')},
      ),
  ]);
}

/// Con el texto grande, lo de abajo no existe hasta que se llega a ello.
Future<void> _bajarYTocar(WidgetTester tester, Finder destino) async {
  await tester.scrollUntilVisible(
    destino,
    80,
    scrollable: find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(destino);
  await tester.pumpAndSettle();
  await tester.tap(destino);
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

      // Con letra grande queda más abajo.
      await tester.scrollUntilVisible(
        find.byTooltip('Ver «Leer»'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Lejos del botón «+».
      await tester.ensureVisible(find.byTooltip('Ver «Leer»'));
      await tester.pumpAndSettle();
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

    testWidgets('rnf03 los días difíciles son accesibles: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        _metas(),
        preferences: FakePreferences()..choice = tema,
      );
      Future<void> tocar(String boton) async {
        if (find.text(boton).evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            find.text(boton),
            200,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(find.text(boton).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(boton).first);
        await tester.pumpAndSettle();
      }

      Future<void> arriba() async {
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, 5000),
        );
        await tester.pumpAndSettle();
      }

      await tocar('¿Un día difícil?');
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('dificil_$nombre.png'),
      );
      await tocar('Descansar hoy');
      await arriba();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('descanso_$nombre.png'),
      );
      await tocar('Quitar el descanso');
      await tocar('¿Un día difícil?');
      await tocar('Hoy no puedo');
      await tocar('Listo');
      await tester.scrollUntilVisible(
        find.text('Hoy no'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(find.text('Hoy no')));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('hoy_no_$nombre.png'),
      );

      // Una meta apartada también se puede abrir.
      await tester.tap(find.byTooltip('Ver «Leer»'));
      await tester.pumpAndSettle();
      await tocar('Empezar de nuevo');
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('de_nuevo_$nombre.png'),
      );
      handle.dispose();
    });

    testWidgets('rnf03 los ritmos son accesibles: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final hoy = d('2026-12-25');
      Map<LocalDate, CheckInStatus> hechos(Iterable<int> atras) => {
        for (final dias in atras) hoy.addDays(-dias): CheckInStatus.done,
      };
      await pumpApp(
        tester,
        FakeGoalsRepository([
          TrackedGoal(
            goalOf(
              id: 'leer',
              measure: const Minutes(10),
              ramp: Ramp(to: 15, by: 5, since: d('2026-12-10')),
            ),
            hechos([1, 2, 3, 4, 5, 6, 7]),
          ),
          TrackedGoal(
            goalOf(id: 'nadar', text: 'Nadar', weeklyTimes: 3),
            hechos([2, 4, 8, 9, 10, 15, 16, 17]),
          ),
          TrackedGoal(
            goalOf(id: 'dulces', text: 'Comer dulces', quitting: true),
            hechos([1, 2, 3, 6, 7, 8, 9, 10, 11]),
          ),
          TrackedGoal(
            goalOf(id: 'correr', text: 'Correr', weeklyTimes: 2),
            hechos([1, 3]),
          ),
        ]),
        preferences: FakePreferences()..choice = tema,
      );

      Future<void> imagen(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('ritmos_${pantalla}_$nombre.png'),
        );
      }

      Future<void> ver(Finder que) async {
        if (que.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            que,
            150,
            scrollable: find.byType(Scrollable).last,
          );
        }
        await tester.ensureVisible(que);
        await tester.pumpAndSettle();
      }

      Future<void> tocar(Finder que) async {
        await ver(que);
        await tester.tap(que);
        await tester.pumpAndSettle();
      }

      Future<void> detalle(String meta, String pantalla) async {
        final boton = find.byTooltip('Ver «$meta»');
        await tester.scrollUntilVisible(
          boton,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tocar(boton);
        await imagen(pantalla);
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
      }

      await tester.scrollUntilVisible(
        find.text('Subir a 15'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await ver(find.text('Subir a 15'));
      // Con la pregunta a la vista, no solo los botones.
      await Scrollable.ensureVisible(
        tester.element(find.text('Subir a 15')),
        alignment: 0.8,
      );
      await tester.pumpAndSettle();
      await imagen('propuesta');
      await detalle('Leer', 'detalle_subir');
      await detalle('Nadar', 'detalle_semana');
      await detalle('Comer dulces', 'detalle_dejar');
      await tester.scrollUntilVisible(
        find.byTooltip('Ver «Correr»'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await ver(find.byTooltip('Ver «Correr»'));
      await imagen('hoy');

      await nuevaMeta(tester);
      await tocar(find.text('Veces por semana'));
      await imagen('formulario_semana');
      await tocar(find.text('Más detalles'));
      await tocar(find.text('Tiempo'));
      await tocar(find.text('Subir poco a poco'));
      await ver(find.byTooltip('Más: De cuánto en cuánto'));
      await Scrollable.ensureVisible(
        tester.element(find.byTooltip('Más: De cuánto en cuánto')),
        alignment: 0.8,
      );
      await tester.pumpAndSettle();
      await imagen('formulario_subir');
      await tocar(find.text('Dejar algo'));
      await imagen('formulario_dejar');
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Subir a 15'),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tocar(find.text('Subir a 15'));
      await imagen('celebracion');
      handle.dispose();
    });

    testWidgets('rnf03 las cantidades son accesibles: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final hoy = d('2026-12-25');
      await pumpApp(
        tester,
        FakeGoalsRepository([
          TrackedGoal(
            goalOf(
              id: 'agua',
              text: 'Tomar agua',
              measure: const Quantity(8, 'vasos'),
              important: true,
            ),
            const {},
            amounts: {hoy: (amount: 5, target: 8)},
          ),
          TrackedGoal(
            goalOf(
              id: 'paginas',
              text: 'Leer',
              measure: const Quantity(10, 'páginas'),
            ),
            {hoy: CheckInStatus.done},
            amounts: {hoy: (amount: 10, target: 10)},
          ),
          TrackedGoal(
            goalOf(id: 'meditar', text: 'Meditar', measure: const Minutes(20)),
            const {},
          ),
        ]),
        preferences: FakePreferences()
          ..choice = tema
          ..phrase = true,
      );
      Future<void> imagen(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> tocar(Finder destino) async {
        if (destino.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            destino,
            200,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await Scrollable.ensureVisible(tester.element(destino), alignment: 0.3);
        await tester.pumpAndSettle();
        await tester.tap(destino);
        await tester.pumpAndSettle();
      }

      await imagen('cantidades');
      await tocar(find.byTooltip('Cambiar la cantidad de «Tomar agua»'));
      await imagen('cantidad');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tocar(find.byTooltip('Ver «Tomar agua»'));
      await tester.tap(find.byTooltip('Editar'));
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.text('¿Cómo la cuentas?')),
      );
      await tester.pumpAndSettle();
      await imagen('como_contar');
      handle.dispose();
    });

    testWidgets('rnf03 el modo enfoque es accesible: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      var ahora = viernes;
      await pumpApp(
        tester,
        FakeGoalsRepository([
          TrackedGoal(
            goalOf(
              text: 'Meditar',
              measure: const Minutes(20),
              minimalVersion: '5 minutos',
              createdOn: '2026-12-25',
            ),
            const {},
          ),
        ]),
        now: () => ahora,
        preferences: FakePreferences()..choice = tema,
        alarm: FakeTimerAlarm()..punctual = false,
      );
      Future<void> pasan(Duration tiempo) async {
        ahora = ahora.add(tiempo);
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      }

      Future<void> imagen(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> tocar(Finder destino) async {
        if (destino.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            destino,
            200,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(destino);
        await tester.pumpAndSettle();
        await tester.tap(destino);
        await tester.pumpAndSettle();
      }

      await tocar(find.byTooltip('Empezar el tiempo de «Meditar»'));
      await imagen('enfoque_tarde');
      await tocar(find.text('Ahora no'));
      await pasan(const Duration(minutes: 7, seconds: 30));
      await imagen('enfoque');
      await tocar(find.text('Terminar'));
      await imagen('enfoque_contar');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await imagen('hoy_tiempo');
      await tocar(find.byTooltip('Ver el tiempo de «Meditar»'));
      await tocar(find.text('Seguir'));
      await pasan(const Duration(minutes: 13));
      await imagen('enfoque_final');
      handle.dispose();
    });

    testWidgets('rnf03 Tu mes es accesible: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        _mes(),
        preferences: FakePreferences()..choice = tema,
      );
      await tester.tap(find.text('Tu mes'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('mes_$nombre.png'),
      );

      await tester.scrollUntilVisible(find.text('Por día'), 200);
      await tester.ensureVisible(find.text('Por día'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Por día'));
      await tester.pumpAndSettle();
      // Desde el selector y no una distancia fija: lo de arriba puede medir un
      // píxel más en otro sistema.
      await Scrollable.ensureVisible(tester.element(find.text('Por día')));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('mes_dia_$nombre.png'),
      );
      handle.dispose();
    });

    testWidgets('rnf03 la planta, los premios y los retos: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final hoy = d('2026-12-25');
      final metas = FakeGoalsRepository([
        TrackedGoal(
          goalOf(id: 'agua', text: 'Tomar un vaso de agua al despertar'),
          {
            for (var atras = 1; atras <= 132; atras++)
              hoy.addDays(-atras): CheckInStatus.done,
          },
        ),
        TrackedGoal(goalOf(id: 'leer', text: 'Leer antes de dormir'), {
          for (var atras = 1; atras <= 29; atras++)
            hoy.addDays(-atras): CheckInStatus.done,
        }),
      ]);
      await pumpApp(
        tester,
        metas,
        preferences: FakePreferences()..choice = tema,
        progress: FakeProgressRepository(
          metas,
          challenges: [
            Challenge(
              id: 'reto-1',
              goalId: 'leer',
              days: 21,
              startedOn: hoy.addDays(-12),
            ),
          ],
          rewards: [
            const Reward(
              id: 'p-1',
              goalId: 'agua',
              milestone: 100,
              text: 'Una tarde de cine',
            ),
            const Reward(
              id: 'p-2',
              goalId: 'leer',
              milestone: 30,
              text: 'Un libro nuevo',
            ),
            const Reward(
              id: 'p-3',
              goalId: 'leer',
              challengeId: 'reto-1',
              text: 'Desayuno especial',
            ),
          ],
        ),
      );
      Future<void> tocar(Finder destino) async {
        if (destino.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            destino,
            200,
            scrollable: find.byType(Scrollable).first,
          );
        }
        // Lejos del botón «+».
        await Scrollable.ensureVisible(tester.element(destino), alignment: 0.3);
        await tester.pumpAndSettle();
        await tester.tap(destino);
        await tester.pumpAndSettle();
      }

      Future<void> imagen(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> atras() async {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }

      await tocar(find.byTooltip('Ver «Tomar un vaso de agua al despertar»'));
      await tocar(find.text('Empezar un reto'));
      await imagen('reto_nuevo');
      await atras();
      await atras();

      await tocar(find.byTooltip('Ver «Leer antes de dormir»'));
      await Scrollable.ensureVisible(
        tester.element(find.text('Reto de 21 días')),
      );
      await tester.pumpAndSettle();
      await imagen('reto');
      await tocar(find.byTooltip('Opciones del reto'));
      await cumpleLasGuias(tester);
      await tester.tap(find.text('Cambiar el premio'));
      await tester.pumpAndSettle();
      await imagen('premio');
      await atras();
      await atras();

      await tester.tap(find.text('Tu mes'));
      await tester.pumpAndSettle();
      await tocar(find.textContaining('Tu planta'));
      await imagen('planta');
      await Scrollable.ensureVisible(tester.element(find.text('Tus logros')));
      await tester.pumpAndSettle();
      await imagen('logros');
      await atras();

      await tester.tap(find.text('Hoy'));
      await tester.pumpAndSettle();
      await tocar(find.text('Leer antes de dormir'));
      expect(find.text('¡30 días!'), findsOneWidget);
      await imagen('celebracion');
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
      await tester.scrollUntilVisible(find.text('Avisos'), 200);
      await tester.ensureVisible(find.text('Avisos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Avisos'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('avisos_$nombre.png'),
      );
      handle.dispose();
    });

    testWidgets('rnf03 «Borradas» es accesible: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        FakeGoalsRepository([
          for (final (i, (nombre, dia)) in [
            ('Caminar 15 minutos', 19),
            ('Practicar guitarra', 6),
          ].indexed)
            TrackedGoal(
              goalOf(id: 'b-$i', text: nombre).deleted(DateTime(2026, 12, dia)),
              const {},
            ),
        ]),
        preferences: FakePreferences()..choice = tema,
      );
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Borradas'), 200);
      await tester.ensureVisible(find.text('Borradas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Borradas'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('borradas_$nombre.png'),
      );
      handle.dispose();
    });

    testWidgets('rnf03 «Mis metas» es accesible: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        FakeGoalsRepository([
          for (final (i, (meta, dias)) in [
            ('Leer 10 páginas', everyDay),
            ('Entrenar', const {1, 3, 5}),
            ('Ahorrar 5 USD', everyDay),
          ].indexed)
            TrackedGoal(
              goalOf(
                id: 'l-$i',
                text: meta,
                days: dias,
                areaId: i < 2 ? Area.builtIn[1 - i].id : null,
              ),
              const {},
            ),
          TrackedGoal(
            goalOf(
              id: 'l-p',
              text: 'Estudiar inglés',
              areaId: Area.builtIn[1].id,
            ).paused(GoalPause(d('2026-12-25'), d('2027-01-10'))),
            const {},
          ),
        ]),
        preferences: FakePreferences()..choice = tema,
      );
      await tester.tap(find.byTooltip('Mis metas'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('mis_metas_$nombre.png'),
      );
      await tester.tap(find.text('Área'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('mis_metas_areas_$nombre.png'),
      );
      handle.dispose();
    });

    testWidgets('rnf03 las metas grandes son accesibles: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        FakeGoalsRepository(),
        planner: FakePlanner(_planes()),
        preferences: FakePreferences()..choice = tema,
      );
      Future<void> foto(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> tocar(Finder que) async {
        if (que.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            que,
            100,
            scrollable: find.byType(Scrollable).last,
          );
        }
        await tester.ensureVisible(que);
        await tester.pumpAndSettle();
        await tester.tap(que);
        await tester.pumpAndSettle();
      }

      await tocar(find.byTooltip('Mis metas'));
      await tocar(find.text('Planes'));
      await foto('planes');
      await tocar(find.text('Escribir mi tesis'));
      await foto('meta_grande');
      await tocar(find.byTooltip('Editar'));
      await foto('meta_grande_editar');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tocar(find.text('Ya lo hice'));
      await tocar(find.text('Escribir el primer capítulo'));
      await foto('paso');
      await tocar(find.text('Guardar'));
      await tocar(find.text('Ya lo hice'));
      await tocar(find.text('Sí, ¡la logré!'));
      await foto('lograda');
      handle.dispose();
    });

    testWidgets('rnf03 las notas y los motivos son accesibles: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final hoy = d('2026-12-25');
      final ayer = hoy.addDays(-1);
      await pumpApp(
        tester,
        _metas(),
        journal: FakeJournal(
          notes: [
            DayNote(ayer, text: 'Cené con mi familia.', mood: Mood.calm),
            DayNote(d('2026-12-10'), text: 'Llamé a mi hermana.'),
          ],
          conflicts: [
            DayNote(
              d('2026-12-10'),
              text: 'Caminé por el parque y cené temprano.',
              mood: Mood.tough,
            ),
          ],
        ),
        preferences: FakePreferences()..choice = tema,
      );
      Future<void> foto(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> tocar(Finder que) async {
        if (que.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            que,
            100,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await Scrollable.ensureVisible(tester.element(que), alignment: 0.4);
        await tester.pumpAndSettle();
        await tester.tap(que);
        await tester.pumpAndSettle();
      }

      await tocar(find.text('Tu nota del 10 de diciembre'));
      await foto('nota_dos');
      await tocar(find.text('Dejar esta').first);
      await tocar(find.text('Cerrar el día'));
      await tocar(find.text('Con cansancio'));
      await foto('cerrar_dia');
      await tocar(find.text('Con cansancio'));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tocar(find.text('¿Un día difícil?'));
      await tocar(find.text('Hoy no puedo').first);
      await foto('motivo');
      await tester.tapAt(const Offset(180, 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tu mes'));
      await tester.pumpAndSettle();
      await tocar(find.text('Por día'));
      await tocar(find.byTooltip('Día anterior'));
      await tester.scrollUntilVisible(
        find.text('Cambiar'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Cambiar')),
        alignment: 0.7,
      );
      await tester.pumpAndSettle();
      await foto('mes_nota');
      handle.dispose();
    });

    testWidgets('rnf03 la revisión del mes es accesible: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final inicio = d('2026-12-01');
      const animos = [
        Mood.happy, Mood.calm, Mood.happy, Mood.radiant, Mood.tired, //
        Mood.calm, Mood.tough, Mood.happy,
      ];
      await pumpApp(
        tester,
        FakeGoalsRepository([
          TrackedGoal(
            goalOf(id: 'meditar', text: 'Meditar'),
            {
              for (var i = 0; i < 35; i++)
                if (i % 11 != 9) inicio.addDays(i): CheckInStatus.done,
            },
            hours: {for (var i = 0; i < 30; i++) inicio.addDays(i): 7 + i % 2},
          ),
          TrackedGoal(goalOf(id: 'leer', text: 'Leer 10 páginas'), {
            for (var i = 0; i < 33; i++)
              if (i % 3 != 1) inicio.addDays(i): CheckInStatus.done,
          }),
        ]),
        now: () => DateTime(2027, 1, 5, 10),
        journal: FakeJournal(
          notes: [
            for (final (i, animo) in animos.indexed)
              DayNote(
                inicio.addDays(i * 3 + 2),
                mood: animo,
                text: switch (i) {
                  0 => 'Primera semana completa.',
                  3 => 'Leí en el parque con mi hermana.',
                  7 => 'Cena con todos en casa.',
                  _ => '',
                },
              ),
          ],
        ),
        preferences: FakePreferences()..choice = tema,
      );
      Future<void> foto(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> verlo(Finder que, double lugar) async {
        if (que.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            que,
            100,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await Scrollable.ensureVisible(tester.element(que), alignment: lugar);
        await tester.pumpAndSettle();
      }

      await foto('oferta_revision');
      await verlo(find.text('Ver'), 0.5);
      await tester.tap(find.text('Ver'));
      await tester.pumpAndSettle();
      await foto('revision');
      await verlo(find.text('¿Qué te ayudó?'), 0.4);
      await foto('revision_preguntas');
      await verlo(find.text('Listo'), 0.5);
      await tester.tap(find.text('Listo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tu mes'));
      await tester.pumpAndSettle();
      await verlo(find.text('Cómo fue diciembre'), 0.5);
      await foto('mes_comparacion');
      await tester.tap(find.text('Hoy'));
      await tester.pumpAndSettle();
      await verlo(find.byTooltip('Ver «Meditar»'), 0.5);
      await tester.tap(find.byTooltip('Ver «Meditar»'));
      await tester.pumpAndSettle();
      await verlo(find.text('Tu mejor hora'), 0.3);
      await foto('mejor_hora');
      handle.dispose();
    });

    testWidgets('rnf03 los recuerdos son accesibles: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final inicio = d('2026-11-01');
      await pumpApp(
        tester,
        FakeGoalsRepository([
          TrackedGoal(goalOf(id: 'meditar', text: 'Meditar'), {
            for (var i = 0; i < 68; i++)
              if (i % 35 != 34) inicio.addDays(i): CheckInStatus.done,
          }),
          TrackedGoal(goalOf(id: 'leer', text: 'Leer 10 páginas'), {
            for (var i = 0; i < 60; i += 2)
              inicio.addDays(i): CheckInStatus.done,
          }),
        ]),
        now: () => DateTime(2027, 1, 8, 10),
        journal: FakeJournal(
          letters: [
            Letter(
              id: 'lista',
              text:
                  'Hola:\n\nHoy empezaste a caminar después de almorzar y te '
                  'costó salir.\n\nSi estás leyendo esto, pasaron seis meses. '
                  'Espero que sigas, aunque sea una vuelta a la manzana.',
              writtenOn: d('2026-07-08'),
              openOn: d('2027-01-08'),
            ),
            for (final (id, abre) in [
              ('julio', '2027-07-08'),
              ('fin', '2027-12-31'),
            ])
              Letter(
                id: id,
                text: 'Cerrada',
                writtenOn: d('2027-01-02'),
                openOn: d(abre),
              ),
          ],
          wins: [
            Win(id: 'a', text: 'Corrí 5 km sin parar', date: d('2026-12-01')),
            Win(id: 'b', text: 'Mi primer trabajo', date: d('2019-03-04')),
          ],
          notes: [
            DayNote(
              d('2027-01-07'),
              text: 'Llamé a mi hermana. Hablamos una hora.',
              mood: Mood.happy,
            ),
            DayNote(
              d('2027-01-04'),
              text: 'Mañana será otro día.',
              mood: Mood.tough,
            ),
            DayNote(
              d('2026-12-24'),
              text: 'Cena con todos en casa.',
              mood: Mood.radiant,
            ),
          ],
        ),
        planner: FakePlanner([
          Project(
            id: 'tesis',
            name: 'Escribir mi tesis',
            finishedOn: d('2026-12-20'),
          ),
        ]),
        preferences: FakePreferences()..choice = tema,
      );
      Future<void> foto(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> verlo(Finder que, double lugar) async {
        if (que.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            que,
            100,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await Scrollable.ensureVisible(tester.element(que), alignment: lugar);
        await tester.pumpAndSettle();
      }

      Future<void> tocar(Finder que) async {
        await verlo(que, 0.5);
        await tester.tap(que);
        await tester.pumpAndSettle();
      }

      Future<void> subir() async {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
        await tester.pumpAndSettle();
      }

      Future<void> volver() async {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }

      await foto('oferta_carta');
      await tocar(find.text('Tienes una carta'));
      await foto('carta');
      await volver();
      await foto('oferta_anual');
      await tocar(find.text('Ver'));
      await foto('anual');
      await verlo(find.text('Tu mejor racha'), 0.1);
      await foto('anual_final');
      await subir();
      await volver();
      await tester.tap(find.text('Tu mes'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Recuerdos'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await foto('mes_recuerdos');
      await tocar(find.text('Recuerdos'));
      await foto('recuerdos_cartas');
      await tocar(find.text('Lo logré'));
      await foto('recuerdos_logre');
      await tocar(find.text('Corrí 5 km sin parar'));
      await foto('logre_cambiar');
      // Con letra grande la hoja ocupa toda la pantalla.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await subir();
      await tocar(find.text('Notas'));
      await foto('recuerdos_notas');
      await subir();
      await tocar(find.text('Cartas'));
      await tocar(find.text('Escribir una carta'));
      await foto('escribir_carta');
      await tocar(find.text('Cerrar la carta'));
      await foto('escribir_carta_final');
      handle.dispose();
    });

    testWidgets('rnf03 las tareas y las fechas son accesibles: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final hoy = d('2026-12-25');
      await pumpApp(
        tester,
        FakeGoalsRepository([
          for (final (id, momento) in [
            ('Leer 10 páginas', DayPart.morning),
            ('Meditar', DayPart.night),
          ])
            TrackedGoal(goalOf(id: id, text: id, dayPart: momento), {
              for (var atras = 1; atras < 4; atras++)
                hoy.addDays(-atras): CheckInStatus.done,
            }),
        ]),
        planner: FakePlanner([
          ..._planes().take(6),
          Task(id: 'luz', text: 'Pagar la luz', plannedOn: hoy, doneOn: hoy),
          Task(id: 'd', text: 'Llamar al dentista', plannedOn: hoy.addDays(1)),
          const Task(id: 'f', text: 'Ordenar las fotos'),
          SpecialDate(
            id: 'mama',
            name: 'Cumpleaños de mamá',
            date: d('2020-12-25'),
            yearly: true,
          ),
          SpecialDate(
            id: 'boda',
            name: 'Boda de Ana',
            date: d('2027-02-20'),
            yearly: false,
            remindBefore: 1,
          ),
          DayFocus(hoy, const ['Leer 10 páginas']),
          DayFocus(hoy.addDays(1), const ['Leer 10 páginas', 'd']),
        ]),
        preferences: FakePreferences()..choice = tema,
      );
      Future<void> foto(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> verlo(Finder que, [int lista = 0]) async {
        if (que.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            que,
            100,
            scrollable: find.byType(Scrollable).at(lista),
          );
        }
        await Scrollable.ensureVisible(tester.element(que), alignment: 0.1);
        await tester.pumpAndSettle();
      }

      await foto('planes_hoy');
      await verlo(find.text('Tareas'));
      await foto('planes_tareas');
      await tester.tap(find.byTooltip('Agregar'));
      await tester.pumpAndSettle();
      await foto('agregar');
      await verlo(find.text('Tarea'), 1);
      await tester.tap(find.text('Tarea'));
      await tester.pumpAndSettle();
      await foto('tarea_nueva');
      await tester.tapAt(const Offset(180, 5));
      await tester.pumpAndSettle();
      await verlo(find.text('Cerrar el día'));
      await tester.tap(find.text('Cerrar el día'));
      await tester.pumpAndSettle();
      await verlo(find.text('Preparar mañana'));
      await tester.tap(find.text('Preparar mañana'));
      await tester.pumpAndSettle();
      await foto('manana');
      await tester.tap(find.text('Listo, a descansar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, 5000),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Mis metas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Planes'));
      await tester.pumpAndSettle();
      await verlo(find.text('Tareas'));
      await foto('planes_pestana');
      await verlo(find.text('Cumpleaños de mamá'));
      await foto('planes_fechas');
      await verlo(find.text('Boda de Ana'));
      await tester.tap(find.text('Boda de Ana'));
      await tester.pumpAndSettle();
      await foto('fecha_especial');
      handle.dispose();
    });

    testWidgets('rnf03 las áreas y la pausa son accesibles: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final hoy = d('2026-12-25');
      await pumpApp(
        tester,
        FakeGoalsRepository([
          for (final (i, meta) in ['Leer 10 páginas', 'Entrenar'].indexed)
            TrackedGoal(
              goalOf(id: 'm-$i', text: meta, areaId: Area.builtIn[1 - i].id),
              {for (var n = 1; n < 9; n++) hoy.addDays(-n): CheckInStatus.done},
            ),
        ]),
        preferences: FakePreferences()..choice = tema,
      );
      Future<void> tocar(Finder que) async {
        await tester.ensureVisible(que);
        await tester.pumpAndSettle();
        await tester.tap(que);
        await tester.pumpAndSettle();
      }

      Future<void> revisar(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      await tester.tap(find.byTooltip('Mis metas'));
      await tester.pumpAndSettle();
      await tocar(find.text('Leer 10 páginas'));
      await tester.scrollUntilVisible(
        find.text('Pausar'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tocar(find.text('Pausar'));
      await revisar('pausar');
      await tocar(find.text('Pausar').last);
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
          .clearSnackBars();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Reanudar hoy'),
        -300,
        scrollable: find.byType(Scrollable).last,
      );
      await revisar('en_pausa');
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tu mes'));
      await tester.pumpAndSettle();
      await tocar(find.text('Salud'));
      await revisar('mes_area');
      await tester.tap(find.text('Hoy'));
      await tester.pumpAndSettle();

      await nuevaMeta(tester);
      await tocar(find.text('Partir de una plantilla'));
      await revisar('plantillas_area');
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      await tocar(find.text('Para mí'));
      await revisar('formulario_area');
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.byTooltip('Más metas'));
      await revisar('ajustes_metas');
      await tocar(find.text('Áreas'));
      await revisar('areas');
      await tocar(find.text('Salud'));
      await revisar('editar_area');
      handle.dispose();
    });

    testWidgets('rnf03 la ayuda de la IA es accesible: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final ia = FakeCoach();
      await pumpApp(
        tester,
        FakeGoalsRepository(),
        preferences: FakePreferences()..choice = tema,
        coach: ia,
      );
      Future<void> tocar(String boton) async {
        await tester.ensureVisible(find.text(boton).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(boton).first);
        await tester.pumpAndSettle();
      }

      await tocar('Ayúdame a elegir');
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('pregunta_$nombre.png'),
      );
      await tester.enterText(find.byType(TextField), 'Aprender inglés');
      await tocar('Siguiente');
      await tocar('Siguiente');
      await cumpleLasGuias(tester);
      await tocar('Ver ideas');
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('ideas_$nombre.png'),
      );
      await tocar('Editar');
      ia.answer = const Ok(CoachProposals([vocabulario]));
      await tocar('Mejorar con IA');
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('mejorar_$nombre.png'),
      );
      await tocar('Conservar la mía');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tocar('Listo');

      ia.answer = const Err(CoachFailure.offline);
      await tocar('Ayúdame a elegir');
      await tester.enterText(find.byType(TextField), 'Aprender inglés');
      await tocar('Siguiente');
      await tocar('Siguiente');
      await tocar('Ver ideas');
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('plantillas_$nombre.png'),
      );
      handle.dispose();
    });

    testWidgets('rnf03 la IA que acompaña es accesible: $nombre', (
      tester,
    ) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      final ia = FakeCompanion()
        ..steps = const [
          DayStep('caminar'),
          DayStep('meta-1', useMinimal: true),
        ];
      final telefono = FakeCompanionStore()..isAccepted = false;
      await pumpApp(
        tester,
        _metas(),
        preferences: FakePreferences()..choice = tema,
        companion: ia,
        companionStore: telefono,
      );
      Future<void> tocar(Finder boton) async {
        await tester.ensureVisible(boton.last);
        await tester.pumpAndSettle();
        await tester.tap(boton.last);
        await tester.pumpAndSettle();
      }

      Future<void> imagen(String pantalla) async {
        await cumpleLasGuias(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${pantalla}_$nombre.png'),
        );
      }

      Future<void> escribir(String mensaje) async {
        await tester.enterText(find.byType(TextField), mensaje);
        await tester.pump();
        await tocar(find.byTooltip('Enviar'));
      }

      await tocar(find.byIcon(Icons.chat_bubble_outline_rounded));
      await imagen('aceptar_ia');
      await tocar(find.text('Aceptar y conversar'));
      await imagen('sol');
      await tocar(find.text('Ver mi semana'));
      await imagen('semana');
      await tocar(find.text('Listo'));

      ia.reply = const ChatMessage(
        ChatAuthor.coach,
        '¿Y si lees un poco menos y antes?',
        proposals: [
          ChatProposal(
            GoalDraft(text: 'Leer 5 páginas', cue: 'Después de almorzar'),
            goalId: 'meta-1',
          ),
        ],
      );
      await escribir('Me cuesta leer por las noches');
      await imagen('conversar');
      ia.failure = CoachFailure.offline;
      await escribir('¿Y para caminar?');
      await imagen('conversar_sin_internet');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      ia.failure = null;
      await tester.scrollUntilVisible(
        find.text('Ordenar mi día'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tocar(find.text('Ordenar mi día'));
      await imagen('ordenar');
      await tocar(find.text('Proponer un orden'));
      await imagen('orden');
      await tocar(find.text('Usar este orden'));
      await tester.scrollUntilVisible(
        find.text('Tu orden de hoy'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await imagen('hoy_orden');
      handle.dispose();
    });

    testWidgets('rnf03 entrar es accesible: $nombre', (tester) async {
      pantallaPequena(tester, texto);
      final handle = tester.ensureSemantics();
      useFakes(
        goals: FakeGoalsRepository(),
        auth: FakeAuthRepository(),
        preferences: FakePreferences()..choice = tema,
      );
      addTearDown(getIt.reset);
      await tester.pumpWidget(const MisMetasApp());
      await tester.pumpAndSettle();
      // Las imágenes se leen fuera del reloj de la prueba.
      final logo = tester.element(find.byType(Image));
      await tester.runAsync(
        () => precacheImage((logo.widget as Image).image, logo),
      );
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('bienvenida_$nombre.png'),
      );
      await tester.ensureVisible(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('cuenta_$nombre.png'),
      );

      final entrar = find.widgetWithText(TextButton, 'Iniciar sesión');
      await _bajarYTocar(tester, entrar);
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('entrar_$nombre.png'),
      );
      await tester.enterText(find.byType(TextField).first, 'ana@ejemplo.com');
      await _bajarYTocar(tester, find.text('¿Olvidaste tu contraseña?'));
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('recuperar_$nombre.png'),
      );
      await _bajarYTocar(tester, find.text('Enviar código'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '4829');
      await tester.pumpAndSettle();
      await cumpleLasGuias(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('codigo_$nombre.png'),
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

  for (final (nombre, tema) in [
    ('claro', AppTheme.light),
    ('oscuro', AppTheme.dark),
  ]) {
    testWidgets('rf18.2 las 8 etapas de la planta: $nombre', (tester) async {
      tester.view
        ..physicalSize = const Size(720, 1440)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: tema,
          home: Scaffold(
            body: Center(
              child: Wrap(
                spacing: 16,
                runSpacing: 12,
                children: [
                  for (final etapa in PlantStage.values)
                    PlantPicture(etapa, height: 160),
                ],
              ),
            ),
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('etapas_$nombre.png'),
      );
    });
  }

  testWidgets(
    'rf18.7 sin movimiento, la celebración se ve entera al instante',
    (tester) async {
      pantallaPequena(tester, 1);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final hoy = d('2026-12-25');
      await pumpApp(
        tester,
        FakeGoalsRepository([
          TrackedGoal(goalOf(), {
            for (var atras = 1; atras <= 6; atras++)
              hoy.addDays(-atras): CheckInStatus.done,
          }),
        ]),
      );
      await tester.tap(find.text('Leer'));
      await tester.pumpAndSettle();
      expect(find.text('¡7 días!'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('celebracion_sin_movimiento.png'),
      );
    },
  );
}
