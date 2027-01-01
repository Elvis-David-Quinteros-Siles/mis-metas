import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';
import 'package:mismetas/features/planner/presentation/task_widgets.dart';

enum _Kind { goal, task, project, date }

/// «+» pregunta primero qué agregar (S-136).
Future<void> showAddSheet(BuildContext context) async {
  final kind = await showModalBottomSheet<_Kind>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => const _AddSheet(),
  );
  if (kind == null || !context.mounted) return;
  switch (kind) {
    case _Kind.goal:
      await context.push(Routes.newGoal);
    case _Kind.project:
      await context.push(Routes.newProject);
    case _Kind.date:
      await context.push(Routes.newDate);
    case _Kind.task:
      final cubit = context.read<PlannerCubit>()..refresh();
      // Recién creado, todavía no leyó lo guardado.
      final ready = switch (cubit.state) {
        final PlannerReady ready => ready,
        _ =>
          await cubit.stream
              .where((s) => s is PlannerReady)
              .cast<PlannerReady>()
              .first,
      };
      if (!context.mounted) return;
      await addTask(context, today: ready.today, day: ready.today);
  }
}

class _AddSheet extends StatelessWidget {
  const _AddSheet();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final tiles = [
      _Tile(
        _Kind.goal,
        Icons.star_outline,
        colors.primary,
        texts.addGoal,
        texts.addGoalHelp,
      ),
      _Tile(
        _Kind.task,
        Icons.check_box_outlined,
        colors.onSurfaceVariant,
        texts.addTaskTile,
        texts.addTaskHelp,
      ),
      _Tile(
        _Kind.project,
        Icons.flag_outlined,
        areaColor(context, 1),
        texts.addBigGoal,
        texts.addBigGoalHelp,
      ),
      _Tile(
        _Kind.date,
        Icons.card_giftcard,
        areaColor(context, 4),
        texts.addDateTile,
        texts.addDateHelp,
      ),
    ];
    final rows = isLargeText(context)
        ? [
            for (final tile in tiles) [tile],
          ]
        : [tiles.sublist(0, 2), tiles.sublist(2)];
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            SceneTitle(texts.whatToAdd, size: 24),
            for (final row in rows)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [for (final tile in row) Expanded(child: tile)],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.kind, this.icon, this.color, this.title, this.help);

  final _Kind kind;
  final IconData icon;
  final Color color;
  final String title;
  final String help;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: theme.extension<GoalColors>()!.tint(
            color,
            theme.colorScheme.surfaceContainerLow,
          ),
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.pop(context, kind),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: onProjectColor(context)),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: bold(theme.textTheme.bodyMedium)
                        ?.copyWith(fontSize: 18, height: 24 / 18),
                  ),
                  Text(
                    help,
                    style: soft(context)
                        ?.copyWith(color: theme.colorScheme.onSurface),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
