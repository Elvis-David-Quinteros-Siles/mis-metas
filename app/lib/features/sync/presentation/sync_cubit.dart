import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/sync/domain/sync_repository.dart';
import 'package:mismetas/features/sync/domain/sync_use_cases.dart';

sealed class SyncState extends Equatable {
  const SyncState();

  @override
  List<Object?> get props => [];
}

final class SyncUpToDate extends SyncState {
  const SyncUpToDate();
}

/// Trae las metas de la cuenta a este teléfono por primera vez.
final class SyncDownloading extends SyncState {
  const SyncDownloading();
}

final class SyncPending extends SyncState {
  const SyncPending({this.offline = false});

  final bool offline;

  @override
  List<Object?> get props => [offline];
}

/// El servidor no aceptó algún cambio: la persona decide.
final class SyncRejected extends SyncState {
  const SyncRejected();
}

/// Decide cuándo sincronizar mientras hay una sesión.
class SyncCubit extends Cubit<SyncState> {
  SyncCubit(this._sync) : super(const SyncUpToDate());

  static const _waits = [2, 8, 30, 120];

  /// Lo que tarda menos no llega a mostrarse como pendiente (RF-12.3).
  static const _grace = Duration(seconds: 1);

  final SyncUseCases _sync;
  StreamSubscription<PendingChanges>? _changes;
  StreamSubscription<void>? _connection;
  Timer? _retry;
  Timer? _reveal;
  PendingChanges? _pending;
  int _failures = 0;
  bool _active = false;
  bool _running = false;
  bool _again = false;
  bool _late = false;
  bool _offline = false;
  bool _downloading = false;

  void start() {
    if (_active) return;
    _active = true;
    _changes = _sync.watchPending().listen(_onPending);
    _connection = _sync.reconnected.listen((_) => synchronize());
    synchronize();
    unawaited(_checkFirstDownload());
  }

  Future<void> _checkFirstDownload() async {
    final isFirst = await _sync.isFirstDownload();
    if (!isFirst || !_active || !_running) return;
    _downloading = true;
    _show();
  }

  void stop() {
    if (!_active) return;
    _active = false;
    _halt();
    _pending = null;
    _late = _offline = _downloading = false;
    _show();
  }

  /// Intenta ahora y vuelve a empezar la serie de esperas.
  void synchronize() {
    if (!_active) return;
    _failures = 0;
    unawaited(_run());
  }

  Future<void> retryRejected() async {
    await _sync.retryRejected();
    synchronize();
  }

  Future<void> discardRejected() async {
    await _sync.discardRejected();
    synchronize();
  }

  Future<void> _run() async {
    _retry?.cancel();
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    Result<void, SyncFailure> result;
    try {
      do {
        _again = false;
        result = await _sync.run();
      } while (_again && _active);
    } finally {
      _running = false;
    }
    if (!_active) return;
    final failure = switch (result) {
      Ok() => null,
      Err(:final failure) => failure,
    };
    _downloading = false;
    _offline = failure == SyncFailure.offline;
    _show();
    if (failure == null || failure == SyncFailure.sessionEnded) return;
    if (_failures == _waits.length) return;
    _retry = Timer(
      Duration(seconds: _waits[_failures++]),
      () => unawaited(_run()),
    );
  }

  void _onPending(PendingChanges pending) {
    // La primera cuenta es lo que ya había: de eso se ocupa `start`.
    final isNew = pending.waiting > (_pending?.waiting ?? pending.waiting);
    _pending = pending;
    if (pending.waiting == 0) {
      _reveal?.cancel();
      _reveal = null;
      _late = false;
    } else {
      _reveal ??= Timer(_grace, () {
        _late = true;
        _show();
      });
    }
    _show();
    if (isNew) synchronize();
  }

  void _show() => emit(
    (_pending?.rejected ?? 0) > 0
        ? const SyncRejected()
        : _late
        ? SyncPending(offline: _offline)
        : _downloading
        ? const SyncDownloading()
        : const SyncUpToDate(),
  );

  void _halt() {
    _retry?.cancel();
    _reveal?.cancel();
    _reveal = null;
    unawaited(_changes?.cancel());
    unawaited(_connection?.cancel());
  }

  @override
  Future<void> close() {
    _active = false;
    _halt();
    return super.close();
  }
}
