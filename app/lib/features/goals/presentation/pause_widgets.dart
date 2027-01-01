import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// El último día de descanso, o nulo si no tiene fecha final.
typedef PauseChoice = ({LocalDate? until});

/// Nulo si la persona no quiso pausar.
Future<PauseChoice?> showPauseSheet(
  BuildContext context, {
  required String title,
  required String open,
  required LocalDate today,
}) => showModalBottomSheet<PauseChoice>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: Theme.of(context).colorScheme.surface,
  builder: (_) => _PauseSheet(title: title, open: open, today: today),
);

Future<void> pauseGoal(BuildContext context, Goal goal, LocalDate today) async {
  final texts = AppLocalizations.of(context);
  final cubit = context.read<GoalDetailCubit>();
  final pause = await showPauseSheet(
    context,
    title: texts.pauseTitle(goal.details.text),
    open: texts.pauseOpen,
    today: today,
  );
  if (pause == null || !context.mounted) return;
  await _tell(context, cubit.pause(pause.until), texts.pauseDone);
}

Future<void> _tell(
  BuildContext context,
  Future<Result<void, GoalFailure>> change,
  String done,
) async {
  final texts = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final text = switch (await change) {
    Ok() => done,
    Err() => texts.notSaved,
  };
  messenger
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));
}

enum _Kind { week, date, open }

class _PauseSheet extends StatefulWidget {
  const _PauseSheet({
    required this.title,
    required this.open,
    required this.today,
  });

  final String title;
  final String open;
  final LocalDate today;

  @override
  State<_PauseSheet> createState() => _PauseSheetState();
}

class _PauseSheetState extends State<_PauseSheet> {
  _Kind _kind = _Kind.week;
  LocalDate? _date;

  LocalDate get _week => widget.today.addDays(6);

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      helpText: AppLocalizations.of(context).chooseDate,
      initialDate: (_date ?? _week).midnight,
      firstDate: widget.today.addDays(1).midnight,
      lastDate: widget.today.addDays(365).midnight,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = LocalDate.of(picked);
      _kind = _Kind.date;
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String back(LocalDate until) =>
        texts.comesBack(texts.weekdayDate(until.addDays(1)));
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            SceneTitle(widget.title, size: 24),
            Text(texts.pauseHelp, style: theme.textTheme.bodyMedium),
            _Option(
              texts.pauseWeek,
              detail: back(_week),
              isSelected: _kind == _Kind.week,
              onTap: () => setState(() => _kind = _Kind.week),
            ),
            _Option(
              texts.pauseUntilDate,
              detail: _date == null ? null : back(_date!),
              isSelected: _kind == _Kind.date,
              onTap: () => unawaited(_pickDate()),
            ),
            _Option(
              widget.open,
              isSelected: _kind == _Kind.open,
              onTap: () => setState(() => _kind = _Kind.open),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, (
                until: switch (_kind) {
                  _Kind.week => _week,
                  _Kind.date => _date,
                  _Kind.open => null,
                },
              )),
              child: Text(texts.pause),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(texts.notNow),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(
    this.title, {
    required this.isSelected,
    required this.onTap,
    this.detail,
  });

  final String title;
  final String? detail;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Card(
        color: isSelected ? colors.primaryContainer : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected ? colors.primary : colors.outlineVariant,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontVariations: const [FontVariation.weight(700)],
                          ),
                        ),
                        if (detail case final detail?)
                          Text(
                            detail,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontSize: 14,
                              height: 20 / 14,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (isSelected) Icon(Icons.check, color: colors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La pausa de la meta, con «Reanudar hoy» (RF-26.1).
class PauseCard extends StatelessWidget {
  const PauseCard(this.goal, this.pause, this.today, {super.key});

  final Goal goal;
  final GoalPause pause;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final until = pause.until;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              until == null
                  ? texts.pauseText(pause, today)
                  : texts.restsUntil(texts.longDate(until, today)),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontVariations: const [FontVariation.weight(700)],
              ),
            ),
            Text(
              until == null
                  ? texts.resumeWhenever
                  : texts.comesBackAlone(texts.weekdayDate(until.addDays(1))),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontSize: 14,
                height: 20 / 14,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow_outlined),
              label: Text(texts.resumeToday),
              onPressed: () => unawaited(
                _tell(
                  context,
                  context.read<GoalDetailCubit>().resume(),
                  texts.resumeDone,
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_outlined),
              label: Text(texts.changePauseDate),
              onPressed: () => unawaited(pauseGoal(context, goal, today)),
            ),
          ],
        ),
      ),
    );
  }
}
