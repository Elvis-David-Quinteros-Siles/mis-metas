import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/domain/month_review.dart';
import 'package:mismetas/features/month/presentation/month_texts.dart';
import 'package:mismetas/features/month/presentation/review_offer_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Este mes junto al anterior. Solo los números: con menos tampoco hay rojo,
/// flechas ni comentarios (RF-33.4).
class ComparisonCard extends StatelessWidget {
  const ComparisonCard(this.comparison, this.summary, {super.key});

  final MonthComparison comparison;
  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final month = toBeginningOfSentenceCase(texts.monthOnly(summary.month));
    final previous = texts.monthOnly(summary.month.previous);
    final isRunning = comparison.untilDay != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                isRunning
                    ? texts.untilDayOf(summary.lastDay)
                    : texts.besidePreviousTitle,
                style: bold(Theme.of(context).textTheme.bodyMedium),
              ),
            ),
            Text(
              isRunning
                  ? texts.besideSameDays(month, previous)
                  : texts.besidePrevious(month, previous),
              style: soft(context),
            ),
            const SizedBox(height: 8),
            _Row(
              texts.daysFulfilled,
              comparison.fulfilled,
              comparison.fulfilledBefore,
            ),
            // Los días de sol son de todas las metas, no de un área.
            if (!summary.isFiltered)
              _Row(texts.daysOfSun, comparison.sunny, comparison.sunnyBefore),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.now, this.before);

  final String label;
  final int now;
  final int before;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          // Con letra grande los números pasan abajo.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(label, style: theme.textTheme.bodyMedium),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: 10,
                children: [
                  Text(
                    '$now',
                    style: theme.appBarTheme.titleTextStyle?.copyWith(
                      fontSize: 24,
                      height: 30 / 24,
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context).before(before),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Abre la revisión de [month] desde «Tu mes».
class ReviewEntry extends StatelessWidget {
  const ReviewEntry(this.month, {super.key});

  final Month month;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Card(
          color: celebrationTint(context),
          child: InkWell(
            onTap: () => unawaited(context.push(Routes.review(month))),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
              child: Row(
                children: [
                  const MoodSun(Mood.happy, size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Titles(
                      texts.howWasMonth(texts.monthOnly(month)),
                      texts.howWasMonthHelp,
                    ),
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
}

/// La oferta de Hoy, una sola vez (RF-33.6).
class ReviewOfferCard extends StatelessWidget {
  const ReviewOfferCard(this.offer, {super.key});

  final ReviewOffered offer;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<ReviewOfferCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
      child: Card(
        color: celebrationTint(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const MoodSun(Mood.happy, size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Titles(
                      texts.howWasYourMonth(texts.monthOnly(offer.month)),
                      offer.sunny == 0
                          ? texts.reviewOffer
                          : texts.reviewOfferSunny(offer.sunny),
                    ),
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => unawaited(cubit.answered()),
                    child: Text(texts.notNow),
                  ),
                  TextButton(
                    onPressed: () {
                      unawaited(context.push(Routes.review(offer.month)));
                      unawaited(cubit.answered());
                    },
                    child: Text(texts.see),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Titles extends StatelessWidget {
  const _Titles(this.title, this.help);

  final String title;
  final String help;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: bold(Theme.of(context).textTheme.bodyMedium)
            ?.copyWith(fontSize: 18),
      ),
      Text(help, style: soft(context)),
    ],
  );
}
