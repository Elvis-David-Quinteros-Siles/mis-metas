import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_actions.dart';
import 'package:mismetas/features/goals/presentation/goal_detail_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_history.dart';
import 'package:mismetas/features/goals/presentation/goal_photo.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/goals/presentation/pause_widgets.dart';
import 'package:mismetas/features/goals/presentation/rhythm_cards.dart';
import 'package:mismetas/features/progress/presentation/challenge_card.dart';
import 'package:mismetas/features/timer/presentation/timer_actions.dart';
import 'package:mismetas/features/timer/presentation/timer_bloc.dart';

/// Al tocar «Borrar» se cierra con `true`: Hoy borra y ofrece «Deshacer».
class GoalDetailPage extends StatelessWidget {
  const GoalDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocConsumer<GoalDetailCubit, GoalDetailState>(
      listener: (context, state) {
        if (state is GoalDetailGone && context.canPop()) context.pop();
      },
      builder: (context, state) => switch (state) {
        GoalDetailLoading() || GoalDetailGone() => const Scaffold(),
        final GoalDetailReady state => Scaffold(
          body: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _Header(state),
              if (state.pause case final pause?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: PauseCard(state.goal.goal, pause, state.today),
                )
              else
                RhythmCards(state),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: GoalHistory(
                  state,
                  challenge: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      if (state.goal.bestHour case final hour?)
                        _BestHour(hour, state.history.order),
                      GoalChallenge(
                        goal: state.goal,
                        order: state.history.order,
                      ),
                    ],
                  ),
                ),
              ),
              if (state.goal.goal.details.quitting)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: AchievedToday(state),
                ),
              if (state.goal.goal.details.measure case Minutes(:final minutes)
                  when state.pause == null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: _StartTimer(state.goal, minutes),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: GoalActions(goal: state.goal, today: state.today),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: _About(state.goal),
              ),
              const SizedBox(height: 24),
              if (state.pause == null)
                Center(
                  child: TextButton.icon(
                    icon: const Icon(Icons.pause),
                    label: Text(texts.pause),
                    onPressed: () =>
                        pauseGoal(context, state.goal.goal, state.today),
                  ),
                ),
              Center(
                child: TextButton(
                  onPressed: () => context.pop(true),
                  child: Text(texts.deleteGoal),
                ),
              ),
            ],
          ),
        ),
      },
    );
  }
}

/// El nombre y cuánto se avanzó desde el principio (RF-17.1).
class _Header extends StatelessWidget {
  const _Header(this.state);

  final GoalDetailReady state;

  static const _stage = 1;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = theme.extension<SkyColors>()!.stages[_stage].text;
    final goal = state.goal;
    final days = goal.fulfilledDays;
    return SolScene(
      stage: _stage,
      mood: goal.streak(state.today) > 0 ? SolMood.happy : SolMood.greeting,
      place: SolPlace.corner,
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 190),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    BackButton(color: color),
                    IconButton(
                      tooltip: texts.edit,
                      icon: const Icon(Icons.edit_outlined),
                      color: color,
                      onPressed: () =>
                          context.push(Routes.editGoal(goal.goal.id)),
                    ),
                  ],
                ),
              ),
              Padding(
                // A la derecha va Sol; abajo, las montañas.
                padding: const EdgeInsets.fromLTRB(20, 0, 144, 76),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SceneTitle(goal.goal.details.text, color: color),
                    const SizedBox(height: 2),
                    Text(
                      state.pause != null
                          ? texts.pausedGoals
                          : goal.goal.details.quitting
                          ? texts.quitHabit
                          : goal.goal.rhythmOn(state.today).isWeekly
                          ? texts.rhythmText(goal.goal.rhythmOn(state.today))
                          : days == 0
                          ? texts.noHistory
                          : texts.fulfilledDays(days),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: color,
                        fontSize: 15,
                        height: 20 / 15,
                        fontWeight: FontWeight.w700,
                        fontVariations: const [FontVariation.weight(700)],
                      ),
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

/// La franja de dos horas en que más se cumple (RF-33.1).
class _BestHour extends StatelessWidget {
  const _BestHour(this.hour, this.order);

  final int hour;
  final int order;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = theme.extension<GoalColors>()!;
    final soft = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontSize: 14,
      height: 20 / 14,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: palette.accent(max(0, order)),
              child: Icon(Icons.schedule, color: palette.onAccent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(texts.bestHour, style: soft),
                  SceneTitle(texts.bestHours(hour), size: 20),
                  Text(texts.bestHourHelp, style: soft),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// También se puede empezar desde aquí (RF-21.2).
class _StartTimer extends StatelessWidget {
  const _StartTimer(this.goal, this.minutes);

  final TrackedGoal goal;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final isRunning = context.select(
      (TimerBloc bloc) => switch (bloc.state) {
        TimerActive(goal: final running) => running.goal.id == goal.goal.id,
        _ => false,
      },
    );
    return FilledButton.icon(
      icon: Icon(isRunning ? Icons.timer_outlined : Icons.play_arrow_rounded),
      label: Text(isRunning ? texts.seeTimer : texts.startMinutes(minutes)),
      onPressed: () => openTimer(context, goal),
    );
  }
}

class _About extends StatelessWidget {
  const _About(this.goal);

  final TrackedGoal goal;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final details = goal.goal.details;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (details.why case final why?) ...[
          SceneTitle(texts.quoted(why), size: 22),
          const SizedBox(height: 12),
        ],
        if (details.photoId case final id?) ...[
          GoalPhoto(id, label: texts.photoOf(details.text)),
          const SizedBox(height: 12),
        ],
        if (context
                .watch<AreasCubit>()
                .state
                .areas
                .where((a) => a.id == details.areaId)
                .firstOrNull
            case final area?)
          _Fact(
            icon: areaIcon(area.style),
            label: texts.filterArea,
            value: texts.areaName(area),
          ),
        for (final (icon, label, value) in [
          if (details.measure case final measure?)
            (
              measure is Minutes ? Icons.timer_outlined : Icons.numbers_rounded,
              measure is Minutes ? texts.countTime : texts.countAmount,
              texts.measureText(measure),
            ),
          (Icons.link, texts.goalRoutine, details.cue),
          (Icons.bolt_outlined, texts.onHardDays, details.minimalVersion),
          (
            Icons.event_outlined,
            texts.yourDays,
            '${texts.rhythmText(goal.goal.plannedRhythm)}'
                ' · ${texts.dayPart(details.dayPart)}',
          ),
        ])
          if (value != null) _Fact(icon: icon, label: label, value: value),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: colors.primaryContainer,
            child: Icon(icon, color: colors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontSize: 14,
                    height: 20 / 14,
                  ),
                ),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation.weight(800)],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
