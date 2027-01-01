import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/journal/presentation/day_note_card.dart';
import 'package:mismetas/features/journal/presentation/day_note_cubit.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';
import 'package:mismetas/features/planner/presentation/tomorrow_page.dart';

/// «Cerrar el día»: la nota y el ánimo de una fecha, siempre opcionales
/// (RF-32).
class DayNotePage extends StatelessWidget {
  const DayNotePage({required this.canPrepareTomorrow, super.key});

  final bool canPrepareTomorrow;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final today = context.read<DayNoteCubit>().today;
    return PopScope(
      // Volver también guarda lo escrito.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) return;
        unawaited(_save(context.read<DayNoteCubit>(), messenger, texts));
      },
      child: BlocBuilder<DayNoteCubit, DayNoteState>(
        buildWhen: (before, after) =>
            before.runtimeType != after.runtimeType || after is DayNoteChoice,
        builder: (context, state) => Scaffold(
          appBar: AppBar(
            // Con letra grande se cortaría la fecha.
            title: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(switch (state) {
                DayNoteLoading() || DayNoteError() => '',
                DayNoteWriting(isToday: true) => texts.closeDay,
                DayNoteWriting(:final draft) => texts.noteOf(
                  texts.longDate(draft.date, today),
                ),
                DayNoteChoice(:final mine) => texts.noteOf(
                  texts.longDate(mine.date, today),
                ),
              }),
            ),
          ),
          body: switch (state) {
            DayNoteLoading() => const SizedBox.shrink(),
            DayNoteError() => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(texts.loadFailed),
            ),
            DayNoteWriting() => _Writing(
              canPrepareTomorrow: canPrepareTomorrow,
            ),
            final DayNoteChoice choice => _Choice(choice),
          },
        ),
      ),
    );
  }
}

/// Verdadero si se guardó. Si no, lo dice.
Future<bool> _save(
  DayNoteCubit cubit,
  ScaffoldMessengerState messenger,
  AppLocalizations texts, [
  Future<JournalResult>? change,
]) async {
  if (await (change ?? cubit.save()) case Err(:final failure)) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texts.journalFailure(failure))));
    return false;
  }
  return true;
}

class _Writing extends StatefulWidget {
  const _Writing({required this.canPrepareTomorrow});

  final bool canPrepareTomorrow;

  @override
  State<_Writing> createState() => _WritingState();
}

class _WritingState extends State<_Writing> {
  late final _text = TextEditingController(
    text: switch (context.read<DayNoteCubit>().state) {
      DayNoteWriting(:final draft) => draft.text,
      _ => '',
    },
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<bool> _keep() {
    FocusScope.of(context).unfocus();
    return _save(
      context.read<DayNoteCubit>(),
      ScaffoldMessenger.of(context),
      AppLocalizations.of(context),
    );
  }

  Future<void> _done() async {
    if (await _keep() && mounted) context.pop();
  }

  Future<void> _prepareTomorrow() async {
    if (await _keep() && mounted) await context.push(Routes.tomorrow);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cubit = context.read<DayNoteCubit>();
    return BlocConsumer<DayNoteCubit, DayNoteState>(
      // Llegó la nota de otro teléfono y aquí no se había escrito nada.
      listener: (context, state) {
        if (state case DayNoteWriting(:final draft)
            when draft.text != _text.text) {
          _text.text = draft.text;
        }
      },
      builder: (context, state) {
        if (state is! DayNoteWriting) return const SizedBox.shrink();
        final DayNoteWriting(:draft, :isToday) = state;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 14),
              child: Text(
                DateFormat.MMMMEEEEd(texts.localeName)
                    .format(draft.date.midnight),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 6),
                      child: Semantics(
                        header: true,
                        child: Text(
                          isToday ? texts.howWasToday : texts.howWasThatDay,
                          style: theme.appBarTheme.titleTextStyle?.copyWith(
                            fontSize: 20,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                    _Moods(draft.mood, onPick: cubit.pick),
                    const SizedBox(height: 6),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        switch (draft.mood) {
                          null => texts.moodHelp,
                          final mood => texts.moodChosen(texts.moodName(mood)),
                        },
                        textAlign: TextAlign.center,
                        style: soft(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ExcludeSemantics(
              child: Text(
                texts.writeSomething,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 6),
            Semantics(
              label: texts.writeSomething,
              child: TextField(
                controller: _text,
                onChanged: cubit.write,
                maxLength: DayNote.maxText,
                minLines: 3,
                maxLines: 8,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: isToday
                      ? texts.writeTodayHint
                      : texts.writeThatDayHint,
                  hintMaxLines: 2,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (widget.canPrepareTomorrow) ...[
              _Tomorrow(
                draft.date.addDays(1),
                onTap: () => unawaited(_prepareTomorrow()),
              ),
              const SizedBox(height: 14),
            ],
            FilledButton(
              onPressed: () => unawaited(_done()),
              child: Text(texts.done),
            ),
          ],
        );
      },
    );
  }
}

class _Tomorrow extends StatelessWidget {
  const _Tomorrow(this.tomorrow, {required this.onTap});

  final LocalDate tomorrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final chosen = switch (context.watch<PlannerCubit>().state) {
      PlannerReady(:final planner) => planner.focusOn(tomorrow).length,
      PlannerLoading() || PlannerError() => 0,
    };
    return NightCard(
      title: texts.prepareTomorrow,
      help: chosen == 0
          ? texts.prepareTomorrowHelp
          : texts.preparedTomorrow(chosen),
      onTap: onTap,
    );
  }
}

/// Los cinco ánimos, tres arriba y dos abajo. Con letra grande, uno por fila.
class _Moods extends StatelessWidget {
  const _Moods(this.chosen, {required this.onPick});

  final Mood? chosen;
  final ValueChanged<Mood> onPick;

  @override
  Widget build(BuildContext context) {
    final isLarge = isLargeText(context);
    Widget option(Mood mood) => _MoodOption(
      mood,
      isChosen: mood == chosen,
      isWide: isLarge,
      onTap: () => onPick(mood),
    );
    if (isLarge) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [for (final mood in Mood.values) option(mood)],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 3;
        return Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final mood in Mood.values)
              SizedBox(width: width, child: option(mood)),
          ],
        );
      },
    );
  }
}

class _MoodOption extends StatelessWidget {
  const _MoodOption(
    this.mood, {
    required this.isChosen,
    required this.isWide,
    required this.onTap,
  });

  final Mood mood;
  final bool isChosen;
  final bool isWide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium?.copyWith(
      fontSize: isWide ? null : 14,
      height: isWide ? null : 18 / 14,
    );
    final sun = MoodSun(mood, size: 64);
    final name = Text(
      AppLocalizations.of(context).moodName(mood),
      textAlign: isWide ? TextAlign.start : TextAlign.center,
      style: isChosen ? bold(style) : style,
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isChosen,
        child: Material(
          color: isChosen ? celebrationTint(context) : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              width: 2,
              color: !isChosen
                  ? Colors.transparent
                  : theme.brightness == Brightness.light
                  ? const Color(0xFFA85F00)
                  : const Color(0xFFFFC83D),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: isWide
                  ? Row(
                      children: [
                        sun,
                        const SizedBox(width: 10),
                        Expanded(child: name),
                      ],
                    )
                  : ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 104),
                      child: Column(
                        children: [sun, const SizedBox(height: 4), name],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La misma nota escrita en dos teléfonos (S-110).
class _Choice extends StatelessWidget {
  const _Choice(this.choice);

  final DayNoteChoice choice;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<DayNoteCubit>();
    Future<void> keep(DayNote note) async {
      final saved = await _save(
        cubit,
        ScaffoldMessenger.of(context),
        texts,
        cubit.keep(note),
      );
      if (saved && context.mounted) context.pop();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
      children: [
        Text(texts.twoNotes, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 14),
        for (final (where, note) in [
          (texts.onThisPhone, choice.mine),
          (texts.onOtherPhone, choice.other),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(where, style: bold(soft(context))),
                    const SizedBox(height: 6),
                    NoteText(note),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => unawaited(keep(note)),
                      child: Text(
                        texts.keepThisNote,
                        semanticsLabel: '${texts.keepThisNote}: $where',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        Text(texts.twoNotesLater, style: soft(context)),
      ],
    );
  }
}
