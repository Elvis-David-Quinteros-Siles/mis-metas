import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/goals.dart';
import '../../support/phone.dart';

/// RF-34: cartas y «Lo logré», en un teléfono y entre dos.
void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  late DateTime ahora;
  final hoy = d('2027-01-06');
  final abre = d('2027-01-13');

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
  Future<Letter> carta(Phone t) async => (await diario(t)).letters.single;
  Future<Object?> falla(Future<Result<void, JournalFailure>> r) async =>
      switch (await r) {
        Ok() => null,
        Err(:final failure) => failure,
      };
  Future<void> bien(Future<Result<void, JournalFailure>> r) async =>
      expect(await falla(r), isNull);

  group('cartas', () {
    setUp(() async {
      await bien(uno.journal.writeLetter(' Hola, yo ', abre));
    });

    test('rf34.1 una carta pasa de un teléfono a otro, cerrada', () async {
      await sincronizar([uno, dos]);
      for (final t in [uno, dos]) {
        final recibida = await carta(t);
        expect(recibida.text, 'Hola, yo');
        expect(recibida.writtenOn, hoy);
        expect(recibida.openOn, abre);
        expect(recibida.readableText, isNull);
      }
    });

    test('rf34.1 necesita texto y una fecha entre 7 días y 5 años', () async {
      const fecha = JournalFailure.dateNotAllowed;
      expect(
        await falla(uno.journal.writeLetter(' ', abre)),
        JournalFailure.textMissing,
      );
      expect(
        await falla(uno.journal.writeLetter('a' * 2001, abre)),
        JournalFailure.textTooLong,
      );
      expect(await falla(uno.journal.writeLetter('a', hoy.addDays(6))), fecha);
      expect(await falla(uno.journal.writeLetter('a', d('2032-01-07'))), fecha);
      expect((await diario(uno)).letters, hasLength(1));
    });

    test('rf34.2 no se puede abrir antes de su día', () async {
      ahora = DateTime(2027, 1, 12, 23, 59);
      expect(
        await falla(uno.journal.openLetter(await carta(uno))),
        JournalFailure.dateNotAllowed,
      );
      expect((await carta(uno)).isOpened, isFalse);
    });

    test('rf34.3 abierta en dos teléfonos sin internet queda una sola '
        'vez', () async {
      await sincronizar([uno, dos]);
      ahora = DateTime(2027, 1, 13, 8);
      await bien(uno.journal.openLetter(await carta(uno)));
      ahora = DateTime(2027, 1, 15, 8);
      await bien(dos.journal.openLetter(await carta(dos)));
      await sincronizar([uno, dos, uno]);
      for (final t in [uno, dos]) {
        expect((await carta(t)).openedOn, abre);
        expect((await carta(t)).readableText, 'Hola, yo');
        expect(await t.queue, isEmpty);
      }
    });

    test('rf34.3 lo que falta enviar no se pierde al recibir', () async {
      await sincronizar([uno, dos]);
      ahora = DateTime(2027, 1, 13, 8);
      await bien(dos.journal.openLetter(await carta(dos)));
      await dos.db.forgetRevision();
      await dos.repository.receive();
      expect((await carta(dos)).openedOn, abre);
    });

    test('rf34.2 quitarla vacía su texto en los dos teléfonos', () async {
      await sincronizar([uno, dos]);
      await bien(uno.journal.removeLetter(await carta(uno)));
      expect((await diario(uno)).letters, isEmpty);
      // El otro, sin saberlo, la abre: quitarla no tiene vuelta atrás.
      ahora = DateTime(2027, 1, 13, 8);
      await bien(dos.journal.openLetter(await carta(dos)));
      await sincronizar([uno, dos]);
      expect((await diario(dos)).letters, isEmpty);
      for (final t in [uno, dos]) {
        final filas = await t.db.select(t.db.letters).get();
        expect(filas.map((f) => f.content), ['']);
        expect(await t.queue, isEmpty);
      }
      expect(servidor.letters.values.single['text'], '');
    });

    test('rf12 escribir, abrir y quitar sin internet se envía en orden, '
        'también si se pierde una respuesta', () async {
      ahora = DateTime(2027, 1, 13, 8);
      await bien(uno.journal.openLetter(await carta(uno)));
      servidor.loseNextAnswer = true;
      expect(await uno.sync.run(), isA<Err<void, SyncFailure>>());
      // El servidor ya no recuerda la operación: responde que la carta existe.
      servidor.forgetOperations();
      await sincronizar([uno, dos]);
      expect((await carta(dos)).openedOn, abre);
      expect(servidor.letters, hasLength(1));
      await bien(dos.journal.removeLetter(await carta(dos)));
      await sincronizar([dos, uno]);
      expect((await diario(uno)).letters, isEmpty);
    });

    test('rf12 descartar una carta rechazada la quita', () async {
      servidor.forced['writeLetter'] = {
        'data': {
          'writeLetter': {
            'letter': null,
            'errors': [
              {'code': 'VALIDATION'},
            ],
          },
        },
      };
      await sincronizar([uno]);
      expect((await uno.repository.watchPending().first).rejected, 1);
      await uno.repository.discardRejected();
      expect((await diario(uno)).letters, isEmpty);
    });
  });

  group('lo logré', () {
    test('rf34.4 se agrega, se cambia y se quita en los dos', () async {
      await bien(uno.journal.saveWin(text: ' Aprobé ', date: d('1995-06-01')));
      await sincronizar([uno, dos]);
      final logro = (await diario(dos)).wins.single;
      expect(logro.text, 'Aprobé');
      await bien(
        dos.journal.saveWin(id: logro.id, text: 'Aprobé todo', date: hoy),
      );
      await sincronizar([dos, uno]);
      expect((await diario(uno)).wins, [
        Win(id: logro.id, text: 'Aprobé todo', date: hoy),
      ]);
      await bien(uno.journal.removeWin(logro));
      await sincronizar([uno, dos]);
      expect((await diario(dos)).wins, isEmpty);
      expect(servidor.wins.values.single['text'], '');
    });

    test('rf34.4 necesita texto y una fecha que ya llegó', () async {
      Future<Object?> guardar(String texto, [String dia = '2027-01-06']) =>
          falla(uno.journal.saveWin(text: texto, date: d(dia)));
      expect(await guardar(''), JournalFailure.textMissing);
      expect(await guardar('a' * 201), JournalFailure.textTooLong);
      expect(await guardar('a', '2027-01-07'), JournalFailure.dateNotAllowed);
      expect((await diario(uno)).wins, isEmpty);
    });

    test('rf12 gana el último cambio recibido', () async {
      await bien(uno.journal.saveWin(text: 'a', date: hoy));
      await sincronizar([uno, dos]);
      final id = (await diario(uno)).wins.single.id;
      await bien(uno.journal.saveWin(id: id, text: 'Del uno', date: hoy));
      await bien(dos.journal.saveWin(id: id, text: 'Del dos', date: hoy));
      await sincronizar([uno]);
      await dos.repository.receive();
      expect((await diario(dos)).wins.single.text, 'Del dos');
      await sincronizar([dos, uno]);
      expect((await diario(uno)).wins.single.text, 'Del dos');
    });
  });

  test('rf34.6 la oferta del año se recuerda en este teléfono', () async {
    await bien(uno.journal.yearOffered(2026));
    await sincronizar([uno, dos]);
    expect((await diario(uno)).offeredYear, 2026);
    expect((await diario(dos)).offeredYear, isNull);
  });

  test('rf01.5 cerrar la sesión borra cartas y logros', () async {
    await bien(uno.journal.writeLetter('Hola', abre));
    await bien(uno.journal.saveWin(text: 'a', date: hoy));
    await uno.local.clear();
    expect(await diario(uno), const Journal());
    expect(await uno.db.select(uno.db.letters).get(), isEmpty);
    expect(await uno.db.select(uno.db.wins).get(), isEmpty);
  });
}
