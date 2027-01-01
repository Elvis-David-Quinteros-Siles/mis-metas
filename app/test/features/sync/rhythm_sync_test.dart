import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

/// RF-27 a RF-29 entre dos teléfonos.
void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  // Un viernes.
  var ahora = DateTime(2026, 12, 25, 10);
  final hoy = d('2026-12-25');
  final lunes = d('2026-12-28');

  setUp(() async {
    ahora = DateTime(2026, 12, 25, 10);
    servidor = FakeServer(() => ahora);
    uno = Phone.of(servidor, () => ahora);
    dos = Phone.of(servidor, () => ahora);
    await uno.local.saveOwner('ana');
    await dos.local.saveOwner('ana');
  });
  tearDown(() async {
    await uno.close();
    await dos.close();
  });

  Future<void> sincronizar(List<Phone> telefonos) async {
    for (final telefono in telefonos) {
      expect(await telefono.sync.run(), isA<Ok<void, SyncFailure>>());
      expect(await telefono.queue, isEmpty);
    }
  }

  /// Creada el miércoles, para que el cambio de ritmo espere al lunes.
  Future<Goal> crear(GoalDraft borrador) async {
    ahora = DateTime(2026, 12, 23, 10);
    final meta = await uno.create(borrador);
    ahora = DateTime(2026, 12, 25, 10);
    await sincronizar([uno, dos]);
    return meta;
  }

  test('rf27.1 una meta semanal llega igual al otro teléfono', () async {
    final meta = await crear(const GoalDraft(text: 'Correr', weeklyTimes: 3));
    await uno.goals.toggle(meta.id, hoy);
    await sincronizar([uno, dos]);
    final recibida = await dos.only;
    expect(recibida, await uno.only);
    expect(recibida.goal.schedules.single.weeklyTimes, 3);
    expect(recibida.weekOn(hoy), const WeekProgress(done: 1, asked: 3));
  });

  test(
    'rf27.7 cambiar el ritmo en uno y marcar en otro sin internet',
    () async {
      final meta = await crear(const GoalDraft(text: 'Correr', days: {5}));
      await uno.edit(meta.id, (b) => b.copyWith(weeklyTimes: () => 3));
      await dos.goals.toggle(meta.id, hoy);
      await dos.edit(meta.id, (b) => b.copyWith(text: 'Correr suave'));
      await sincronizar([uno, dos, uno]);
      final final1 = await uno.only;
      expect(final1, await dos.only);
      expect(final1.goal.details.text, 'Correr suave');
      expect(final1.isFulfilledOn(hoy), isTrue);
      expect(final1.goal.rhythmOn(hoy), const Rhythm({5}));
      expect(final1.goal.rhythmOn(lunes), const Rhythm.weekly(3));
    },
  );

  test('rf27.7 los dos cambian el ritmo: vale el último enviado', () async {
    final meta = await crear(const GoalDraft(text: 'Correr', days: {5}));
    await uno.edit(meta.id, (b) => b.copyWith(weeklyTimes: () => 3));
    await dos.edit(meta.id, (b) => b.copyWith(days: {2}));
    await sincronizar([uno, dos, uno]);
    expect((await uno.only).goal.plannedRhythm, const Rhythm({2}));
    expect(await uno.only, await dos.only);
  });

  test('s126 una pausa antes del lunes no pierde el ritmo nuevo', () async {
    final meta = await crear(const GoalDraft(text: 'Correr', days: {5}));
    await uno.edit(meta.id, (b) => b.copyWith(weeklyTimes: () => 3));
    await uno.goals.pause(meta.id, until: d('2026-12-30'));
    await sincronizar([uno, dos]);
    final recibida = (await dos.only).goal;
    expect(recibida.pauseAt(hoy), GoalPause(hoy, d('2026-12-30')));
    expect(recibida.rhythmOn(d('2026-12-31')), const Rhythm.weekly(3));
  });

  test('rf28 un hábito para dejar llega sin cantidad', () async {
    final meta = await crear(
      const GoalDraft(
        text: 'No fumar',
        measure: Quantity(8),
        minimalVersion: 'Uno menos',
      ),
    );
    await uno.edit(meta.id, (b) => b.copyWith(quitting: true));
    // El otro cambia la cantidad sin saberlo.
    await dos.edit(
      meta.id,
      (b) => b.copyWith(measure: () => const Quantity(5)),
    );
    await sincronizar([dos, uno, dos]);
    final detalles = (await dos.only).goal.details;
    expect(detalles, (await uno.only).goal.details);
    expect(detalles.quitting, isTrue);
    expect(detalles.measure, isNull);
    expect(detalles.minimalVersion, isNull);
  });

  test('rf29.1 la subida viaja con la cantidad', () async {
    final meta = goalOf(
      id: 'm',
      createdOn: '2026-12-23',
      measure: const Minutes(10),
      ramp: Ramp(to: 30, by: 5, since: d('2026-12-23')),
    );
    await uno.goalsRepository.create(meta);
    await sincronizar([uno, dos]);
    expect((await dos.only).goal.details, meta.details);
    // Otro cambio sin tocar la duración la conserva.
    await dos.edit('m', (b) => b.copyWith(text: 'Leer más'));
    await sincronizar([dos, uno]);
    expect((await uno.only).goal.details.ramp, meta.details.ramp);
  });

  test('rf04 marcar sigue igual con un ritmo nuevo', () async {
    final meta = await crear(const GoalDraft(text: 'Correr', weeklyTimes: 2));
    await dos.goals.mark(meta.id, hoy, CheckInStatus.done);
    await dos.goals.mark(meta.id, hoy, CheckInStatus.none);
    await sincronizar([dos, uno]);
    expect((await uno.only).isFulfilledOn(hoy), isFalse);
  });
}
