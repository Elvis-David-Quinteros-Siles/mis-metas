import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/memories_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Escribe una carta y elige cuándo abrirla (RF-34.1).
class WriteLetterPage extends StatefulWidget {
  const WriteLetterPage({super.key});

  @override
  State<WriteLetterPage> createState() => _WriteLetterPageState();
}

class _WriteLetterPageState extends State<WriteLetterPage> {
  final _text = TextEditingController();

  /// Nulo si eligió [_date].
  int? _months = 6;
  LocalDate? _date;
  bool _isEmpty = false;
  bool _isSaving = false;
  bool _isDone = false;

  LocalDate get _openOn => switch (_months) {
    final months? => Letter.monthsAfter(
      context.read<MemoriesCubit>().today,
      months,
    ),
    null => _date!,
  };

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    FocusScope.of(context).unfocus();
    final today = context.read<MemoriesCubit>().today;
    final picked = await showDatePicker(
      context: context,
      helpText: AppLocalizations.of(context).whenToOpen,
      initialDate: _openOn.midnight,
      firstDate: Letter.firstOpening(today).midnight,
      lastDate: Letter.lastOpening(today).midnight,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = LocalDate.of(picked);
      _months = null;
    });
  }

  Future<void> _close() async {
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await context.read<MemoriesCubit>().write(
      _text.text,
      _openOn,
    );
    if (!mounted) return;
    switch (result) {
      case Ok():
        setState(() => _isDone = true);
        context.pop();
      case Err(failure: JournalFailure.textMissing):
        setState(() {
          _isSaving = false;
          _isEmpty = true;
        });
      case Err(:final failure):
        setState(() => _isSaving = false);
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(texts.journalFailure(failure))),
          );
    }
  }

  /// Una carta larga no se pierde por tocar «volver».
  Future<void> _leave() async {
    final texts = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: texts.leaveLetterQuestion,
      help: texts.leaveLetterHelp,
      confirm: texts.leaveLetter,
      cancel: texts.keepWriting,
    );
    if (!sure || !mounted) return;
    setState(() => _isDone = true);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = context.read<MemoriesCubit>().today;
    return ListenableBuilder(
      listenable: _text,
      builder: (context, child) => PopScope(
        canPop: _isDone || _text.text.trim().isEmpty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_leave());
        },
        child: child!,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(texts.letterTitle),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
          children: [
            ExcludeSemantics(
              child: Text(texts.dearMe, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(height: 6),
            Semantics(
              label: texts.dearMe,
              child: TextField(
                controller: _text,
                onChanged: (_) {
                  if (_isEmpty) setState(() => _isEmpty = false);
                },
                maxLength: Letter.maxText,
                minLines: 8,
                maxLines: 16,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: texts.letterHint,
                  hintMaxLines: 3,
                  errorText: _isEmpty ? texts.letterEmpty : null,
                  errorMaxLines: 2,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: Text(
                texts.whenToOpen,
                style: bold(theme.textTheme.bodyMedium),
              ),
            ),
            const SizedBox(height: 8),
            _When(
              months: _months,
              onMonths: (months) => setState(() => _months = months),
              onOther: () => unawaited(_pick()),
            ),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                texts.letterOpensOn(texts.longDate(_openOn, today)),
                style: soft(context),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              color: celebrationTint(context),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        texts.letterLocked,
                        style: soft(context)
                            ?.copyWith(color: theme.colorScheme.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _isSaving ? null : () => unawaited(_close()),
              child: Text(texts.closeLetter),
            ),
          ],
        ),
      ),
    );
  }
}

/// Las tres esperas más comunes, u otra fecha (S-155).
class _When extends StatelessWidget {
  const _When({
    required this.months,
    required this.onMonths,
    required this.onOther,
  });

  final int? months;
  final ValueChanged<int> onMonths;
  final VoidCallback onOther;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final options = [
      for (final option in const [1, 6, 12])
        _Option(
          option == 12 ? texts.inOneYear : texts.inMonths(option),
          isSelected: months == option,
          onTap: () => onMonths(option),
        ),
      _Option(texts.otherDate, isSelected: months == null, onTap: onOther),
    ];
    final perRow = isLargeText(context) ? 1 : 2;
    return Column(
      spacing: 8,
      children: [
        for (var i = 0; i < options.length; i += perRow)
          Row(
            spacing: 8,
            children: [
              for (final option in options.skip(i).take(perRow))
                Expanded(child: option),
            ],
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(this.text, {required this.isSelected, required this.onTap});

  final String text;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected ? colors.primary : colors.surfaceContainerLow,
          shape: StadiumBorder(
            side: BorderSide(
              color: isSelected ? colors.primary : colors.outline,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                heightFactor: 1,
                child: Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isSelected ? colors.onPrimary : colors.onSurface,
                    fontWeight: FontWeight.w600,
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
