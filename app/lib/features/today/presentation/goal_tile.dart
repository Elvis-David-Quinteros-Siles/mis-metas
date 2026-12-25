import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';

/// Una meta del día. Un toque la marca o la desmarca.
class GoalTile extends StatelessWidget {
  const GoalTile({
    required this.goal,
    required this.date,
    required this.today,
    required this.onToggle,
    required this.onMinimal,
    required this.onOpen,
    super.key,
  });

  final TrackedGoal goal;
  final LocalDate date;
  final LocalDate today;
  final VoidCallback onToggle;
  final VoidCallback onMinimal;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fulfilled = goal.isFulfilledOn(date);
    final streak = goal.streak(today);
    final minimal = goal.goal.details.minimalVersion;
    final rescue = date == today && goal.needsRescue(today);
    final details = [
      if (rescue) minimal == null ? texts.rescue : texts.rescueWithMinimal,
      ?goal.goal.details.cue,
      if (goal.statusOn(date) == CheckInStatus.minimal) texts.minimalVersion,
      if (streak > 1) texts.streak(streak),
    ];
    final toggle = MergeSemantics(
      child: Semantics(
        checked: fulfilled,
        // Alternativa a mantener presionado (S-03).
        customSemanticsActions: {
          if (minimal != null)
            CustomSemanticsAction(label: texts.minimalVersion): onMinimal,
        },
        child: InkWell(
          onTap: onToggle,
          onLongPress: minimal == null ? null : onMinimal,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  child: Icon(
                    fulfilled ? Icons.check_circle : Icons.circle_outlined,
                    key: ValueKey(fulfilled),
                    size: 32,
                    color: fulfilled ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.goal.details.text,
                        style: theme.textTheme.titleMedium,
                      ),
                      for (final detail in details)
                        Text(
                          detail,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final row = Row(
      children: [
        Expanded(child: toggle),
        IconButton(
          tooltip: texts.seeGoal(goal.goal.details.text),
          icon: const Icon(Icons.chevron_right),
          onPressed: onOpen,
        ),
        const SizedBox(width: 4),
      ],
    );
    if (!rescue || minimal == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.fromLTRB(58, 0, 18, 8),
          child: TextButton(
            onPressed: onMinimal,
            child: Text(texts.tryMinimal(minimal)),
          ),
        ),
      ],
    );
  }
}
