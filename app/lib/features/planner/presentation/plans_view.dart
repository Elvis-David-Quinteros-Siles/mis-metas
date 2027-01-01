import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// La pestaña «Planes» de «Mis metas» (S-136).
class PlansView extends StatefulWidget {
  const PlansView({super.key});

  @override
  State<PlansView> createState() => _PlansViewState();
}

class _PlansViewState extends State<PlansView> {
  bool _showsFinished = false;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final areas = context.watch<AreasCubit>().state.areas;
    Area? areaOf(Project project) =>
        areas.where((a) => a.id == project.areaId).firstOrNull;
    return switch (context.watch<PlannerCubit>().state) {
      PlannerLoading() => const SizedBox.shrink(),
      PlannerError() => Padding(
        padding: const EdgeInsets.all(24),
        child: Text(texts.loadFailed, textAlign: TextAlign.center),
      ),
      PlannerReady(:final planner, :final today) => () {
        final active = [
          for (final p in planner.projects)
            if (!p.project.isFinished) p,
        ];
        final finished =
            [
              for (final p in planner.projects)
                if (p.project.isFinished) p,
            ]..sort(
              (a, b) => b.project.finishedOn!.compareTo(a.project.finishedOn!),
            );
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            GroupTitle(Icons.flag_outlined, texts.bigGoals),
            const SizedBox(height: 10),
            if (active.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(texts.bigGoalsEmpty, style: soft(context)),
              ),
            for (final tracked in active)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProjectCard(tracked, area: areaOf(tracked.project)),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.add),
                label: Text(texts.newBigGoal),
                onPressed: () => unawaited(context.push(Routes.newProject)),
              ),
            ),
            if (finished.isNotEmpty) ...[
              const SizedBox(height: 12),
              _FinishedToggle(
                finished.length,
                isOpen: _showsFinished,
                onTap: () => setState(() => _showsFinished = !_showsFinished),
              ),
              if (_showsFinished)
                for (final tracked in finished)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _FinishedCard(
                      tracked.project,
                      area: areaOf(tracked.project),
                      today: today,
                    ),
                  ),
            ],
          ],
        );
      }(),
    };
  }
}

/// El ícono de su área, o una bandera.
class _ProjectBadge extends StatelessWidget {
  const _ProjectBadge(this.area);

  final Area? area;

  @override
  Widget build(BuildContext context) => area == null
      ? Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: projectColor(context, null),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(Icons.flag_outlined, color: onProjectColor(context)),
        )
      : Semantics(
          label: AppLocalizations.of(context).areaName(area!),
          child: AreaBadge(area!.style),
        );
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard(this.tracked, {required this.area});

  final TrackedProject tracked;
  final Area? area;

  Future<void> _mark(BuildContext context, ProjectStep step) async {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<PlannerCubit>();
    final messenger = ScaffoldMessenger.of(context);
    if (!await savedOrTold(context, cubit.markStep(step, done: true))) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(texts.itemDone(step.text)),
          persist: false,
          action: SnackBarAction(
            label: texts.undo,
            onPressed: () {
              if (!cubit.isClosed) {
                unawaited(cubit.markStep(step, done: false));
              }
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = projectColor(context, area);
    final project = tracked.project;
    final next = tracked.next;
    void open() => unawaited(context.push(Routes.project(project.id)));
    final name = Text(
      project.name,
      style: bold(theme.textTheme.bodyMedium)
          ?.copyWith(fontSize: 18, height: 24 / 18),
    );
    final count = Text(
      texts.stepsDone(tracked.done, tracked.steps.length),
      style: theme.textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
    );
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: open,
            child: Semantics(
              button: true,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    _ProjectBadge(area),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 6,
                        children: [
                          if (isLargeText(context)) ...[
                            name,
                            count,
                          ] else
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 8,
                              children: [
                                Expanded(child: name),
                                count,
                              ],
                            ),
                          ProgressLine(
                            value: tracked.steps.isEmpty
                                ? 0
                                : tracked.done / tracked.steps.length,
                            color: color,
                            track: colors.outlineVariant,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Material(
            color: theme.extension<GoalColors>()!.tint(
              color,
              colors.surfaceContainerLow,
            ),
            child: next == null
                ? InkWell(
                    onTap: open,
                    child: Semantics(
                      button: true,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 14, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                tracked.steps.isEmpty
                                    ? texts.addStep
                                    : texts.allStepsDone,
                                style: bold(theme.textTheme.bodyMedium),
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(10, 4, 14, 4),
                    child: Row(
                      children: [
                        SquareCheck(
                          text: next.text,
                          isDone: false,
                          color: color,
                          onTap: () => unawaited(_mark(context, next)),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                texts.followingStep,
                                style: bold(theme.textTheme.bodySmall),
                              ),
                              Text(
                                next.text,
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FinishedToggle extends StatelessWidget {
  const _FinishedToggle(
    this.count, {
    required this.isOpen,
    required this.onTap,
  });

  final int count;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: isOpen,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: GroupTitle(
                Icons.check,
                AppLocalizations.of(context).finishedGoals(count),
              ),
            ),
            Icon(
              isOpen ? Icons.expand_less : Icons.expand_more,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    ),
  );
}

class _FinishedCard extends StatelessWidget {
  const _FinishedCard(this.project, {required this.area, required this.today});

  final Project project;
  final Area? area;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Card(
      child: InkWell(
        onTap: () => unawaited(context.push(Routes.project(project.id))),
        child: Semantics(
          button: true,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _ProjectBadge(area),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        project.name,
                        style: bold(Theme.of(context).textTheme.bodyMedium),
                      ),
                      Text(
                        texts.finishedOn(
                          texts.longDate(project.finishedOn!, today),
                        ),
                        style: soft(context),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
