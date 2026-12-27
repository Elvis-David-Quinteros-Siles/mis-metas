import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/settings/presentation/phrase_cubit.dart';

/// La misma durante todo el día y distinta al siguiente (RF-22.3).
String phraseOf(AppLocalizations texts, LocalDate date) {
  final phrases = texts.dailyPhrases.split('\n');
  final day = LocalDate.parse('2026-01-01').daysUntil(date);
  return phrases[day % phrases.length];
}

/// Una frase breve sobre las metas de hoy. Se apaga en Ajustes.
class DailyPhrase extends StatelessWidget {
  const DailyPhrase(this.date, {super.key});

  final LocalDate date;

  @override
  Widget build(BuildContext context) {
    if (!context.watch<PhraseCubit>().state) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
      child: Text(
        phraseOf(AppLocalizations.of(context), date),
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium?.copyWith(
          fontFamily: 'Baloo 2',
          fontSize: 18,
          height: 1.25,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
