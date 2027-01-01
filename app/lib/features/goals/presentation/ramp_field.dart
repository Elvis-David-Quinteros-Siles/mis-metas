import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/number_stepper.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// Subir poco a poco, para una meta con cantidad o duración (RF-29.1).
class RampField extends StatelessWidget {
  const RampField({
    required this.measure,
    required this.ramp,
    required this.onChanged,
    this.error,
    super.key,
  });

  final GoalMeasure measure;
  final RampPlan? ramp;
  final ValueChanged<RampPlan?> onChanged;
  final String? error;

  /// La primera propuesta: cuatro aumentos, sin pasar del máximo.
  static RampPlan _first(GoalMeasure measure, int most) {
    final by = measure is Minutes ? 5 : max(1, measure.value ~/ 4);
    return (to: min(measure.value + by * 4, most), by: by);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final most = GoalDraft.mostOf(measure);
    final value = measure.value;
    final canRise = value >= measure.lowest && value < most;
    String text(int value) => texts.valueText(measure.withValue(value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              // Con letra grande, el sitio es para el texto.
              secondary: isLargeText(context)
                  ? null
                  : const Icon(Icons.trending_up_rounded),
              title: Text(texts.ramp),
              subtitle: Text(texts.rampHelp),
              value: ramp != null,
              onChanged: ramp == null && !canRise
                  ? null
                  : (on) => onChanged(on ? _first(measure, most) : null),
            ),
            if (ramp case (:final to, :final by)) ...[
              const SizedBox(height: 8),
              Text(texts.rampTo),
              const SizedBox(height: 6),
              NumberStepper(
                label: texts.rampTo,
                text: text(to),
                onLess: to - 1 <= value
                    ? null
                    : () => onChanged((to: max(to - by, value + 1), by: by)),
                onMore: to >= most
                    ? null
                    : () => onChanged((
                        // Si la medida pasó del final, sale de ahí con un toque.
                        to: min(max(to, value) + by, most),
                        by: by,
                      )),
              ),
              const SizedBox(height: 14),
              Text(texts.rampBy),
              const SizedBox(height: 6),
              NumberStepper(
                label: texts.rampBy,
                text: text(by),
                onLess: by <= 1 ? null : () => onChanged((to: to, by: by - 1)),
                onMore: value + by >= to
                    ? null
                    : () => onChanged((to: to, by: by + 1)),
              ),
              const SizedBox(height: 10),
              if (error case final error?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                )
              else
                Text(
                  texts.rampSummary(value, text(to), by),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
