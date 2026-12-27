import 'package:equatable/equatable.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';

/// Lo que la persona se regala al llegar a un logro ([milestone]) o al terminar
/// un reto ([challengeId]). Nunca es de los dos (RF-18.5).
final class Reward extends Equatable {
  const Reward({
    required this.id,
    required this.goalId,
    required this.text,
    this.milestone,
    this.challengeId,
    this.enjoyedOn,
  });

  static const maxLength = 120;

  final String id;
  final String goalId;
  final int? milestone;
  final String? challengeId;
  final String text;

  /// Nulo si falta disfrutarlo.
  final LocalDate? enjoyedOn;

  Reward enjoyed(LocalDate on) => Reward(
    id: id,
    goalId: goalId,
    milestone: milestone,
    challengeId: challengeId,
    text: text,
    enjoyedOn: on,
  );

  @override
  List<Object?> get props => [
    id,
    goalId,
    milestone,
    challengeId,
    text,
    enjoyedOn,
  ];

  @override
  bool get stringify => false;
}
