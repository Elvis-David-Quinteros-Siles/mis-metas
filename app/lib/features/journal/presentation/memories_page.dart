import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/option_switch.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/domain/win.dart';
import 'package:mismetas/features/journal/presentation/envelope.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/letter_actions.dart';
import 'package:mismetas/features/journal/presentation/memories_cubit.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';
import 'package:mismetas/features/journal/presentation/win_sheet.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/presentation/month_texts.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

enum _Tab { letters, wins, notes }

/// Cartas, «Lo logré» y notas (RF-34).
class MemoriesPage extends StatefulWidget {
  const MemoriesPage({super.key});

  @override
  State<MemoriesPage> createState() => _MemoriesPageState();
}

class _MemoriesPageState extends State<MemoriesPage> {
  _Tab _tab = _Tab.letters;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(texts.memories)),
      body: BlocBuilder<MemoriesCubit, MemoriesState>(
        builder: (context, state) => switch (state) {
          MemoriesLoading() => const SizedBox.shrink(),
          MemoriesError() => Padding(
            padding: const EdgeInsets.all(24),
            child: Text(texts.loadFailed),
          ),
          final MemoriesReady ready => CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
                sliver: SliverToBoxAdapter(
                  child: OptionSwitch(
                    options: {
                      _Tab.letters: texts.lettersTab,
                      _Tab.wins: texts.winsTab,
                      _Tab.notes: texts.notesTab,
                    },
                    selected: _tab,
                    onSelected: (tab) => setState(() => _tab = tab),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                sliver: switch (_tab) {
                  _Tab.letters => _Letters(ready),
                  _Tab.wins => _Wins(ready.achieved),
                  _Tab.notes => _Notes(ready.notes),
                },
              ),
              const SliverToBoxAdapter(
                child: SafeArea(top: false, child: SizedBox(height: 24)),
              ),
            ],
          ),
        },
      ),
    );
  }
}

/// Una lista que puede ser larga: años de notas o de logros.
class _Rows extends StatelessWidget {
  const _Rows(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => SliverList.separated(
    itemCount: rows.length,
    itemBuilder: (context, index) => rows[index],
    separatorBuilder: (_, _) => const SizedBox(height: 12),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: bold(theme.textTheme.bodyMedium)
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Lo que se ve mientras no hay nada.
class _Nothing extends StatelessWidget {
  const _Nothing(this.picture, this.text);

  final Widget picture;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
    child: Column(
      spacing: 16,
      children: [
        picture,
        Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    ),
  );
}

class _Letters extends StatelessWidget {
  const _Letters(this.state);

  final MemoriesReady state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final MemoriesReady(:closed, :opened) = state;
    return _Rows([
      if (state.letters.isEmpty)
        _Nothing(const Envelope(size: 150), texts.lettersEmpty),
      FilledButton.icon(
        icon: const Icon(Icons.edit_outlined),
        label: Text(texts.writeLetter),
        onPressed: () => unawaited(context.push(Routes.writeLetter)),
      ),
      if (closed.isNotEmpty) _Title(texts.lettersClosed),
      for (final letter in closed)
        _ClosedLetter(letter, key: ValueKey(letter.id)),
      if (opened.isNotEmpty) _Title(texts.lettersOpened),
      for (final letter in opened)
        _OpenedLetter(letter, key: ValueKey(letter.id)),
    ]);
  }
}

/// Dice que existe y cuándo se abre, pero no lo que dice (RF-34.2).
class _ClosedLetter extends StatelessWidget {
  const _ClosedLetter(this.letter, {super.key});

  final Letter letter;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final today = context.read<MemoriesCubit>().today;
    final canOpen = letter.canBeOpened(today);
    return Card(
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                button: canOpen,
                child: InkWell(
                  onTap: canOpen
                      ? () => unawaited(readLetter(context, letter))
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 0, 12),
                    child: Row(
                      spacing: 14,
                      children: [
                        const Envelope(size: 72),
                        Expanded(
                          child: _Lines(
                            canOpen
                                ? texts.letterReady
                                : texts.letterWaits(
                                    texts.longDate(letter.openOn, today),
                                  ),
                            texts.letterWrittenOn(
                              texts.longDate(letter.writtenOn, today),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: texts.deleteLetter,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => unawaited(deleteLetter(context, letter)),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _OpenedLetter extends StatelessWidget {
  const _OpenedLetter(this.letter, {super.key});

  final Letter letter;

  @override
  Widget build(BuildContext context) => _Row(
    leading: const Envelope(size: 56, isOpen: true),
    title: AppLocalizations.of(context).dateWithYear(letter.writtenOn),
    detail: letter.readableText?.replaceAll(RegExp(r'\s+'), ' ') ?? '',
    detailLines: 1,
    onTap: () => unawaited(readLetter(context, letter)),
  );
}

class _Lines extends StatelessWidget {
  const _Lines(this.title, this.detail, {this.detailLines});

  final String title;
  final String detail;
  final int? detailLines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: bold(Theme.of(context).textTheme.bodyMedium)),
      Text(
        detail,
        maxLines: detailLines,
        overflow: detailLines == null ? null : TextOverflow.ellipsis,
        style: soft(context),
      ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.leading,
    required this.title,
    required this.detail,
    required this.onTap,
    this.detailLines,
  });

  final Widget leading;
  final String title;
  final String detail;
  final int? detailLines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                leading,
                Expanded(
                  child: _Lines(title, detail, detailLines: detailLines),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Wins extends StatelessWidget {
  const _Wins(this.achieved);

  final List<Achieved> achieved;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final rows = <Widget>[];
    int? year;
    for (final item in achieved) {
      if (item.date.year != year) {
        year = item.date.year;
        rows.add(_Title('$year'));
      }
      rows.add(_AchievedRow(item));
    }
    return _Rows([
      Card(
        color: celebrationTint(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
          child: Row(
            spacing: 10,
            children: [
              const MoodSun(Mood.radiant, size: 76),
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        achieved.isEmpty
                            ? texts.winsEmpty
                            : texts.winsCount(achieved.length),
                        style: Theme.of(context).appBarTheme.titleTextStyle
                            ?.copyWith(fontSize: 22, height: 28 / 22),
                      ),
                      Text(texts.winsHelp, style: soft(context)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      FilledButton.icon(
        icon: const Icon(Icons.add),
        label: Text(texts.addWin),
        onPressed: () => unawaited(showWinSheet(context)),
      ),
      ...rows,
    ]);
  }
}

/// Cada uno se cambia o se borra donde se creó (S-150).
class _AchievedRow extends StatelessWidget {
  const _AchievedRow(this.item);

  final Achieved item;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final date = DateFormat.MMMMd(texts.localeName).format(item.date.midnight);
    final project = item.project;
    return _Row(
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: project == null
            ? colors.primaryContainer
            : colors.primary,
        child: Icon(
          project == null ? Icons.emoji_events_outlined : Icons.flag_outlined,
          color: project == null ? colors.onPrimaryContainer : colors.onPrimary,
        ),
      ),
      title: item.text,
      detail: project == null ? date : texts.bigGoalOn(date),
      onTap: () => project == null
          ? unawaited(showWinSheet(context, item.win))
          : unawaited(context.push(Routes.project(project.id))),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes(this.notes);

  final List<DayNote> notes;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    if (notes.isEmpty) {
      return SliverToBoxAdapter(
        child: _Nothing(const MoodSun(Mood.calm, size: 120), texts.notesEmpty),
      );
    }
    final months = <Month, List<DayNote>>{};
    for (final note in notes) {
      (months[Month.of(note.date)] ??= []).add(note);
    }
    return _Rows([
      for (final MapEntry(key: month, value: notes) in months.entries) ...[
        _Title(texts.monthName(month)),
        Card(
          child: Column(
            children: [
              for (final (index, note) in notes.indexed) ...[
                if (index > 0)
                  const Divider(height: 1, indent: 14, endIndent: 14),
                _NoteRow(note),
              ],
            ],
          ),
        ),
      ],
    ]);
  }
}

/// Solo las de los últimos 7 días se pueden cambiar (RF-32.3).
class _NoteRow extends StatelessWidget {
  const _NoteRow(this.note);

  final DayNote note;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final canWrite = context.read<MemoriesCubit>().canWrite(note.date);
    final isLarge = isLargeText(context);
    final day = Text(
      '${note.date.day}'.padLeft(2, '\u2007'),
      style: bold(theme.textTheme.bodyMedium)
          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
    final sun = switch (note.mood) {
      null => null,
      final mood => MoodSun(mood, size: 44),
    };
    return MergeSemantics(
      child: Semantics(
        button: canWrite,
        child: InkWell(
          onTap: canWrite
              ? () => unawaited(context.push(Routes.day(note.date)))
              : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              spacing: 12,
              children: [
                if (!isLarge) ...[day, ?sun],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Con letra grande el texto necesita todo el ancho.
                      if (isLarge) Row(spacing: 12, children: [day, ?sun]),
                      if (note.mood case final mood?)
                        Text(
                          texts.moodName(mood),
                          style: bold(soft(context))
                              ?.copyWith(color: theme.colorScheme.onSurface),
                        ),
                      if (note.text.isNotEmpty)
                        Text(note.text, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
                if (canWrite) const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
