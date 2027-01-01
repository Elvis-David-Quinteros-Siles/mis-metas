import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/ids.dart';
import 'package:mismetas/core/key_value_store.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/auth/data/auth_api.dart';
import 'package:mismetas/features/auth/data/auth_interceptor.dart';
import 'package:mismetas/features/auth/data/session_manager.dart';
import 'package:mismetas/features/auth/data/token_store.dart';
import 'package:mismetas/features/coach/data/coach_repository_impl.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/photos.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/progress/domain/progress.dart';
import 'package:mismetas/features/reminders/data/reminders_repository_impl.dart';
import 'package:mismetas/features/reminders/domain/reminder_settings.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../test/support/phone.dart';

const _url = String.fromEnvironment(
  'MISMETAS_API_URL',
  defaultValue: 'http://localhost:8080',
);

/// Corta la conexión al azar: antes de que la petición salga, o después de que
/// el servidor la aplicó, y entonces se pierde la respuesta.
class _Unreliable implements HttpClientAdapter {
  _Unreliable(this._random);

  final Random _random;
  final _real = IOHttpClientAdapter();
  bool cuts = false;
  int lost = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final chance = cuts ? _random.nextInt(8) : 8;
    if (chance == 0) throw _cut(options);
    final response = await _real.fetch(options, requestStream, cancelFuture);
    if (chance > 2) return response;
    await response.stream.drain<void>();
    lost++;
    throw _cut(options);
  }

  static DioException _cut(RequestOptions options) =>
      DioException.connectionError(requestOptions: options, reason: 'corte');

  @override
  void close({bool force = false}) => _real.close(force: force);
}

class _Memory implements KeyValueStore {
  final _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}

/// Necesita el servidor en marcha: comprueba también el contrato GraphQL.
void main() {
  final azar = Random(const int.fromEnvironment('SEMILLA', defaultValue: 4));
  final correo = 'prueba-${newUuidV7()}@ejemplo.test';
  final clave = newUuidV7();
  final auth = AuthApi(Dio(BaseOptions(baseUrl: _url)));
  var desfase = Duration.zero;
  DateTime ahora() => DateTime.now().subtract(desfase);

  late Phone uno;
  late Phone dos;
  late Dio dioUno;
  final redes = <_Unreliable>[];

  Future<(Phone, Dio)> telefono({required bool registrar}) async {
    final tokens = registrar
        ? await auth.register(correo, clave, 'America/La_Paz')
        : await auth.login(correo, clave);
    final store = TokenStore(_Memory());
    await store.save(tokens);
    final red = _Unreliable(azar);
    redes.add(red);
    final dio = Dio(BaseOptions(baseUrl: _url))..httpClientAdapter = red;
    dio.interceptors.add(
      AuthInterceptor(SessionManager(auth, store, DateTime.now), dio),
    );
    final phone = Phone(dio, ahora);
    await phone.local.saveOwner(tokens.userId);
    return (phone, dio);
  }

  setUpAll(() async {
    (uno, dioUno) = await telefono(registrar: true);
    (dos, _) = await telefono(registrar: false);
  });
  tearDownAll(() async {
    expect(await AccountApi(dioUno).deleteAccount(clave), isTrue);
    await uno.close();
    await dos.close();
  });

  Future<void> sincronizar(List<Phone> telefonos) async {
    for (final telefono in telefonos) {
      expect(await telefono.sync.run(), isA<Ok<void, SyncFailure>>());
    }
  }

  Future<void> esperarIguales() async {
    expect(await uno.queue, isEmpty);
    expect(await dos.queue, isEmpty);
    expect(await dos.active, await uno.active);
    expect(await dos.deleted, await uno.deleted);
  }

  test(
    'rf09 la IA simulada propone y la meta aceptada se sincroniza',
    () async {
      final ia = CoachUseCases(CoachRepositoryImpl(dioUno));
      final respuesta = await ia.suggest(
        const Wish(
          text: ' Aprender inglés ',
          why: 'Para viajar',
          availableAt: DayPart.night,
        ),
      );
      final propuestas = switch (respuesta) {
        Ok(value: CoachProposals(:final drafts)) => drafts,
        _ => fail('$respuesta'),
      };
      expect(propuestas, isNotEmpty);
      expect(await uno.active, isEmpty);
      final meta = await uno.create(propuestas.first);
      await sincronizar([uno, dos]);
      expect((await dos.only).goal.details, meta.details);
      await dos.goals.delete(meta.id);
      await sincronizar([dos, uno]);
      await esperarIguales();

      expect(
        await ia.improve('Leer', ''),
        isA<Ok<CoachAnswer, CoachFailure>>().having(
          (r) => r.value,
          'respuesta',
          isA<CoachProposals>().having((p) => p.drafts, 'metas', hasLength(1)),
        ),
      );
      expect(
        await ia.suggest(const Wish(text: 'Quiero hacerme daño')),
        isA<Ok<CoachAnswer, CoachFailure>>().having(
          (r) => r.value,
          'respuesta',
          isA<CoachSupport>(),
        ),
      );
    },
  );

  test('rf12.2 una meta con todos sus datos llega al otro teléfono', () async {
    final meta = await uno.create(
      const GoalDraft(
        text: 'Leer 🌱',
        days: {1, 3, 7},
        dayPart: DayPart.night,
        cue: 'La cena',
        why: 'Me relaja',
        minimalVersion: '1 página',
      ),
    );
    await uno.goals.recordMinimal(meta.id, uno.goals.today);
    await sincronizar([uno, dos]);
    final recibida = await dos.only;
    expect(recibida.goal.details, meta.details);
    expect(recibida.goal.schedules, meta.schedules);
    expect(recibida.statuses, {uno.goals.today: CheckInStatus.minimal});
    await dos.goals.delete(meta.id);
    await sincronizar([dos, uno]);
    await esperarIguales();
  });

  test('rf06.1 un horario cambiado llega al otro teléfono', () async {
    const horario = ReminderSettings(
      morningTime: ReminderTime(6, 15),
      eveningEnabled: false,
    );
    await RemindersRepositoryImpl(uno.db, newUuidV7).saveSettings(horario);
    await sincronizar([uno, dos]);
    expect(
      await RemindersRepositoryImpl(dos.db, newUuidV7).watchSettings().first,
      horario,
    );
    await esperarIguales();
  });

  test(
    'rf16 los días difíciles llegan al otro teléfono y se deshacen',
    () async {
      // Creada hace dos días, para tener racha antes del descanso.
      desfase = const Duration(days: 2);
      final meta = await uno.create(const GoalDraft(text: 'Caminar'));
      await uno.goals.toggle(meta.id, uno.goals.today);
      desfase = Duration.zero;
      final hoy = uno.goals.today;
      final ayer = hoy.addDays(-1);
      final manana = hoy.addDays(1);
      await uno.goals.setRest(ayer, resting: true);
      await uno.goals.setRest(manana, resting: true);
      await uno.goals.setSkipped(meta.id, hoy, skipped: true);
      await sincronizar([uno, dos]);
      final recibida = await dos.only;
      expect(recibida.restDays, {ayer, manana});
      expect(recibida.skipped, {hoy});
      expect(recibida.streak(hoy), 1);

      // El otro teléfono deshace una parte y empieza de nuevo.
      await dos.goals.setRest(manana, resting: false);
      await dos.goals.setSkipped(meta.id, hoy, skipped: false);
      await dos.goals.restart(meta.id);
      await sincronizar([dos, uno]);
      final devuelta = await uno.only;
      expect(devuelta.restDays, {ayer});
      expect(devuelta.skipped, isEmpty);
      expect(devuelta.goal.restartedOn, hoy);
      expect(devuelta.streak(hoy), 0);
      expect(devuelta.bestStreak(hoy), 1);
      expect(devuelta.fulfilledDays, 1);

      await uno.goals.setRest(ayer, resting: false);
      await uno.goals.delete(meta.id);
      await sincronizar([uno, dos]);
      await esperarIguales();
    },
  );

  test('rf18.5 rf19 los premios y los retos llegan al otro teléfono', () async {
    desfase = const Duration(days: 1);
    final meta = await uno.create(const GoalDraft(text: 'Dibujar'));
    desfase = Duration.zero;
    final hoy = uno.goals.today;
    await sincronizar([uno, dos]);

    // Sin conexión, cada teléfono empieza un reto: queda uno solo (S-77).
    await uno.progress.startChallenge(meta.id, 21, reward: 'Cine');
    await dos.progress.startChallenge(meta.id, 30, reward: 'Un libro');
    await uno.progress.saveAchievementReward((
      goalId: meta.id,
      milestone: 7,
    ), 'Una siesta');
    await uno.goals.toggle(meta.id, hoy);
    await sincronizar([uno, dos, uno]);
    Future<Progress> avance(Phone telefono) => telefono.progress.watch().first;
    final primero = await avance(uno);
    final segundo = await avance(dos);
    final reto = primero.activeChallenge(meta.id)!;
    expect(segundo.activeChallenge(meta.id), reto);
    expect(reto.progress(segundo.goal(meta.id)!), 1);
    expect(segundo.rewards.toSet(), primero.rewards.toSet());
    expect(
      segundo.rewardOf((goalId: meta.id, milestone: 7))?.text,
      'Una siesta',
    );

    // El otro teléfono lo deja, y cambia y disfruta el premio.
    await dos.progress.leaveChallenge(reto);
    final siesta = segundo.rewardOf((goalId: meta.id, milestone: 7))!;
    await dos.progress.enjoy(siesta);
    await sincronizar([dos, uno]);
    final despues = await avance(uno);
    expect(despues.activeChallenge(meta.id), isNull);
    expect(despues.rewardOf((goalId: meta.id, milestone: 7))?.enjoyedOn, hoy);
    expect(despues.challenges.toSet(), (await avance(dos)).challenges.toSet());

    await uno.progress.removeReward(siesta);
    await uno.goals.delete(meta.id);
    await sincronizar([uno, dos]);
    expect(
      (await avance(dos)).rewardOf((goalId: meta.id, milestone: 7)),
      isNull,
    );
    // En «Borradas», su día sigue contando para la planta (S-65).
    expect((await avance(dos)).plant, (await avance(uno)).plant);
    expect((await avance(dos)).plant.days, greaterThan(0));
    await esperarIguales();
  });

  test('rf07 una foto se ve en el otro teléfono y se puede quitar', () async {
    final foto = await File('test/goldens/ajustes_claro.png').readAsBytes();
    uno.camera = foto;
    final id = (await uno.photos.pick(
      PhotoSource.camera,
    ) as Ok<String?, PhotoFailure>).value;
    final meta = await uno.create(GoalDraft(text: 'Foto', photoId: id));
    await sincronizar([uno, dos]);
    await esperarIguales();
    final recibida = (await dos.active).firstWhere((g) => g.goal.id == meta.id);
    final photoId = recibida.goal.details.photoId!;
    expect(photoId, isNot(id));
    final descargada =
        await dos.photos.open(photoId) as Ok<List<int>, PhotoFailure>;
    // El servidor la convirtió a JPEG (S-21).
    expect(descargada.value.take(3), [0xFF, 0xD8, 0xFF]);

    await dos.edit(meta.id, (d) => d.copyWith(photoId: () => null));
    await sincronizar([dos, uno]);
    await esperarIguales();
    expect(
      (await uno.active)
          .firstWhere((g) => g.goal.id == meta.id)
          .goal
          .details
          .photoId,
      isNull,
    );

    // El servidor rechaza lo que no es una foto.
    uno.camera = Uint8List.fromList('no soy una foto'.codeUnits);
    final falsa = (await uno.photos.pick(
      PhotoSource.gallery,
    ) as Ok<String?, PhotoFailure>).value;
    await uno.edit(meta.id, (d) => d.copyWith(photoId: () => falsa));
    await sincronizar([uno]);
    expect((await uno.repository.watchPending().first).rejected, 1);
    await uno.repository.discardRejected();
    await uno.goals.delete(meta.id);
    await sincronizar([uno, dos]);
    await esperarIguales();
  });

  test(
    'rf25.3 las áreas llegan al otro teléfono, también con cortes',
    () async {
      for (final red in redes) {
        red.cuts = true;
      }
      final area = (await uno.areas.create(
        'Música 🎵',
        6,
      ) as Ok<Area, AreaFailure>).value;
      final meta = await uno.create(GoalDraft(text: 'Tocar', areaId: area.id));
      // Cada intento puede perder la petición o su respuesta.
      for (var i = 0; i < 12; i++) {
        await uno.sync.run();
        await dos.sync.run();
      }
      for (final red in redes) {
        red.cuts = false;
      }
      await sincronizar([uno, dos]);
      expect((await dos.only).goal.details.areaId, area.id);
      expect(await dos.areas.watch().first, await uno.areas.watch().first);
      expect((await dos.areas.watch().first).where((a) => a.id == area.id), [
        area,
      ]);

      // El otro teléfono cambia la propia y una de la app, y después las quita.
      final salud = (await dos.areas.watch().first).first;
      await dos.areas.edit(area, 'Guitarra', 9);
      await dos.areas.edit(salud, 'Mi cuerpo', 8);
      await sincronizar([dos, uno]);
      final cambiadas = await uno.areas.watch().first;
      expect(cambiadas.first.name, 'Mi cuerpo');
      expect(cambiadas.singleWhere((a) => a.id == area.id).name, 'Guitarra');
      for (final a in cambiadas.where(
        (a) => {area.id, salud.id}.contains(a.id),
      )) {
        await uno.areas.remove(a);
      }
      await sincronizar([uno, dos]);
      final quedan = await dos.areas.watch().first;
      expect(quedan, await uno.areas.watch().first);
      expect(quedan, hasLength(5));
      expect((await dos.only).goal.details.text, 'Tocar');
      await dos.goals.delete(meta.id);
      await sincronizar([dos, uno]);
      await esperarIguales();
    },
  );

  test('rf26 la pausa llega al otro teléfono y conserva la racha', () async {
    desfase = const Duration(days: 2);
    final meta = await uno.create(const GoalDraft(text: 'Nadar'));
    await uno.goals.toggle(meta.id, uno.goals.today);
    desfase = const Duration(days: 1);
    await uno.goals.toggle(meta.id, uno.goals.today);
    desfase = Duration.zero;
    final hoy = uno.goals.today;
    final hasta = hoy.addDays(6);
    await uno.goals.pause(meta.id, until: hasta);
    await sincronizar([uno, dos]);
    final pausada = await dos.only;
    expect(pausada.goal.pauseAt(hoy), GoalPause(hoy, hasta));
    expect(pausada.streak(hoy), 2);

    await dos.goals.resumeAll();
    await sincronizar([dos, uno]);
    expect((await uno.only).goal.pauseAt(hoy), isNull);
    expect((await uno.only).streak(hoy), 2);

    // Sin fecha final, para todas.
    await uno.goals.pauseAll();
    await sincronizar([uno, dos]);
    expect((await dos.only).goal.pauseAt(hoy), GoalPause(hoy));
    await dos.goals.delete(meta.id);
    await sincronizar([dos, uno]);
    await esperarIguales();
  });

  test(
    'rf27 rf28 rf29 los ritmos llegan al otro teléfono, con cortes',
    () async {
      for (final red in redes) {
        red.cuts = true;
      }
      desfase = const Duration(days: 6);
      final nadar = await uno.create(
        const GoalDraft(text: 'Nadar', weeklyTimes: 3),
      );
      final dulces = await uno.create(
        const GoalDraft(text: 'Dulces', quitting: true),
      );
      final leer = await uno.create(
        const GoalDraft(
          text: 'Leer',
          measure: Minutes(10),
          ramp: (to: 30, by: 5),
        ),
      );
      for (var atras = 6; atras >= 0; atras--) {
        desfase = Duration(days: atras);
        await uno.goals.mark(leer.id, uno.goals.today, CheckInStatus.done);
      }
      desfase = Duration.zero;
      final hoy = uno.goals.today;
      await uno.goals.toggle(nadar.id, hoy);
      await uno.goals.toggle(dulces.id, hoy);
      // Cada intento puede perder la petición o su respuesta.
      for (var i = 0; i < 20; i++) {
        await uno.sync.run();
        await dos.sync.run();
      }
      for (final red in redes) {
        red.cuts = false;
      }
      await sincronizar([uno, dos]);
      await esperarIguales();

      Future<TrackedGoal> ver(Phone telefono, String id) async =>
          (await telefono.active).singleWhere((g) => g.goal.id == id);
      expect((await ver(dos, nadar.id)).goal.weeklyTimesOn(hoy), 3);
      expect((await ver(dos, nadar.id)).weekOn(hoy)?.done, 1);
      expect((await ver(dos, dulces.id)).goal.details.quitting, isTrue);
      expect((await ver(dos, leer.id)).raiseOffer(hoy), 15);

      // El otro teléfono acepta subir y cambia el ritmo desde el lunes.
      expect(
        await dos.goals.raise(leer.id),
        isA<Ok<bool, Object?>>().having((r) => r.value, 'es el final', isFalse),
      );
      await dos.edit(nadar.id, (b) => b.copyWith(weeklyTimes: () => null));
      await sincronizar([dos, uno]);
      await esperarIguales();
      final subida = await ver(uno, leer.id);
      expect(subida.goal.details.measure, const Minutes(15));
      expect(subida.raiseOffer(hoy), isNull);
      expect(subida.streak(hoy), 7);
      expect((await ver(uno, nadar.id)).goal.plannedRhythm.isWeekly, isFalse);

      await uno.goals.lower(leer.id);
      for (final meta in [nadar, dulces, leer]) {
        await uno.goals.delete(meta.id);
      }
      await sincronizar([uno, dos]);
      await esperarIguales();
    },
  );

  test('rf30 rf31 lo planeado llega al otro teléfono, con cortes', () async {
    for (final red in redes) {
      red.cuts = true;
    }
    Future<Planner> ver(Phone telefono) => telefono.planner.watch().first;
    void bien(PlannerResult resultado) =>
        expect(resultado, isA<Ok<void, PlannerFailure>>());
    final hoy = uno.planner.today;
    final maniana = hoy.addDays(1);

    final tesis = (await uno.planner.createProject(
      ProjectDraft(name: 'Mi tesis 🎓', why: 'Para graduarme', dueOn: maniana),
      ['Tema', 'Notas', 'Borrador'],
    ) as Ok<Project, PlannerFailure>).value;
    bien(await uno.planner.addTask('Pagar la luz', plannedOn: hoy));
    bien(await uno.planner.addTask('Ordenar las fotos'));
    bien(
      await uno.planner.addDate(
        DateDraft(
          name: 'Boda de Ana',
          date: hoy.addDays(40),
          yearly: true,
          remindBefore: 7,
        ),
      ),
    );
    final luz = (await ver(uno)).tasks
        .singleWhere((t) => t.text == 'Pagar la luz');
    bien(await uno.planner.choose(maniana, [luz.id, tesis.id]));
    // Cada intento puede perder la petición o su respuesta.
    for (var i = 0; i < 20; i++) {
      await uno.sync.run();
      await dos.sync.run();
    }
    for (final red in redes) {
      red.cuts = false;
    }
    await sincronizar([uno, dos]);
    await esperarIguales();
    final recibido = await ver(dos);
    expect(recibido, await ver(uno));
    expect(recibido.projects.single.project, tesis);
    expect(recibido.projects.single.steps, hasLength(3));
    expect(recibido.tasks, hasLength(2));
    expect(recibido.dates.single.remindBefore, 7);
    expect(recibido.focusOn(maniana), [luz.id, tesis.id]);

    // Sin conexión, uno marca un paso y el otro cambia el orden.
    final pasos = recibido.projects.single.steps;
    bien(
      await uno.planner.markStep(
        recibido.projects.single,
        pasos.first,
        done: true,
      ),
    );
    bien(
      await dos.planner.reviseProject(
        recibido.projects.single,
        ProjectDraft(name: 'Tesis', why: tesis.why, dueOn: tesis.dueOn),
        [
          for (final paso in [pasos[2], pasos[0], pasos[1]])
            StepDraft(paso.text, id: paso.id),
        ],
        removed: const {},
      ),
    );
    bien(await dos.planner.markTask(luz, done: true));
    await sincronizar([uno, dos, uno]);
    await esperarIguales();
    final junto = await ver(uno);
    expect(junto, await ver(dos));
    expect(junto.projects.single.project.name, 'Tesis');
    expect(
      [for (final p in junto.projects.single.steps) p.text],
      ['Borrador', 'Tema', 'Notas'],
    );
    expect(junto.projects.single.done, 1);
    expect(junto.tasks.singleWhere((t) => t.id == luz.id).doneOn, hoy);

    // Terminarla pide todos los pasos; después se quita todo.
    for (final paso in junto.projects.single.steps.where((p) => !p.isDone)) {
      bien(await uno.planner.markStep(junto.projects.single, paso, done: true));
    }
    bien(await uno.planner.finish((await ver(uno)).projects.single));
    await sincronizar([uno, dos]);
    expect((await ver(dos)).projects.single.project.finishedOn, hoy);
    final todo = await ver(dos);
    bien(await dos.planner.removeProject(todo.projects.single.project));
    for (final tarea in todo.tasks) {
      bien(await dos.planner.removeTask(tarea));
    }
    bien(await dos.planner.removeDate(todo.dates.single));
    await sincronizar([dos, uno]);
    await esperarIguales();
    final vacio = await ver(uno);
    expect(vacio, await ver(dos));
    expect([vacio.projects, vacio.tasks, vacio.dates], everyElement(isEmpty));
  });

  test('rf32 rf33 las notas, los motivos y la hora llegan al otro '
      'teléfono', () async {
    final meta = (await uno.create(const GoalDraft(text: 'Leer'))).id;
    await sincronizar([uno, dos]);
    final hoy = uno.goals.today;
    Future<Journal> diario(Phone t) => t.journal.watch().first;
    Future<void> escribir(Phone t, String texto, Mood? animo) async => expect(
      await t.journal.saveNote(DayNote(hoy, text: texto, mood: animo)),
      isA<Ok<void, Object?>>(),
    );

    await escribir(uno, 'Del uno', Mood.calm);
    await escribir(uno, 'Del uno, otra vez', Mood.calm);
    await escribir(dos, 'Del dos', Mood.tough);
    await sincronizar([uno, dos]);
    final deUno = DayNote(hoy, text: 'Del uno, otra vez', mood: Mood.calm);
    final deDos = DayNote(hoy, text: 'Del dos', mood: Mood.tough);
    expect((await diario(dos)).notes, {hoy: deUno});
    expect((await diario(dos)).conflicts, {hoy: deDos});
    await dos.journal.keep(deDos);

    final mes = LocalDate(hoy.year, hoy.month, 1);
    await dos.journal.saveReview(MonthReview(mes, helped: 'Dormir bien'));
    await dos.goals.setSkipped(meta, hoy, skipped: true);
    await dos.goals.setSkipReason(meta, hoy, SkipReason.noTime);
    await sincronizar([dos, uno]);
    expect(await diario(uno), await diario(dos));
    expect((await diario(uno)).notes, {hoy: deDos});
    expect((await diario(uno)).reviewOf(mes).helped, 'Dormir bien');
    expect((await uno.active).single.reasons, {
      hoy: (reason: SkipReason.noTime, text: null),
    });

    await uno.goals.toggle(meta, hoy);
    await sincronizar([uno, dos]);
    final marcada = (await dos.active).single;
    expect(marcada.reasons, isEmpty);
    expect(marcada.hours.keys, [hoy]);
    await esperarIguales();
    // Las demás pruebas usan la misma cuenta.
    await uno.goals.delete(meta);
    await sincronizar([uno, dos]);
  });

  test('rf34 las cartas y «Lo logré» llegan al otro teléfono, también con '
      'cortes', () async {
    Future<Journal> diario(Phone t) => t.journal.watch().first;
    Future<void> bien(Future<Result<void, Object>> r) async =>
        expect(await r, isA<Ok<void, Object>>());
    final hoy = uno.goals.today;
    for (final red in redes) {
      red.cuts = true;
    }
    // Escrita hace diez días para abrirse hace tres.
    desfase = const Duration(days: 10);
    await bien(
      uno.journal.writeLetter('Querido yo 💌\nSigue.', hoy.addDays(-3)),
    );
    desfase = Duration.zero;
    await bien(uno.journal.writeLetter('Cerrada', hoy.addDays(7)));
    await bien(
      uno.journal.saveWin(text: 'Aprobé', date: LocalDate(1995, 6, 1)),
    );
    // Cada intento puede perder la petición o su respuesta.
    for (var i = 0; i < 12; i++) {
      await uno.sync.run();
      await dos.sync.run();
    }
    for (final red in redes) {
      red.cuts = false;
    }
    await sincronizar([uno, dos]);
    final [lista, cerrada] = (await diario(dos)).letters;
    expect(lista.text, 'Querido yo 💌\nSigue.');
    expect(cerrada.openOn, hoy.addDays(7));
    expect([lista.isOpened, cerrada.isOpened], [false, false]);

    // Los dos la abren sin internet, y uno quita la otra.
    await bien(uno.journal.openLetter(lista));
    await bien(dos.journal.openLetter(lista));
    await bien(dos.journal.removeLetter(cerrada));
    final logro = (await diario(dos)).wins.single;
    await bien(dos.journal.saveWin(id: logro.id, text: 'Todo', date: hoy));
    await sincronizar([uno, dos, uno]);
    expect(await diario(uno), await diario(dos));
    expect((await diario(uno)).letters.single.openedOn, hoy);
    expect((await diario(uno)).wins.single.text, 'Todo');

    await bien(uno.journal.removeLetter(lista));
    await bien(uno.journal.removeWin(logro));
    await sincronizar([uno, dos]);
    expect((await diario(dos)).letters, isEmpty);
    expect((await diario(dos)).wins, isEmpty);
    await esperarIguales();
  });

  test('rf12.1 un cambio rechazado se aparta y se puede descartar', () async {
    desfase = const Duration(days: -5); // El teléfono tiene mal la fecha.
    await uno.create(const GoalDraft(text: 'Del futuro'));
    desfase = Duration.zero;
    await sincronizar([uno]);
    expect((await uno.queue).single.rejected, isTrue);
    await uno.sync.discardRejected();
    await sincronizar([uno]);
    await esperarIguales();
  });

  test(
    'rf12.1 con cortes al azar no hay duplicados ni cambios perdidos',
    () async {
      // Creadas ayer, para poder marcar ayer y hoy.
      desfase = const Duration(days: 1);
      final textos = <String, String>{};
      for (var i = 0; i < 6; i++) {
        final meta = await (i.isEven ? uno : dos).create(
          GoalDraft(text: 'Meta $i'),
        );
        textos[meta.id] = 'Meta $i';
      }
      desfase = Duration.zero;
      final hoy = uno.goals.today;
      final ayer = hoy.addDays(-1);
      await sincronizar([uno, dos, uno]);

      // Cada teléfono cambia cosas distintas: al final deben estar todas.
      final rutinas = <String, String>{};
      final marcas = <String, Map<Phone, bool>>{
        for (final id in textos.keys) id: {uno: false, dos: false},
      };
      for (final red in redes) {
        red.cuts = true;
      }
      final ids = textos.keys.toList();
      var fallos = 0;
      for (var paso = 0; paso < 150; paso++) {
        final id = ids[azar.nextInt(ids.length)];
        final telefono = azar.nextBool() ? uno : dos;
        switch (azar.nextInt(3)) {
          case 0:
            await telefono.goals.toggle(id, telefono == uno ? hoy : ayer);
            marcas[id]!.update(telefono, (marcada) => !marcada);
          case 1 when telefono == uno:
            textos[id] = 'Texto $paso';
            await uno.edit(id, (b) => b.copyWith(text: textos[id]));
          case 1:
            rutinas[id] = 'Rutina $paso';
            await dos.edit(id, (b) => b.copyWith(cue: rutinas[id]));
          default:
            if (await telefono.sync.run() is Err) fallos++;
        }
      }
      expect(fallos, greaterThan(5));
      expect(redes.map((r) => r.lost), everyElement(greaterThan(0)));

      for (final red in redes) {
        red.cuts = false;
      }
      await sincronizar([uno, dos, uno, dos]);
      await esperarIguales();
      final metas = await uno.active;
      expect(metas, hasLength(6));
      for (final TrackedGoal(:goal, :isFulfilledOn) in metas) {
        expect(goal.details.text, textos[goal.id]);
        expect(goal.details.cue, rutinas[goal.id]);
        expect(isFulfilledOn(hoy), marcas[goal.id]![uno], reason: 'hoy');
        expect(isFulfilledOn(ayer), marcas[goal.id]![dos], reason: 'ayer');
      }

      // Un teléfono nuevo recibe lo mismo que ya tenían los otros.
      final (tres, _) = await telefono(registrar: false);
      await sincronizar([tres]);
      expect(await tres.active, metas);
      await tres.close();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'rf20 y s13 lo que suman los dos teléfonos llega completo, con cortes',
    () async {
      final agua = await uno.create(
        const GoalDraft(
          text: 'Tomar agua',
          measure: Quantity(500, 'vasos'),
          important: true,
        ),
      );
      final meditar = await uno.create(
        const GoalDraft(text: 'Meditar', measure: Minutes(20)),
      );
      await sincronizar([uno, dos]);
      final hoy = uno.goals.today;
      for (final red in redes) {
        red.cuts = true;
      }
      var total = 0;
      for (var paso = 0; paso < 80; paso++) {
        final telefono = azar.nextBool() ? uno : dos;
        if (azar.nextInt(3) == 0) {
          await telefono.sync.run();
          continue;
        }
        // Siempre positivo: restar por debajo de cero depende del orden.
        final delta = 1 + azar.nextInt(3);
        expect(
          await telefono.goals.addAmount(agua.id, hoy, delta),
          isA<Ok<void, Object?>>(),
        );
        total += delta;
      }
      for (final red in redes) {
        red.cuts = false;
      }
      await sincronizar([uno, dos, uno, dos]);
      await esperarIguales();
      final metas = await dos.active;
      final sumada = metas.singleWhere((g) => g.goal.id == agua.id);
      expect(sumada.amountOn(hoy), total);
      expect(sumada.isFulfilledOn(hoy), isFalse);
      expect(sumada.goal.details.important, isTrue);
      expect(
        metas.singleWhere((g) => g.goal.id == meditar.id).goal.details.measure,
        const Minutes(20),
      );

      await dos.goals.toggle(agua.id, hoy);
      await sincronizar([dos, uno]);
      final completa = (await uno.active).singleWhere(
        (g) => g.goal.id == agua.id,
      );
      expect(completa.isFulfilledOn(hoy), isTrue);
      expect(completa.amountOn(hoy), 500);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
