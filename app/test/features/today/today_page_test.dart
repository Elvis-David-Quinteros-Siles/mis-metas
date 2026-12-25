import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/presentation/sunrise.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');

  testWidgets('rf04 sin metas invita a escribir la primera', (tester) async {
    await pumpApp(tester, FakeGoalsRepository());
    expect(
      find.text('Todavía no tienes metas. Escribe la primera.'),
      findsOneWidget,
    );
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
      TrackedGoal(goalOf(dayPart: DayPart.morning, cue: 'El café'), const {}),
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
    expect(find.text('¡Cumpliste todo!'), findsOneWidget);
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
    final sol = tester.widget<CustomPaint>(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is SunrisePainter,
      ),
    );
    expect((sol.painter! as SunrisePainter).progress, 1);
  });
}
