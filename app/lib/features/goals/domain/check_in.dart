import 'dart:math';

import 'package:equatable/equatable.dart';

/// [none] significa desmarcado: el registro no se borra.
enum CheckInStatus {
  done,
  minimal,
  none;

  bool get isFulfilled => this != none;
}

/// Por qué hoy no se pudo (RF-32.4).
enum SkipReason { noTime, tired, health, forgot, other }

/// El motivo elegido. Solo [SkipReason.other] lleva texto.
typedef DayReason = ({SkipReason reason, String? text});

/// Lo que se guarda de una meta en un día. El servidor aplica las mismas
/// reglas.
final class DayRecord extends Equatable {
  const DayRecord({
    this.status = CheckInStatus.none,
    this.skipped = false,
    this.amount = 0,
    this.target,
    this.reason,
    this.hour,
  });

  static const maxAmount = 999;
  static const maxReasonText = 120;

  final CheckInStatus status;

  /// «Hoy no puedo» (RF-16.2).
  final bool skipped;

  /// Cuánto se sumó.
  final int amount;

  /// La cantidad que tenía la meta ese día (RF-20.6).
  final int? target;

  /// Solo con [skipped], y siempre opcional (RF-32.4).
  final DayReason? reason;

  /// La hora local de la primera vez que quedó cumplido (RF-33.2).
  final int? hour;

  /// Completar deja la cantidad del día y desmarcar la vacía. La versión
  /// mínima, «Hoy no puedo» y su «Deshacer» conservan lo sumado (S-68, S-95).
  /// Repetir «Hoy no puedo» sin [reason] conserva el que había.
  DayRecord mark(
    CheckInStatus status, {
    required int? target,
    bool skipped = false,
    DayReason? reason,
    int? hour,
  }) => DayRecord(
    status: status,
    skipped: skipped,
    amount: switch (status) {
      CheckInStatus.done => max(amount, target ?? 0),
      CheckInStatus.minimal => amount,
      CheckInStatus.none => skipped || this.skipped ? amount : 0,
    },
    target: target,
    reason: skipped ? reason ?? this.reason : null,
    hour: status.isFulfilled ? this.hour ?? hour : null,
  );

  /// [delta] puede ser negativo. Al llegar a [target], queda cumplido
  /// (RF-20.2).
  DayRecord add(int delta, int target, {int? hour}) {
    final total = (amount + delta).clamp(0, maxAmount);
    final next = total >= target
        ? CheckInStatus.done
        : status == CheckInStatus.minimal
        ? CheckInStatus.minimal
        : CheckInStatus.none;
    return DayRecord(
      status: next,
      amount: total,
      target: target,
      hour: next.isFulfilled ? this.hour ?? hour : null,
    );
  }

  @override
  List<Object?> get props => [status, skipped, amount, target, reason, hour];

  @override
  bool get stringify => false;
}
