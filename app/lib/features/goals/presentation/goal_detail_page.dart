import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_photo.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// Al tocar «Borrar» se cierra con `true`: Hoy borra y ofrece «Deshacer».
class GoalDetailPage extends StatelessWidget {
  const GoalDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocConsumer<GoalDetailCubit, GoalDetailState>(
      listener: (context, state) {
        if (state is GoalDetailGone && context.canPop()) context.pop();
      },
      builder: (context, state) => switch (state) {
        GoalDetailLoading() || GoalDetailGone() => const Scaffold(),
        GoalDetailReady(:final goal, :final today) => Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: texts.edit,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push(Routes.editGoal(goal.goal.id)),
              ),
              IconButton(
                tooltip: texts.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: () => context.pop(true),
              ),
            ],
          ),
          body: _Detail(goal: goal, today: today),
        ),
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.goal, required this.today});

  final TrackedGoal goal;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final details = goal.goal.details;
    final streak = goal.streak(today);
    final about = [
      for (final (icon, label, value) in [
        (Icons.favorite_outline, texts.goalWhy, details.why),
        (Icons.link, texts.goalCue, details.cue),
        (Icons.eco_outlined, texts.goalMinimal, details.minimalVersion),
      ])
        if (value != null) (icon, label, value),
    ];
    final hasHistory = goal.statuses.values.any((s) => s.isFulfilled);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 32),
      children: [
        if (details.photoId case final id?) ...[
          GoalPhoto(id, label: texts.photoOf(details.text)),
          const SizedBox(height: 16),
        ],
        Text(details.text, style: theme.textTheme.titleLarge),
        if (streak > 0) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.local_fire_department,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  texts.streak(streak),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ],
        if (about.isNotEmpty) ...[
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  for (final (icon, label, value) in about)
                    _About(icon: icon, label: label, value: value),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 28),
        Text(texts.last30Days, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        if (hasHistory)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              child: _History(goal: goal, today: today),
            ),
          )
        else
          Text(texts.noHistory, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

class _About extends StatelessWidget {
  const _About({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Los últimos 30 días. Lo que no se cumplió se ve neutro (S-07).
class _History extends StatelessWidget {
  const _History({required this.goal, required this.today});

  static const _days = 30;

  final TrackedGoal goal;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final first = today.addDays(1 - _days);
    final dates = [for (var i = 0; i < _days; i++) first.addDays(i)];
    // Lunes primero: cada columna es un día de la semana.
    final cells = <LocalDate?>[
      for (var i = 1; i < first.midnight.weekday; i++) null,
      ...dates,
    ];
    return Semantics(
      label: texts.fulfilledDays(dates.where(goal.isFulfilledOn).length),
      excludeSemantics: true,
      child: Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            children: [
              for (final day in everyDay)
                Text(
                  texts.weekdayInitial(day),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          for (var row = 0; row < cells.length; row += 7)
            TableRow(
              children: [
                for (var i = row; i < row + 7; i++)
                  if (i < cells.length && cells[i] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _mark(cells[i]!, theme.colorScheme),
                    )
                  else
                    const SizedBox.shrink(),
              ],
            ),
        ],
      ),
    );
  }

  Widget _mark(LocalDate date, ColorScheme colors) =>
      switch (goal.statusOn(date)) {
        CheckInStatus.done => Icon(
          Icons.check_circle,
          size: 28,
          color: colors.primary,
        ),
        CheckInStatus.minimal => Icon(
          Icons.adjust,
          size: 28,
          color: colors.primary,
        ),
        CheckInStatus.none => Icon(
          goal.goal.isScheduledOn(date) ? Icons.circle_outlined : Icons.remove,
          size: 28,
          color: colors.onSurfaceVariant,
        ),
      };
}
