import 'dart:async';

import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';

class FakeSyncRepository implements SyncRepository {
  SyncFailure? failure;

  /// Mientras no se complete, el envío no avanza.
  Completer<void>? gate;
  void hold() => gate = Completer<void>();

  void release() {
    final waiting = gate;
    gate = null;
    waiting?.complete();
  }

  final connection = StreamController<void>.broadcast(sync: true);
  int runs = 0;
  int retried = 0;
  int discarded = 0;
  bool _firstDownload = false;
  final _downloads = StreamController<bool>.broadcast(sync: true);

  set firstDownload(bool value) => _downloads.add(_firstDownload = value);

  final _changes = StreamController<PendingChanges>.broadcast(sync: true);
  PendingChanges _pending = const PendingChanges();

  set pending(PendingChanges value) => _changes.add(_pending = value);

  @override
  Stream<PendingChanges> watchPending() => Stream.multi((listener) {
    listener.add(_pending);
    final changes = _changes.stream.listen(listener.add);
    listener.onCancel = () => unawaited(changes.cancel());
  });

  @override
  Stream<void> get reconnected => connection.stream;

  @override
  Future<Result<void, SyncFailure>> sendTimeZone() async {
    runs++;
    await gate?.future;
    return failure == null ? const Ok(null) : Err(failure!);
  }

  @override
  Future<Result<SendOutcome, SyncFailure>> sendNext() async =>
      const Ok(SendOutcome.nothingLeft);

  @override
  Future<Result<bool, SyncFailure>> receive() async => const Ok(false);

  @override
  Stream<bool> watchFirstDownload() => Stream.multi((listener) {
    listener.add(_firstDownload);
    final changes = _downloads.stream.listen(listener.add);
    listener.onCancel = () => unawaited(changes.cancel());
  });

  @override
  Future<void> discardRejected() async {
    discarded++;
    pending = const PendingChanges();
  }

  @override
  Future<void> retryRejected() async {
    retried++;
    pending = const PendingChanges();
  }
}
