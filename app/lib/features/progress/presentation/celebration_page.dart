import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/progress/domain/plant.dart';
import 'package:mismetas/features/progress/presentation/plant_painter.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';
import 'package:mismetas/features/progress/presentation/progress_sheets.dart';
import 'package:mismetas/features/progress/presentation/progress_widgets.dart';

/// Un logro o un reto cumplido. Se cierra con un toque (RF-18.4, RF-19.5).
class CelebrationPage extends StatefulWidget {
  const CelebrationPage({super.key});

  @override
  State<CelebrationPage> createState() => _CelebrationPageState();
}

class _CelebrationPageState extends State<CelebrationPage> {
  /// Se sigue viendo mientras la pantalla se cierra.
  Celebration? _shown;

  void _next() {
    final cubit = context.read<ProgressCubit>();
    if (cubit.state.celebrations.length > 1) {
      cubit.celebrationSeen();
    } else {
      context.pop();
    }
  }

  void _seePlant() {
    context.read<ProgressCubit>().celebrationsClosed();
    context.pushReplacement(Routes.plant);
  }

  Future<void> _another(String goalId) async {
    if (await showChallengeSheet(context, goalId) && mounted) _next();
  }

  @override
  Widget build(BuildContext context) {
    final ProgressState(:progress, :celebrations) = context
        .watch<ProgressCubit>()
        .state;
    final celebration = _shown = celebrations.firstOrNull ?? _shown;
    if (celebration == null) return const Scaffold();
    final texts = AppLocalizations.of(context);
    final goal = progress.goal(celebration.goalId)?.goal.details.text;
    final (title, help, reward) = switch (celebration) {
      AchievementCelebration(:final achievement) => (
        texts.achievementCelebration(achievement.milestone),
        texts.plantGrows,
        progress.rewardOf(achievement),
      ),
      ChallengeCelebration(:final challenge) => (
        texts.challengeDone,
        texts.challengeDoneHelp(challenge.days),
        progress.rewardOfChallenge(challenge.id),
      ),
      RampCelebration(:final measure) => (
        texts.rampFinished(texts.valueText(measure)),
        texts.rampFinishedHelp,
        null,
      ),
    };
    final theme = Theme.of(context);
    final soft = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) context.read<ProgressCubit>().celebrationsClosed();
      },
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Scene(progress.plant.stage, key: ValueKey(celebration)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          liveRegion: true,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              height: 42 / 34,
                            ),
                          ),
                        ),
                        if (goal != null)
                          Text(
                            goal,
                            textAlign: TextAlign.center,
                            style: strong(theme.textTheme.bodyMedium),
                          ),
                        Text(help, textAlign: TextAlign.center, style: soft),
                        if (reward != null) ...[
                          const SizedBox(height: 16),
                          RewardBox(reward.text),
                        ],
                      ],
                    ),
                  ),
                  const Spacer(),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: switch (celebration) {
                          AchievementCelebration() => [
                            FilledButton(
                              onPressed: _next,
                              child: Text(texts.keepGoing),
                            ),
                            if (celebrations.length < 2)
                              TextButton(
                                onPressed: _seePlant,
                                child: Text(texts.seePlant),
                              ),
                          ],
                          RampCelebration() => [
                            FilledButton(
                              onPressed: _next,
                              child: Text(texts.keepGoing),
                            ),
                          ],
                          ChallengeCelebration(:final goalId) => [
                            // Si la meta ya no está, no hay otro reto posible.
                            if (goal != null)
                              FilledButton(
                                onPressed: () => unawaited(_another(goalId)),
                                child: Text(texts.anotherChallenge),
                              ),
                            TextButton(
                              onPressed: _next,
                              child: Text(texts.withoutChallenge),
                            ),
                          ],
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La planta crece una vez al entrar, con Sol de fiesta.
class _Scene extends StatelessWidget {
  const _Scene(this.stage, {super.key});

  final PlantStage stage;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Entero: con medio píxel se ve una línea bajo el paisaje.
    final height = min(420, size.height * 0.52).floorToDouble();
    // La copa más grande deja sitio a Sol.
    final scale = min(
      height * 0.78 / PlantPainter.tallest,
      size.width * 0.6 / PlantPainter.widest,
    );
    return SolScene(
      stage: 5,
      mood: SolMood.party,
      place: SolPlace.corner,
      child: SizedBox(
        height: height,
        child: RepaintBoundary(
          child: TweenAnimationBuilder(
            tween: Tween<double>(begin: 0.7, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (context, growth, _) => CustomPaint(
              painter: PlantPainter(
                stage,
                scale: scale * growth,
                base: Offset(size.width * 0.34, height * 0.88),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
