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
    ];
    final secondary = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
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
            padding: const EdgeInsets.fromLTRB(16, 16, 4, 16),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    fulfilled ? Icons.check_circle : Icons.circle_outlined,
                    key: ValueKey(fulfilled),
                    size: 32,
                    color: fulfilled ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.goal.details.text,
                        style: theme.textTheme.titleMedium,
                      ),
                      for (final detail in details)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(detail, style: secondary),
                        ),
                      if (streak > 1)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.local_fire_department,
                                size: 16,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  texts.streak(streak),
                                  style: secondary,
                                ),
                              ),
                            ],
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
          color: colors.onSurfaceVariant,
          onPressed: onOpen,
        ),
        const SizedBox(width: 4),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: Card(
        color: fulfilled ? colors.primaryContainer : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            row,
            if (rescue && minimal != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                  ),
                  onPressed: onMinimal,
                  child: Text(
                    texts.tryMinimal(minimal),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
