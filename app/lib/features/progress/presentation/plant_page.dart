import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/progress/domain/achievement.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/plant.dart';
import 'package:mismetas/features/progress/domain/progress.dart';
import 'package:mismetas/features/progress/domain/reward.dart';
import 'package:mismetas/features/progress/presentation/plant_painter.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';
import 'package:mismetas/features/progress/presentation/progress_sheets.dart';
import 'package:mismetas/features/progress/presentation/progress_widgets.dart';

/// La planta, los logros y los premios (RF-18.6).
class PlantPage extends StatelessWidget {
  const PlantPage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final progress = context.select((ProgressCubit c) => c.state.progress);
    final goals = progress.goals;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _Scene(progress.plant.stage),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Growth(progress.plant),
                const SizedBox(height: 18),
                SceneTitle(texts.achievementsTitle, size: 24),
                const SizedBox(height: 8),
                if (goals.isEmpty) Text(texts.noAchievements),
                for (final (order, goal) in goals.indexed)
                  _GoalAchievements(progress, goal, order: order),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene(this.stage);

  final PlantStage stage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.extension<SkyColors>()!.stages[5].text;
    return SolScene(
      stage: 5,
      mood: SolMood.happy,
      place: SolPlace.corner,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  BackButton(color: color),
                  Expanded(
                    child: SceneTitle(
                      AppLocalizations.of(context).plantTitle,
                      color: color,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 270,
              child: RepaintBoundary(
                child: LayoutBuilder(
                  builder: (context, size) => CustomPaint(
                    painter: PlantPainter(
                      stage,
                      scale: 0.9,
                      base: Offset(size.maxWidth * 0.34, 232),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La etapa con palabras y cuánto queda para la siguiente.
class _Growth extends StatelessWidget {
  const _Growth(this.plant);

  final Plant plant;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final stage = plant.stage;
    final left = plant.daysToNext;
    final next = left == null ? null : PlantStage.values[stage.index + 1];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SceneTitle(texts.plantStage(stage.name)),
        Text(
          texts.plantDays(plant.days),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 15,
            height: 20 / 15,
          ),
        ),
        const SizedBox(height: 10),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: next == null
                ? 1
                : (plant.days - stage.from) / (next.from - stage.from),
            minHeight: 10,
            borderRadius: BorderRadius.circular(5),
            color: const Color(0xFF63B75D),
            backgroundColor: theme.colorScheme.primaryContainer,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          next == null ? texts.plantFull : texts.plantNext(left!, next.name),
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 14,
            height: 20 / 14,
          ),
        ),
      ],
    );
  }
}

class _GoalAchievements extends StatelessWidget {
  const _GoalAchievements(this.progress, this.goal, {required this.order});

  final Progress progress;
  final TrackedGoal goal;
  final int order;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cubit = context.read<ProgressCubit>();
    final color = theme.extension<GoalColors>()!.accent(order);
    final achievements = Achievement.of(goal);
    final withoutReward = [
      for (final achievement in achievements)
        if (!achievement.isReached &&
            progress.rewardOf(achievement.key) == null)
          achievement.milestone,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  goal.goal.details.text,
                  style: strong(theme.textTheme.bodyMedium),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final achievement in achievements)
                    Expanded(child: _Medal(achievement, color)),
                ],
              ),
              const SizedBox(height: 4),
              for (final reward in progress.rewardsFor(goal.goal.id))
                _RewardRow(
                  reward,
                  challenge: progress.challenges
                      .where((c) => c.id == reward.challengeId)
                      .firstOrNull,
                  isEarned: progress.isEarned(reward),
                ),
              if (withoutReward.isNotEmpty)
                TextButton.icon(
                  icon: const Icon(Icons.card_giftcard),
                  label: Text(texts.addReward),
                  onPressed: () => unawaited(
                    showRewardSheet(
                      context,
                      milestones: withoutReward,
                      onSave: (days, text) => cubit.saveAchievementReward((
                        goalId: goal.goal.id,
                        milestone: days,
                      ), text),
                    ),
                  ),
                )
              else
                const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class _Medal extends StatelessWidget {
  const _Medal(this.achievement, this.color);

  final Achievement achievement;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final Achievement(:isReached, :milestone, :remaining) = achievement;
    return Semantics(
      container: true,
      label: isReached
          ? texts.achievementReached(milestone)
          : texts.achievementAhead(milestone, remaining),
      excludeSemantics: true,
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isReached ? color : null,
              border: isReached
                  ? null
                  : Border.all(color: colors.outlineVariant, width: 2),
            ),
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: Text(
                  '$milestone',
                  // El número cabe en la medalla con cualquier letra.
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.2),
                  style: theme.appBarTheme.titleTextStyle?.copyWith(
                    fontSize: 20,
                    height: 1.1,
                    color: isReached
                        ? theme.extension<GoalColors>()!.onAccent
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isReached ? texts.daysCaption : texts.daysMissing(remaining),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow(
    this.reward, {
    required this.challenge,
    required this.isEarned,
  });

  final Reward reward;

  /// Nulo si es de un logro.
  final Challenge? challenge;
  final bool isEarned;

  Future<void> _enjoy(BuildContext context) async {
    final failed = AppLocalizations.of(context).notSaved;
    final messenger = ScaffoldMessenger.of(context);
    if (await context.read<ProgressCubit>().enjoy(reward) case Err()) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  Future<void> _change(BuildContext context) {
    final cubit = context.read<ProgressCubit>();
    return showRewardSheet(
      context,
      current: reward,
      onSave: (_, text) => switch (challenge) {
        final challenge? => cubit.saveChallengeReward(challenge, text),
        null => cubit.saveAchievementReward((
          goalId: reward.goalId,
          milestone: reward.milestone!,
        ), text),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final small = theme.textTheme.bodySmall?.copyWith(
      fontSize: 14,
      height: 20 / 14,
    );
    final isEnjoyed = reward.enjoyedOn != null;
    final name = Row(
      children: [
        Icon(
          isEnjoyed ? Icons.check_circle_outline : Icons.card_giftcard,
          size: 20,
          color: colors.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEarned
                      ? reward.text
                      : reward.milestone == null
                      ? texts.rewardAfterChallenge(reward.text)
                      : texts.rewardAt(reward.milestone!, reward.text),
                  style: small,
                ),
                if (isEnjoyed)
                  Text(
                    texts.rewardEnjoyed,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
    final action = isEnjoyed
        ? null
        : isEarned
        ? TextButton(
            onPressed: () => unawaited(_enjoy(context)),
            child: Text(
              texts.enjoyReward,
              semanticsLabel: '${texts.enjoyReward}: ${reward.text}',
            ),
          )
        : IconButton(
            tooltip: texts.changeRewardOf(reward.text),
            icon: const Icon(Icons.edit_outlined),
            color: colors.onSurfaceVariant,
            onPressed: () => unawaited(_change(context)),
          );
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      // Con letra grande no caben en la misma fila.
      child: isLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [name, ?action],
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                children: [
                  Expanded(child: name),
                  ?action,
                ],
              ),
            ),
    );
  }
}
