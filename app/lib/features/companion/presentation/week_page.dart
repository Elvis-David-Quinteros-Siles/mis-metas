import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_texts.dart';
import 'package:mismetas/features/coach/presentation/coach_widgets.dart';
import 'package:mismetas/features/companion/domain/week_review.dart';
import 'package:mismetas/features/companion/presentation/companion_widgets.dart';
import 'package:mismetas/features/companion/presentation/week_cubit.dart';

/// Los números de la semana y lo que Sol dice de ella (RF-23.5).
class WeekPage extends StatelessWidget {
  const WeekPage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocBuilder<WeekCubit, WeekState>(
      builder: (context, state) {
        final numbers = state.numbers;
        return CompanionScaffold(
          title: texts.myWeek,
          actions: [
            QueriesLeft(state.left),
            FilledButton(
              onPressed: () => context.pop(),
              child: Text(texts.done),
            ),
          ],
          children: [
            if (numbers != null && numbers.goals.isEmpty) ...[
              const Center(child: SolAlone(150)),
              CoachMessage(texts.noWeekYet),
            ] else if (numbers != null) ...[
              _Total(numbers.done),
              const SizedBox(height: 14),
              _Goals(numbers),
              const SizedBox(height: 14),
            ],
            if (state.isThinking)
              _Said(texts.solThinking, mood: SolMood.thinking),
            if (state.summary case final summary?) ...[
              _Said(summary.text),
              const SizedBox(height: 14),
              _NextStep(summary.nextStep),
            ],
            if (state.failure case final failure?) ...[
              _Said(switch (failure) {
                CoachFailure.offline => texts.weekOffline,
                CoachFailure.limit => texts.weekLimit,
                CoachFailure.tooLong ||
                CoachFailure.unavailable => texts.weekUnavailable,
              }, mood: SolMood.tender),
              if (failure.canRetry)
                Center(
                  child: TextButton.icon(
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(texts.retry),
                    onPressed: () => unawaited(context.read<WeekCubit>().ask()),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.done);

  final int done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Row(
        children: [
          Text(
            '$done',
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 56,
              height: 1.2,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(AppLocalizations.of(context).timesFulfilled(done)),
          ),
        ],
      ),
    );
  }
}

class _Goals extends StatelessWidget {
  const _Goals(this.numbers);

  final WeekNumbers numbers;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<GoalColors>()!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (final (index, (:goal, :done, :due)) in numbers.goals.indexed)
              Padding(
                padding: EdgeInsets.only(top: index == 0 ? 0 : 14),
                child: MergeSemantics(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(goal.goal.details.text)),
                          const SizedBox(width: 12),
                          Text(
                            // Sin días fijos no hay un total que
                            // comparar (S-121).
                            goal.goal.details.quitting ||
                                    goal.goal.plannedRhythm.isWeekly
                                ? AppLocalizations.of(context).daysShort(done)
                                : AppLocalizations.of(context)
                                      .weekCount(done, due),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontVariations: const [FontVariation.weight(800)],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (var day = 0; day < due; day++)
                            Expanded(
                              child: Container(
                                height: 10,
                                margin: EdgeInsets.only(left: day == 0 ? 0 : 4),
                                decoration: BoxDecoration(
                                  color: day < done
                                      ? palette.accent(index)
                                      : theme.colorScheme.outlineVariant,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Said extends StatelessWidget {
  const _Said(this.text, {this.mood = SolMood.happy});

  final String text;
  final SolMood mood;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SolAlone(60, mood: mood),
      const SizedBox(width: 10),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Semantics(liveRegion: true, child: Text(text)),
        ),
      ),
    ],
  );
}

class _NextStep extends StatelessWidget {
  const _NextStep(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppLocalizations.of(context).nextStep,
              style: theme.textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontVariations: const [FontVariation.weight(800)],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              text,
              style: theme.textTheme.titleMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
