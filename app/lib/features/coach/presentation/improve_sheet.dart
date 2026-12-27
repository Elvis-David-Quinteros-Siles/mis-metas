import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/injection.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_bloc.dart';
import 'package:mismetas/features/coach/presentation/coach_widgets.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';

/// Devuelve la meta mejorada, o nulo si la persona conserva la suya (RF-10.2).
Future<GoalDraft?> showImproveSheet(BuildContext context, GoalDraft own) =>
    showModalBottomSheet<GoalDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) => BlocProvider(
        create: (_) =>
            getIt<CoachBloc>()..add(ImprovementRequested(own.text, own.why)),
        child: _ImproveSheet(own),
      ),
    );

class _ImproveSheet extends StatelessWidget {
  const _ImproveSheet(this.own);

  final GoalDraft own;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocBuilder<CoachBloc, CoachState>(
      builder: (context, state) {
        final better = switch (state) {
          CoachReady(proposals: [final proposal, ...]) => CoachUseCases.apply(
            proposal.draft,
            own,
          ),
          _ => null,
        };
        final content = SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (better != null) ...[
                  SceneTitle(texts.betterTitle),
                  const SizedBox(height: 12),
                ],
                _Version(texts.yourGoal, own.text),
                const SizedBox(height: 12),
                switch (state) {
                  CoachSupported(:final message) => CoachMessage(message),
                  CoachFailed(:final failure) => CoachFailureMessage(failure),
                  CoachReady() when better != null => _Version(
                    texts.proposedGoal,
                    better.text,
                    isProposal: true,
                    // Solo lo que cambiaría en su meta.
                    cue: better.cue == own.cue ? null : better.cue,
                    minimal: better.minimalVersion == own.minimalVersion
                        ? null
                        : better.minimalVersion,
                  ),
                  _ => const CoachWaiting(),
                },
                const SizedBox(height: 16),
                if (better != null)
                  FilledButton(
                    onPressed: () => Navigator.pop(context, better),
                    child: Text(texts.useThis),
                  ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(texts.keepMine),
                ),
              ],
            ),
          ),
        );
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SolScene(
                stage: 3,
                mood: coachMood(state),
                child: const SizedBox(height: 176, width: double.infinity),
              ),
              content,
            ],
          ),
        );
      },
    );
  }
}

class _Version extends StatelessWidget {
  const _Version(
    this.title,
    this.text, {
    this.cue,
    this.minimal,
    this.isProposal = false,
  });

  final String title;
  final String text;
  final String? cue;
  final String? minimal;
  final bool isProposal;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      color: isProposal ? theme.colorScheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(text, style: theme.textTheme.titleMedium),
            if (cue case final cue?)
              ProposalDetail(Icons.link, cue, label: texts.goalCue),
            if (minimal case final minimal?)
              ProposalDetail(
                Icons.bolt_outlined,
                texts.minimalOf(minimal),
                label: texts.minimalVersion,
              ),
          ],
        ),
      ),
    );
  }
}
