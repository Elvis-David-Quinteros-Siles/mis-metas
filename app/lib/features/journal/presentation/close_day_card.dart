import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/presentation/journal_cubit.dart';
import 'package:mismetas/features/planner/presentation/tomorrow_page.dart';

/// El único acceso de la noche en Hoy (S-147). Si una nota tiene dos versiones,
/// en su lugar lleva a elegir.
class CloseDayCard extends StatelessWidget {
  const CloseDayCard(
    this.today, {
    required this.isRest,
    required this.hasPlans,
    super.key,
  });

  final LocalDate today;
  final bool isRest;
  final bool hasPlans;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final journal = switch (context.watch<JournalCubit>().state) {
      JournalReady(:final journal) => journal,
      JournalLoading() || JournalError() => const Journal(),
    };
    final twice = journal.conflicts.keys.firstOrNull;
    if (!hasPlans && twice == null && journal.notes.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      child: twice != null
          ? NightCard(
              title: texts.noteOf(texts.longDate(twice, today)),
              help: texts.twoNotesShort,
              onTap: () => unawaited(context.push(Routes.day(twice))),
            )
          : NightCard(
              title: texts.closeDay,
              help: journal.notes.containsKey(today)
                  ? texts.dayClosed
                  : isRest
                  ? texts.closeRestDayHelp
                  : texts.closeDayHelp,
              onTap: () =>
                  unawaited(context.push(Routes.day(today), extra: !isRest)),
            ),
    );
  }
}
