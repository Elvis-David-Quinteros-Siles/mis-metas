import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/features/journal/domain/day_note.dart';
import 'package:mismetas/features/journal/presentation/envelope.dart';
import 'package:mismetas/features/journal/presentation/mood_sun.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/presentation/month_texts.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Abre la revisión de [month] desde «Tu mes».
class ReviewEntry extends StatelessWidget {
  const ReviewEntry(this.month, {super.key});

  final Month month;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return EntryCard(
      leading: const MoodSun(Mood.happy, size: 56),
      title: texts.howWasMonth(texts.monthOnly(month)),
      help: texts.howWasMonthHelp,
      color: celebrationTint(context),
      onTap: () => unawaited(context.push(Routes.review(month))),
    );
  }
}

/// Abre el resumen de [year] (RF-34.6).
class YearEntry extends StatelessWidget {
  const YearEntry(this.year, {required this.isOver, super.key});

  final int year;
  final bool isOver;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return EntryCard(
      leading: const MoodSun(Mood.radiant, size: 56),
      title: isOver ? texts.yearWas('$year') : texts.yearGoes('$year'),
      help: texts.yearHelp,
      color: celebrationTint(context),
      onTap: () => unawaited(context.push(Routes.year(year))),
    );
  }
}

/// Abre las cartas, «Lo logré» y las notas (S-153).
class MemoriesEntry extends StatelessWidget {
  const MemoriesEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return EntryCard(
      leading: const Envelope(size: 56),
      title: texts.memories,
      help: texts.memoriesHelp,
      onTap: () => unawaited(context.push(Routes.memories)),
    );
  }
}

/// Una tarjeta que lleva a otra pantalla.
class EntryCard extends StatelessWidget {
  const EntryCard({
    required this.leading,
    required this.title,
    required this.help,
    required this.onTap,
    this.color,
    super.key,
  });

  final Widget leading;
  final String title;
  final String help;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: Card(
        color: color,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(child: CardTitles(title, help)),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class CardTitles extends StatelessWidget {
  const CardTitles(this.title, this.help, {super.key});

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

/// Lado a lado; con letra grande, una debajo de otra.
class Figures extends StatelessWidget {
  const Figures(this.figures, {super.key});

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

class Figure extends StatelessWidget {
  const Figure(
    this.icon,
    this.count,
    this.label, {
    required this.color,
    super.key,
  });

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

class TitledCard extends StatelessWidget {
  const TitledCard(this.title, {required this.child, super.key});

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
