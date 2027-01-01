import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/presentation/envelope.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';
import 'package:mismetas/features/month/presentation/look_back.dart';
import 'package:mismetas/features/month/presentation/month_texts.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';
import 'package:mismetas/features/planner/presentation/tomorrow_page.dart';
import 'package:mismetas/features/today/presentation/offer_cubit.dart';

/// La oferta de Hoy. [otherwise], si no hay ninguna.
class OfferCard extends StatelessWidget {
  const OfferCard(
    this.offer, {
    required this.today,
    required this.otherwise,
    super.key,
  });

  final OfferState offer;
  final LocalDate today;
  final Widget otherwise;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final card = switch (offer) {
      OfferLoading() || NoOffer() => null,
      LetterOffered(:final letter) => _LetterCard(letter, today),
      ReviewOffered(:final month, :final sunny) => _GoldenCard(
        mood: Mood.happy,
        title: texts.howWasYourMonth(texts.monthOnly(month)),
        help: sunny == 0 ? texts.reviewOffer : texts.reviewOfferSunny(sunny),
        route: Routes.review(month),
      ),
      YearOffered(:final year, :final sunny) => _GoldenCard(
        mood: Mood.radiant,
        title: texts.yearWas('$year'),
        help: sunny == 0 ? texts.yearOffer : texts.yearOfferSunny(sunny),
        route: Routes.year(year),
      ),
    };
    return card == null
        ? otherwise
        : Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
            child: card,
          );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard(this.letter, this.today);

  final Letter letter;
  final LocalDate today;

  Future<void> _open(BuildContext context) async {
    final texts = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final cubit = context.read<OfferCubit>();
    switch (await cubit.open(letter)) {
      case Ok():
        await router.push(Routes.letter(letter.id));
      case Err(:final failure):
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(texts.journalFailure(failure))),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return NightCard(
      leading: const Envelope(size: 72),
      title: texts.letterArrived,
      help: texts.letterArrivedHelp(texts.longDate(letter.writtenOn, today)),
      onTap: () => unawaited(_open(context)),
    );
  }
}

/// Una sola vez: «Ver» o «Ahora no».
class _GoldenCard extends StatelessWidget {
  const _GoldenCard({
    required this.mood,
    required this.title,
    required this.help,
    required this.route,
  });

  final Mood mood;
  final String title;
  final String help;
  final String route;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<OfferCubit>();
    return Card(
      color: celebrationTint(context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                MoodSun(mood, size: 56),
                const SizedBox(width: 12),
                Expanded(child: CardTitles(title, help)),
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
                    unawaited(context.push(route));
                    unawaited(cubit.answered());
                  },
                  child: Text(texts.see),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
