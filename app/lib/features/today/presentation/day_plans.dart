import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';
import 'package:mismetas/features/planner/presentation/task_widgets.dart';

/// Las fechas especiales del día (RF-31.4). Sin ninguna, no ocupa sitio.
class SpecialDatesToday extends StatelessWidget {
  const SpecialDatesToday(this.dates, {required this.isToday, super.key});

  final List<SpecialDate> dates;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SliverList.builder(
      itemCount: dates.length,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
        child: MergeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: celebrationTint(context),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const PathNode(
                    size: 40,
                    color: Color(0xFFFFC83D),
                    child: Icon(Icons.card_giftcard, color: Color(0xFF3A1440)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isToday ? texts.todayIs : texts.thatDayWas,
                          style: soft(context)
                              ?.copyWith(color: theme.colorScheme.onSurface),
                        ),
                        Text(
                          dates[index].name,
                          style: bold(theme.textTheme.bodyMedium),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Las tareas y los pasos del día, debajo de las metas (RF-31.2). Sin ninguno,
/// no ocupa sitio.
class TasksOfDay extends StatelessWidget {
  const TasksOfDay(
    this.entries, {
    required this.today,
    required this.isToday,
    super.key,
  });

  final List<AgendaEntry> entries;
  final LocalDate today;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SliverToBoxAdapter();
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: GroupTitle(Icons.check_box_outlined, texts.tasks),
                ),
                if (isToday)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      texts.tasksLeft(entries.where((e) => !e.isDone).length),
                      style: soft(context),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, entry) in entries.indexed) ...[
                    if (index > 0) const _Line(),
                    EntryRow(
                      key: ValueKey(entry.id),
                      entry,
                      today: today,
                      canMark: isToday,
                    ),
                  ],
                  if (isToday) ...[
                    const _Line(),
                    AddRow(
                      texts.addTask,
                      onTap: () =>
                          unawaited(addTask(context, today: today, day: today)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Una tarea o un paso que va en «Lo primero».
class EntryCard extends StatelessWidget {
  const EntryCard(this.entry, {required this.today, super.key});

  final AgendaEntry entry;
  final LocalDate today;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
    child: Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: EntryRow(entry, today: today),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    indent: 14,
    endIndent: 14,
    color: Theme.of(context).colorScheme.outlineVariant,
  );
}
