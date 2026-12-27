import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/timer/data/timer_repository_impl.dart';
import 'package:mismetas/features/timer/domain/goal_timer.dart';
import 'package:mismetas/features/timer/domain/timer_use_cases.dart';
import 'package:mismetas/features/timer/presentation/timer_bloc.dart';

import '../../support/fake_goals_repository.dart';
import '../../support/fake_timer.dart';
import '../../support/goals.dart';

void main() {
  final hoy = d('2026-12-25');
  late DateTime ahora;
  late FakeGoalsRepository metas;
  late FakeTimerRepository guardado;
  late FakeTimerAlarm aviso;

  TrackedGoal meditar({CheckInStatus? estado}) => TrackedGoal(
    goalOf(text: 'Meditar', measure: const Minutes(20)),
    {hoy: ?estado},
  );

  setUp(() {
    ahora = DateTime(2026, 12, 25, 10);
    metas = FakeGoalsRepository([
      meditar(),
      TrackedGoal(goalOf(id: 'leer', measure: const Minutes(10)), const {}),
    ]);
    guardado = FakeTimerRepository();
    aviso = FakeTimerAlarm();
  });

  /// Abrir la app: lo único que queda es lo guardado.
  TimerBloc abrir() => TimerBloc(
    TimerUseCases(
      guardado,
      GoalUseCases(metas, () => 'id', () => ahora),
      aviso,
      () => ahora,
    ),
  );

  void prueba(
    String nombre,
    void Function(FakeAsync reloj, void Function(Duration) pasa) cuerpo,
  ) => test(nombre, () {
    fakeAsync((reloj) {
      cuerpo(reloj, (tiempo) {
        reloj.flushMicrotasks();
        for (var s = 0; s < tiempo.inSeconds; s++) {
          ahora = ahora.add(const Duration(seconds: 1));
          reloj.elapse(const Duration(seconds: 1));
        }
      });
    });
  });

  CheckInStatus? estado([String dia = '2026-12-25']) =>
      metas.goals.first.statusOn(d(dia));

  Duration quedan(TimerBloc bloc) => (bloc.state as TimerActive).remaining;

  prueba('rf21.2 y rf21.4 cuenta, avisa y marca la meta', (reloj, pasa) {
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 5));
    expect(quedan(bloc), const Duration(minutes: 15));
    expect(aviso.scheduled, DateTime(2026, 12, 25, 10, 20));
    expect(estado(), isNot(CheckInStatus.done));
    pasa(const Duration(minutes: 15));
    expect(bloc.state, isA<TimerCompleted>());
    expect(estado(), CheckInStatus.done);
    expect(aviso.rings, 1);
    expect(guardado.saved, isNull);

    bloc.add(const TimerUndone());
    reloj.flushMicrotasks();
    expect(estado(), CheckInStatus.none);
    expect(bloc.state, isA<TimerIdle>());
    bloc.close();
  });

  prueba('rf21.4 deshacer devuelve el día a como estaba', (reloj, pasa) {
    metas.goals[0] = meditar(estado: CheckInStatus.minimal);
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 20));
    expect(estado(), CheckInStatus.done);
    bloc.add(const TimerUndone());
    reloj.flushMicrotasks();
    expect(estado(), CheckInStatus.minimal);
    bloc.close();
  });

  prueba('rf21.2 la pausa no cuenta y quita el aviso', (reloj, pasa) {
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 5));
    bloc.add(const TimerPaused());
    pasa(const Duration(hours: 1));
    expect(quedan(bloc), const Duration(minutes: 15));
    expect(aviso.scheduled, isNull);
    bloc.add(const TimerResumed());
    pasa(const Duration(minutes: 1));
    expect(quedan(bloc), const Duration(minutes: 14));
    expect(aviso.scheduled, ahora.add(const Duration(minutes: 14)));
    bloc.close();
  });

  prueba('rf21.3 con la app cerrada sigue contando', (reloj, pasa) {
    abrir()
      ..add(TimerStarted(metas.goals.first))
      ..close();
    reloj.flushMicrotasks();
    ahora = ahora.add(const Duration(minutes: 12));
    final bloc = abrir()..add(const TimerRestored());
    reloj.flushMicrotasks();
    expect(quedan(bloc), const Duration(minutes: 8));
    bloc.close();
  });

  prueba('rf21.3 una pausa también sobrevive al cierre', (reloj, pasa) {
    final antes = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 5));
    antes.add(const TimerPaused());
    reloj.flushMicrotasks();
    antes.close();
    ahora = ahora.add(const Duration(hours: 3));
    final bloc = abrir()..add(const TimerRestored());
    reloj.flushMicrotasks();
    expect(quedan(bloc), const Duration(minutes: 15));
    expect((bloc.state as TimerActive).timer.isPaused, isTrue);
    bloc.close();
  });

  prueba('s70 y s79 al volver a abrir se marca el día en que se inició', (
    reloj,
    pasa,
  ) {
    ahora = DateTime(2026, 12, 25, 23, 50);
    abrir()
      ..add(TimerStarted(metas.goals.first))
      ..close();
    reloj.flushMicrotasks();
    ahora = DateTime(2026, 12, 26, 8);
    final bloc = abrir()..add(const TimerRestored());
    reloj.flushMicrotasks();
    expect(bloc.state, isA<TimerCompleted>());
    expect(estado(), CheckInStatus.done);
    expect(estado('2026-12-26'), isNot(CheckInStatus.done));
    // Android ya avisó: no suena horas después.
    expect(aviso.rings, 0);
    bloc.close();
  });

  prueba('s70 al pasar de medianoche con la app abierta, también', (
    reloj,
    pasa,
  ) {
    ahora = DateTime(2026, 12, 25, 23, 50);
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 20));
    expect(estado(), CheckInStatus.done);
    expect(estado('2026-12-26'), isNot(CheckInStatus.done));
    bloc.close();
  });

  prueba('rf21.8 solo hay uno a la vez', (reloj, pasa) {
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 1));
    bloc.add(TimerStarted(metas.goals.last));
    pasa(const Duration(minutes: 1));
    expect((bloc.state as TimerActive).goal.goal.id, 'meta-1');
    expect(quedan(bloc), const Duration(minutes: 18));
    bloc.close();
  });

  for (final (nombre, respuesta, esperado) in [
    ('cumplida', CheckInStatus.done, CheckInStatus.done),
    ('mínima', CheckInStatus.minimal, CheckInStatus.minimal),
    ('nada', null, CheckInStatus.none),
  ]) {
    prueba('rf21.5 al terminar antes se pregunta: $nombre', (reloj, pasa) {
      final bloc = abrir()..add(TimerStarted(metas.goals.first));
      pasa(const Duration(minutes: 5));
      bloc.add(const TimerEndRequested());
      pasa(const Duration(minutes: 30));
      expect((bloc.state as TimerActive).asking, isTrue);
      expect(quedan(bloc), const Duration(minutes: 15));
      bloc.add(TimerCounted(respuesta));
      reloj.flushMicrotasks();
      expect(bloc.state, isA<TimerIdle>());
      expect(estado(), esperado);
      expect(guardado.saved, isNull);
      expect(aviso.scheduled, isNull);
      expect(aviso.rings, 0);
      bloc.close();
    });
  }

  prueba('rf21.5 también se puede seguir', (reloj, pasa) {
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 5));
    bloc
      ..add(const TimerEndRequested())
      ..add(const TimerResumed());
    pasa(const Duration(minutes: 1));
    expect((bloc.state as TimerActive).asking, isFalse);
    expect(quedan(bloc), const Duration(minutes: 14));
    bloc.close();
  });

  prueba('rf21.4 si no se pudo guardar, no se pierde', (reloj, pasa) {
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 19));
    metas.nextFailure = GoalFailure.storage;
    pasa(const Duration(minutes: 1));
    expect(guardado.saved, isNotNull);
    metas.nextFailure = null;
    bloc.add(const TimerTicked());
    reloj.flushMicrotasks();
    expect(estado(), CheckInStatus.done);
    bloc.close();
  });

  prueba('rf21 si la meta se eliminó, se descarta sin molestar', (reloj, pasa) {
    abrir()
      ..add(TimerStarted(metas.goals.first))
      ..close();
    reloj.flushMicrotasks();
    metas.goals.removeAt(0);
    final bloc = abrir()..add(const TimerRestored());
    reloj.flushMicrotasks();
    expect(bloc.state, isA<TimerIdle>());
    expect(guardado.saved, isNull);
    expect(aviso.scheduled, isNull);
    bloc.close();
  });

  prueba('rf21 al cerrar sesión no queda ningún aviso', (reloj, pasa) {
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(minutes: 1));
    bloc.add(const TimerSignedOut());
    reloj.flushMicrotasks();
    expect(aviso.scheduled, isNull);
    expect(bloc.state, isA<TimerIdle>());
    bloc.close();
  });

  prueba('s80 sin «Hora exacta» lo explica solo la primera vez', (reloj, pasa) {
    aviso.punctual = false;
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(seconds: 3));
    expect(aviso.requests, 1);
    expect((bloc.state as TimerActive).explainDelay, isTrue);
    bloc.add(const TimerDelayAnswered(allow: false));
    pasa(const Duration(seconds: 1));
    expect((bloc.state as TimerActive).explainDelay, isFalse);
    expect(aviso.punctual, isFalse);
    bloc
      ..add(const TimerCounted(null))
      ..add(TimerStarted(metas.goals.first));
    pasa(const Duration(seconds: 1));
    expect((bloc.state as TimerActive).explainDelay, isFalse);
    bloc.close();
  });

  prueba('s80 si la permite, el aviso se programa otra vez', (reloj, pasa) {
    aviso.punctual = false;
    final bloc = abrir()..add(TimerStarted(metas.goals.first));
    pasa(const Duration(seconds: 1));
    aviso.scheduled = null;
    bloc.add(const TimerDelayAnswered(allow: true));
    reloj.flushMicrotasks();
    expect(aviso.punctual, isTrue);
    expect(aviso.scheduled, isNotNull);
    bloc.close();
  });

  test('rf21.3 atrasar el reloj no alarga lo ya contado', () {
    final timer = GoalTimer(
      goalId: 'x',
      date: hoy,
      duration: const Duration(minutes: 20),
      accumulated: const Duration(minutes: 5),
      runningSince: ahora,
    );
    expect(
      timer.remaining(ahora.subtract(const Duration(hours: 1))),
      const Duration(minutes: 15),
    );
  });

  test('rf21.8 se guarda en el teléfono y se borra', () async {
    final base = AppDatabase(NativeDatabase.memory());
    addTearDown(base.close);
    final repositorio = TimerRepositoryImpl(base);
    expect(await repositorio.current(), isNull);
    final timer = GoalTimer(
      goalId: 'x',
      date: hoy,
      duration: const Duration(minutes: 20),
      runningSince: ahora,
    );
    for (final uno in [timer, timer.paused(ahora.add(Duration.zero))]) {
      await repositorio.save(uno);
      expect(await repositorio.current(), uno);
    }
    await repositorio.clear();
    expect(await repositorio.current(), isNull);
  });
}
