import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_photo.dart';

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
          const SizedBox(height: 8),
          Text(texts.streak(streak), style: theme.textTheme.titleMedium),
        ],
        for (final (label, value) in [
          (texts.goalWhy, details.why),
          (texts.goalCue, details.cue),
          (texts.goalMinimal, details.minimalVersion),
        ])
          if (value != null) ...[
            const SizedBox(height: 24),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(value, style: theme.textTheme.bodyMedium),
          ],
        const SizedBox(height: 32),
        Text(texts.last30Days, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        if (hasHistory)
          _History(goal: goal, today: today)
        else
          Text(texts.noHistory, style: theme.textTheme.bodyMedium),
      ],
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
    final colors = Theme.of(context).colorScheme;
    final dates = [
      for (var back = _days - 1; back >= 0; back--) today.addDays(-back),
    ];
    return Semantics(
      label: AppLocalizations.of(context)
          .fulfilledDays(dates.where(goal.isFulfilledOn).length),
      excludeSemantics: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final date in dates)
            switch (goal.statusOn(date)) {
              CheckInStatus.done => Icon(
                Icons.check_circle,
                color: colors.primary,
              ),
              CheckInStatus.minimal => Icon(
                Icons.adjust,
                color: colors.primary,
              ),
              CheckInStatus.none =>
                goal.goal.isScheduledOn(date)
                    ? Icon(
                        Icons.circle_outlined,
                        color: colors.onSurfaceVariant,
                      )
                    : Icon(Icons.remove, color: colors.onSurfaceVariant),
            },
        ],
      ),
    );
  }
}
