import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/area_field.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/planner/presentation/entry_sheet.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Crear una meta grande, o cambiar la de [id] (RF-30.1, RF-30.2). Si la
/// persona la elimina se cierra con `true`, y la quita quien la abrió.
class ProjectFormPage extends StatelessWidget {
  const ProjectFormPage({this.id, super.key});

  final String? id;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        id == null
            ? AppLocalizations.of(context).newBigGoal
            : AppLocalizations.of(context).editBigGoal,
      ),
    ),
    body: BlocBuilder<PlannerCubit, PlannerState>(
      // Lo que llegue de otro teléfono no cambia lo que se está escribiendo.
      buildWhen: (before, _) => before is! PlannerReady,
      builder: (context, state) => switch (state) {
        PlannerLoading() => const SizedBox.shrink(),
        PlannerError() => Center(
          child: Text(AppLocalizations.of(context).loadFailed),
        ),
        PlannerReady(:final today) => _Form(
          project: id == null ? null : state.project(id!),
          today: today,
        ),
      },
    ),
  );
}

/// Un paso mientras se escribe.
class _StepField {
  _StepField([ProjectStep? step])
    : id = step?.id,
      text = TextEditingController(text: step?.text);

  final String? id;
  final TextEditingController text;
  final focus = FocusNode();

  void dispose() {
    text.dispose();
    focus.dispose();
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.project, required this.today});

  final TrackedProject? project;
  final LocalDate today;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final Project? _own = widget.project?.project;
  late final _name = TextEditingController(text: _own?.name);
  late final _why = TextEditingController(text: _own?.why);
  late final List<_StepField> _steps = [
    for (final step in widget.project?.steps ?? const <ProjectStep>[])
      _StepField(step),
    if (widget.project == null) _StepField(),
  ];
  final _removed = <String>{};
  late String? _areaId = _own?.areaId;
  late LocalDate? _dueOn = _own?.dueOn;
  late bool _showsWhy = _own?.why != null;
  bool _showsAreas = false;
  PlannerFailure? _failure;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _why.dispose();
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  void _addStep() {
    final step = _StepField();
    setState(() => _steps.add(step));
    // El campo todavía no está en pantalla.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => step.focus.requestFocus(),
    );
  }

  void _removeStep(_StepField step) {
    setState(() {
      _steps.remove(step);
      if (step.id case final id?) _removed.add(id);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => step.dispose());
  }

  /// «Siguiente» en el teclado: el paso de abajo, o uno nuevo.
  void _next(int index) {
    if (index + 1 < _steps.length) {
      _steps[index + 1].focus.requestFocus();
    } else if (_steps[index].text.text.trim().isNotEmpty &&
        _steps.length < Project.maxSteps) {
      _addStep();
    }
  }

  Future<void> _pickDueOn() async {
    FocusScope.of(context).unfocus();
    final picked = await pickDay(
      context,
      title: AppLocalizations.of(context).chooseDueDate,
      today: widget.today,
      chosen: _dueOn,
    );
    if (picked != null && mounted) setState(() => _dueOn = picked);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final cubit = context.read<PlannerCubit>();
    final draft = ProjectDraft(
      name: _name.text,
      why: _why.text,
      areaId: _areaId,
      dueOn: _dueOn,
    );
    final steps = [for (final s in _steps) StepDraft(s.text.text, id: s.id)];
    final own = _own;
    final Result<Project?, PlannerFailure> result = own == null
        ? await cubit.create(draft, steps)
        : switch (await cubit.revise(own.id, draft, steps, _removed)) {
            Ok() => const Ok(null),
            Err(:final failure) => Err(failure),
          };
    if (!mounted) return;
    switch (result) {
      case Ok(value: final created?):
        context.pushReplacement(Routes.project(created.id));
      case Ok():
        context.pop();
      case Err(:final failure):
        setState(() {
          _failure = failure;
          _isSaving = false;
        });
    }
  }

  Future<void> _delete(Project project) async {
    final texts = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: texts.removeBigGoalQuestion(project.name),
      help: texts.removeBigGoalHelp,
      confirm: texts.removeBigGoal,
    );
    if (sure && mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final areas = context.watch<AreasCubit>().state.areas;
    final area = areas.where((a) => a.id == _areaId).firstOrNull;
    final color = projectColor(context, area);
    final isFull = _steps.length >= Project.maxSteps;
    final error = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.error,
      fontSize: 14,
      height: 20 / 14,
    );
    final stepsError = switch (_failure) {
      PlannerFailure.stepRequired => texts.stepRequired,
      PlannerFailure.tooManySteps => texts.stepsFull,
      _ => null,
    };
    // Sin saber qué texto es, se muestra junto a los botones.
    final otherError = switch (_failure) {
      PlannerFailure.textTooLong => texts.goalTooLong,
      PlannerFailure.storage ||
      PlannerFailure.stepsLeft ||
      PlannerFailure.tooManyChosen => texts.notSaved,
      _ => null,
    };
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _name,
                          autofocus: _own == null,
                          maxLength: Project.maxName,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) =>
                              _steps.firstOrNull?.focus.requestFocus(),
                          decoration: InputDecoration(
                            labelText: texts.bigGoalName,
                            errorText: _failure == PlannerFailure.textRequired
                                ? texts.bigGoalNameRequired
                                : null,
                          ),
                        ),
                        Text(
                          texts.bigGoalSteps,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 18, 0),
                  sliver: SliverReorderableList(
                    itemCount: _steps.length,
                    onReorderItem: (from, to) => setState(
                      () => _steps.insert(to, _steps.removeAt(from)),
                    ),
                    proxyDecorator: (child, _, _) =>
                        Material(type: MaterialType.transparency, child: child),
                    itemBuilder: (context, index) => _StepRow(
                      key: ObjectKey(_steps[index]),
                      _steps[index],
                      index: index,
                      color: color,
                      isLast: isFull && index == _steps.length - 1,
                      onNext: () => _next(index),
                      onRemove: _steps.length > 1
                          ? () => _removeStep(_steps[index])
                          : null,
                    ),
                  ),
                ),
                if (!isFull)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 18, 0),
                    sliver: SliverToBoxAdapter(
                      child: PathRow(
                        isLast: true,
                        isFirst: _steps.isEmpty,
                        node: PathNode(
                          size: 32,
                          color: theme.colorScheme.onSurfaceVariant,
                          child: Icon(
                            Icons.add,
                            size: 20,
                            color: theme.colorScheme.surface,
                          ),
                        ),
                        child: _AddStep(onTap: _addStep),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 6),
                        if (stepsError != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(stepsError, style: error),
                          )
                        else
                          Text(
                            isFull
                                ? texts.stepsFull
                                : _steps.length > 1
                                ? texts.bigGoalStepsOrder
                                : texts.bigGoalStepsHelp,
                            style: soft(context),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          texts.optionalThings,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            PillChoice(
                              area == null
                                  ? texts.areaOption
                                  : texts.areaName(area),
                              leading: area == null
                                  ? Icons.label_outline
                                  : areaIcon(area.style),
                              isSelected: area != null,
                              trailing: _showsAreas
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              onTap: () =>
                                  setState(() => _showsAreas = !_showsAreas),
                            ),
                            PillChoice(
                              _dueOn == null
                                  ? texts.dueOption
                                  : texts.longDate(_dueOn!, widget.today),
                              leading: Icons.event_outlined,
                              isSelected: _dueOn != null,
                              onTap: () => unawaited(_pickDueOn()),
                            ),
                            PillChoice(
                              texts.whyOption,
                              leading: Icons.favorite_outline,
                              isSelected: _showsWhy,
                              // Lo escrito no se esconde.
                              onTap: () => setState(
                                () => _showsWhy =
                                    !_showsWhy || _why.text.trim().isNotEmpty,
                              ),
                            ),
                          ],
                        ),
                        if (_dueOn != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () => setState(() => _dueOn = null),
                              child: Text(texts.removeDueDate),
                            ),
                          ),
                        if (_showsAreas) ...[
                          const SizedBox(height: 12),
                          AreaField(
                            chosen: _areaId,
                            onChanged: (id) => setState(() => _areaId = id),
                          ),
                        ],
                        if (_showsWhy) ...[
                          const SizedBox(height: 16),
                          TextField(
                            controller: _why,
                            maxLength: Project.maxWhy,
                            minLines: 1,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              labelText: texts.goalWhy,
                              errorText: _failure == PlannerFailure.whyTooLong
                                  ? texts.goalTooLong
                                  : null,
                            ),
                          ),
                        ],
                        if (_own case final project?) ...[
                          const SizedBox(height: 24),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.delete_outline),
                            label: Text(texts.removeBigGoal),
                            onPressed: () => unawaited(_delete(project)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (otherError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(otherError, style: error),
                    ),
                  ),
                FilledButton(
                  onPressed: _isSaving ? null : () => unawaited(_save()),
                  child: Text(texts.save),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow(
    this.step, {
    required this.index,
    required this.color,
    required this.isLast,
    required this.onNext,
    required this.onRemove,
    super.key,
  });

  final _StepField step;
  final int index;
  final Color color;
  final bool isLast;
  final VoidCallback onNext;

  /// Nulo si es el único: siempre queda uno (S-133).
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
    );
    return PathRow(
      isFirst: index == 0,
      isLast: isLast,
      node: ReorderableDragStartListener(
        index: index,
        child: Semantics(
          label: texts.stepLabel(index + 1),
          excludeSemantics: true,
          child: ColoredBox(
            color: Colors.transparent,
            child: SizedBox.square(
              dimension: PathRow.nodeSize,
              child: Center(
                child: PathNode(
                  size: 32,
                  color: color,
                  child: Text(
                    '${index + 1}',
                    style: bold(theme.textTheme.bodyMedium)
                        ?.copyWith(color: onProjectColor(context)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: step.text,
          focusNode: step.focus,
          maxLength: ProjectStep.maxText,
          maxLines: null,
          keyboardType: TextInputType.text,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          // Así el teclado no se cierra entre un paso y otro.
          onEditingComplete: onNext,
          decoration: InputDecoration(
            hintText: texts.stepLabel(index + 1),
            counterText: '',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            border: border,
            enabledBorder: border,
            suffixIcon: onRemove == null
                ? null
                : ListenableBuilder(
                    listenable: step.text,
                    builder: (context, _) => IconButton(
                      tooltip: texts.removeItem(
                        step.text.text.trim().isEmpty
                            ? texts.stepLabel(index + 1)
                            : step.text.text.trim(),
                      ),
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: onRemove,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _AddStep extends StatelessWidget {
  const _AddStep({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        minimumSize: const Size.fromHeight(48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        foregroundColor: theme.colorScheme.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: Text(AppLocalizations.of(context).anotherStep),
    );
  }
}
