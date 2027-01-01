import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

import '../../support/fake_server.dart';
import '../../support/phone.dart';

/// RF-25: las áreas en un teléfono, y entre dos.
void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  final ahora = DateTime(2026, 12, 25, 10);

  setUp(() async {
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

  Future<List<Area>> areas(Phone telefono) => telefono.areas.watch().first;

  Future<Area> crear(Phone telefono, String nombre, [int estilo = 7]) async =>
      (await telefono.areas.create(
        nombre,
        estilo,
      ) as Ok<Area, AreaFailure>).value;

  test('rf25.1 las seis de la app están sin descargar nada', () async {
    expect(await areas(uno), Area.builtIn);
    expect(await uno.queue, isEmpty);
  });

  test('rf25.2 se crean, se cambian y se quitan', () async {
    final musica = await crear(uno, ' Música ');
    expect((await areas(uno)).last, musica);
    expect(musica.name, 'Música');
    await uno.areas.edit(musica, 'Guitarra', 8);
    await uno.areas.edit(Area.builtIn.first, 'Mi salud', 0);
    await uno.areas.remove(Area.builtIn[1]);
    final ahoraSon = await areas(uno);
    expect(ahoraSon, hasLength(6));
    // La de la app conserva su lugar.
    expect(ahoraSon.first.name, 'Mi salud');
    expect(ahoraSon.last.name, 'Guitarra');
    await sincronizar([uno, dos]);
    expect(await areas(dos), ahoraSon);
    expect(await uno.queue, isEmpty);
  });

  test('rf25.2 el nombre y la cantidad tienen límites', () async {
    Future<AreaFailure> error(String nombre) async =>
        (await uno.areas.create(nombre, 0) as Err<Area, AreaFailure>).failure;
    expect(await error('  '), AreaFailure.nameRequired);
    expect(await error('a' * 31), AreaFailure.nameTooLong);
    for (var i = 0; i < 6; i++) {
      await crear(uno, 'Área $i');
    }
    expect(await error('Otra'), AreaFailure.tooMany);
  });

  test('rf25.2 al quitar un área sus metas siguen, sin área', () async {
    final musica = await crear(uno, 'Música');
    await uno.create(GoalDraft(text: 'Tocar', areaId: musica.id));
    await sincronizar([uno, dos]);
    expect((await dos.only).goal.details.areaId, musica.id);
    await uno.areas.remove(musica);
    await sincronizar([uno, dos]);
    expect((await dos.only).goal.details.text, 'Tocar');
    expect(await areas(dos), Area.builtIn);
  });

  test('rf25 un conflicto no pierde el área elegida sin internet', () async {
    final meta = await uno.create(const GoalDraft(text: 'Tocar'));
    await sincronizar([uno, dos]);
    final musica = await crear(uno, 'Música');
    await uno.edit(meta.id, (b) => b.copyWith(areaId: () => musica.id));
    await dos.edit(meta.id, (b) => b.copyWith(text: 'Tocar más'));
    await sincronizar([dos, uno, dos]);
    final recibida = (await dos.only).goal.details;
    expect(recibida.text, 'Tocar más');
    expect(recibida.areaId, musica.id);
    await dos.edit(meta.id, (b) => b.copyWith(areaId: () => null));
    await sincronizar([dos, uno]);
    expect((await uno.only).goal.details.areaId, isNull);
  });

  test('rf25 vale el cambio de este teléfono que falta enviar', () async {
    final musica = await crear(uno, 'Música');
    await sincronizar([uno, dos]);
    await dos.areas.edit(musica, 'Guitarra', 7);
    await sincronizar([dos]);
    await uno.areas.edit(musica, 'Piano', 7);
    expect(await uno.repository.receive(), isA<Ok<bool, SyncFailure>>());
    expect((await areas(uno)).last.name, 'Piano');
    await sincronizar([uno, dos]);
    expect((await areas(dos)).last.name, 'Piano');
  });

  group('rf12.1 una meta espera a su área', () {
    final rechazo = {
      'data': {
        'saveArea': {
          'area': null,
          'errors': [
            {'code': 'VALIDATION'},
          ],
        },
      },
    };

    test('y al descartar el cambio queda sin área', () async {
      servidor.forced['saveArea'] = rechazo;
      final musica = await crear(uno, 'Música');
      final tocar = await uno.create(
        GoalDraft(text: 'Tocar', areaId: musica.id),
      );
      await uno.edit(tocar.id, (b) => b.copyWith(text: 'Tocar más'));
      await uno.create(const GoalDraft(text: 'Leer'));
      await sincronizar([uno]);
      // Solo espera la que usa el área.
      expect(servidor.goals.values.map((m) => m['text']), ['Leer']);
      await uno.repository.discardRejected();
      await sincronizar([uno, dos]);
      expect(await uno.queue, isEmpty);
      expect(await areas(uno), Area.builtIn);
      final metas = {
        for (final m in await dos.active)
          m.goal.details.text: m.goal.details.areaId,
      };
      expect(metas, {'Tocar más': null, 'Leer': null});
    });

    test('y la conserva si el servidor ya tenía el área', () async {
      final musica = await crear(uno, 'Música');
      await sincronizar([uno]);
      servidor.forced['saveArea'] = rechazo;
      await uno.areas.edit(musica, 'Guitarra', 7);
      await uno.create(GoalDraft(text: 'Tocar', areaId: musica.id));
      await sincronizar([uno]);
      expect(servidor.goals, isEmpty);
      await uno.repository.discardRejected();
      await sincronizar([uno, dos]);
      expect((await dos.only).goal.details.areaId, musica.id);
      expect((await areas(uno)).last.name, 'Música');
    });
  });

  test('rf01.6 cerrar la sesión borra las áreas del teléfono', () async {
    await crear(uno, 'Música');
    await uno.local.clear();
    expect(await areas(uno), Area.builtIn);
  });
}
