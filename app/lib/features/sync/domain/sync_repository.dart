import 'package:equatable/equatable.dart';
import 'package:mismetas/core/result.dart';

enum SyncFailure { offline, sessionEnded, unavailable }

enum SendOutcome {
  /// La operación quedó resuelta; puede haber más.
  sent,

  /// La meta cambió en otro teléfono. La operación ya se rehízo sobre la
  /// versión nueva y sigue en la cola.
  conflict,
  nothingLeft,
}

final class PendingChanges extends Equatable {
  const PendingChanges({this.waiting = 0, this.rejected = 0});

  final int waiting;

  /// El servidor no los aceptó: la persona decide.
  final int rejected;

  @override
  List<Object?> get props => [waiting, rejected];
}

/// Cada paso de la sincronización. El orden lo decide el caso de uso.
abstract interface class SyncRepository {
  Stream<PendingChanges> watchPending();

  /// Avisa cada vez que vuelve la conexión.
  Stream<void> get reconnected;

  /// No hace nada si el servidor ya tiene la zona horaria del teléfono.
  Future<Result<void, SyncFailure>> sendTimeZone();

  /// Envía la operación más antigua.
  Future<Result<SendOutcome, SyncFailure>> sendNext();

  /// Guarda la siguiente página de cambios. Verdadero si faltan más.
  Future<Result<bool, SyncFailure>> receive();

  /// Si este teléfono todavía no terminó de recibir ninguna página.
  Stream<bool> watchFirstDownload();

  /// Devuelve a la cola los cambios rechazados.
  Future<void> retryRejected();

  /// Olvida los cambios rechazados. La próxima sincronización trae de nuevo lo
  /// que hay en la cuenta.
  Future<void> discardRejected();
}
