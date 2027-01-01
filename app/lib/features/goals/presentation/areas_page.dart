import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/area_sheet.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';

/// Crear, cambiar y quitar áreas (RF-25.2).
class AreasPage extends StatelessWidget {
  const AreasPage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontSize: 14,
      height: 20 / 14,
    );
    final state = context.watch<AreasCubit>().state;
    return Scaffold(
      appBar: AppBar(
        title: Text(texts.areas),
        actions: [
          if (state.canAdd)
            IconButton(
              tooltip: texts.addArea,
              icon: const Icon(Icons.add),
              color: theme.colorScheme.primary,
              onPressed: () => unawaited(showAreaSheet(context)),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          for (final area in state.areas)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: InkWell(
                  onTap: () => unawaited(showAreaSheet(context, area: area)),
                  child: Semantics(
                    button: true,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          AreaBadge(area.style),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  texts.areaName(area),
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  texts.areaGoals(state.goals[area.id] ?? 0),
                                  style: muted,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.edit_outlined,
                            size: 20,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(4),
            child: Text(
              state.canAdd
                  ? texts.areaCount(state.areas.length, Area.maxAreas)
                  : texts.areaTooMany,
              style: muted,
            ),
          ),
        ],
      ),
    );
  }
}
