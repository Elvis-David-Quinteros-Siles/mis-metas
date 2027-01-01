import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_sync_repository.dart';
import '../../support/goals.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeSyncRepository sincronizacion;
  setUp(() => sincronizacion = FakeSyncRepository());

  final conMeta = [TrackedGoal(goalOf(), const {})];

  Future<void> abrir(WidgetTester tester, [List<TrackedGoal>? metas]) =>
      pumpApp(
        tester,
        FakeGoalsRepository(metas ?? conMeta),
        sync: sincronizacion,
      );

  testWidgets('rf12.3 al día no muestra nada', (tester) async {
    await abrir(tester);
    expect(sincronizacion.runs, 1);
    expect(find.byTooltip('Cambios sin enviar'), findsNothing);
  });

  testWidgets('rf12.3 sin internet muestra que hay cambios guardados', (
    tester,
  ) async {
    final accesible = tester.ensureSemantics();
    sincronizacion
      ..failure = SyncFailure.offline
      ..pending = const PendingChanges(waiting: 2);
    await abrir(tester);
    await tester.pump(const Duration(seconds: 1));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    final antes = sincronizacion.runs;
    await tester.tap(find.byTooltip('Cambios sin enviar'));
    await tester.pump();
    expect(sincronizacion.runs, antes + 1);
    expect(
      find.text('Sin conexión. Tus cambios están guardados aquí.'),
      findsOneWidget,
    );

    sincronizacion
      ..failure = null
      ..pending = const PendingChanges();
    sincronizacion.connection.add(null);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Cambios sin enviar'), findsNothing);
    accesible.dispose();
  });

  testWidgets('s31 un cambio rechazado se puede reintentar o descartar', (
    tester,
  ) async {
    for (final (boton, reintentos, descartes) in [
      ('Reintentar', 1, 0),
      ('Descartar', 1, 1),
    ]) {
      sincronizacion.pending = const PendingChanges(rejected: 1);
      if (reintentos == 1 && descartes == 0) await abrir(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Un cambio no se pudo enviar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(boton));
      await tester.pumpAndSettle();
      expect(sincronizacion.retried, reintentos);
      expect(sincronizacion.discarded, descartes);
      expect(find.byTooltip('Un cambio no se pudo enviar'), findsNothing);
    }
  });

  testWidgets('rf12.2 al volver a la app busca cambios', (tester) async {
    await abrir(tester);
    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
    }
    await tester.pumpAndSettle();
    expect(sincronizacion.runs, 2);
  });

  testWidgets('rf12.2 en un teléfono nuevo no dice que faltan metas', (
    tester,
  ) async {
    sincronizacion
      ..firstDownload = true
      ..hold();
    await abrir(tester, []);
    expect(find.text('Buscando tus metas…'), findsOneWidget);
    expect(find.text('Escribir mi primera meta'), findsOneWidget);
    sincronizacion.release();
    await tester.pumpAndSettle();
    expect(
      find.textContaining('El sol espera tu primera meta'),
      findsOneWidget,
    );
  });

  testWidgets('rf01.5 al cerrar sesión deja de sincronizar', (tester) async {
    await abrir(tester);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Cerrar sesión'));
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    sincronizacion.connection.add(null);
    await tester.pumpAndSettle();
    expect(sincronizacion.runs, 1);
  });
}
