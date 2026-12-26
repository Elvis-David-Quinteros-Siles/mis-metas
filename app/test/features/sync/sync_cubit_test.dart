import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';
import 'package:mismetas/features/sync/domain/sync_use_cases.dart';
import 'package:mismetas/features/sync/presentation/sync_cubit.dart';

import '../../support/fake_sync_repository.dart';

void main() {
  /// Ejecuta [prueba] con el reloj simulado.
  void conReloj(
    void Function(FakeAsync, FakeSyncRepository, SyncCubit) prueba,
  ) => fakeAsync((reloj) {
    final repositorio = FakeSyncRepository();
    final cubit = SyncCubit(SyncUseCases(repositorio));
    prueba(reloj, repositorio, cubit);
    unawaited(cubit.close());
    reloj.flushMicrotasks();
    expect(reloj.pendingTimers, isEmpty);
  });

  test('rf12.1 reintenta a los 2, 8, 30 y 120 s, y después espera', () {
    conReloj((reloj, repositorio, cubit) {
      repositorio
        ..pending = const PendingChanges(waiting: 1)
        ..failure = SyncFailure.offline;
      cubit.start();
      reloj.flushMicrotasks();
      expect(repositorio.runs, 1);
      for (final (intentos, espera) in [(2, 2), (3, 8), (4, 30), (5, 120)]) {
        reloj.elapse(Duration(milliseconds: espera * 1000 - 1));
        expect(repositorio.runs, intentos - 1, reason: 'antes de $espera s');
        reloj.elapse(const Duration(milliseconds: 1));
        expect(repositorio.runs, intentos, reason: 'a los $espera s');
      }
      reloj.elapse(const Duration(hours: 1));
      expect(repositorio.runs, 5);

      cubit.synchronize(); // Al abrir la app.
      reloj.flushMicrotasks();
      expect(repositorio.runs, 6);
      reloj.elapse(const Duration(seconds: 2));
      expect(repositorio.runs, 7);

      repositorio.failure = null;
      repositorio.connection.add(null);
      reloj.flushMicrotasks();
      expect(repositorio.runs, 8);
      reloj.elapse(const Duration(hours: 1));
      expect(repositorio.runs, 8);
    });
  });

  test('rf12.1 un cambio nuevo se envía enseguida', () {
    conReloj((reloj, repositorio, cubit) {
      cubit.start();
      reloj.flushMicrotasks();
      expect(repositorio.runs, 1);
      repositorio.pending = const PendingChanges(waiting: 1);
      reloj.flushMicrotasks();
      expect(repositorio.runs, 2);
      // Que baje la cuenta no es un cambio nuevo.
      repositorio.pending = const PendingChanges();
      reloj.flushMicrotasks();
      expect(repositorio.runs, 2);
    });
  });

  test('rf12 nunca hay dos envíos a la vez', () {
    conReloj((reloj, repositorio, cubit) {
      final lento = repositorio.gate = Completer<void>();
      cubit.start();
      reloj.flushMicrotasks();
      cubit
        ..synchronize()
        ..synchronize();
      reloj.flushMicrotasks();
      expect(repositorio.runs, 1);
      repositorio.gate = null;
      lento.complete();
      reloj.flushMicrotasks();
      expect(repositorio.runs, 2);
    });
  });

  test('rf12.3 muestra lo pendiente solo si tarda más de 1 s', () {
    conReloj((reloj, repositorio, cubit) {
      cubit.start();
      reloj.flushMicrotasks();
      final estados = <SyncState>[];
      final escucha = cubit.stream.listen(estados.add);

      repositorio.pending = const PendingChanges(waiting: 1);
      reloj.elapse(const Duration(milliseconds: 500));
      repositorio.pending = const PendingChanges();
      reloj.elapse(const Duration(seconds: 5));
      expect(estados, isEmpty);

      repositorio
        ..failure = SyncFailure.offline
        ..pending = const PendingChanges(waiting: 1);
      reloj.elapse(const Duration(seconds: 1));
      expect(estados, [const SyncPending(offline: true)]);

      repositorio.pending = const PendingChanges(waiting: 1, rejected: 1);
      reloj.flushMicrotasks();
      expect(estados.last, const SyncRejected());

      repositorio
        ..failure = null
        ..pending = const PendingChanges();
      reloj.flushMicrotasks();
      expect(estados.last, const SyncUpToDate());
      unawaited(escucha.cancel());
    });
  });

  test('rf01.4 con la sesión rechazada no reintenta', () {
    conReloj((reloj, repositorio, cubit) {
      repositorio.failure = SyncFailure.sessionEnded;
      cubit.start();
      reloj.elapse(const Duration(hours: 1));
      expect(repositorio.runs, 1);
    });
  });

  test('rf01.5 al cerrar sesión se detiene, y vuelve con otra', () {
    conReloj((reloj, repositorio, cubit) {
      repositorio
        ..failure = SyncFailure.offline
        ..pending = const PendingChanges(waiting: 1);
      cubit
        ..start()
        ..start();
      reloj.elapse(const Duration(seconds: 1));
      expect(repositorio.runs, 1);
      cubit.stop();
      reloj.flushMicrotasks();
      expect(cubit.state, const SyncUpToDate());
      cubit.synchronize();
      repositorio.connection.add(null);
      reloj.elapse(const Duration(hours: 1));
      expect(repositorio.runs, 1);
      cubit.start();
      reloj.flushMicrotasks();
      expect(repositorio.runs, 2);
    });
  });

  test('rf12.2 la primera descarga se nota hasta que termina', () {
    conReloj((reloj, repositorio, cubit) {
      repositorio
        ..firstDownload = true
        ..hold();
      cubit.start();
      reloj.flushMicrotasks();
      expect(cubit.state, const SyncDownloading());
      repositorio
        ..failure = SyncFailure.unavailable
        ..release();
      reloj.flushMicrotasks();
      expect(cubit.state, const SyncUpToDate());
      cubit.stop();
    });
  });

  test('rf01.5 cerrar la app durante la primera descarga no falla', () {
    conReloj((reloj, repositorio, cubit) {
      repositorio
        ..firstDownload = true
        ..hold();
      cubit.start();
      unawaited(cubit.close());
      reloj.flushMicrotasks();
      expect(cubit.state, const SyncUpToDate());
      repositorio.release();
    });
  });

  test('rf12.3 reintentar lo rechazado vuelve a sincronizar', () {
    conReloj((reloj, repositorio, cubit) {
      repositorio.pending = const PendingChanges(rejected: 1);
      cubit.start();
      reloj.flushMicrotasks();
      expect(cubit.state, const SyncRejected());
      unawaited(cubit.retryRejected());
      reloj.flushMicrotasks();
      expect(repositorio.retried, 1);
      expect(cubit.state, const SyncUpToDate());
      expect(repositorio.runs, 2);
    });
  });
}
