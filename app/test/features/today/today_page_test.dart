import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/presentation/week_strip.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_preferences.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';
import '../../support/sol.dart';

void main() {
  final hoy = d('2026-12-25');

  testWidgets('rf04 sin metas invita a escribir la primera', (tester) async {
    await pumpApp(tester, FakeGoalsRepository());
    expect(find.text('El sol espera tu primera meta'), findsOneWidget);
  });

  testWidgets('rf04.1 y rf04.2 muestra los grupos y marca con un toque', (
    tester,
  ) async {
    final vibraciones = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          vibraciones.add(call.arguments);
        }
        return null;
      },
    );
    final repositorio = FakeGoalsRepository([
      TrackedGoal(
        goalOf(
          dayPart: DayPart.morning,
          cue: 'El café',
          createdOn: '2026-12-25',
        ),
        const {},
      ),
      TrackedGoal(
        goalOf(id: 'meta-2', text: 'Caminar', dayPart: DayPart.night),
        {hoy: CheckInStatus.done},
      ),
    ]);
    await pumpApp(tester, repositorio);
    expect(find.text('Mañana'), findsOneWidget);
    expect(find.text('Noche'), findsOneWidget);
    expect(find.text('Tarde'), findsNothing);
    expect(find.text('El café'), findsOneWidget);
    expect(find.text('1 de 2'), findsOneWidget);

    await tester.tap(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(repositorio.goals.first.statuses[hoy], CheckInStatus.done);
    expect(find.text('¡Día de sol!'), findsOneWidget);
    expect(vibraciones, ['HapticFeedbackType.mediumImpact']);

    await tester.tap(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 2'), findsOneWidget);
    expect(vibraciones.last, 'HapticFeedbackType.lightImpact');
  });

  testWidgets('rf04.2 el lector de pantalla sabe si está marcada', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(
      tester,
      FakeGoalsRepository([TrackedGoal(goalOf(), const {})]),
    );
    final marca = find.bySemanticsLabel(RegExp('Leer'));
    expect(
      tester.getSemantics(marca),
      isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
    );
    await tester.tap(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(marca), isSemantics(isChecked: true));
    handle.dispose();
  });

  testWidgets('rf04.5 toca un día anterior y vuelve a hoy', (tester) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([TrackedGoal(goalOf(), const {})]),
    );
    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    expect(find.text('domingo, 20 de diciembre'), findsOneWidget);
    await tester.tap(find.text('25'));
    await tester.pumpAndSettle();
    expect(find.text('domingo, 20 de diciembre'), findsNothing);
  });

  testWidgets('rf04 bajo el título se ve la fecha, también la de hoy', (
    tester,
  ) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([TrackedGoal(goalOf(), const {})]),
    );
    expect(find.text('viernes, 25 de diciembre'), findsOneWidget);
  });

  testWidgets('rf04 cada día muestra cuánto se avanzó', (tester) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([
        TrackedGoal(goalOf(), {hoy: CheckInStatus.done}),
        TrackedGoal(goalOf(id: 'otra', text: 'Caminar'), const {}),
      ]),
    );
    final anillos = tester
        .widgetList<CircularProgressIndicator>(
          find.descendant(
            of: find.byType(WeekStrip),
            matching: find.byType(CircularProgressIndicator),
          ),
        )
        .map((anillo) => anillo.value);
    expect(anillos, [0, 0, 0, 0, 0, 0, 0.5]);
  });

  testWidgets('rf04 un día sin metas lo dice sin regañar', (tester) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([
        TrackedGoal(goalOf(days: {1}), const {}),
      ]),
    );
    expect(find.text('No hay metas para este día.'), findsOneWidget);
  });

  testWidgets('rnf03 el sol no se anima si el teléfono lo pide', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(
      tester,
      FakeGoalsRepository([TrackedGoal(goalOf(), const {})]),
    );
    await tester.tap(find.text('Leer'));
    await tester.pump();
    await tester.pump();
    expect(solPainter(tester).lift, 1);
  });

  testWidgets('rf04.3 al mantener presionada registra la versión mínima', (
    tester,
  ) async {
    final repositorio = FakeGoalsRepository([
      TrackedGoal(
        goalOf(minimalVersion: '1 página', createdOn: '2026-12-25'),
        const {},
      ),
    ]);
    await pumpApp(tester, repositorio);
    expect(find.text('Versión mínima'), findsNothing);
    await tester.longPress(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(repositorio.goals.single.statuses[hoy], CheckInStatus.minimal);
    expect(find.text('Versión mínima'), findsOneWidget);
  });

  testWidgets('rf04.3 el lector de pantalla tiene su propia acción', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(
      tester,
      FakeGoalsRepository([
        TrackedGoal(goalOf(minimalVersion: '1 página'), const {}),
      ]),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Leer'))),
      isSemantics(
        customActions: [const CustomSemanticsAction(label: 'Versión mínima')],
      ),
    );
    handle.dispose();
  });

  testWidgets('rf04.4 el rescate ofrece la versión corta si existe', (
    tester,
  ) async {
    final repositorio = FakeGoalsRepository([
      TrackedGoal(goalOf(minimalVersion: '1 página'), const {}),
      TrackedGoal(goalOf(id: 'meta-2', text: 'Caminar'), const {}),
    ]);
    await pumpApp(tester, repositorio);
    expect(
      find.text('Retomémosla hoy. ¿Probamos la versión corta?'),
      findsOneWidget,
    );
    expect(find.text('Retomémosla hoy'), findsOneWidget);
    await tester.tap(find.text('Hacer «1 página»'));
    await tester.pumpAndSettle();
    expect(repositorio.goals.first.statuses[hoy], CheckInStatus.minimal);
    expect(
      find.text('Retomémosla hoy. ¿Probamos la versión corta?'),
      findsNothing,
    );
  });

  testWidgets('rf11.2 al volver ve una sola meta y ningún día fallado', (
    tester,
  ) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([
        TrackedGoal(goalOf(), const {}),
        TrackedGoal(goalOf(id: 'meta-2', text: 'Caminar'), const {}),
      ]),
      preferences: FakePreferences()..opening = d('2026-12-20'),
    );
    expect(find.text('Qué bueno verte. Empecemos con una'), findsOneWidget);
    expect(find.text('Leer'), findsOneWidget);
    expect(find.text('Caminar'), findsNothing);
    expect(find.byType(WeekStrip), findsNothing);
    expect(find.text('0 de 2'), findsNothing);

    await tester.tap(find.text('Ver todas'));
    await tester.pumpAndSettle();
    expect(find.text('Caminar'), findsOneWidget);
    expect(find.byType(WeekStrip), findsOneWidget);
  });

  testWidgets('rf15.1 y rf15.3 Sol y su frase acompañan el avance', (
    tester,
  ) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([
        for (final texto in ['Leer', 'Caminar', 'Meditar'])
          TrackedGoal(
            goalOf(id: texto, text: texto, createdOn: '2026-12-25'),
            const {},
          ),
      ]),
    );
    SolMood animo() => tester.widget<SolScene>(find.byType(SolScene)).mood;
    Future<void> marcar(String texto) async {
      await tester.ensureVisible(find.text(texto));
      await tester.pumpAndSettle();
      await tester.tap(find.text(texto));
      await tester.pumpAndSettle();
      // Sol está arriba, y la lista puede haber bajado.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
      await tester.pumpAndSettle();
    }

    expect(animo(), SolMood.asleep);
    expect(find.text('¿Empezamos por la más fácil?'), findsOneWidget);
    await marcar('Leer');
    expect(animo(), SolMood.awake);
    expect(find.text('¡Buen comienzo!'), findsOneWidget);
    await marcar('Caminar');
    expect(animo(), SolMood.happy);
    expect(find.text('Ya hiciste más de la mitad'), findsOneWidget);
    await marcar('Meditar');
    expect(animo(), SolMood.party);
    expect(find.text('¡Lo lograste! Disfruta tu día'), findsOneWidget);
  });

  testWidgets('rf15.3 un día anterior no lleva frases de hoy', (tester) async {
    await pumpApp(
      tester,
      FakeGoalsRepository([TrackedGoal(goalOf(), const {})]),
    );
    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    expect(find.text('¿Empezamos por la más fácil?'), findsNothing);
  });

  testWidgets('s49 «Mínimo» solo aparece si hay una versión escrita', (
    tester,
  ) async {
    final repositorio = FakeGoalsRepository([
      TrackedGoal(
        goalOf(minimalVersion: '1 página', createdOn: '2026-12-25'),
        const {},
      ),
      TrackedGoal(
        goalOf(id: 'meta-2', text: 'Caminar', createdOn: '2026-12-25'),
        const {},
      ),
    ]);
    await pumpApp(tester, repositorio);
    await tester.tap(find.text('Mínimo'));
    await tester.pumpAndSettle();
    expect(repositorio.goals.first.statuses[hoy], CheckInStatus.minimal);
    expect(find.text('Mínimo'), findsNothing);
  });
}
