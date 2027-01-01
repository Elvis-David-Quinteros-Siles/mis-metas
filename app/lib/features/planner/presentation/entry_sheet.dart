import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_repository.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Elegir un día, hasta 10 años después de hoy.
Future<LocalDate?> pickDay(
  BuildContext context, {
  required String title,
  required LocalDate today,
  LocalDate? chosen,
}) async {
  final first = today.midnight;
  final initial = chosen == null || chosen < today ? today : chosen;
  final picked = await showDatePicker(
    context: context,
    helpText: title,
    initialDate: initial.midnight,
    firstDate: first,
    lastDate: DateTime(first.year + 10, 12, 31),
  );
  return picked == null ? null : LocalDate.of(picked);
}

/// Escribe algo que se hace una vez, y cuándo. Verdadero si se guardó.
Future<bool> showEntrySheet(
  BuildContext context, {
  required String title,
  required LocalDate today,
  required String noDayHelp,
  required Future<PlannerResult> Function(String text, LocalDate? day) onSave,
  String text = '',
  LocalDate? day,
  String? removeLabel,
  Future<bool> Function()? onRemove,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _EntrySheet(
        title: title,
        today: today,
        noDayHelp: noDayHelp,
        onSave: onSave,
        text: text,
        day: day,
        removeLabel: removeLabel,
        onRemove: onRemove,
      ),
    ) ??
    false;

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({
    required this.title,
    required this.today,
    required this.noDayHelp,
    required this.onSave,
    required this.text,
    required this.day,
    required this.removeLabel,
    required this.onRemove,
  });

  final String title;
  final LocalDate today;
  final String noDayHelp;
  final Future<PlannerResult> Function(String text, LocalDate? day) onSave;
  final String text;
  final LocalDate? day;
  final String? removeLabel;

  /// Verdadero si se quitó.
  final Future<bool> Function()? onRemove;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  late final _text = TextEditingController(text: widget.text);
  late LocalDate? _day = widget.day;
  PlannerFailure? _failure;
  bool _isSaving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final result = await widget.onSave(_text.text, _day);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
      case Err(:final failure):
        setState(() {
          _failure = failure;
          _isSaving = false;
        });
    }
  }

  Future<void> _remove() async {
    if (await widget.onRemove!() && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          18,
          0,
          18,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SceneTitle(widget.title, size: 24),
            const SizedBox(height: 14),
            TextField(
              controller: _text,
              autofocus: widget.text.isEmpty,
              maxLength: Task.maxText,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: texts.whatToDo,
                errorMaxLines: 3,
                errorText: switch (_failure) {
                  null => null,
                  PlannerFailure.textRequired => texts.whatToDoRequired,
                  PlannerFailure.textTooLong => texts.goalTooLong,
                  PlannerFailure.tooManySteps => texts.stepsFull,
                  PlannerFailure.whyTooLong ||
                  PlannerFailure.stepRequired ||
                  PlannerFailure.stepsLeft ||
                  PlannerFailure.tooManyChosen ||
                  PlannerFailure.storage => texts.notSaved,
                },
              ),
            ),
            const SizedBox(height: 4),
            Text(texts.whenQuestion, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            DayChoice(
              day: _day,
              today: widget.today,
              noDayHelp: widget.noDayHelp,
              onChanged: (day) => setState(() => _day = day),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _isSaving ? null : () => unawaited(_save()),
              child: Text(texts.save),
            ),
            if (widget.removeLabel case final label?) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(label),
                onPressed: () => unawaited(_remove()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hoy, mañana, otro día o ninguno.
class DayChoice extends StatelessWidget {
  const DayChoice({
    required this.day,
    required this.today,
    required this.noDayHelp,
    required this.onChanged,
    super.key,
  });

  final LocalDate? day;
  final LocalDate today;
  final String noDayHelp;
  final ValueChanged<LocalDate?> onChanged;

  Future<void> _pick(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await pickDay(
      context,
      title: AppLocalizations.of(context).chooseDay,
      today: today,
      chosen: day,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final tomorrow = today.addDays(1);
    String short(LocalDate date) =>
        DateFormat('EEE d', texts.localeName).format(date.midnight);
    final day = this.day;
    // Lo de días pasados sigue viéndose hoy (RF-31.3).
    final isToday = day != null && day <= today;
    final isOther = day != null && day > tomorrow;
    final buttons = [
      _DayButton(
        texts.dayToday,
        short(today),
        isSelected: isToday,
        onTap: () => onChanged(today),
      ),
      _DayButton(
        texts.dayTomorrow,
        short(tomorrow),
        isSelected: day == tomorrow,
        onTap: () => onChanged(tomorrow),
      ),
      _DayButton(
        texts.dayOther,
        isOther
            ? DateFormat('d MMM', texts.localeName).format(day.midnight)
            : texts.dayChoose,
        isSelected: isOther,
        onTap: () => unawaited(_pick(context)),
      ),
      _DayButton(
        texts.daySomeday,
        texts.dayNone,
        isSelected: day == null,
        onTap: () => onChanged(null),
      ),
    ];
    final rows = isLargeText(context)
        ? [buttons.sublist(0, 2), buttons.sublist(2)]
        : [buttons];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final row in rows)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [for (final button in row) Expanded(child: button)],
            ),
          ),
        Semantics(
          liveRegion: true,
          child: Text(
            day == null
                ? noDayHelp
                : isToday
                ? texts.dayHelpToday
                : day == tomorrow
                ? texts.dayHelpTomorrow
                : texts.dayHelpOther(texts.longDate(day, today)),
            style: soft(context),
          ),
        ),
      ],
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton(
    this.title,
    this.detail, {
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String detail;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = isSelected ? colors.onPrimary : colors.onSurface;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected ? colors.primary : colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: isSelected ? colors.primary : colors.outline,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: bold(
                        theme.textTheme.bodySmall,
                      )?.copyWith(color: color, fontSize: 14, height: 20 / 14),
                    ),
                    Text(
                      detail,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
