import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/screen.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/timer/domain/focus_sound.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_timer.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  final hoy = d('2026-12-25');
  late DateTime ahora;
  late FakeGoalsRepository metas;

  setUp(() {
    ahora = viernes;
    metas = FakeGoalsRepository([
      for (final (id, texto, minutos) in [
        ('meditar', 'Meditar', 20),
        ('leer', 'Leer', 10),
      ])
        TrackedGoal(
          goalOf(
            id: id,
            text: texto,
            measure: Minutes(minutos),
            createdOn: '2026-12-25',
          ),
          const {},
        ),
    ]);
  });

  Future<void> tocar(WidgetTester tester, Finder destino) async {
    await tester.ensureVisible(destino);
    await tester.pumpAndSettle();
    await tester.tap(destino);
    await tester.pumpAndSettle();
  }

  Future<void> pasan(WidgetTester tester, Duration tiempo) async {
    ahora = ahora.add(tiempo);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> atras(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  CheckInStatus estado() => metas.goals.first.statusOn(hoy);

  testWidgets('rf21.6 mantiene la pantalla encendida solo en el modo enfoque', (
    tester,
  ) async {
    final pantalla = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      screenChannel,
      (llamada) async {
        pantalla.add(llamada.arguments);
        return null;
      },
    );
    await pumpApp(tester, metas, now: () => ahora);
    await tocar(tester, find.byTooltip('Empezar el tiempo de «Meditar»'));
    expect(find.text('20:00'), findsOneWidget);
    expect(pantalla, [true]);
    await atras(tester);
    expect(pantalla, [true, false]);
    await pasan(tester, const Duration(minutes: 7, seconds: 30));
    expect(find.text('Quedan 12:30'), findsOneWidget);
  });

  testWidgets('rf21.4 al terminar en el modo enfoque se puede deshacer', (
    tester,
  ) async {
    await pumpApp(tester, metas, now: () => ahora);
    await tocar(tester, find.byTooltip('Empezar el tiempo de «Meditar»'));
    await pasan(tester, const Duration(minutes: 20));
    expect(find.text('¡Tiempo cumplido!'), findsOneWidget);
    expect(estado(), CheckInStatus.done);
    await tocar(tester, find.text('Deshacer'));
    expect(estado(), CheckInStatus.none);
    expect(find.text('0 de 2'), findsOneWidget);
  });

  testWidgets('rf21.4 si termina en otra pantalla, lo dice sin interrumpir', (
    tester,
  ) async {
    await pumpApp(tester, metas, now: () => ahora);
    await tocar(tester, find.byTooltip('Empezar el tiempo de «Meditar»'));
    await atras(tester);
    await tester.tap(find.text('Tu mes'));
    await tester.pumpAndSettle();
    await pasan(tester, const Duration(minutes: 20));
    expect(find.text('«Meditar» ya cuenta como cumplida.'), findsOneWidget);
    await tocar(tester, find.text('Deshacer'));
    expect(estado(), CheckInStatus.none);
  });

  testWidgets('s79 al volver a abrir la app, la meta se marca y se dice', (
    tester,
  ) async {
    await pumpApp(
      tester,
      metas,
      now: () => ahora,
      timer: FakeTimerRepository()
        ..saved = GoalTimer(
          goalId: 'meditar',
          date: hoy,
          duration: const Duration(minutes: 20),
          runningSince: ahora.subtract(const Duration(hours: 1)),
        ),
    );
    expect(estado(), CheckInStatus.done);
    expect(find.text('«Meditar» ya cuenta como cumplida.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text('«Meditar» ya cuenta como cumplida.'), findsNothing);
  });

  testWidgets('rf21.5 terminar antes pregunta cómo contarlo', (tester) async {
    await pumpApp(tester, metas, now: () => ahora);
    await tocar(tester, find.byTooltip('Empezar el tiempo de «Meditar»'));
    await pasan(tester, const Duration(minutes: 5));
    await tocar(tester, find.text('Terminar'));
    expect(find.text('¿Cómo lo contamos?'), findsOneWidget);
    // Sin versión mínima escrita no se ofrece (S-02).
    expect(find.textContaining('Versión mínima'), findsNothing);
    await tocar(tester, find.text('No contar hoy'));
    expect(estado(), CheckInStatus.none);
    expect(find.text('0 de 2'), findsOneWidget);
  });

  testWidgets('rf21.8 con uno en marcha, empezar otro muestra el primero', (
    tester,
  ) async {
    await pumpApp(tester, metas, now: () => ahora);
    await tocar(tester, find.byTooltip('Empezar el tiempo de «Meditar»'));
    await atras(tester);
    await tocar(tester, find.byTooltip('Empezar el tiempo de «Leer»'));
    expect(find.text('Meditar'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
  });

  testWidgets('rf21.2 se empieza desde el detalle', (tester) async {
    await pumpApp(tester, metas, now: () => ahora);
    await tocar(tester, find.byTooltip('Ver «Leer»'));
    await tester.scrollUntilVisible(find.text('Empezar 10 minutos'), 100);
    await tocar(tester, find.text('Empezar 10 minutos'));
    expect(find.text('10:00'), findsOneWidget);
    await atras(tester);
    expect(find.text('Ver el tiempo'), findsOneWidget);
  });

  testWidgets('rf21.2 un toque en la tarjeta la marca sin temporizador', (
    tester,
  ) async {
    await pumpApp(tester, metas, now: () => ahora);
    await tocar(tester, find.text('Meditar'));
    expect(estado(), CheckInStatus.done);
    expect(find.byTooltip('Empezar el tiempo de «Meditar»'), findsNothing);
  });

  testWidgets('rf21.7 y s81 el sonido suena solo mientras corre y se ve', (
    tester,
  ) async {
    final sonido = FakeSoundPlayer();
    final guardado = FakeTimerRepository();
    await pumpApp(
      tester,
      metas,
      now: () => ahora,
      sound: sonido,
      timer: guardado,
    );
    await tocar(tester, find.byTooltip('Empezar el tiempo de «Meditar»'));
    expect(sonido.playing, FocusSound.silence);
    await tocar(tester, find.text('Lluvia'));
    expect(sonido.playing, FocusSound.rain);
    expect(guardado.chosen, FocusSound.rain);
    await tocar(tester, find.text('Pausar'));
    expect(sonido.playing, FocusSound.silence);
    await tocar(tester, find.text('Seguir'));
    expect(sonido.playing, FocusSound.rain);
    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
    }
    await tester.pump();
    expect(sonido.playing, FocusSound.silence);
    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
    }
    await tester.pump();
    expect(sonido.playing, FocusSound.rain);
    await atras(tester);
    expect(sonido.playing, FocusSound.silence);
    expect(sonido.disposed, isTrue);
  });

  testWidgets('rf21.7 recuerda el sonido y calla al terminar', (tester) async {
    final sonido = FakeSoundPlayer();
    await pumpApp(
      tester,
      metas,
      now: () => ahora,
      sound: sonido,
      timer: FakeTimerRepository()..chosen = FocusSound.sea,
    );
    await tocar(tester, find.byTooltip('Empezar el tiempo de «Meditar»'));
    expect(sonido.playing, FocusSound.sea);
    await pasan(tester, const Duration(minutes: 20));
    expect(sonido.playing, FocusSound.silence);
  });
}
