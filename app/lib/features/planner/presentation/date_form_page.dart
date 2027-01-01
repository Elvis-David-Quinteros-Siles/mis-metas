import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/planner/presentation/entry_sheet.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';
import 'package:mismetas/features/reminders/presentation/reminders_cubit.dart';

/// Crear una fecha especial, o cambiar la de [id] (RF-31.4).
class DateFormPage extends StatelessWidget {
  const DateFormPage({this.id, super.key});

  final String? id;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        id == null
            ? AppLocalizations.of(context).newDate
            : AppLocalizations.of(context).editDate,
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
        PlannerReady(:final planner, :final today) => _Form(
          own: planner.dates.where((d) => d.id == id).firstOrNull,
          today: today,
        ),
      },
    ),
  );
}

class _Form extends StatefulWidget {
  const _Form({required this.own, required this.today});

  final SpecialDate? own;
  final LocalDate today;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _name = TextEditingController(text: widget.own?.name);
  late LocalDate? _date = widget.own?.date;
  late bool _yearly = widget.own?.yearly ?? false;
  late int? _remindBefore = widget.own == null ? 1 : widget.own!.remindBefore;
  PlannerFailure? _failure;
  bool _needsDate = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    FocusScope.of(context).unfocus();
    final picked = await pickDay(
      context,
      title: AppLocalizations.of(context).chooseTheDay,
      today: widget.today,
      chosen: _next,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _needsDate = false;
    });
  }

  DateDraft _draft(LocalDate date) => DateDraft(
    name: _name.text,
    date: date,
    yearly: _yearly,
    remindBefore: _remindBefore,
  );

  /// La próxima vez, o el día elegido si ya pasó.
  LocalDate? get _next {
    final date = _date;
    if (date == null) return null;
    return SpecialDate(
          id: '',
          name: '',
          date: date,
          yearly: _yearly,
        ).nextFrom(widget.today) ??
        date;
  }

  Future<void> _save() async {
    final date = _date;
    if (date == null) return setState(() => _needsDate = true);
    setState(() => _isSaving = true);
    final result = await context.read<PlannerCubit>().saveDate(
      widget.own,
      _draft(date),
    );
    if (!mounted) return;
    switch (result) {
      case Ok():
        context.pop();
      case Err(:final failure):
        setState(() {
          _failure = failure;
          _isSaving = false;
        });
    }
  }

  Future<void> _remove(SpecialDate own) async {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<PlannerCubit>();
    final sure = await showConfirmSheet(
      context,
      title: texts.removeBigGoalQuestion(own.name),
      help: texts.cannotUndo,
      confirm: texts.removeDate,
    );
    if (!sure || !mounted) return;
    if (await savedOrTold(context, cubit.removeDate(own)) && mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = _date;
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListenableBuilder(
                    listenable: _name,
                    builder: (context, _) => _Preview(
                      name: _name.text.trim(),
                      date: _next,
                      today: widget.today,
                      error: _needsDate ? texts.dayRequired : null,
                      onPick: () => unawaited(_pick()),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _name,
                    maxLength: SpecialDate.maxName,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: texts.dateName,
                      errorMaxLines: 3,
                      errorText: switch (_failure) {
                        null => null,
                        PlannerFailure.textRequired => texts.areaNameRequired,
                        PlannerFailure.textTooLong => texts.goalTooLong,
                        PlannerFailure.whyTooLong ||
                        PlannerFailure.stepRequired ||
                        PlannerFailure.tooManySteps ||
                        PlannerFailure.stepsLeft ||
                        PlannerFailure.tooManyChosen ||
                        PlannerFailure.storage => texts.notSaved,
                      },
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      texts.repeatsYearly,
                      style: theme.textTheme.bodyMedium,
                    ),
                    value: _yearly,
                    onChanged: (value) => setState(() => _yearly = value),
                  ),
                  const SizedBox(height: 8),
                  Text(texts.remindQuestion, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  _ReminderChoice(
                    chosen: _remindBefore,
                    onChanged: (before) =>
                        setState(() => _remindBefore = before),
                  ),
                  if (_remindBefore != null) ...[
                    const SizedBox(height: 14),
                    _ReminderNotice(
                      date == null ? null : _draft(date),
                      today: widget.today,
                    ),
                  ],
                  if (widget.own case final own?) ...[
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.delete_outline),
                      label: Text(texts.removeDate),
                      onPressed: () => unawaited(_remove(own)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving ? null : () => unawaited(_save()),
                child: Text(texts.save),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// La hoja de calendario, con el día elegido.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.name,
    required this.date,
    required this.today,
    required this.error,
    required this.onPick,
  });

  final String name;
  final LocalDate? date;
  final LocalDate today;
  final String? error;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final date = this.date;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: celebrationTint(context),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CalendarSheet(date),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (name.isNotEmpty) SceneTitle(name, size: 20),
                  if (date != null)
                    Text(
                      '${texts.weekdayName(date.weekday)} · '
                      '${texts.whenIs(date, today).toLowerCase()}',
                      style: soft(context)?.copyWith(color: colors.onSurface),
                    ),
                  Transform.translate(
                    offset: const Offset(-12, 0),
                    child: TextButton(
                      onPressed: onPick,
                      child: Text(
                        date == null ? texts.chooseTheDay : texts.changeTheDay,
                      ),
                    ),
                  ),
                  if (error case final error?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        style: soft(context)?.copyWith(color: colors.error),
                      ),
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

class _CalendarSheet extends StatelessWidget {
  const _CalendarSheet(this.date);

  final LocalDate? date;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final day = date?.midnight;
    return ExcludeSemantics(
      excluding: day == null,
      child: MediaQuery.withNoTextScaling(
        child: Container(
          width: 80,
          height: 88,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: areaColor(context, 4),
                child: SizedBox(
                  height: 26,
                  child: day == null
                      ? null
                      : Center(
                          child: Text(
                            DateFormat.MMMM(texts.localeName).format(day),
                            style: bold(theme.textTheme.bodySmall)
                                ?.copyWith(color: onProjectColor(context)),
                          ),
                        ),
                ),
              ),
              Expanded(
                child: Center(
                  child: day == null
                      ? Icon(
                          Icons.event_outlined,
                          size: 32,
                          color: theme.colorScheme.onSurfaceVariant,
                        )
                      : Text(
                          '${day.day}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            height: 1.1,
                          ),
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

class _ReminderChoice extends StatelessWidget {
  const _ReminderChoice({required this.chosen, required this.onChanged});

  final int? chosen;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final buttons = [
      for (final before in [null, ...SpecialDate.reminders])
        _button(context, before, switch (before) {
          null => texts.remindNo,
          0 => texts.remindSameDay,
          final days => texts.remindBefore(days),
        }),
    ];
    final rows = isLargeText(context)
        ? [
            for (final button in buttons) [button],
          ]
        : [buttons.sublist(0, 2), buttons.sublist(2)];
    return Column(
      spacing: 8,
      children: [
        for (final row in rows)
          Row(
            spacing: 8,
            children: [for (final button in row) Expanded(child: button)],
          ),
      ],
    );
  }

  Widget _button(BuildContext context, int? before, String text) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isOn = before == chosen;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isOn,
        child: Material(
          color: isOn ? colors.primary : colors.surfaceContainerLow,
          shape: StadiumBorder(
            side: BorderSide(color: isOn ? colors.primary : colors.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onChanged(before),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                heightFactor: 1,
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isOn ? colors.onPrimary : colors.onSurface,
                    fontWeight: FontWeight.w600,
                    fontVariations: const [FontVariation.weight(600)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuándo llegará el recuerdo, o por qué no llegaría (S-117).
class _ReminderNotice extends StatelessWidget {
  const _ReminderNotice(this.draft, {required this.today});

  /// Nulo mientras no hay día.
  final DateDraft? draft;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final reminders = context.watch<RemindersCubit>();
    final settings = reminders.state.settings;
    if (!settings.morningEnabled || !reminders.state.allowed) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.notifications_off_outlined, color: colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      texts.remindOff,
                      style: soft(context)
                          ?.copyWith(color: colors.onPrimaryContainer),
                    ),
                    Transform.translate(
                      offset: const Offset(-12, 0),
                      child: TextButton(
                        onPressed: () async {
                          if (!settings.morningEnabled) {
                            await reminders.save(
                              settings.copyWith(morningEnabled: true),
                            );
                          }
                          if (!reminders.state.allowed) await reminders.allow();
                        },
                        child: Text(texts.turnOnReminder),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    final draft = this.draft;
    if (draft == null) return const SizedBox.shrink();
    final time = settings.morningTime;
    final day = context.read<PlannerCubit>().nextReminder(
      draft,
      hour: time.hour,
      minute: time.minute,
    );
    return Row(
      children: [
        Icon(
          Icons.notifications_outlined,
          color: day == null ? colors.onSurfaceVariant : areaColor(context, 0),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Text(
              day == null
                  ? texts.remindLate
                  : texts.remindOn(
                      texts.longDate(day, today),
                      MaterialLocalizations.of(context).formatTimeOfDay(
                        TimeOfDay(hour: time.hour, minute: time.minute),
                      ),
                    ),
              style: soft(context),
            ),
          ),
        ),
      ],
    );
  }
}
