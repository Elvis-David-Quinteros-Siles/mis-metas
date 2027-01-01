import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/coach/presentation/improve_sheet.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/domain/photos.dart';
import 'package:mismetas/features/goals/presentation/area_field.dart';
import 'package:mismetas/features/goals/presentation/day_part_picker.dart';
import 'package:mismetas/features/goals/presentation/goal_form_bloc.dart';
import 'package:mismetas/features/goals/presentation/goal_photo.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/goals/presentation/measure_field.dart';

class GoalFormPage extends StatelessWidget {
  const GoalFormPage({required this.isNew, super.key});

  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GoalFormBloc, GoalFormState>(
      listener: (context, state) {
        if (state is GoalFormSaved) context.pop(true);
        if (state is GoalFormGone) context.pop();
      },
      builder: (context, state) => Scaffold(
        body: switch (state) {
          GoalFormEditing() => _Form(state: state, isNew: isNew),
          GoalFormLoading() ||
          GoalFormSaved() ||
          GoalFormGone() => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.state, required this.isNew});

  final GoalFormEditing state;
  final bool isNew;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final GoalDraft _initial = widget.state.draft;
  late final _text = TextEditingController(text: _initial.text);
  late final _cue = TextEditingController(text: _initial.cue);
  late final _why = TextEditingController(text: _initial.why);
  late final _minimal = TextEditingController(text: _initial.minimalVersion);
  final _details = ExpansibleController();

  @override
  void dispose() {
    _text.dispose();
    _cue.dispose();
    _why.dispose();
    _minimal.dispose();
    _details.dispose();
    super.dispose();
  }

  void _change(GoalDraft Function(GoalDraft) change) =>
      context.read<GoalFormBloc>().add(GoalDraftChanged(change));

  Future<void> _improve(GoalDraft own) async {
    FocusScope.of(context).unfocus();
    final better = await showImproveSheet(context, own);
    if (better == null || !mounted) return;
    _text.text = better.text;
    _cue.text = better.cue;
    _minimal.text = better.minimalVersion;
    _change(
      (d) => d.copyWith(
        text: better.text,
        cue: better.cue,
        minimalVersion: better.minimalVersion,
      ),
    );
    // Lo que se completó tiene que verse antes de guardar.
    _details.expand();
  }

  Future<void> _startFromTemplate() async {
    FocusScope.of(context).unfocus();
    final template = await context.push<GoalDraft>(Routes.templates);
    if (template == null || !mounted) return;
    _text.text = template.text;
    _cue.text = template.cue;
    _minimal.text = template.minimalVersion;
    _change(
      (d) => d.copyWith(
        text: template.text,
        cue: template.cue,
        minimalVersion: template.minimalVersion,
        dayPart: template.dayPart,
        areaId: () => template.areaId,
      ),
    );
    // Todo lo que trae se ve antes de guardar.
    _details.expand();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final GoalFormEditing(:draft, :failure, :crowded, :saving) = widget.state;
    final message = failure == null ? null : texts.goalFailure(failure);
    String? errorFor(Set<GoalFailure> own) =>
        own.contains(failure) ? message : null;

    final isNight = draft.dayPart == DayPart.night;
    final header = SolHeader(
      title: widget.isNew ? texts.newGoal : texts.editGoal,
      stage: skyOf(draft.dayPart),
      mood: isNight
          ? SolMood.moon
          : draft.text.trim().isEmpty
          ? SolMood.greeting
          : SolMood.writing,
    );
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: _Body(
                header: header,
                children: [
                  if (widget.isNew) ...[
                    _TemplateEntry(
                      onTap: () => unawaited(_startFromTemplate()),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _Field(
                    controller: _text,
                    label: texts.goalText,
                    maxLength: GoalDraft.shortText,
                    autofocus: widget.isNew && _initial.text.isEmpty,
                    error: errorFor({
                      GoalFailure.textRequired,
                      GoalFailure.textTooLong,
                    }),
                    onChanged: (v) => _change((d) => d.copyWith(text: v)),
                  ),
                  if (draft.text.trim().isNotEmpty)
                    _Help(
                      texts.improveWithAi,
                      onPressed: () => unawaited(_improve(draft)),
                    )
                  else if (widget.isNew)
                    _Help(
                      texts.helpMeChoose,
                      onPressed: () => context.pushReplacement(Routes.ideas),
                    ),
                  const SizedBox(height: 8),
                  AreaField(
                    chosen: draft.areaId,
                    onChanged: (id) =>
                        _change((d) => d.copyWith(areaId: () => id)),
                  ),
                  const SizedBox(height: 16),
                  Text(texts.whichDays, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  _Days(
                    chosen: draft.days,
                    onChanged: (day, {required chosen}) => _change(
                      (d) => d.copyWith(
                        days: chosen
                            ? {...d.days, day}
                            : d.days.difference({day}),
                      ),
                    ),
                  ),
                  if (errorFor({GoalFailure.noDays}) case final error?)
                    _Notice(error, isError: true),
                  if (crowded) _Notice(texts.startWithFewer),
                  const SizedBox(height: 16),
                  Text(texts.whichMoment, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  DayPartPicker(
                    selected: draft.dayPart,
                    onSelected: (part) =>
                        _change((d) => d.copyWith(dayPart: part)),
                  ),
                  const SizedBox(height: 8),
                  ExpansionTile(
                    controller: _details,
                    title: Text(texts.moreDetails),
                    tilePadding: EdgeInsets.zero,
                    shape: const Border(),
                    childrenPadding: const EdgeInsets.only(top: 8),
                    initiallyExpanded: _initial.hasExtras,
                    maintainState: true,
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      MeasureField(
                        measure: draft.measure,
                        error: errorFor({
                          GoalFailure.targetNotAllowed,
                          GoalFailure.minutesNotAllowed,
                        }),
                        unitError: errorFor({GoalFailure.unitTooLong}),
                        onChanged: (measure) =>
                            _change((d) => d.copyWith(measure: () => measure)),
                      ),
                      const SizedBox(height: 8),
                      _Important(
                        value: draft.important,
                        // Quitarla siempre se puede.
                        enabled: draft.important || widget.state.canBeImportant,
                        onChanged: (value) =>
                            _change((d) => d.copyWith(important: value)),
                      ),
                      const SizedBox(height: 16),
                      _Field(
                        controller: _cue,
                        label: texts.goalCue,
                        help: texts.goalCueHelp,
                        maxLength: GoalDraft.shortText,
                        error: errorFor({GoalFailure.cueTooLong}),
                        onChanged: (v) => _change((d) => d.copyWith(cue: v)),
                      ),
                      const SizedBox(height: 16),
                      _Field(
                        controller: _minimal,
                        label: texts.goalMinimal,
                        help: texts.goalMinimalHelp,
                        maxLength: GoalDraft.shortText,
                        error: errorFor({GoalFailure.minimalVersionTooLong}),
                        onChanged: (v) =>
                            _change((d) => d.copyWith(minimalVersion: v)),
                      ),
                      const SizedBox(height: 16),
                      _Field(
                        controller: _why,
                        label: texts.goalWhy,
                        maxLength: GoalDraft.longText,
                        error: errorFor({GoalFailure.whyTooLong}),
                        onChanged: (v) => _change((d) => d.copyWith(why: v)),
                      ),
                      const SizedBox(height: 16),
                      _PhotoField(
                        photoId: draft.photoId,
                        onRemove: () =>
                            _change((d) => d.copyWith(photoId: () => null)),
                      ),
                      if (errorFor({GoalFailure.photoUnusable})
                          case final error?)
                        _Notice(error, isError: true),
                    ],
                  ),
                  if (errorFor({
                        GoalFailure.storage,
                        GoalFailure.notFound,
                        GoalFailure.dateNotAllowed,
                      })
                      case final error?)
                    _Notice(error, isError: true),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: saving
                    ? null
                    : () => context.read<GoalFormBloc>().add(
                        const GoalSubmitted(),
                      ),
                child: Text(texts.save),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// El paisaje llega a los bordes y el resto deja margen.
class _Body extends StatelessWidget {
  const _Body({required this.header, required this.children});

  final Widget header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      header,
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ],
  );
}

/// Partir de una plantilla (RF-26.5).
class _TemplateEntry extends StatelessWidget {
  const _TemplateEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const Icon(Icons.dashboard_customize_outlined),
        iconColor: theme.colorScheme.primary,
        title: Text(texts.startFromTemplate),
        titleTextStyle: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w700,
          fontVariations: const [FontVariation.weight(700)],
        ),
        subtitle: Text(texts.startFromTemplateHelp),
        subtitleTextStyle: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontSize: 14,
          height: 20 / 14,
        ),
        trailing: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface),
        onTap: onTap,
      ),
    );
  }
}

/// Ayuda opcional bajo el texto de la meta.
class _Help extends StatelessWidget {
  const _Help(this.text, {required this.onPressed});

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      icon: const Icon(Icons.auto_awesome),
      label: Text(text),
      onPressed: onPressed,
    ),
  );
}

/// Los 7 días en una fila (S-38). Cada uno mide al menos 48 en una pantalla de
/// 360, usando también parte del margen lateral.
class _Days extends StatelessWidget {
  const _Days({required this.chosen, required this.onChanged});

  final Set<int> chosen;
  final void Function(int day, {required bool chosen}) onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, space) => SizedBox(
        height: 48,
        child: OverflowBox(
          maxWidth: space.maxWidth + 20,
          child: Row(
            children: [
              for (final day in everyDay)
                Expanded(
                  child: Center(
                    child: FilterChip(
                      showCheckmark: false,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(8),
                      labelPadding: EdgeInsets.zero,
                      label: SizedBox.square(
                        dimension: 24,
                        child: FittedBox(
                          child: Text(
                            texts.weekdayInitial(day),
                            semanticsLabel: texts.weekdayName(day),
                          ),
                        ),
                      ),
                      selected: chosen.contains(day),
                      onSelected: (selected) =>
                          onChanged(day, chosen: selected),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.maxLength,
    required this.onChanged,
    this.help,
    this.error,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final String? help;
  final String? error;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    maxLength: maxLength,
    maxLines: null,
    keyboardType: TextInputType.text,
    textCapitalization: TextCapitalization.sentences,
    onChanged: onChanged,
    decoration: InputDecoration(
      labelText: label,
      helperText: help,
      helperMaxLines: 3,
      errorText: error,
      errorMaxLines: 3,
    ),
  );
}

class _Important extends StatelessWidget {
  const _Important({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: Icon(value ? Icons.star_rounded : Icons.star_outline_rounded),
      title: Text(texts.important),
      subtitle: Text(enabled ? texts.importantHelp : texts.importantFull),
      value: value,
      onChanged: enabled ? onChanged : null,
    );
  }
}

class _PhotoField extends StatelessWidget {
  const _PhotoField({required this.photoId, required this.onRemove});

  final String? photoId;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    void pick(PhotoSource source) =>
        context.read<GoalFormBloc>().add(GoalPhotoRequested(source));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(texts.photo, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        if (photoId case final id?) GoalPhoto(id, label: texts.photo),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(texts.choosePhoto),
              onPressed: () => pick(PhotoSource.gallery),
            ),
            TextButton.icon(
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(texts.takePhoto),
              onPressed: () => pick(PhotoSource.camera),
            ),
            if (photoId != null)
              TextButton.icon(
                icon: const Icon(Icons.close),
                label: Text(texts.removePhoto),
                onPressed: onRemove,
              ),
          ],
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: isError
                ? theme.colorScheme.error
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
