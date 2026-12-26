import 'package:equatable/equatable.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

/// Lo que la persona quiere lograr (RF-02.1).
final class Wish extends Equatable {
  const Wish({
    required this.text,
    this.why = '',
    this.availableAt = DayPart.anytime,
  });

  /// S-08.
  static const maxLength = 300;

  final String text;
  final String why;
  final DayPart availableAt;

  @override
  List<Object?> get props => [text, why, availableAt];

  @override
  bool get stringify => false;
}

sealed class CoachAnswer extends Equatable {
  const CoachAnswer();
}

final class CoachProposals extends CoachAnswer {
  const CoachProposals(this.drafts);
  final List<GoalDraft> drafts;

  @override
  List<Object?> get props => [drafts];
}

/// Un deseo que puede hacer daño: sin metas, con un mensaje de apoyo (RF-09.5).
final class CoachSupport extends CoachAnswer {
  const CoachSupport(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

enum CoachFailure { offline, limit, tooLong, unavailable }

abstract interface class CoachRepository {
  Future<Result<CoachAnswer, CoachFailure>> suggest(Wish wish);

  /// Si propone algo, es una sola meta.
  Future<Result<CoachAnswer, CoachFailure>> improve(String text, String why);
}

/// La IA propone y la persona decide: nada de esto guarda metas.
class CoachUseCases {
  const CoachUseCases(this._repository);

  final CoachRepository _repository;

  /// Cada propuesta lleva el porqué que escribió la persona (S-43).
  Future<Result<CoachAnswer, CoachFailure>> suggest(Wish wish) async =>
      switch (await _repository.suggest(wish)) {
        Ok(value: CoachProposals(:final drafts)) => Ok(
          CoachProposals([
            for (final draft in drafts) draft.copyWith(why: wish.why),
          ]),
        ),
        final other => other,
      };

  Future<Result<CoachAnswer, CoachFailure>> improve(String text, String why) =>
      _repository.improve(text, why);

  /// Cambia el texto y completa solo lo que estaba vacío (S-23, S-44).
  static GoalDraft apply(GoalDraft improved, GoalDraft own) => own.copyWith(
    text: improved.text,
    cue: own.cue.trim().isEmpty ? improved.cue : null,
    minimalVersion: own.minimalVersion.trim().isEmpty
        ? improved.minimalVersion
        : null,
  );
}
