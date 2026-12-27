import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/option_switch.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/core/screen.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/timer/domain/focus_sound.dart';
import 'package:mismetas/features/timer/presentation/focus_sound_cubit.dart';
import 'package:mismetas/features/timer/presentation/timer_actions.dart';
import 'package:mismetas/features/timer/presentation/timer_bloc.dart';

/// Solo la meta, el tiempo y Sol, que sube mientras pasa (RF-21.6).
class FocusPage extends StatefulWidget {
  const FocusPage({super.key});

  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> {
  late final TimerBloc _bloc;
  late final FocusSoundCubit _sound;
  late final AppLifecycleListener _lifecycle;

  /// Se sigue viendo mientras la pantalla se cierra.
  TimerState _shown = const TimerIdle();

  @override
  void initState() {
    super.initState();
    _bloc = context.read<TimerBloc>();
    _sound = context.read<FocusSoundCubit>();
    unawaited(_sound.load());
    _lifecycle = AppLifecycleListener(
      onHide: () => _sound.setVisible(visible: false),
      onShow: () => _sound.setVisible(visible: true),
    );
    _playWith(_bloc.state);
    unawaited(keepScreenOn(on: true));
  }

  void _playWith(TimerState state) => unawaited(
    _sound.setRunning(running: state is TimerActive && !state.timer.isPaused),
  );

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(keepScreenOn(on: false));
    // La marca ya se vio aquí: no hace falta decirlo otra vez en Hoy.
    if (!_bloc.isClosed) _bloc.add(const TimerDismissed());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<TimerBloc, TimerState>(
    listenWhen: (before, after) => before != after,
    listener: (context, state) {
      _playWith(state);
      if (state is TimerIdle &&
          _shown is! TimerIdle &&
          (ModalRoute.of(context)?.isCurrent ?? false)) {
        context.pop();
      }
    },
    builder: (context, state) {
      if (state is! TimerIdle) _shown = state;
      return switch (_shown) {
        TimerIdle() => const Scaffold(),
        final TimerActive active => _Active(active),
        TimerCompleted(:final goal) => _Completed(goal),
      };
    },
  );
}

class _Frame extends StatelessWidget {
  const _Frame({
    required this.stage,
    required this.mood,
    required this.children,
  });

  final int stage;
  final SolMood mood;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final sky = Theme.of(context).extension<SkyColors>()!.stages[stage];
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SolScene(
                    stage: stage,
                    mood: mood,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 280),
                      child: SafeArea(
                        bottom: false,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: BackButton(color: sky.text),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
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

class _GoalName extends StatelessWidget {
  const _GoalName(this.goal);

  final TrackedGoal goal;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      goal.goal.details.text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleMedium,
    ),
  );
}

class _Active extends StatelessWidget {
  const _Active(this.state);

  final TimerActive state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<TimerBloc>();
    final TimerActive(:timer, :goal, :remaining, :asking) = state;
    final done = 1 - remaining.inMilliseconds / timer.duration.inMilliseconds;
    return _Frame(
      stage: 1 + (done * 3.99).floor(),
      mood: timer.isPaused ? SolMood.asleep : SolMood.happy,
      children: [
        _GoalName(goal),
        Semantics(
          label: texts.minutesLeft((remaining.inSeconds / 60).ceil()),
          excludeSemantics: true,
          child: Text(
            clockText(remaining),
            textAlign: TextAlign.center,
            // Ya es muy grande.
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.2),
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 76,
              height: 1.15,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (asking)
          _HowToCount(goal)
        else ...[
          if (state.explainDelay)
            const _MayBeLate()
          else ...[
            const _Sounds(),
            const SizedBox(height: 12),
          ],
          FilledButton.icon(
            icon: Icon(
              timer.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            ),
            label: Text(timer.isPaused ? texts.resumeTimer : texts.pauseTimer),
            onPressed: () => bloc.add(
              timer.isPaused ? const TimerResumed() : const TimerPaused(),
            ),
          ),
          TextButton(
            onPressed: () => bloc.add(const TimerEndRequested()),
            child: Text(texts.endTimer),
          ),
        ],
      ],
    );
  }
}

/// Se terminó antes: decide la persona (RF-21.5).
class _HowToCount extends StatelessWidget {
  const _HowToCount(this.goal);

  final TrackedGoal goal;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<TimerBloc>();
    final minimal = goal.goal.details.minimalVersion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            texts.howToCountTimer,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontVariations: const [FontVariation.weight(800)],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => bloc.add(const TimerCounted(CheckInStatus.done)),
          child: Text(texts.countDone),
        ),
        const SizedBox(height: 8),
        if (minimal != null) ...[
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.primaryContainer,
              foregroundColor: theme.colorScheme.onPrimaryContainer,
            ),
            onPressed: () =>
                bloc.add(const TimerCounted(CheckInStatus.minimal)),
            child: Text(texts.minimalOf(minimal), textAlign: TextAlign.center),
          ),
          const SizedBox(height: 8),
        ],
        TextButton(
          onPressed: () => bloc.add(const TimerCounted(null)),
          child: Text(texts.doNotCount),
        ),
        TextButton(
          onPressed: () => bloc.add(const TimerResumed()),
          child: Text(texts.resumeTimer),
        ),
      ],
    );
  }
}

class _Sounds extends StatelessWidget {
  const _Sounds();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return OptionSwitch(
      options: {
        FocusSound.silence: texts.soundSilence,
        FocusSound.rain: texts.soundRain,
        FocusSound.sea: texts.soundSea,
      },
      selected: context.watch<FocusSoundCubit>().state,
      onSelected: (sound) =>
          unawaited(context.read<FocusSoundCubit>().choose(sound)),
    );
  }
}

class _MayBeLate extends StatelessWidget {
  const _MayBeLate();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    void answer({required bool allow}) =>
        context.read<TimerBloc>().add(TimerDelayAnswered(allow: allow));
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            children: [
              Text(
                texts.timerMayBeLate,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => answer(allow: false),
                    child: Text(texts.notNow),
                  ),
                  TextButton(
                    onPressed: () => answer(allow: true),
                    child: Text(texts.allowExact),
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

class _Completed extends StatelessWidget {
  const _Completed(this.goal);

  final TrackedGoal goal;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<TimerBloc>();
    return _Frame(
      stage: 5,
      mood: SolMood.party,
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            texts.timerEnd,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(height: 1.2),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          texts.timerDone(goal.goal.details.text),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => bloc.add(const TimerDismissed()),
          child: Text(texts.done),
        ),
        TextButton(
          onPressed: () => bloc.add(const TimerUndone()),
          child: Text(texts.undo),
        ),
      ],
    );
  }
}
