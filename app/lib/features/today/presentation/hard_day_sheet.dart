import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';

/// Devuelve lo que eligió la persona, o nulo (RF-16.1, RF-16.2).
Future<TodayEvent?> showHardDaySheet(BuildContext context, TodayReady state) =>
    showModalBottomSheet<TodayEvent>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      clipBehavior: Clip.antiAlias,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _HardDaySheet(state),
    );

class _HardDaySheet extends StatelessWidget {
  const _HardDaySheet(this.state);

  final TodayReady state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final soft = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final palette = theme.extension<GoalColors>()!;
    final TodayReady(:plan, :isToday, :today) = state;
    final pending = plan.pending;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SceneTitle(texts.hardDay, size: 24),
            const SizedBox(height: 4),
            Text(texts.hardDayHelp, style: soft),
            const SizedBox(height: 16),
            _Option(
              icon: Icons.nightlight_round,
              title: isToday ? texts.restToday : texts.restThatDay,
              help: isToday ? texts.restTodayHelp : texts.restThatDayHelp,
              choice: RestChanged(plan.date, resting: true),
            ),
            if (isToday)
              _Option(
                icon: Icons.event_outlined,
                title: state.restsTomorrow
                    ? texts.cancelRestTomorrow
                    : texts.restTomorrow,
                help: state.restsTomorrow ? null : texts.restTomorrowHelp,
                choice: RestChanged(
                  today.addDays(1),
                  resting: !state.restsTomorrow,
                ),
              ),
            if (pending.isNotEmpty) ...[
              const SizedBox(height: 8),
              Semantics(
                header: true,
                child: Text(
                  texts.orOneGoal,
                  style: soft?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              for (final goal in pending)
                _GoalOption(
                  text: goal.goal.details.text,
                  color: palette.accent(state.order.indexOf(goal.goal.id)),
                  action: isToday ? texts.cannotToday : texts.couldNotThatDay,
                  choice: SkipChanged(goal.goal.id, skipped: true),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.help,
    required this.choice,
  });

  final IconData icon;
  final String title;
  final String? help;
  final TodayEvent choice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: () => Navigator.pop(context, choice),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(icon, color: colors.primary),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.w800,
                              fontVariations: const [FontVariation.weight(800)],
                            ),
                          ),
                          if (help case final help?)
                            Text(
                              help,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontSize: 14,
                                height: 20 / 14,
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
        ),
      ),
    );
  }
}

class _GoalOption extends StatelessWidget {
  const _GoalOption({
    required this.text,
    required this.color,
    required this.action,
    required this.choice,
  });

  final String text;
  final Color color;
  final String action;
  final TodayEvent choice;

  @override
  Widget build(BuildContext context) {
    final name = Row(
      children: [
        CircleAvatar(radius: 6, backgroundColor: color),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
    final button = TextButton(
      onPressed: () => Navigator.pop(context, choice),
      child: Text(action, semanticsLabel: '$action: $text'),
    );
    // Con letra grande no caben en la misma fila.
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: isLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [const SizedBox(height: 8), name, button],
            )
          : Row(
              children: [
                Expanded(child: name),
                button,
              ],
            ),
    );
  }
}
