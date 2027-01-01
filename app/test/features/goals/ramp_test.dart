import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/data/goals_repository_impl.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

import '../../support/goals.dart';

/// RF-29: subir poco a poco.
void main() {
  late AppDatabase base;
  late GoalUseCases metas;
  late GoalsRepositoryImpl repositorio;
  late DateTime ahora;
  final inicio = d('2026-12-01');

  setUp(() {
    ahora = DateTime(2026, 12, 1, 10);
    base = AppDatabase(NativeDatabase.memory());
    var ids = 0;
    String nuevo() => 'id-${ids++}';
    repositorio = GoalsRepositoryImpl(base, nuevo, () => ahora);
    metas = GoalUseCases(repositorio, nuevo, () => ahora);
  });
  tearDown(() => base.close());

  Future<TrackedGoal> leer() async => (await metas.watchGoals().first).single;
  Future<int> valor() async => (await leer()).goal.details.measure!.value;
  Future<int?> oferta() async => (await leer()).raiseOffer(metas.today);

  Future<String> crear({
    GoalMeasure medida = const Minutes(10),
    int hasta = 30,
    int de = 5,
  }) async {
    final creada = await metas.create(
      GoalDraft(text: 'Leer', measure: medida, ramp: (to: hasta, by: de)),
    );
    return (creada as Ok<Goal, GoalFailure>).value.id;
  }

  /// Cumple hoy y los días siguientes, y se queda en el último.
  Future<void> cumplir(
    String id,
    int dias, {
    int cada = 1,
    CheckInStatus estado = CheckInStatus.done,
  }) async {
    for (var i = 0; i < dias; i++) {
      if (i > 0) ahora = ahora.add(Duration(days: cada));
      await metas.mark(id, metas.today, estado);
    }
  }

  void manana() => ahora = ahora.add(const Duration(days: 1));

  test(
    'rf29.2 propone tras 7 días cumplidos, aunque no sean seguidos',
    () async {
      final id = await crear();
      await cumplir(id, 6, cada: 3);
      expect(await oferta(), isNull);
      manana();
      await cumplir(id, 1);
      expect(await oferta(), 15);
      expect(await valor(), 10);
    },
  );

  test('rf29.2 solo sube si la persona acepta, y una sola vez', () async {
    final id = await crear();
    await cumplir(id, 7);
    expect((await metas.raise(id) as Ok<bool, GoalFailure>).value, isFalse);
    expect(await valor(), 15);
    expect(await oferta(), isNull);
    await metas.raise(id);
    expect(await valor(), 15);
  });

  test(
    'rf29.2 el día en que se acepta no cuenta para el valor nuevo',
    () async {
      final id = await crear();
      await cumplir(id, 7);
      await metas.raise(id);
      manana();
      await cumplir(id, 6);
      expect(await oferta(), isNull);
      manana();
      await cumplir(id, 1);
      expect(await oferta(), 20);
    },
  );

  test('rf29.3 «Ahora no» espera otros 7 días cumplidos', () async {
    final id = await crear();
    await cumplir(id, 7);
    await metas.postponeRaise(id);
    expect(await oferta(), isNull);
    manana();
    await cumplir(id, 6);
    expect(await oferta(), isNull);
    manana();
    await cumplir(id, 1);
    expect(await oferta(), 15);
    expect(await valor(), 10);
  });

  test('rf29.4 bajar no pierde la racha ni cambia los días pasados', () async {
    final id = await crear(medida: const Quantity(10, 'páginas'), hasta: 20);
    for (var i = 0; i < 3; i++) {
      if (i > 0) manana();
      await metas.addAmount(id, metas.today, 10);
    }
    await metas.lower(id);
    final despues = await leer();
    expect(despues.goal.details.measure, const Quantity(5, 'páginas'));
    expect(despues.goal.details.ramp!.plan, (to: 20, by: 5));
    expect(despues.streak(metas.today), 3);
    expect(despues.amounts[inicio], (amount: 10, target: 10));
  });

  test('rf29.4 no baja de lo que tiene sentido', () async {
    final id = await crear(medida: const Quantity(4), hasta: 20);
    await metas.lower(id);
    expect(await valor(), 2);
    expect((await leer()).goal.details.previousValue, isNull);
    await metas.lower(id);
    expect(await valor(), 2);
  });

  test('rf29.5 no pasa del valor final, lo avisa y no propone más', () async {
    final id = await crear(medida: const Minutes(28));
    await cumplir(id, 7);
    expect(await oferta(), 30);
    expect((await metas.raise(id) as Ok<bool, GoalFailure>).value, isTrue);
    expect(await valor(), 30);
    expect((await leer()).goal.details.ramp, isNull);
    manana();
    await cumplir(id, 8);
    expect(await oferta(), isNull);
  });

  test('s130 la versión mínima no cuenta, y en pausa no se propone', () async {
    final id = await crear();
    await cumplir(id, 8, estado: CheckInStatus.minimal);
    expect(await oferta(), isNull);
    manana();
    await cumplir(id, 7);
    expect(await oferta(), 15);
    manana();
    await metas.pause(id);
    expect(await oferta(), isNull);
  });

  test(
    'rf29.1 editar otra cosa no reinicia la cuenta; la medida, sí',
    () async {
      final id = await crear();
      await cumplir(id, 7);
      final borrador = GoalDraft.of((await leer()).goal);
      await metas.edit(id, borrador.copyWith(text: 'Leer más'));
      expect(await oferta(), 15);
      await metas.edit(id, borrador.copyWith(measure: () => const Minutes(12)));
      expect(await oferta(), isNull);
    },
  );

  test('rf29.1 revisa el valor final y el aumento', () {
    GoalFailure? error(int hasta, int de, [int minutos = 10]) => GoalDraft(
      text: 'Leer',
      measure: Minutes(minutos),
      ramp: (to: hasta, by: de),
    ).failure;
    expect(error(30, 5), isNull);
    expect(error(10, 5), GoalFailure.rampNotAllowed);
    expect(error(30, 0), GoalFailure.rampNotAllowed);
    expect(error(181, 5), GoalFailure.rampNotAllowed);
    // Sin cantidad ni duración no cuenta lo escrito en la subida.
    const sin = GoalDraft(text: 'Leer', ramp: (to: 1, by: 0));
    expect(sin.failure, isNull);
    expect(sin.detailsOn(inicio).ramp, isNull);
  });
}
