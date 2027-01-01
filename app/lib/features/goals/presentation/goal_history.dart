import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/presentation/month_texts.dart';

/// Rachas, porcentaje y calendario de una meta (RF-17, S-88).
class GoalHistory extends StatelessWidget {
  const GoalHistory(this.state, {required this.challenge, super.key});

  final GoalDetailReady state;

  /// Va entre las cifras y el calendario (S-93).
  final Widget challenge;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<GoalDetailCubit>();
    final GoalDetailReady(:goal, :today, :history, :month) = state;
    final streak = goal.streak(today);
    final best = goal.bestStreak(today);
    final isWeekly = goal.goal.rhythmOn(today).isWeekly;
    // Lo que está en cero no se muestra (S-89).
    final figures = [
      if (streak > 0)
        if (goal.goal.details.quitting)
          _Figure(texts.daysShort(streak), texts.inARow)
        else
          _Figure(
            isWeekly ? texts.weeksShort(streak) : '$streak',
            texts.currentStreak,
          ),
      if (best > 0)
        if (goal.goal.details.quitting)
          _Figure(texts.daysShort(best), texts.mostInARow)
        else
          _Figure(
            isWeekly ? texts.weeksShort(best) : '$best',
            texts.longestStreak,
          ),
      if (history.percent case final percent? when percent > 0)
        _Figure(
          texts.progress(history.done, history.total),
          texts.percentOfMonth(percent),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLargeText(context))
          for (final figure in figures)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: figure)
        else if (figures.isNotEmpty)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [for (final f in figures) Expanded(child: f)],
            ),
          ),
        const SizedBox(height: 12),
        challenge,
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  texts.monthName(month),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation.weight(800)],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: texts.previousMonth,
              icon: const Icon(Icons.chevron_left),
              onPressed: state.canGoBack ? cubit.showPreviousMonth : null,
            ),
            IconButton(
              tooltip: texts.nextMonth,
              icon: const Icon(Icons.chevron_right),
              onPressed: state.canGoForward ? cubit.showNextMonth : null,
            ),
          ],
        ),
        _Calendar(
          month: month,
          history: history,
          today: Month.of(today) == month ? today.day : null,
        ),
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: theme.appBarTheme.titleTextStyle?.copyWith(
                    fontSize: 26,
                    height: 32 / 26,
                  ),
                ),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// De lunes a domingo. Un día sin cumplir se ve neutro (S-07).
class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.month,
    required this.history,
    required this.today,
  });

  final Month month;
  final GoalMonth history;

  /// Nulo en un mes anterior.
  final int? today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final initial = DateFormat('EEEEE', texts.localeName);
    final dayName = DateFormat.MMMMd(texts.localeName);
    // Casillas vacías antes del día 1.
    final before = month.dayAt(1).weekday - 1;
    final weeks = ((before + month.days) / 7).ceil();
    // Las letras del calendario crecen hasta donde caben 7 columnas.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Column(
        children: [
          ExcludeSemantics(
            child: Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: Text(
                      initial.format(month.dayAt(1 - before + column).midnight),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var column = 0; column < 7; column++)
                  Expanded(
                    child: switch (week * 7 + column + 1 - before) {
                      final day when day < 1 || day > month.days =>
                        const SizedBox.shrink(),
                      final day => _Day(
                        day: day,
                        mark: history.marks[day - 1],
                        order: history.order,
                        isToday: day == today,
                        label: texts.dayAndMark(
                          dayName.format(month.dayAt(day).midnight),
                          texts.dayMark(history.marks[day - 1]),
                        ),
                      ),
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.day,
    required this.mark,
    required this.order,
    required this.isToday,
    required this.label,
  });

  final int day;
  final DayMark mark;
  final int order;
  final bool isToday;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = theme.extension<GoalColors>()!;
    final accent = palette.accent(order);
    final (fill, border, ink) = switch (mark) {
      DayMark.done => (accent, null, palette.onAccent),
      DayMark.minimal => (
        palette.tint(accent, colors.surfaceContainerLow),
        Border.all(color: accent, width: 2.5),
        colors.onSurface,
      ),
      DayMark.rest => (colors.primaryContainer, null, colors.primary),
      DayMark.open || DayMark.neutral => (null, null, colors.onSurface),
      DayMark.free ||
      DayMark.before ||
      DayMark.future => (null, null, colors.onSurfaceVariant),
    };
    final isStrong = mark.isDue;
    return Semantics(
      // Cada día por separado, y no el mes entero en una frase.
      container: true,
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border:
                  border ??
                  (isToday
                      ? Border.all(color: colors.onSurface, width: 1.5)
                      : null),
            ),
            child: SizedBox.square(
              dimension: max(34, MediaQuery.textScalerOf(context).scale(30)),
              child: Center(
                child: mark == DayMark.rest
                    ? Icon(Icons.nightlight_round, size: 16, color: ink)
                    : Text(
                        '$day',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: ink,
                          fontSize: 14,
                          fontWeight: isStrong
                              ? FontWeight.w700
                              : FontWeight.w400,
                          fontVariations: [
                            FontVariation.weight(isStrong ? 700 : 400),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
