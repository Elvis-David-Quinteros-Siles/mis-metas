import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/presentation/entry_sheet.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Una meta grande y su camino de pasos (RF-30.2).
class ProjectPage extends StatelessWidget {
  const ProjectPage(this.id, {super.key});

  final String id;

  TrackedProject? _find(PlannerState state) =>
      state is PlannerReady ? state.project(id) : null;

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<PlannerCubit, PlannerState>(
        listenWhen: (before, now) =>
            _find(before) != null && _find(now) == null,
        // Con otra pantalla encima no se cierra: se cerraría esa.
        listener: (context, _) {
          if (ModalRoute.of(context)?.isCurrent ?? false) context.pop();
        },
        builder: (context, state) => switch (state) {
          PlannerLoading() => const Scaffold(),
          PlannerError() => Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(AppLocalizations.of(context).loadFailed)),
          ),
          PlannerReady(:final today) => switch (state.project(id)) {
            null => Scaffold(appBar: AppBar()),
            final tracked => Scaffold(
              body: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _Header(tracked, today),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 18, 0),
                    child: _Body(tracked, today),
                  ),
                ],
              ),
            ),
          },
        },
      );
}

class _Header extends StatelessWidget {
  const _Header(this.tracked, this.today);

  final TrackedProject tracked;
  final LocalDate today;

  Future<void> _edit(BuildContext context) async {
    final cubit = context.read<PlannerCubit>();
    final project = tracked.project;
    final removes = await context.push<bool>(Routes.editProject(project.id));
    if (removes != true || !context.mounted) return;
    await savedOrTold(context, cubit.removeProject(project));
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = theme.extension<SkyColors>()!.stages.first.text;
    final project = tracked.project;
    final detail = switch ((project.finishedOn, project.dueOn)) {
      (final finished?, _) => texts.finishedOn(texts.longDate(finished, today)),
      (null, final due?) when !project.needsNewDate(today) => texts.dueFor(
        texts.longDate(due, today),
      ),
      _ => null,
    };
    return SolScene(
      stage: 0,
      mood: project.isFinished ? SolMood.party : SolMood.happy,
      place: SolPlace.corner,
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 212),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    BackButton(color: color),
                    IconButton(
                      tooltip: texts.edit,
                      icon: const Icon(Icons.edit_outlined),
                      color: color,
                      onPressed: () => unawaited(_edit(context)),
                    ),
                  ],
                ),
              ),
              Padding(
                // A la derecha va Sol; abajo, las montañas.
                padding: const EdgeInsets.fromLTRB(20, 0, 144, 76),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SceneTitle(project.name, color: color),
                    const SizedBox(height: 4),
                    Text(
                      texts.stepsDoneLong(tracked.done, tracked.steps.length),
                      style: bold(theme.textTheme.bodyMedium)
                          ?.copyWith(color: color),
                    ),
                    const SizedBox(height: 6),
                    ProgressLine(
                      value: tracked.steps.isEmpty
                          ? 0
                          : tracked.done / tracked.steps.length,
                      color: const Color(0xFFFFC83D),
                      track: color.withValues(alpha: 0.3),
                      height: 10,
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        detail,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body(this.tracked, this.today);

  final TrackedProject tracked;
  final LocalDate today;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  bool _showsDone = false;

  TrackedProject get _tracked => widget.tracked;
  Project get _project => widget.tracked.project;

  PlannerCubit get _cubit => context.read<PlannerCubit>();

  Future<void> _mark(ProjectStep step, {required bool done}) =>
      savedOrTold(context, _cubit.markStep(step, done: done));

  Future<void> _changeDueOn() async {
    final picked = await pickDay(
      context,
      title: AppLocalizations.of(context).chooseDueDate,
      today: widget.today,
    );
    if (picked == null || !mounted) return;
    await savedOrTold(context, _cubit.changeDueOn(_project, picked));
  }

  Future<void> _finish() async {
    final finished = await savedOrTold(context, _cubit.finish(_tracked));
    if (finished && mounted) {
      context.pushReplacement(Routes.projectDone(_project.id));
    }
  }

  Future<void> _add() {
    final texts = AppLocalizations.of(context);
    final cubit = _cubit;
    return showEntrySheet(
      context,
      title: texts.newStep,
      today: widget.today,
      noDayHelp: texts.stepNoDayHelp,
      onSave: (text, day) => cubit.addStep(_project.id, text, day),
    );
  }

  Future<void> _edit(ProjectStep step) {
    final texts = AppLocalizations.of(context);
    final cubit = _cubit;
    final canRemove = _tracked.steps.length > 1;
    return showEntrySheet(
      context,
      title: texts.editStep,
      today: widget.today,
      noDayHelp: texts.stepNoDayHelp,
      text: step.text,
      day: step.plannedOn,
      onSave: (text, day) => cubit.editStep(step, text, day),
      removeLabel: canRemove ? texts.removeStep : null,
      onRemove: () async {
        final sure = await showConfirmSheet(
          context,
          title: texts.removeItemQuestion(step.text),
          help: texts.removeStepHelp,
          confirm: texts.removeStep,
        );
        return sure &&
            mounted &&
            await savedOrTold(context, cubit.removeStep(step));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final area = context
        .watch<AreasCubit>()
        .state
        .areas
        .where((a) => a.id == _project.areaId)
        .firstOrNull;
    final color = projectColor(context, area);
    final onColor = onProjectColor(context);
    final done = [
      for (final step in _tracked.steps)
        if (step.isDone) step,
    ];
    final next = _tracked.next;
    final rest = [
      for (final (index, step) in _tracked.steps.indexed)
        if (!step.isDone && step != next) (index + 1, step),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_project.why case final why?)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 0, 14),
            child: Text(
              why,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        if (_project.needsNewDate(widget.today))
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 0, 16),
            child: _NewDate(
              texts.longDate(_project.dueOn!, widget.today),
              onChange: () => unawaited(_changeDueOn()),
              onRemove: () => unawaited(
                savedOrTold(context, _cubit.changeDueOn(_project, null)),
              ),
            ),
          ),
        if (done.isNotEmpty)
          PathRow(
            isFirst: true,
            node: PathNode(
              color: color,
              child: Icon(Icons.check, size: 22, color: onColor),
            ),
            child: _Done(
              done,
              isOpen: _showsDone,
              onToggle: () => setState(() => _showsDone = !_showsDone),
              onUnmark: (step) => unawaited(_mark(step, done: false)),
            ),
          ),
        if (next != null)
          PathRow(
            isFirst: done.isEmpty,
            node: PathNode(color: colors.surface, border: color),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _Next(
                next,
                day: _day(texts, next),
                color: color,
                onEdit: () => unawaited(_edit(next)),
                onDone: () => unawaited(_mark(next, done: true)),
              ),
            ),
          ),
        for (final (number, step) in rest)
          PathRow(
            node: PathNode(
              color: colors.outlineVariant,
              child: Text('$number', style: bold(theme.textTheme.bodyMedium)),
            ),
            child: _Later(
              step,
              day: _day(texts, step),
              onTap: () => unawaited(_edit(step)),
            ),
          ),
        if (_tracked.isReady)
          PathRow(
            node: PathNode(
              color: colors.primary,
              child: Icon(
                Icons.flag_outlined,
                size: 22,
                color: colors.onPrimary,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _Ready(onFinish: () => unawaited(_finish())),
            ),
          ),
        if (_tracked.steps.length < Project.maxSteps)
          PathRow(
            isLast: true,
            isFirst: _tracked.steps.isEmpty,
            node: PathNode(
              color: colors.primaryContainer,
              child: Icon(Icons.add, size: 22, color: colors.primary),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-12, 0),
                child: TextButton(
                  onPressed: () => unawaited(_add()),
                  child: Text(texts.addStep),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String? _day(AppLocalizations texts, ProjectStep step) =>
      switch (step.plannedOn) {
        null => null,
        final day when day <= widget.today => texts.forToday,
        final day => texts.longDate(day, widget.today),
      };
}

/// Pasó la fecha final. Nunca se dice que se venció (RF-30.4).
class _NewDate extends StatelessWidget {
  const _NewDate(this.date, {required this.onChange, required this.onRemove});

  final String date;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(texts.duePassed(date), style: theme.textTheme.bodyMedium),
            Transform.translate(
              offset: const Offset(-12, 0),
              child: Wrap(
                spacing: 4,
                children: [
                  TextButton(
                    onPressed: onChange,
                    child: Text(texts.chooseAnother),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                    ),
                    onPressed: onRemove,
                    child: Text(texts.withoutDate),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done(
    this.steps, {
    required this.isOpen,
    required this.onToggle,
    required this.onUnmark,
  });

  final List<ProjectStep> steps;
  final bool isOpen;
  final VoidCallback onToggle;
  final ValueChanged<ProjectStep> onUnmark;

  /// El marcado más tarde; en el mismo día, el de más abajo.
  ProjectStep get _last =>
      steps.reduce((a, b) => b.doneOn!.compareTo(a.doneOn!) >= 0 ? b : a);

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  texts.doneSteps(steps.length),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(
                onPressed: onToggle,
                child: Text(isOpen ? texts.hideDone : texts.showDone),
              ),
            ],
          ),
          if (isOpen) ...[
            for (final step in steps)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  step.text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(-12, 0),
                child: TextButton(
                  onPressed: () => onUnmark(_last),
                  child: Text(texts.unmarkLast),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Next extends StatelessWidget {
  const _Next(
    this.step, {
    required this.day,
    required this.color,
    required this.onEdit,
    required this.onDone,
  });

  final ProjectStep step;
  final String? day;
  final Color color;
  final VoidCallback onEdit;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onEdit,
            child: Semantics(
              button: true,
              hint: texts.editStep,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      children: [
                        Text(
                          texts.nowNext,
                          style: bold(soft(context))?.copyWith(color: color),
                        ),
                        if (day case final day?)
                          Text(day, style: soft(context)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    SceneTitle(step.text, size: 20),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: onProjectColor(context),
              ),
              icon: const Icon(Icons.check),
              label: Text(texts.stepIsDone),
              onPressed: onDone,
            ),
          ),
        ],
      ),
    );
  }
}

class _Later extends StatelessWidget {
  const _Later(this.step, {required this.day, required this.onTap});

  final ProjectStep step;
  final String? day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    hint: AppLocalizations.of(context).editStep,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(step.text, style: Theme.of(context).textTheme.bodyMedium),
              if (day case final day?) Text(day, style: soft(context)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Todo hecho: la persona dice si está terminada (RF-30.5).
class _Ready extends StatelessWidget {
  const _Ready({required this.onFinish});

  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            SceneTitle(
              texts.allStepsDone,
              size: 20,
              color: colors.onPrimaryContainer,
            ),
            FilledButton(onPressed: onFinish, child: Text(texts.yesFinished)),
            Text(texts.orAddStep, style: soft(context)),
          ],
        ),
      ),
    );
  }
}
