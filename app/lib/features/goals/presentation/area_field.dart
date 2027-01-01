import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/area_sheet.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';

/// El área de la meta, que es opcional (RF-25.1).
class AreaField extends StatelessWidget {
  const AreaField({required this.chosen, required this.onChanged, super.key});

  final String? chosen;
  final ValueChanged<String?> onChanged;

  Future<void> _create(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final area = await showAreaSheet(context);
    if (area != null && context.mounted) onChanged(area.id);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<AreasCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(texts.whichArea, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final area in state.areas)
              PillChoice(
                texts.areaName(area),
                leading: areaIcon(area.style),
                leadingColor: areaColor(context, area.style),
                isSelected: chosen == area.id,
                onTap: () => onChanged(chosen == area.id ? null : area.id),
              ),
            if (state.canAdd)
              PillChoice(
                texts.newArea,
                leading: Icons.add,
                onTap: () => unawaited(_create(context)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          texts.whichAreaHelp,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
