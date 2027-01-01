import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/journal/presentation/skip_reason_sheet.dart';

/// «Hoy no puedo» y «Empezar de nuevo», cuando sirven (RF-16.2, RF-16.6).
class GoalActions extends StatelessWidget {
  const GoalActions({required this.goal, required this.today, super.key});

  final TrackedGoal goal;
  final LocalDate today;

  /// El día queda guardado antes de ofrecer el motivo (S-148).
  Future<void> _skip(BuildContext context) async {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<GoalDetailCubit>();
    final saved = await cubit.setSkipped(skipped: true);
    if (!context.mounted) return;
    if (saved is Err) return _do(context, Future.value(saved), '');
    final why = await showSkipReasonSheet(context, goal.goal.details.text);
    if (why == null || !context.mounted) return;
    await _do(context, cubit.setSkipReason(why), texts.skippedGoal);
  }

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
    final canSkip = skipped || goal.isOpenOn(today);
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
          onPressed: () =>
              skipped ? cubit.setSkipped(skipped: false) : _skip(context),
          child: Text(
            skipped ? texts.canToday : texts.cannotToday,
            textAlign: TextAlign.center,
          ),
        ),
      if (first < today)
        OutlinedButton(
          style: OutlinedButton.styleFrom(padding: padding),
          onPressed: () async {
            final sure = await showConfirmSheet(
              context,
              title: texts.startOverTitle,
              help: texts.startOverHelp,
              confirm: texts.startOverConfirm,
            );
            if (!sure || !context.mounted) return;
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
}
