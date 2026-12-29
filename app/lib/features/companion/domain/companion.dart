import 'package:equatable/equatable.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/companion/domain/chat.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/companion/domain/week_review.dart';

/// Una respuesta y cuántas consultas quedan hoy (RF-23.7).
typedef Counted<T> = ({T value, int left});

/// La IA que acompaña, a través del servidor.
abstract interface class CompanionRepository {
  /// [history], del más antiguo al más nuevo y sin mensajes de apoyo.
  Future<Result<Counted<ChatMessage>, CoachFailure>> chat(
    String message,
    List<ChatMessage> history,
  );

  Future<Result<Counted<WeekSummary>, CoachFailure>> summarizeWeek();

  Future<Result<Counted<List<DayStep>>, CoachFailure>> planDay(int minutes);

  Future<Result<int, CoachFailure>> left();
}

/// Lo que se guarda en este teléfono. Cerrar sesión lo borra (RF-01.5).
abstract interface class CompanionStore {
  Future<bool> accepted();

  Future<void> saveAccepted();

  Stream<List<ChatMessage>> watchMessages();

  Future<List<ChatMessage>> messages();

  Future<void> add(ChatMessage message);

  Future<void> update(ChatMessage message);

  Future<void> forgetMessages();

  Stream<DayOrder?> watchOrder();

  Future<void> saveOrder(DayOrder order);

  Future<void> forgetOrder();
}

/// El orden que se ofrece. Si [failure] no es nulo, lo hizo el teléfono.
final class OrderOffer extends Equatable {
  const OrderOffer(this.order, {this.left, this.failure});

  final DayOrder order;
  final int? left;
  final CoachFailure? failure;

  @override
  List<Object?> get props => [order, left, failure];
}
