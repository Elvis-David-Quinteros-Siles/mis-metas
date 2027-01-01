import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/journal.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/domain/month_review.dart';
import 'package:mismetas/features/month/presentation/month_texts.dart';
import 'package:mismetas/features/month/presentation/review_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// La revisión del mes: solo lo que pasó, nunca lo que faltó (RF-33.5).
class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<ReviewCubit, ReviewState>(
      builder: (context, state) => switch (state) {
        ReviewLoading() => const SizedBox.shrink(),
        ReviewError() => SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BackButton(),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(AppLocalizations.of(context).loadFailed),
              ),
            ],
          ),
        ),
        final ReviewReady ready => _Review(ready),
      },
    ),
  );
}

class _Review extends StatefulWidget {
  const _Review(this.state);

  final ReviewReady state;

  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  late final _helped = TextEditingController(text: widget.state.answers.helped);
  late final _change = TextEditingController(text: widget.state.answers.change);

  @override
  void dispose() {
    _helped.dispose();
    _change.dispose();
    super.dispose();
  }

  Future<bool> _save() async {
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await context.read<ReviewCubit>().save(
      helped: _helped.text,
      change: _change.text,
    );
    if (result case Err(:final failure)) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(texts.journalFailure(failure))));
      return false;
    }
    return true;
  }

  Future<void> _done() async {
    FocusScope.of(context).unfocus();
    if (await _save() && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final MonthReviewSummary(:month, :steadiest, :moods, :notes) =
        widget.state.summary;
    final sunny = month.sunnyDays.length;
    final best = month.goals.where((g) => g.goal == steadiest).firstOrNull;
    return PopScope(
      // Volver también guarda lo escrito.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(_save());
      },
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Ya es muy grande: más, partiría «diciembre».
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: SolHeader(
              stage: 5,
              mood: SolMood.party,
              title: texts.yourMonthOf(texts.monthOnly(month.month)),
              subtitle: texts.reviewSubtitle,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  if (month.fulfilled == 0)
                    Text(
                      texts.reviewQuiet,
                      style: Theme.of(context).textTheme.bodyMedium,
                    )
                  else
                    _Figures([
                      _Figure(
                        Icons.check_rounded,
                        month.fulfilled,
                        texts.reviewFulfilled(month.fulfilled),
                        color: Theme.of(context).colorScheme.primaryContainer,
                      ),
                      // Lo que está en cero no se muestra (S-89).
                      if (sunny > 0)
                        _Figure(
                          Icons.wb_sunny_outlined,
                          sunny,
                          texts.reviewSunny(sunny),
                          color: celebrationTint(context),
                        ),
                    ]),
                  if (best != null) _Steadiest(best),
                  if (moods.isNotEmpty) _Moods(moods),
                  if (notes.isNotEmpty) _Notes(notes),
                  _Question(texts.whatHelped, _helped),
                  _Question(texts.whatToChange, _change),
                  Text(texts.canLeaveBlank, style: soft(context)),
                  FilledButton(
                    onPressed: () => unawaited(_done()),
                    child: Text(texts.done),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lado a lado; con letra grande, una debajo de otra.
class _Figures extends StatelessWidget {
  const _Figures(this.figures);

  final List<Widget> figures;

  @override
  Widget build(BuildContext context) => isLargeText(context)
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: figures,
        )
      : IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [for (final f in figures) Expanded(child: f)],
          ),
        );
}

class _Figure extends StatelessWidget {
  const _Figure(this.icon, this.count, this.label, {required this.color});

  final IconData icon;
  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Card(
        color: color,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 26),
              const SizedBox(height: 4),
              Text(
                '$count',
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  fontSize: 26,
                  height: 32 / 26,
                ),
              ),
              Text(
                label,
                style: soft(context)
                    ?.copyWith(color: theme.colorScheme.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box(this.title, {required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: bold(Theme.of(context).textTheme.bodyMedium),
            ),
          ),
          child,
        ],
      ),
    ),
  );
}

class _Steadiest extends StatelessWidget {
  const _Steadiest(this.goal);

  final GoalMonth goal;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = theme.extension<GoalColors>()!;
    return MergeSemantics(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: palette.accent(goal.order),
                child: Icon(
                  Icons.emoji_events_outlined,
                  color: palette.onAccent,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(texts.steadiest, style: soft(context)),
                    Text(
                      goal.goal.details.text,
                      style: bold(theme.textTheme.bodyMedium)
                          ?.copyWith(fontSize: 18),
                    ),
                    Text(
                      texts.doneOfDays(goal.done, goal.total),
                      style: soft(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Moods extends StatelessWidget {
  const _Moods(this.moods);

  final Map<Mood, int> moods;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return _Box(
      texts.yourMoods,
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          for (final MapEntry(key: mood, value: count) in moods.entries)
            Semantics(
              container: true,
              label: texts.moodCount(texts.moodName(mood), count),
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MoodSun(mood, size: 48),
                  Text(
                    '$count',
                    style: bold(Theme.of(context).textTheme.bodyMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Notes extends StatefulWidget {
  const _Notes(this.notes);

  final List<DayNote> notes;

  /// Las que se ven sin pedir las demás.
  static const _few = 2;

  @override
  State<_Notes> createState() => _NotesState();
}

class _NotesState extends State<_Notes> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;
    final notes = widget.notes;
    final hasMore = !_all && notes.length > _Notes._few;
    return _Box(
      texts.yourNotes,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final note in hasMore ? notes.take(_Notes._few) : notes) ...[
            const Divider(height: 1),
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  Text(
                    '${note.date.day}'.padLeft(2, '\u2007'),
                    style: bold(style)?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Expanded(child: Text(note.text, style: style)),
                ],
              ),
            ),
          ],
          if (hasMore)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => setState(() => _all = true),
                child: Text(texts.seeAllNotes(notes.length)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question(this.question, this.answer);

  final String question;
  final TextEditingController answer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      ExcludeSemantics(
        child: Text(question, style: Theme.of(context).textTheme.bodyMedium),
      ),
      Semantics(
        label: question,
        child: TextField(
          controller: answer,
          maxLength: MonthReview.maxText,
          minLines: 2,
          maxLines: 8,
          textCapitalization: TextCapitalization.sentences,
        ),
      ),
    ],
  );
}
