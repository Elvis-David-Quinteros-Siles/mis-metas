import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';

/// «Hoy no puedo» y «Empezar de nuevo», cuando sirven (RF-16.2, RF-16.6).
class GoalActions extends StatelessWidget {
  const GoalActions({required this.goal, required this.today, super.key});

  final TrackedGoal goal;
  final LocalDate today;

  Future<void> _do(
    BuildContext context,
    Future<Result<void, GoalFailure>> change,
    String done,
  ) async {
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final text = switch (await change) {
      Ok() => done,
      Err() => texts.notSaved,
    };
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final cubit = context.read<GoalDetailCubit>();
    final skipped = goal.skipped.contains(today);
    final canSkip =
        skipped || (goal.isDueOn(today) && !goal.isFulfilledOn(today));
    final first = goal.goal.restartedOn ?? goal.goal.createdOn;
    const padding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);
    final buttons = [
      if (canSkip)
        FilledButton(
          style: FilledButton.styleFrom(
            padding: padding,
            backgroundColor: colors.primaryContainer,
            foregroundColor: colors.onPrimaryContainer,
          ),
          onPressed: () => skipped
              ? cubit.setSkipped(skipped: false)
              : _do(
                  context,
                  cubit.setSkipped(skipped: true),
                  texts.skippedGoal,
                ),
          child: Text(
            skipped ? texts.canToday : texts.cannotToday,
            textAlign: TextAlign.center,
          ),
        ),
      if (first < today)
        OutlinedButton(
          style: OutlinedButton.styleFrom(padding: padding),
          onPressed: () async {
            if (await _confirm(context) != true || !context.mounted) return;
            await _do(context, cubit.restart(), texts.startOverDone);
          },
          child: Text(texts.startOver, textAlign: TextAlign.center),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return isLargeText(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: buttons,
          )
        : Row(
            spacing: 10,
            children: [for (final button in buttons) Expanded(child: button)],
          );
  }

  static Future<bool?> _confirm(BuildContext context) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        clipBehavior: Clip.antiAlias,
        backgroundColor: Theme.of(context).colorScheme.surface,
        builder: (context) {
          final texts = AppLocalizations.of(context);
          final theme = Theme.of(context);
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: SolScene(
                      stage: 5,
                      mood: SolMood.greeting,
                      place: SolPlace.alone,
                      child: SizedBox.square(dimension: 130),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DefaultTextStyle.merge(
                    textAlign: TextAlign.center,
                    child: SceneTitle(texts.startOverTitle, size: 24),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    texts.startOverHelp,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(texts.startOverConfirm),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(texts.notNow),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
