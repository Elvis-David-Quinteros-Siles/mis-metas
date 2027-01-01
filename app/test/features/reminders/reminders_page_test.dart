import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/reminders/domain/reminder_plan.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/today/presentation/today_page.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_reminders.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  late FakePhoneReminders telefono;
  late FakeReminders guardado;
  setUp(() {
    telefono = FakePhoneReminders();
    guardado = FakeReminders();
  });

  // En `viernes`, 10:00: hoy solo queda el aviso de la noche.
  final esaNoche = DateTime(2026, 12, 25, 20, 40);
  bool hayAvisoHoy() => telefono.plan.any((r) => r.at == esaNoche);

  Future<void> abrir(WidgetTester tester, {bool conMeta = true}) => pumpApp(
    tester,
    FakeGoalsRepository([if (conMeta) TrackedGoal(goalOf(), const {})]),
    phoneReminders: telefono,
    reminders: guardado,
  );

  Future<void> abrirAjustes(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(400, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await abrir(tester);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avisos'));
    await tester.pumpAndSettle();
  }

  testWidgets('rf06.3 marcar quita el aviso de hoy y desmarcar lo devuelve', (
    tester,
  ) async {
    await abrir(tester);
    expect(hayAvisoHoy(), isTrue);
    await tester.tap(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(hayAvisoHoy(), isFalse);
    await tester.tap(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(hayAvisoHoy(), isTrue);
  });

  testWidgets('rf06.4 al volver a la app se calculan de nuevo', (tester) async {
    var ahora = viernes;
    await pumpApp(
      tester,
      FakeGoalsRepository([TrackedGoal(goalOf(), const {})]),
      now: () => ahora,
      phoneReminders: telefono,
      reminders: guardado,
    );
    expect(telefono.plan.first.at, esaNoche);
    // Otro día, u otra zona horaria: cambia la hora del teléfono.
    ahora = DateTime(2026, 12, 27, 9);
    for (final paso in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(paso);
    }
    await tester.pumpAndSettle();
    expect(telefono.plan.first.at, DateTime(2026, 12, 27, 20, 40));
  });

  testWidgets('rf06.2 explica los avisos antes de pedir el permiso', (
    tester,
  ) async {
    telefono.allowed = false;
    await abrir(tester);
    expect(find.textContaining('¿Te recordamos tus metas?'), findsOneWidget);
    expect(telefono.requests, 0);
    await tester.tap(find.text('Permitir avisos'));
    await tester.pumpAndSettle();
    expect(telefono.requests, 1);
    expect(find.textContaining('¿Te recordamos tus metas?'), findsNothing);
  });

  testWidgets('rf06.6 «Ahora no» no vuelve a preguntar y la app sirve igual', (
    tester,
  ) async {
    telefono.allowed = false;
    await abrir(tester);
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(telefono.requests, 0);
    expect(guardado.offered, isTrue);
    expect(find.textContaining('¿Te recordamos tus metas?'), findsNothing);
    await tester.tap(find.text('Leer'));
    await tester.pumpAndSettle();
    expect(find.text('¡Día de sol!'), findsOneWidget);
  });

  testWidgets('rf06.6 con el permiso rechazado, Ajustes explica qué hacer', (
    tester,
  ) async {
    telefono
      ..allowed = false
      ..answer = false;
    guardado.offered = true;
    await abrirAjustes(tester);
    expect(
      find.textContaining('Android no permite los avisos'),
      findsOneWidget,
    );
    telefono.answer = true;
    await tester.tap(find.text('Permitir avisos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Android no permite los avisos'), findsNothing);
  });

  testWidgets('rf06.1 cada aviso se apaga y cambia de hora', (tester) async {
    final accesible = tester.ensureSemantics();
    await abrirAjustes(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(find.text('Apagado'), findsNothing);
    await tester.tap(find.text('Al despertar'));
    await tester.pumpAndSettle();
    expect(guardado.settings.morningEnabled, isFalse);
    // S-60: no solo cambia el color.
    expect(find.text('Apagado'), findsOneWidget);
    expect(telefono.plan.map((r) => r.kind).toSet(), {ReminderKind.evening});

    await tester.tap(find.textContaining('Cambiar').last);
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    Navigator.of(tester.element(find.byType(TimePickerDialog)))
        .pop(const TimeOfDay(hour: 21, minute: 15));
    await tester.pumpAndSettle();
    expect(guardado.settings.eveningTime, const ReminderTime(21, 15));
    expect(telefono.plan.first.at, DateTime(2026, 12, 25, 21, 15));
    accesible.dispose();
  });

  testWidgets('rf06.8 mostrar las metas está apagado hasta que se elige', (
    tester,
  ) async {
    await abrirAjustes(tester);
    expect(telefono.options!.showGoals, isFalse);
    await tester.tap(find.text('Mostrar mis metas en el aviso'));
    await tester.pumpAndSettle();
    expect(telefono.options!.showGoals, isTrue);
  });

  testWidgets('rf06.7 la hora exacta solo se activa si Android la permite', (
    tester,
  ) async {
    telefono.answer = false;
    await abrirAjustes(tester);
    await tester.tap(find.text('Hora exacta'));
    await tester.pumpAndSettle();
    expect(guardado.options.exact, isFalse);
    expect(find.textContaining('no permitió la hora exacta'), findsOneWidget);

    // El mensaje se cierra solo: en una pantalla baja tapa la opción.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    telefono.answer = true;
    await tester.tap(find.text('Hora exacta'));
    await tester.pumpAndSettle();
    expect(telefono.options!.exact, isTrue);
  });

  testWidgets('rf06.7 si Android retira el permiso, sigue con hora inexacta', (
    tester,
  ) async {
    guardado.options = const PhoneReminderOptions(exact: true);
    await abrir(tester);
    expect(telefono.plan, isNotEmpty);
    expect(telefono.options!.exact, isFalse);
  });

  testWidgets('rf06.5 tocar un aviso abre Hoy', (tester) async {
    await abrirAjustes(tester);
    telefono.taps.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(TodayPage), findsOneWidget);
  });

  testWidgets('rf01.5 al cerrar sesión no queda ningún aviso', (tester) async {
    await abrir(tester);
    expect(telefono.plan, isNotEmpty);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Cerrar sesión'));
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(telefono.plan, isEmpty);
  });
}
