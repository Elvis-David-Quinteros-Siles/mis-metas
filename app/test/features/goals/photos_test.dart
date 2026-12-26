import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/photos.dart';

import '../../support/fake_server.dart';
import '../../support/phone.dart';

void main() {
  late FakeServer servidor;
  late Phone uno;
  late Phone dos;
  final foto = Uint8List.fromList([0xFF, 0xD8, 0xFF, 1, 2, 3]);

  setUp(() async {
    DateTime ahora() => DateTime(2026, 12, 25, 10);
    servidor = FakeServer(ahora);
    uno = Phone.of(servidor, ahora);
    dos = Phone.of(servidor, ahora);
    await uno.local.saveOwner('ana');
    await dos.local.saveOwner('ana');
  });
  tearDown(() async {
    await uno.close();
    await dos.close();
  });

  Future<String> elegir(Phone telefono, [Uint8List? contenido]) async {
    telefono.camera = contenido ?? foto;
    final result = await telefono.photos.pick(PhotoSource.camera);
    return (result as Ok<String?, PhotoFailure>).value!;
  }

  Future<String> crearConFoto() async {
    final meta = await uno.create(
      GoalDraft(text: 'Leer', photoId: await elegir(uno)),
    );
    return meta.id;
  }

  Future<String?> fotoDe(Phone telefono) async =>
      (await telefono.only).goal.details.photoId;

  Future<Uint8List?> ver(Phone telefono) async =>
      switch (await telefono.photos.open((await fotoDe(telefono))!)) {
        Ok(:final value) => value,
        Err() => null,
      };

  test('rf07.4 sin internet se ve de inmediato y se sube después', () async {
    uno.http.offline = true;
    await crearConFoto();
    expect(await ver(uno), foto);
    await uno.sync.run();
    expect(servidor.photos, isEmpty);
    expect(await uno.local.hasPendingChanges(), isTrue);

    uno.http.offline = false;
    await uno.sync.run();
    expect(servidor.photos.values.single, foto);
    expect(await fotoDe(uno), 'servidor-1');
    expect(await uno.local.hasPendingChanges(), isFalse);
    // Ya no necesita internet para verla.
    uno.http.offline = true;
    expect(await ver(uno), foto);
  });

  test('s20 la meta se envía primero, sin la foto', () async {
    await crearConFoto();
    await uno.sync.run();
    expect(servidor.received.map((o) => o.type), ['createGoal', 'updateGoal']);
    expect(servidor.goals.values.single['photoId'], 'servidor-1');
  });

  test('rf07 se ve en el otro teléfono, y después sin internet', () async {
    await crearConFoto();
    await uno.sync.run();
    await dos.sync.run();
    dos.http.offline = true;
    expect(await ver(dos), isNull);
    dos.http.offline = false;
    expect(await ver(dos), foto);
    dos.http.offline = true;
    expect(await ver(dos), foto);
  });

  test('rf07.4 una subida interrumpida se repite', () async {
    await crearConFoto();
    servidor.beforeAnswer = (tipo) async {
      if (tipo == 'media') servidor.loseNextAnswer = true;
    };
    expect(await uno.sync.run(), isA<Err<void, Object>>());
    expect(await ver(uno), foto);
    servidor.beforeAnswer = null;
    await uno.sync.run();
    expect(await fotoDe(uno), 'servidor-2');
    await dos.sync.run();
    expect(await ver(dos), foto);
  });

  test('lo que llega del servidor no quita la foto sin subir', () async {
    final id = await crearConFoto();
    await uno.sync.run();
    await dos.sync.run();
    final nueva = await elegir(uno);
    await uno.edit(id, (d) => d.copyWith(photoId: () => nueva));
    await dos.edit(id, (d) => d.copyWith(text: 'Leer más'));
    await dos.sync.run();
    await uno.repository.receive();
    expect((await uno.only).goal.details.text, 'Leer más');
    expect(await fotoDe(uno), nueva);
    await uno.sync.run();
    await dos.sync.run();
    expect(await fotoDe(dos), 'servidor-2');
    expect((await dos.only).goal.details.text, 'Leer más');
  });

  test('cambiar la foto mientras sube deja la última', () async {
    final id = await crearConFoto();
    final otra = Uint8List.fromList([0xFF, 0xD8, 0xFF, 9]);
    servidor.beforeAnswer = (tipo) async {
      if (tipo != 'media') return;
      servidor.beforeAnswer = null;
      final nueva = await elegir(uno, otra);
      await uno.edit(id, (d) => d.copyWith(photoId: () => nueva));
    };
    await uno.sync.run();
    await dos.sync.run();
    expect(await ver(dos), otra);
  });

  test('quitar la foto la quita en el otro teléfono', () async {
    final id = await crearConFoto();
    await uno.sync.run();
    await dos.sync.run();
    await dos.edit(id, (d) => d.copyWith(photoId: () => null));
    await dos.sync.run();
    await uno.sync.run();
    expect(await fotoDe(uno), isNull);
  });

  test('quitarla antes de subir no envía nada', () async {
    final id = await crearConFoto();
    await uno.edit(id, (d) => d.copyWith(photoId: () => null));
    await uno.sync.run();
    expect(servidor.photos, isEmpty);
    expect(await uno.local.hasPendingChanges(), isFalse);
  });

  test('s31 una foto rechazada espera a la persona', () async {
    final id = await crearConFoto();
    servidor.uploadStatus = 415;
    await uno.sync.run();
    expect((await uno.repository.watchPending().first).rejected, 1);
    expect(await ver(uno), foto);

    await uno.goals.toggle(id, uno.goals.today);
    await uno.sync.run();
    expect(servidor.checkIns, isNotEmpty);

    await uno.sync.discardRejected();
    await uno.sync.run();
    expect(await fotoDe(uno), isNull);
    expect(await uno.local.hasPendingChanges(), isFalse);
  });

  test(
    's31 reintentar vuelve a subir una foto que el servidor borró',
    () async {
      await crearConFoto();
      servidor.beforeAnswer = (tipo) async {
        if (tipo != 'media') return;
        servidor.beforeAnswer = null;
        servidor.photos.clear();
      };
      await uno.sync.run();
      expect((await uno.repository.watchPending().first).rejected, 1);
      await uno.sync.retryRejected();
      await uno.sync.run();
      expect(await uno.local.hasPendingChanges(), isFalse);
      await dos.sync.run();
      expect(await ver(dos), foto);
    },
  );

  test('elegir una foto borra las que ya no usa ninguna meta', () async {
    await crearConFoto();
    final abandonada = await elegir(uno);
    await elegir(uno);
    expect(await uno.files.read(abandonada), isNull);
    expect(await ver(uno), foto);
  });

  test('rf01.5 al cerrar la sesión no quedan fotos', () async {
    await crearConFoto();
    final id = await fotoDe(uno);
    await uno.local.clear();
    expect(await uno.files.read(id!), isNull);
    expect(await uno.local.hasPendingChanges(), isFalse);
  });

  test('una foto que falla o se cancela no se guarda', () async {
    expect(
      await uno.photos.pick(PhotoSource.gallery),
      isA<Ok<String?, PhotoFailure>>().having((r) => r.value, 'id', isNull),
    );
  });
}
