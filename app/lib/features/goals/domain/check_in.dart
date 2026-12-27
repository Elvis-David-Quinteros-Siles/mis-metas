import 'dart:math';

import 'package:equatable/equatable.dart';

/// [none] significa desmarcado: el registro no se borra.
enum CheckInStatus {
  done,
  minimal,
  none;

  bool get isFulfilled => this != none;
}

/// Lo que se guarda de una meta en un día. El servidor aplica las mismas
/// reglas.
final class DayRecord extends Equatable {
  const DayRecord({
    this.status = CheckInStatus.none,
    this.skipped = false,
    this.amount = 0,
    this.target,
  });

  static const maxAmount = 999;

  final CheckInStatus status;

  /// «Hoy no puedo» (RF-16.2).
  final bool skipped;

  /// Cuánto se sumó.
  final int amount;

  /// La cantidad que tenía la meta ese día (RF-20.6).
  final int? target;

  /// Completar deja la cantidad del día y desmarcar la vacía. La versión
  /// mínima, «Hoy no puedo» y su «Deshacer» conservan lo sumado (S-68, S-95).
  DayRecord mark(
    CheckInStatus status, {
    required int? target,
    bool skipped = false,
  }) => DayRecord(
    status: status,
    skipped: skipped,
    amount: switch (status) {
      CheckInStatus.done => max(amount, target ?? 0),
      CheckInStatus.minimal => amount,
      CheckInStatus.none => skipped || this.skipped ? amount : 0,
    },
    target: target,
  );

  /// [delta] puede ser negativo. Al llegar a [target], queda cumplido
  /// (RF-20.2).
  DayRecord add(int delta, int target) {
    final total = (amount + delta).clamp(0, maxAmount);
    return DayRecord(
      status: total >= target
          ? CheckInStatus.done
          : status == CheckInStatus.minimal
          ? CheckInStatus.minimal
          : CheckInStatus.none,
      amount: total,
      target: target,
    );
  }

  @override
  List<Object?> get props => [status, skipped, amount, target];
}
