import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

/// RF-32 y RF-33: notas, motivos, hora y revisiones, en un teléfono y entre dos.
void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  late DateTime ahora;
  final hoy = d('2027-01-06');

  setUp(() async {
    ahora = DateTime(2027, 1, 6, 21, 40);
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
    }
  }

  Future<Journal> diario(Phone t) => t.journal.watch().first;
  Future<void> bien(Future<Result<void, Object>> r) async =>
      expect(await r, isA<Ok<void, Object>>());
  Future<void> escribir(Phone t, String texto, [Mood? animo]) =>
      bien(t.journal.saveNote(DayNote(hoy, text: texto, mood: animo)));
  Future<String> texto(Phone t) async => (await diario(t)).noteOn(hoy).text;

  test('rf32_1 una nota pasa de un teléfono a otro', () async {
    await escribir(uno, ' Con sol ', Mood.calm);
    await sincronizar([uno, dos]);
    final nota = DayNote(hoy, text: 'Con sol', mood: Mood.calm);
    expect((await diario(dos)).notes, {hoy: nota});
    // El otro la cambia sin conflicto, y borrarla la quita de los dos.
    await escribir(dos, 'Con lluvia');
    await sincronizar([dos, uno]);
    expect((await diario(uno)).notes, {hoy: DayNote(hoy, text: 'Con lluvia')});
    await escribir(uno, '');
    await sincronizar([uno, dos]);
    for (final t in [uno, dos]) {
      expect(await diario(t), const Journal());
    }
    expect(servidor.dayNotes.values.single['text'], '');
  });

  test('s110 dos notas del mismo día sin internet: no se pierde ninguna y la '
      'persona elige', () async {
    await escribir(uno, 'Del uno', Mood.happy);
    await escribir(dos, 'Del dos', Mood.tired);
    await sincronizar([uno, dos, uno]);
    final deUno = DayNote(hoy, text: 'Del uno', mood: Mood.happy);
    final deDos = DayNote(hoy, text: 'Del dos', mood: Mood.tired);
    expect((await diario(dos)).notes, {hoy: deUno});
    expect((await diario(dos)).conflicts, {hoy: deDos});
    expect((await diario(uno)).conflicts, isEmpty);
    expect(await dos.queue, isEmpty);
    // Mientras no elija, salir de la cuenta avisa (S-145).
    expect(await dos.local.hasPendingChanges(), isTrue);

    await bien(dos.journal.keep(deDos));
    await sincronizar([dos, uno]);
    for (final t in [uno, dos]) {
      expect((await diario(t)).notes, {hoy: deDos});
      expect((await diario(t)).conflicts, isEmpty);
    }
    expect(await dos.local.hasPendingChanges(), isFalse);
  });

  test('s110 elegir la del otro teléfono no envía nada', () async {
    await escribir(uno, 'Del uno');
    await escribir(dos, 'Del dos');
    await sincronizar([uno, dos]);
    await bien(dos.journal.keep((await diario(dos)).noteOn(hoy)));
    expect(await dos.queue, isEmpty);
    expect((await diario(dos)).conflicts, isEmpty);
    expect(await texto(dos), 'Del uno');
  });

  test(
    's110 varios cambios seguidos sin internet no chocan entre sí',
    () async {
      await escribir(uno, 'a');
      await escribir(uno, 'ab');
      await escribir(uno, 'abc');
      await sincronizar([uno, dos]);
      expect((await diario(uno)).conflicts, isEmpty);
      expect(await texto(dos), 'abc');
    },
  );

  test('s110 con varios cambios sin enviar se conserva el último', () async {
    await escribir(dos, 'Del dos');
    await sincronizar([dos]);
    await escribir(uno, 'a');
    await escribir(uno, 'ab');
    await sincronizar([uno]);
    expect(await texto(uno), 'Del dos');
    expect((await diario(uno)).conflicts[hoy]!.text, 'ab');
    expect(await uno.queue, isEmpty);
  });

  test('s110 si se pierde la respuesta y otro teléfono la cambia, tampoco se '
      'pierde nada', () async {
    await escribir(uno, 'a');
    servidor.loseNextAnswer = true;
    expect(await uno.sync.run(), isA<Err<void, SyncFailure>>());
    await sincronizar([dos]);
    await escribir(dos, 'del dos');
    await sincronizar([dos]);
    await escribir(uno, 'ab');
    await sincronizar([uno]);
    expect(await texto(uno), 'del dos');
    expect((await diario(uno)).conflicts[hoy]!.text, 'ab');
  });

  test('s145 entre borrar y cambiar, queda lo escrito', () async {
    await escribir(uno, 'Hola');
    await sincronizar([uno, dos]);
    await escribir(uno, '');
    await escribir(dos, 'Hola otra vez');
    await sincronizar([uno, dos, uno]);
    for (final t in [uno, dos]) {
      expect(await texto(t), 'Hola otra vez');
      expect((await diario(t)).conflicts, isEmpty);
    }
    // Al revés: el que borra llega después.
    await escribir(uno, 'Hola de nuevo');
    await escribir(dos, '');
    await sincronizar([uno, dos]);
    expect(await texto(dos), 'Hola de nuevo');
    expect((await diario(dos)).conflicts, isEmpty);
  });

  test('rf32_3 se escribe hoy y los 6 días anteriores; lo demás solo se '
      'borra', () async {
    Future<Object?> guardar(DayNote nota) async =>
        switch (await uno.journal.saveNote(nota)) {
          Ok() => null,
          Err(:final failure) => failure,
        };
    const fecha = JournalFailure.dateNotAllowed;
    expect(await guardar(DayNote(hoy.addDays(-6), text: 'a')), isNull);
    expect(await guardar(DayNote(hoy.addDays(-7), text: 'a')), fecha);
    expect(await guardar(DayNote(hoy.addDays(1), text: 'a')), fecha);
    expect(
      await guardar(DayNote(hoy, text: 'a' * 501)),
      JournalFailure.textTooLong,
    );
    ahora = DateTime(2027, 1, 20);
    expect(await guardar(DayNote(hoy.addDays(-6))), isNull);
    expect((await diario(uno)).notes, isEmpty);
  });

  test('rf33_5 la revisión pasa de un teléfono a otro', () async {
    final mes = d('2026-12-01');
    await bien(uno.journal.saveReview(MonthReview(mes, helped: ' Dormir ')));
    await sincronizar([uno, dos]);
    expect((await diario(dos)).reviewOf(mes).helped, 'Dormir');
    // Lo que falta enviar no se pierde al recibir.
    await bien(uno.journal.saveReview(MonthReview(mes, change: 'Del uno')));
    await bien(dos.journal.saveReview(MonthReview(mes, change: 'Del dos')));
    await sincronizar([uno]);
    await dos.repository.receive();
    expect((await diario(dos)).reviewOf(mes).change, 'Del dos');
    await sincronizar([dos, uno]);
    expect((await diario(uno)).reviewOf(mes).change, 'Del dos');
  });

  test('rf33_6 la oferta se recuerda en este teléfono', () async {
    await bien(uno.journal.reviewOffered(d('2026-12-01')));
    await sincronizar([uno, dos]);
    expect((await diario(uno)).offeredMonth, d('2026-12-01'));
    expect((await diario(dos)).offeredMonth, isNull);
  });

  group('motivo y hora', () {
    late String meta;
    late LocalDate ayer;
    setUp(() async {
      ayer = hoy.addDays(-1);
      ahora = DateTime(2027, 1, 5, 7, 50);
      meta = (await uno.create(const GoalDraft(text: 'Agua'))).id;
      ahora = DateTime(2027, 1, 6, 21, 40);
      await sincronizar([uno, dos]);
    });

    test('rf33_2 la hora se guarda solo al marcar hoy, y desmarcar la '
        'borra', () async {
      await uno.goals.toggle(meta, hoy);
      await uno.goals.toggle(meta, ayer);
      await sincronizar([uno, dos]);
      expect((await dos.only).hours, {hoy: 21});
      await dos.goals.toggle(meta, hoy);
      await sincronizar([dos, uno]);
      expect((await uno.only).hours, isEmpty);
    });

    test('rf33_2 cuenta la hora en que se completa la cantidad', () async {
      await uno.edit(
        meta,
        (b) => b.copyWith(measure: () => const Quantity(8, 'vasos')),
      );
      await uno.goals.addAmount(meta, hoy, 5);
      await sincronizar([uno, dos]);
      expect((await dos.only).hours, isEmpty);
      // Cada uno suma una parte sin internet: la hora es la que lo completa.
      await dos.goals.addAmount(meta, hoy, 2);
      ahora = DateTime(2027, 1, 6, 22, 10);
      await uno.goals.addAmount(meta, hoy, 1);
      await sincronizar([dos, uno, dos]);
      for (final t in [uno, dos]) {
        expect((await t.only).hours, {hoy: 22});
      }
    });

    test('rf32_4 el motivo es opcional y «Deshacer» lo borra', () async {
      await uno.goals.setSkipped(meta, hoy, skipped: true);
      await sincronizar([uno, dos]);
      expect((await dos.only).reasons, isEmpty);
      expect((await dos.only).skipped, {hoy});
      await uno.goals.setSkipReason(meta, hoy, SkipReason.noTime);
      await sincronizar([uno, dos]);
      expect((await dos.only).reasons, {
        hoy: (reason: SkipReason.noTime, text: null),
      });
      await dos.goals.setSkipReason(
        meta,
        hoy,
        SkipReason.other,
        text: ' Visita ',
      );
      await sincronizar([dos, uno]);
      expect((await uno.only).reasons, {
        hoy: (reason: SkipReason.other, text: 'Visita'),
      });
      await uno.goals.setSkipped(meta, hoy, skipped: false);
      await sincronizar([uno, dos]);
      expect((await dos.only).reasons, isEmpty);
    });

    test('rf32_4 no hay motivo sin «Hoy no puedo»', () async {
      await uno.goals.setSkipReason(meta, hoy, SkipReason.tired);
      expect((await uno.only).reasons, isEmpty);
      expect(await uno.queue, isEmpty);
      await uno.goals.setSkipped(meta, hoy, skipped: true);
      expect(
        await uno.goals.setSkipReason(
          meta,
          hoy,
          SkipReason.other,
          text: 'a' * 121,
        ),
        const Err<void, GoalFailure>(GoalFailure.reasonTooLong),
      );
    });
  });
}
