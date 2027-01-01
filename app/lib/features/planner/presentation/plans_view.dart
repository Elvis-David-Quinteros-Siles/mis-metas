import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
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
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';
import 'package:mismetas/features/planner/presentation/task_widgets.dart';
import 'package:mismetas/features/planner/presentation/tomorrow_page.dart';

/// La pestaña «Planes» de «Mis metas» (S-136).
class PlansView extends StatefulWidget {
  const PlansView({super.key});

  @override
  State<PlansView> createState() => _PlansViewState();
}

class _PlansViewState extends State<PlansView> {
  bool _showsFinished = false;
  bool _showsDone = false;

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
            const SizedBox(height: 16),
            GroupTitle(Icons.check_box_outlined, texts.tasks),
            const SizedBox(height: 10),
            _Tasks(
              planner.tasks,
              today: today,
              showsDone: _showsDone,
              onToggleDone: () => setState(() => _showsDone = !_showsDone),
            ),
            const SizedBox(height: 16),
            GroupTitle(Icons.card_giftcard, texts.specialDates),
            const SizedBox(height: 10),
            ..._dates(context, planner.dates, today),
            const SizedBox(height: 16),
            TomorrowCard(chosen: planner.focusOn(today.addDays(1)).length),
            if (finished.isNotEmpty) ...[
              const SizedBox(height: 12),
              _FoldTitle(
                texts.finishedGoals(finished.length),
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

  /// La que llega antes, primero. Las que ya pasaron, al final (S-141).
  List<Widget> _dates(
    BuildContext context,
    List<SpecialDate> dates,
    LocalDate today,
  ) {
    final texts = AppLocalizations.of(context);
    final sorted =
        [for (final date in dates) (date, date.nextFrom(today) ?? date.date)]
          ..sort((a, b) {
            final (aPast, bPast) = (a.$2 < today, b.$2 < today);
            return aPast != bPast ? (aPast ? 1 : -1) : a.$2.compareTo(b.$2);
          });
    return [
      if (dates.isEmpty) Text(texts.specialDatesEmpty, style: soft(context)),
      for (final (date, next) in sorted)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _DateCard(date, next: next, today: today),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          icon: const Icon(Icons.add),
          label: Text(texts.addDate),
          onPressed: () => unawaited(context.push(Routes.newDate)),
        ),
      ),
    ];
  }
}

/// Las tareas por día. Las hechas se guardan 30 días (S-111).
class _Tasks extends StatelessWidget {
  const _Tasks(
    this.tasks, {
    required this.today,
    required this.showsDone,
    required this.onToggleDone,
  });

  final List<Task> tasks;
  final LocalDate today;
  final bool showsDone;
  final VoidCallback onToggleDone;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final tomorrow = today.addDays(1);
    final pending = [
      for (final task in tasks)
        if (!task.isDone) task,
    ];
    final done = [
      for (final task in tasks)
        if (task.isDone) task,
    ]..sort((a, b) => b.doneOn!.compareTo(a.doneOn!));
    final groups = [
      (
        texts.dayToday,
        pending.where((t) => t.plannedOn != null && t.plannedOn! <= today),
      ),
      (texts.dayTomorrow, pending.where((t) => t.plannedOn == tomorrow)),
      (
        texts.tasksLater,
        pending
            .where((t) => t.plannedOn != null && t.plannedOn! > tomorrow)
            .toList()
          ..sort((a, b) => a.plannedOn!.compareTo(b.plannedOn!)),
      ),
      (texts.daySomeday, pending.where((t) => t.plannedOn == null)),
    ];
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
              child: Text(texts.tasksEmpty, style: soft(context)),
            ),
          for (final (title, group) in groups)
            if (group.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                child: Semantics(
                  header: true,
                  child: Text(title, style: bold(soft(context))),
                ),
              ),
              for (final task in group)
                EntryRow(
                  key: ValueKey(task.id),
                  TaskEntry(task),
                  today: today,
                  detail: task.plannedOn != null && task.plannedOn! > tomorrow
                      ? texts.longDate(task.plannedOn!, today)
                      : null,
                  trailing: task.plannedOn == null
                      ? Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: TextButton(
                            onPressed: () => unawaited(
                              editTask(context, task, today: today),
                            ),
                            child: Text(texts.putDay),
                          ),
                        )
                      : null,
                ),
            ],
          if (done.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: _FoldTitle(
                texts.tasksDone(done.length),
                isOpen: showsDone,
                onTap: onToggleDone,
              ),
            ),
            if (showsDone)
              for (final task in done)
                EntryRow(
                  key: ValueKey(task.id),
                  TaskEntry(task),
                  today: today,
                  detail: texts.doneOnDay(texts.longDate(task.doneOn!, today)),
                ),
          ],
          AddRow(
            texts.addTask,
            onTap: () => unawaited(addTask(context, today: today, day: today)),
          ),
        ],
      ),
    );
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard(this.date, {required this.next, required this.today});

  final SpecialDate date;
  final LocalDate next;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final when = texts.whenIs(next, today);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () => unawaited(context.push(Routes.editDate(date.id))),
        child: Semantics(
          button: true,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                _DayTile(next),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(date.name, style: theme.textTheme.bodyMedium),
                      Text(
                        date.yearly ? texts.everyYear(when) : when,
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

/// «20 feb», sobre dorado.
class _DayTile extends StatelessWidget {
  const _DayTile(this.date);

  final LocalDate date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = AppLocalizations.of(context).localeName;
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 50,
        height: 54,
        decoration: BoxDecoration(
          color: celebrationTint(context),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.midnight.day}',
              style: theme.appBarTheme.titleTextStyle?.copyWith(
                fontSize: 22,
                height: 24 / 22,
              ),
            ),
            Text(
              DateFormat.MMM(locale).format(date.midnight),
              style: bold(theme.textTheme.bodySmall),
            ),
          ],
        ),
      ),
    );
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

class _FoldTitle extends StatelessWidget {
  const _FoldTitle(this.text, {required this.isOpen, required this.onTap});

  final String text;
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
            Expanded(child: GroupTitle(Icons.check, text)),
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
