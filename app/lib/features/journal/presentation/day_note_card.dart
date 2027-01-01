import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/presentation/journal_cubit.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// La nota de un día en «Tu mes». Se ofrece igual se haya cumplido o no
/// (RF-32.5).
class DayNoteCard extends StatelessWidget {
  const DayNoteCard(this.date, {super.key});

  final LocalDate date;

  Future<void> _delete(BuildContext context) async {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<JournalCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showConfirmSheet(
      context,
      title: texts.deleteNoteQuestion,
      help: texts.deleteNoteHelp,
      confirm: texts.delete,
    );
    if (!sure || cubit.isClosed) return;
    if (await cubit.delete(date) case Err(:final failure)) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(texts.journalFailure(failure))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.watch<JournalCubit>();
    final journal = switch (cubit.state) {
      JournalReady(:final journal) => journal,
      JournalLoading() || JournalError() => null,
    };
    if (journal == null) return const SizedBox.shrink();
    void open() => unawaited(context.push(Routes.day(date)));
    final note = journal.noteOn(date);
    final isTwice = journal.conflicts.containsKey(date);
    final canWrite = cubit.canWrite(date);
    if (note.isEmpty && !isTwice) {
      return canWrite
          ? Center(
              child: TextButton.icon(
                icon: const Icon(Icons.edit_note_rounded),
                label: Text(texts.writeThisDay),
                onPressed: open,
              ),
            )
          : const SizedBox.shrink();
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isTwice) Text(texts.twoNotesShort) else NoteText(note),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: isTwice || canWrite
                  ? TextButton(
                      onPressed: open,
                      child: Text(
                        isTwice ? texts.chooseNote : texts.changeNote,
                      ),
                    )
                  : TextButton(
                      onPressed: () => unawaited(_delete(context)),
                      child: Text(texts.deleteNote),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// El ánimo y el texto de una nota.
class NoteText extends StatelessWidget {
  const NoteText(this.note, {super.key});

  final DayNote note;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        if (note.mood case final mood?) ...[
          MoodSun(mood, size: 52),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (note.mood case final mood?)
                Text(
                  AppLocalizations.of(context).moodName(mood),
                  style: bold(style),
                ),
              if (note.text.isNotEmpty) Text(note.text, style: style),
            ],
          ),
        ),
      ],
    );
  }
}
