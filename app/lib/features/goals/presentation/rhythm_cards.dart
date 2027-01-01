import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// Una raya por cada vez que pide la semana. Lo mismo está escrito al lado.
class WeekDots extends StatelessWidget {
  const WeekDots(this.week, {required this.color, super.key});

  final WeekProgress week;
  final Color color;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 4,
    runSpacing: 4,
    children: [
      for (var i = 0; i < week.asked; i++)
        Container(
          width: 18,
          height: 8,
          decoration: BoxDecoration(
            color: i < week.done
                ? color
                : Theme.of(context).colorScheme.outlineVariant,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
    ],
  );
}

/// Lo propio del ritmo de una meta, en su detalle: la semana, el total de días
/// logrados o la subida (S-131).
class RhythmCards extends StatelessWidget {
  const RhythmCards(this.state, {super.key});

  final GoalDetailReady state;

  @override
  Widget build(BuildContext context) {
    final GoalDetailReady(:goal, :today, :history) = state;
    final color = Theme.of(context)
        .extension<GoalColors>()!
        .accent(max(0, history.order));
    final cards = [
      if (goal.goal.weeklyTimesOn(today) != null)
        if (goal.weekOn(today) case final week? when week.asked > 0)
          _Week(week, color),
      if (goal.goal.details.quitting) _Achieved(goal.fulfilledDays),
      if (goal.goal.details.ramp case final ramp?)
        if (goal.goal.details.measure case final measure?)
          _Ramp(goal, measure, ramp, color, state),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final card in cards)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: card,
          ),
      ],
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.children, this.color});

  final List<Widget> children;
  final Color? color;

  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: children,
      ),
    ),
  );
}

class _Week extends StatelessWidget {
  const _Week(this.week, this.color);

  final WeekProgress week;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return _Box(
      color: theme.colorScheme.primaryContainer,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              texts.weekProgress(week.done, week.asked),
              style: theme.appBarTheme.titleTextStyle?.copyWith(
                fontSize: 22,
                height: 30 / 22,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            WeekDots(week, color: color),
          ],
        ),
        Text(
          week.isComplete ? texts.weekReadyHelp : texts.weekOpenHelp,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
      ],
    );
  }
}

/// Primero el total; la racha va después, con las demás cifras (RF-28.3).
class _Achieved extends StatelessWidget {
  const _Achieved(this.days);

  final int days;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return MergeSemantics(
      child: _Box(
        children: [
          if (days == 0)
            Text(texts.noHistory, textAlign: TextAlign.center)
          else
            Column(
              children: [
                Text(
                  '$days',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 56,
                    height: 1.1,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Text(
                  texts.achievedCaption(days),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation.weight(800)],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Ramp extends StatelessWidget {
  const _Ramp(this.goal, this.measure, this.ramp, this.color, this.state);

  final TrackedGoal goal;
  final GoalMeasure measure;
  final Ramp ramp;
  final Color color;
  final GoalDetailReady state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final days = goal.raiseDays(state.today);
    final next = goal.goal.details.nextValue;
    final previous = goal.goal.details.previousValue;
    final soft = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return _Box(
      children: [
        Row(
          children: [
            Icon(Icons.trending_up_rounded, color: colors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                texts.valuePerDay(texts.valueText(measure)),
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  fontSize: 20,
                  height: 28 / 20,
                ),
              ),
            ),
          ],
        ),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: days / Ramp.daysToRaise,
            minHeight: 12,
            borderRadius: BorderRadius.circular(6),
            color: color,
            backgroundColor: colors.outlineVariant,
          ),
        ),
        if (next != null)
          Text(
            goal.raiseOffer(state.today) == null
                ? texts.rampWaiting(
                    days,
                    Ramp.daysToRaise,
                    texts.valueText(measure.withValue(next)),
                  )
                : texts.rampReady(texts.valueText(measure.withValue(next))),
            style: soft,
          ),
        Text(
          texts.rampPlan(texts.valueText(measure.withValue(ramp.to)), ramp.by),
          style: soft,
        ),
        if (previous != null)
          OutlinedButton(
            onPressed: () => _lower(context, measure.withValue(previous)),
            child: Text(
              texts.lowerTo(texts.valueText(measure.withValue(previous))),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  Future<void> _lower(BuildContext context, GoalMeasure lowered) async {
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final text = switch (await context.read<GoalDetailCubit>().lower()) {
      Ok() => texts.valueChanged(texts.valueText(lowered)),
      Err() => texts.notSaved,
    };
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }
}

/// «Hoy lo logré», y que un día en blanco no dice nada malo (RF-28.2).
class AchievedToday extends StatelessWidget {
  const AchievedToday(this.state, {super.key});

  final GoalDetailReady state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          texts.blankDays,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (state.goal.isOpenOn(state.today))
          FilledButton(
            onPressed: context.read<GoalDetailCubit>().fulfillToday,
            child: Text(texts.achievedToday),
          ),
      ],
    );
  }
}
