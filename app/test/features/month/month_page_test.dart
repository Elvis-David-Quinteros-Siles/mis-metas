import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/month/presentation/month_wheel.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

const _done = CheckInStatus.done;

FakeGoalsRepository _metas() => FakeGoalsRepository([
  TrackedGoal(goalOf(id: 'leer', createdOn: '2026-11-20'), {
    d('2026-11-20'): _done,
    d('2026-12-23'): _done,
    d('2026-12-24'): CheckInStatus.minimal,
  }),
  TrackedGoal(goalOf(id: 'agua', text: 'Tomar agua'), {d('2026-12-24'): _done}),
]);

void main() {
  Future<void> abrir(
    WidgetTester tester, [
    FakeGoalsRepository? metas,
    DateTime Function()? now,
  ]) async {
    tester.view
      ..physicalSize = const Size(390, 1100)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, metas ?? _metas(), now: now);
    await tester.tap(find.text('Tu mes'));
    await tester.pumpAndSettle();
  }

  testWidgets('s50 la barra lleva a Tu mes y vuelve a Hoy', (tester) async {
    await abrir(tester);
    expect(find.text('Diciembre 2026'), findsOneWidget);
    await tester.tap(find.text('Hoy'));
    await tester.pumpAndSettle();
    expect(find.text('Diciembre 2026'), findsNothing);
    expect(find.text('viernes, 25 de diciembre'), findsOneWidget);
  });

  testWidgets('s50 «+» crea una meta también desde Tu mes', (tester) async {
    await abrir(tester);
    await tester.tap(find.byTooltip('Nueva meta'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué quieres hacer?'), findsOneWidget);
  });

  testWidgets('rf14.2 muestra lo cumplido y los días de sol', (tester) async {
    await abrir(tester);
    expect(find.text('3 de 48'), findsOneWidget);
    expect(find.text('6 % de tus metas'), findsOneWidget);
    expect(find.text('1 día de sol: cumpliste todo'), findsOneWidget);
    expect(find.byType(MonthWheel), findsOneWidget);
    expect(tester.widget<SolScene>(find.byType(SolScene)).mood, SolMood.happy);
  });

  testWidgets('rf14.3 por meta: el recorrido de una', (tester) async {
    await abrir(tester);
    expect(find.text('Todas tus metas'), findsOneWidget);
    expect(find.text('2 de 24 días · 8 %'), findsOneWidget);
    await tester.tap(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(find.text('Leer'), findsNWidgets(2));
    expect(find.text('Mejor racha del mes: 2 días'), findsOneWidget);
    await tester.tap(find.byTooltip('Meta siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Tomar agua'), findsNWidgets(2));
    // Otra vez la misma: vuelven todas.
    await tester.tap(find.text('Tomar agua').last);
    await tester.pumpAndSettle();
    expect(find.text('Todas tus metas'), findsOneWidget);
  });

  testWidgets('rf14.3 por día, con las flechas', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Por día'));
    await tester.pumpAndSettle();
    expect(find.text('Viernes 25'), findsOneWidget);
    expect(find.text('Sin marcar'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Día anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Jueves 24'), findsOneWidget);
    expect(find.text('Día de sol: cumpliste todo'), findsOneWidget);
    expect(find.text('Hecha'), findsOneWidget);
    expect(find.text('Versión mínima'), findsOneWidget);
  });

  testWidgets('rf14.3 no hay días futuros', (tester) async {
    await abrir(tester);
    await tester.tap(find.text('Por día'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Día siguiente'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Viernes 25'), findsOneWidget);
  });

  testWidgets('s54 tocar la rueda elige el día', (tester) async {
    await abrir(tester);
    final rueda = tester.getRect(find.byType(MonthWheel));
    // A la derecha, un cuarto de vuelta: 90° de los 270° de diciembre.
    await tester.tapAt(rueda.centerRight - Offset(rueda.width * 0.2, 0));
    await tester.pumpAndSettle();
    expect(find.text('Viernes 11'), findsOneWidget);
    // Lo que falta del mes no se puede elegir.
    await tester.tapAt(rueda.centerLeft + Offset(rueda.width * 0.2, 6));
    await tester.pumpAndSettle();
    expect(find.text('Viernes 25'), findsOneWidget);
  });

  testWidgets('s54 arrastrar la rueda recorre los días', (tester) async {
    await abrir(tester);
    final rueda = tester.getRect(find.byType(MonthWheel));
    final dedo = await tester.startGesture(
      rueda.center + Offset(rueda.width * 0.05, -rueda.width * 0.3),
    );
    await dedo.moveBy(const Offset(40, 0));
    await dedo.moveTo(rueda.center + Offset(rueda.width * 0.3, 0));
    await dedo.up();
    await tester.pumpAndSettle();
    expect(find.text('Viernes 11'), findsOneWidget);
  });

  testWidgets('rf14.3 pasa a los meses anteriores y no a los futuros', (
    tester,
  ) async {
    await abrir(tester);
    IconButton boton(String nombre) => tester.widget(
      find.ancestor(
        of: find.byTooltip(nombre),
        matching: find.byType(IconButton),
      ),
    );
    expect(boton('Mes siguiente').onPressed, isNull);
    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Noviembre 2026'), findsOneWidget);
    expect(find.text('1 de 11'), findsNWidgets(1));
    expect(find.text('Tomar agua'), findsNothing);
    // La primera meta es de noviembre.
    expect(boton('Mes anterior').onPressed, isNull);
    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Diciembre 2026'), findsOneWidget);
  });

  testWidgets('rf14.5 la rueda se lee con el lector de pantalla', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await abrir(tester);
    expect(
      find.bySemanticsLabel(RegExp('^Rueda del mes.*debajo')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('rf14 sin cumplir nada, el texto anima y no regaña', (
    tester,
  ) async {
    await abrir(tester, FakeGoalsRepository([TrackedGoal(goalOf(), const {})]));
    expect(find.text('Tu mes empieza aquí'), findsOneWidget);
    expect(find.textContaining('0 '), findsNothing);
    expect(tester.widget<SolScene>(find.byType(SolScene)).mood, SolMood.awake);
  });

  testWidgets('rf14 sin metas, Sol duerme y espera la primera', (tester) async {
    await abrir(tester, FakeGoalsRepository());
    expect(find.text('Aquí verás tu mes, día por día'), findsOneWidget);
    expect(tester.widget<SolScene>(find.byType(SolScene)).mood, SolMood.asleep);
  });

  testWidgets('rf14.4 con más de 8 metas, todas están en la lista', (
    tester,
  ) async {
    await abrir(
      tester,
      FakeGoalsRepository([
        for (var i = 1; i <= 10; i++)
          TrackedGoal(goalOf(id: '$i', text: 'Meta $i'), const {}),
      ]),
    );
    await tester.scrollUntilVisible(find.text('Meta 10'), 100);
    expect(find.text('Meta 10'), findsOneWidget);
  });

  testWidgets('rf14 al volver a la app otro día, el mes se pone al día', (
    tester,
  ) async {
    var ahora = DateTime(2026, 12, 31, 23);
    await abrir(tester, null, () => ahora);
    ahora = DateTime(2027, 1, 1, 8);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Enero 2027'), findsOneWidget);
  });

  testWidgets('rf14.1 rf17.2 los descansos se distinguen y no cuentan', (
    tester,
  ) async {
    final descanso = d('2026-12-24');
    await abrir(
      tester,
      FakeGoalsRepository([
        TrackedGoal(
          goalOf(createdOn: '2026-12-22'),
          {d('2026-12-22'): _done, d('2026-12-23'): _done},
          restDays: {descanso},
        ),
      ]),
    );
    expect(find.text('2 de 2'), findsOneWidget);
    expect(
      find.text('100 % de tus metas, sin contar los descansos'),
      findsOneWidget,
    );
    // La leyenda de la rueda.
    expect(find.text('Descanso'), findsOneWidget);
    await tester.tap(find.text('Por día'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Día anterior'));
    await tester.pumpAndSettle();
    expect(find.text('Jueves 24'), findsOneWidget);
    expect(find.text('Descanso'), findsNWidgets(3));
  });
}
