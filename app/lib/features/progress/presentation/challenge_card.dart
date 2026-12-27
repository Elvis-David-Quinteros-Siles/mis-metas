import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/reward.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';
import 'package:mismetas/features/progress/presentation/progress_sheets.dart';
import 'package:mismetas/features/progress/presentation/progress_widgets.dart';

/// El reto de una meta, o el botón para empezar uno (RF-19).
class GoalChallenge extends StatelessWidget {
  const GoalChallenge({required this.goal, required this.order, super.key});

  final TrackedGoal goal;
  final int order;

  @override
  Widget build(BuildContext context) {
    final id = goal.goal.id;
    final (challenge, reward) = context.select((ProgressCubit cubit) {
      final progress = cubit.state.progress;
      final challenge = progress.activeChallenge(id);
      return (
        challenge,
        challenge == null ? null : progress.rewardOfChallenge(challenge.id),
      );
    });
    if (challenge != null) {
      return _ChallengeCard(
        challenge,
        goal: goal,
        reward: reward,
        color: Theme.of(context).extension<GoalColors>()!.accent(order),
      );
    }
    return OutlinedButton.icon(
      icon: const Icon(Icons.flag_outlined),
      label: Text(AppLocalizations.of(context).startChallenge),
      onPressed: () => unawaited(showChallengeSheet(context, id)),
    );
  }
}

enum _Option { reward, leave }

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard(
    this.challenge, {
    required this.goal,
    required this.reward,
    required this.color,
  });

  final Challenge challenge;
  final TrackedGoal goal;
  final Reward? reward;
  final Color color;

  Future<void> _choose(BuildContext context, _Option option) async {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<ProgressCubit>();
    if (option == _Option.reward) {
      await showRewardSheet(
        context,
        current: reward,
        onSave: (_, text) => cubit.saveChallengeReward(challenge, text),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showConfirmSheet(
      context,
      title: texts.leaveChallengeQuestion,
      help: texts.leaveChallengeHelp,
      confirm: texts.leaveChallenge,
    );
    if (!sure) return;
    final text = switch (await cubit.leaveChallenge(challenge)) {
      Ok() => texts.challengeLeft,
      Err() => texts.notSaved,
    };
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final done = challenge.progress(goal);
    final title = strong(theme.textTheme.bodyMedium);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.extension<GoalColors>()!.tint(
          color,
          colors.surfaceContainerLow,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 4, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_outlined, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: MergeSemantics(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      children: [
                        Text(
                          texts.challengeTitle(challenge.days),
                          style: title,
                        ),
                        Text(
                          texts.progress(done, challenge.days),
                          style: title,
                        ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<_Option>(
                  tooltip: texts.challengeOptions,
                  icon: Icon(Icons.more_vert, color: colors.onSurfaceVariant),
                  onSelected: (option) => unawaited(_choose(context, option)),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: _Option.reward,
                      child: Text(
                        reward == null ? texts.addReward : texts.changeReward,
                      ),
                    ),
                    PopupMenuItem(
                      value: _Option.leave,
                      child: Text(texts.leaveChallenge),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _Steps(done: done, total: challenge.days, color: color),
            ),
            if (reward case final reward?) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.card_giftcard,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      texts.challengeReward(reward.text),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 14,
                        height: 20 / 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Un trazo por día, en filas de 7.
class _Steps extends StatelessWidget {
  const _Steps({required this.done, required this.total, required this.color});

  final int done;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      spacing: 6,
      children: [
        for (var first = 0; first < total; first += 7)
          Row(
            spacing: 6,
            children: [
              for (var day = first; day < first + 7; day++)
                Expanded(
                  child: day >= total
                      ? const SizedBox.shrink()
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(5),
                            color: day < done
                                ? color
                                : colors.surfaceContainerLow,
                            border: Border.all(
                              color: day < done ? color : colors.outlineVariant,
                            ),
                          ),
                          child: const SizedBox(height: 10),
                        ),
                ),
            ],
          ),
      ],
    );
  }
}
