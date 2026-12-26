import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_bloc.dart';
import 'package:mismetas/features/coach/presentation/coach_texts.dart';

class CoachWaiting extends StatelessWidget {
  const CoachWaiting({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            AppLocalizations.of(context).coachThinking,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}

/// Un mensaje con su ícono, que el lector de pantalla anuncia.
class CoachMessage extends StatelessWidget {
  const CoachMessage(this.text, {required this.icon, super.key});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        const SizedBox(height: 16),
        CircleAvatar(
          radius: 36,
          backgroundColor: colors.primaryContainer,
          child: Icon(icon, size: 36, color: colors.primary),
        ),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(text, textAlign: TextAlign.center),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class CoachFailureMessage extends StatelessWidget {
  const CoachFailureMessage(this.failure, {super.key});

  final CoachFailure failure;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CoachMessage(
          texts.coachFailure(failure),
          icon: Icons.lightbulb_outline,
        ),
        if (failure.canRetry)
          OutlinedButton(
            onPressed: () =>
                context.read<CoachBloc>().add(const CoachRetried()),
            child: Text(texts.retry),
          ),
      ],
    );
  }
}

/// Una línea con ícono dentro de una propuesta.
class ProposalDetail extends StatelessWidget {
  const ProposalDetail(this.icon, this.text, {required this.label, super.key});

  final IconData icon;
  final String text;

  /// Qué es, para el lector de pantalla.
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 20, color: color, semanticLabel: label),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color)),
          ),
        ],
      ),
    );
  }
}
