import 'package:drift/drift.dart' show Value;
import 'package:mismetas/core/database/app_database.dart';
import 'package:mismetas/features/goals/data/goal_mapper.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/reward.dart';

extension ChallengeToData on Challenge {
  ChallengesCompanion toRow() => ChallengesCompanion.insert(
    id: id,
    goalId: goalId,
    days: days,
    startedOn: '$startedOn',
    endedOn: Value(endedOn?.toString()),
    ending: Value(ending?.wireName),
  );
}

extension ChallengeFromData on ChallengeRow {
  Challenge toDomain() => Challenge(
    id: id,
    goalId: goalId,
    days: days,
    startedOn: LocalDate.parse(startedOn),
    endedOn: endedOn == null ? null : LocalDate.parse(endedOn!),
    ending: ending == null ? null : enumOf(ChallengeEnding.values, ending!),
  );
}

extension RewardToData on Reward {
  /// Quitarlo borra el texto y conserva la fila.
  RewardsCompanion toRow({required bool removed}) => RewardsCompanion.insert(
    id: id,
    goalId: goalId,
    milestone: Value(milestone),
    challengeId: Value(challengeId),
    content: removed ? '' : text,
    enjoyedOn: Value(removed ? null : enjoyedOn?.toString()),
    removed: Value(removed),
  );
}

extension RewardFromData on RewardRow {
  Reward toDomain() => Reward(
    id: id,
    goalId: goalId,
    milestone: milestone,
    challengeId: challengeId,
    text: content,
    enjoyedOn: enjoyedOn == null ? null : LocalDate.parse(enjoyedOn!),
  );
}
