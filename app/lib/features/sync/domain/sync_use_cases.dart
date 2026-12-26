import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

class SyncUseCases {
  const SyncUseCases(this._repository);

  final SyncRepository _repository;

  Stream<PendingChanges> watchPending() => _repository.watchPending();

  Stream<void> get reconnected => _repository.reconnected;

  Future<void> retryRejected() => _repository.retryRejected();

  /// Se detiene en el primer fallo. Lo que falte queda para el próximo intento.
  Future<Result<void, SyncFailure>> run() async {
    // Primero la zona: el servidor la usa al recuperar una meta (S-26).
    if (await _repository.sendTimeZone() case Err(:final failure)) {
      return Err(failure);
    }
    return _send();
  }

  Future<Result<void, SyncFailure>> _send() async {
    var conflicts = 0;
    while (true) {
      switch (await _repository.sendNext()) {
        case Ok(value: SendOutcome.sent):
          conflicts = 0;
        case Ok(value: SendOutcome.conflict):
          // Se reaplica una vez; si vuelve a chocar, más tarde.
          if (++conflicts > 1) return const Err(SyncFailure.unavailable);
        case Ok(value: SendOutcome.nothingLeft):
          return const Ok(null);
        case Err(:final failure):
          return Err(failure);
      }
    }
  }
}
