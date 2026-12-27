import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';

/// Hoy y los 6 días anteriores. Un día sin cumplir se ve neutro (S-07).
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    required this.week,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<DayPlan> week;
  final LocalDate selected;
  final ValueChanged<LocalDate> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    // Con este margen, cada día mide al menos 48 en una pantalla de 360.
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      children: [
        for (final day in week)
          Expanded(
            child: _Day(
              day: day,
              selected: day.date == selected,
              onTap: () => onSelected(day.date),
            ),
          ),
      ],
    ),
  );
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.selected, required this.onTap});

  final DayPlan day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = selected ? colors.onPrimary : colors.onSurface;
    final accent = selected ? colors.onPrimary : colors.primary;
    final date = day.date.midnight;
    final name = DateFormat.MMMMEEEEd(texts.localeName).format(date);
    final radius = BorderRadius.circular(20);
    return Semantics(
      button: true,
      selected: selected,
      label: day.isRest
          ? texts.restDayProgress(name)
          : texts.dayProgress(name, day.done, day.total),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? colors.primary : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Column(
              children: [
                FittedBox(
                  child: Text(
                    DateFormat('EEEEE', texts.localeName).format(date),
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox.square(
                  dimension: 38,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Un día de sol.
                      if (day.isComplete && !selected)
                        const Padding(
                          padding: EdgeInsets.all(1),
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: Color(0xFFFFC83D),
                              shape: CircleBorder(),
                            ),
                          ),
                        ),
                      CircularProgressIndicator(
                        value: day.total == 0 ? 0 : day.done / day.total,
                        strokeWidth: 3,
                        color: accent,
                        backgroundColor: selected
                            ? colors.onPrimary.withValues(alpha: 0.3)
                            : colors.outlineVariant,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: FittedBox(
                          child: Text(
                            '${day.date.day}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: day.isComplete && !selected
                                  ? const Color(0xFF3A1440)
                                  : color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 14,
                  child: day.isRest
                      ? Icon(Icons.nightlight_round, size: 12, color: accent)
                      : day.isComplete
                      ? Icon(Icons.check_rounded, size: 14, color: accent)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
