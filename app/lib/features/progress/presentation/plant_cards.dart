import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';
import 'package:mismetas/features/progress/presentation/progress_widgets.dart';

/// La entrada a «Tu planta», en Tu mes (S-93).
class PlantEntry extends StatelessWidget {
  const PlantEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (plant, achievements) = context.select((ProgressCubit cubit) {
      final progress = cubit.state.progress;
      return (progress.plant, progress.reachedAchievements);
    });
    return Card(
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: () => unawaited(context.push(Routes.plant)),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  PlantPicture(plant.stage, height: 84),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          texts.plantEntry(plant.stage.name),
                          style: strong(theme.textTheme.bodyMedium),
                        ),
                        Text(
                          [
                            if (plant.days == 0)
                              texts.plantDays(0)
                            else
                              texts.totalFulfilledDays(plant.days),
                            if (achievements > 0)
                              texts.achievementCount(achievements),
                          ].join(' · '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontSize: 14,
                            height: 20 / 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El único mensaje por los logros que ya había al actualizar (S-64).
class PreviousAchievements extends StatelessWidget {
  const PreviousAchievements({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.select(
      (ProgressCubit cubit) => switch (cubit.state.progress) {
        final progress when progress.previousAchievements =>
          progress.reachedAchievements,
        _ => 0,
      },
    );
    if (count == 0) return const SizedBox.shrink();
    final texts = AppLocalizations.of(context);
    final cubit = context.read<ProgressCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(texts.previousAchievements(count)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(
                    onPressed: () {
                      unawaited(cubit.forgetPreviousAchievements());
                      unawaited(context.push(Routes.plant));
                    },
                    child: Text(texts.seePlant),
                  ),
                  TextButton(
                    onPressed: () =>
                        unawaited(cubit.forgetPreviousAchievements()),
                    child: Text(texts.notNow),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
