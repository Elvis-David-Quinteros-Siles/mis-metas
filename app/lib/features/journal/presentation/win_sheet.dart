import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/journal/domain/journal_repository.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/letter_actions.dart';
import 'package:mismetas/features/journal/presentation/memories_cubit.dart';

/// Agrega algo a «Lo logré», o cambia [win] (RF-34.4).
Future<void> showWinSheet(BuildContext context, [Win? win]) {
  final cubit = context.read<MemoriesCubit>();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => BlocProvider.value(value: cubit, child: _WinSheet(win)),
  );
}

class _WinSheet extends StatefulWidget {
  const _WinSheet(this.win);

  final Win? win;

  @override
  State<_WinSheet> createState() => _WinSheetState();
}

class _WinSheetState extends State<_WinSheet> {
  late final _text = TextEditingController(text: widget.win?.text);
  late LocalDate _date =
      widget.win?.date ?? context.read<MemoriesCubit>().today;
  JournalFailure? _failure;
  bool _isSaving = false;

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
      helpText: AppLocalizations.of(context).whenWasIt,
      initialDate: _date.midnight,
      firstDate: DateTime(today.year - 100),
      lastDate: today.midnight,
    );
    if (picked != null && mounted) {
      setState(() => _date = LocalDate.of(picked));
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final result = await context.read<MemoriesCubit>().saveWin(
      text: _text.text,
      date: _date,
      id: widget.win?.id,
    );
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(:final failure):
        setState(() {
          _failure = failure;
          _isSaving = false;
        });
    }
  }

  Future<void> _delete(Win win) async {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<MemoriesCubit>();
    final sure = await showConfirmSheet(
      context,
      title: texts.deleteWinQuestion,
      help: texts.deleteWinHelp,
      confirm: texts.delete,
    );
    if (!sure || !mounted) return;
    if (await keptOrTold(context, cubit.removeWin(win)) && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = context.read<MemoriesCubit>().today;
    final date = texts.longDate(_date, today);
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
            SceneTitle(texts.whatDidYouAchieve, size: 24),
            const SizedBox(height: 14),
            ExcludeSemantics(
              child: Text(texts.tellItShort, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(height: 6),
            Semantics(
              label: texts.tellItShort,
              child: TextField(
                controller: _text,
                autofocus: widget.win == null,
                maxLength: Win.maxText,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  errorMaxLines: 3,
                  errorText: switch (_failure) {
                    null => null,
                    JournalFailure.textMissing => texts.winMissing,
                    final failure => texts.journalFailure(failure),
                  },
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(texts.whenWasIt, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text(_date == today ? texts.todayDate(date) : date),
              onPressed: () => unawaited(_pick()),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _isSaving ? null : () => unawaited(_save()),
              child: Text(texts.save),
            ),
            if (widget.win case final win?)
              TextButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(texts.delete),
                onPressed: () => unawaited(_delete(win)),
              ),
          ],
        ),
      ),
    );
  }
}
