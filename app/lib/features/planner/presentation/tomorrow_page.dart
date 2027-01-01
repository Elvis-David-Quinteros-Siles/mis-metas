import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/domain/planner_use_cases.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';
import 'package:mismetas/features/planner/presentation/task_widgets.dart';
import 'package:mismetas/features/planner/presentation/tomorrow_cubit.dart';
import 'package:mismetas/features/today/domain/day_view.dart';

/// La entrada a «Preparar mañana».
class TomorrowCard extends StatelessWidget {
  const TomorrowCard({required this.chosen, super.key});

  /// Cuántas cosas ya eligió.
  final int chosen;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return NightCard(
      title: texts.prepareTomorrow,
      help: chosen == 0
          ? texts.prepareTomorrowHelp
          : texts.preparedTomorrow(chosen),
      onTap: () => unawaited(context.push(Routes.tomorrow)),
    );
  }
}

/// Lleva a algo de la noche, con Sol dormido.
class NightCard extends StatelessWidget {
  const NightCard({
    required this.title,
    required this.help,
    required this.onTap,
    this.leading,
    super.key,
  });

  final String title;
  final String help;
  final VoidCallback onTap;

  /// Si no, Sol dormido.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final night = theme.extension<SkyColors>()!.stages.first;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: night.sky,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
              child: Row(
                children: [
                  leading ??
                      const SolScene(
                        stage: 0,
                        mood: SolMood.asleep,
                        place: SolPlace.alone,
                        child: SizedBox.square(dimension: 64),
                      ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: bold(theme.textTheme.bodyMedium)
                              ?.copyWith(color: night.text, fontSize: 18),
                        ),
                        Text(
                          help,
                          style: soft(context)?.copyWith(color: night.text),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: night.text),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TomorrowPage extends StatelessWidget {
  const TomorrowPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<TomorrowCubit, TomorrowState>(
      builder: (context, state) => switch (state) {
        TomorrowLoading() => const SizedBox.shrink(),
        TomorrowError() => SafeArea(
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
        final TomorrowReady ready => _Body(ready),
      },
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body(this.state);

  final TomorrowReady state;

  Future<void> _change(
    BuildContext context,
    Future<PlannerResult>? change,
  ) async {
    if (change != null) await savedOrTold(context, change);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cubit = context.read<TomorrowCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _Header(
                state,
                onRemove: (thing) =>
                    unawaited(_change(context, cubit.remove(thing))),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        state.isFull
                            ? texts.threeChosen
                            : state.others.isEmpty
                            ? texts.nothingTomorrow
                            : texts.alsoTomorrow,
                        style: bold(
                          theme.textTheme.bodyMedium,
                        )?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final thing in state.others)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _Option(
                          thing,
                          onChoose: state.isFull
                              ? null
                              : () => unawaited(
                                  _change(context, cubit.choose(thing)),
                                ),
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: Text(texts.addTask),
                        onPressed: () => unawaited(
                          addTask(context, today: state.today, day: state.date),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: FilledButton(
              onPressed: () => context.pop(),
              child: Text(texts.readyToRest, textAlign: TextAlign.center),
            ),
          ),
        ),
      ],
    );
  }
}

String _textOf(FirstThing thing) => switch (thing) {
  FirstGoal(:final goal) => goal.goal.details.text,
  FirstEntry(:final entry) => entry.text,
};

/// De noche, con los tres lugares.
class _Header extends StatelessWidget {
  const _Header(this.state, {required this.onRemove});

  final TomorrowReady state;
  final ValueChanged<FirstThing> onRemove;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final night = theme.extension<SkyColors>()!.stages.first;
    return DecoratedBox(
      decoration: BoxDecoration(color: night.sky),
      child: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(4),
                            child: BackButton(color: night.text),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SceneTitle(
                                  texts.prepareTomorrow,
                                  color: night.text,
                                ),
                                Text(
                                  texts.weekdayDate(state.date),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: night.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(0, 8, 14, 0),
                      child: SolScene(
                        stage: 0,
                        mood: SolMood.asleep,
                        place: SolPlace.alone,
                        child: SizedBox.square(dimension: 104),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 44),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Text(
                        texts.firstTomorrow,
                        style: bold(theme.textTheme.bodyMedium)
                            ?.copyWith(color: night.text),
                      ),
                      for (var i = 0; i < DayFocus.maxItems; i++)
                        _Slot(
                          i + 1,
                          thing: state.chosen.elementAtOrNull(i),
                          night: night,
                          onRemove: onRemove,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // La hoja de abajo empieza redondeada.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 24,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot(
    this.number, {
    required this.thing,
    required this.night,
    required this.onRemove,
  });

  final int number;
  final FirstThing? thing;
  final SkyStage night;
  final ValueChanged<FirstThing> onRemove;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final thing = this.thing;
    final isEmpty = thing == null;
    final text = isEmpty ? texts.chooseFromList : _textOf(thing);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isEmpty
            ? Color.alphaBlend(night.text.withValues(alpha: 0.1), night.sky)
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isEmpty
              ? night.text.withValues(alpha: 0.6)
              : colors.surfaceContainerLow,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            const SizedBox(width: 12),
            ExcludeSemantics(
              child: PathNode(
                size: 28,
                color: isEmpty ? night.near : colors.primary,
                child: Text(
                  '$number',
                  style: bold(theme.textTheme.bodySmall)?.copyWith(
                    color: isEmpty ? night.text : colors.onPrimary,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isEmpty ? night.text : colors.onSurface,
                  ),
                ),
              ),
            ),
            if (thing != null)
              IconButton(
                tooltip: texts.removeItem(text),
                icon: const Icon(Icons.close, size: 20),
                color: colors.onSurfaceVariant,
                onPressed: () => onRemove(thing),
              ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(this.thing, {required this.onChoose});

  final FirstThing thing;

  /// Nulo si ya están las tres.
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = _textOf(thing);
    return Tooltip(
      message: texts.chooseItem(text),
      child: Card(
        child: InkWell(
          onTap: onChoose,
          child: Semantics(
            button: true,
            enabled: onChoose != null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(text, style: theme.textTheme.bodyMedium),
                          Text(switch (thing) {
                            FirstGoal(:final goal) => texts.itemIsGoal(
                              texts
                                  .dayPart(goal.goal.details.dayPart)
                                  .toLowerCase(),
                            ),
                            FirstEntry(entry: TaskEntry()) => texts.addTaskTile,
                            FirstEntry(entry: StepEntry(:final project)) =>
                              texts.itemIsStep(project.name),
                          }, style: soft(context)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PathNode(
                      color: onChoose == null
                          ? colors.outlineVariant
                          : colors.primaryContainer,
                      child: Icon(
                        Icons.add,
                        size: 22,
                        color: onChoose == null
                            ? colors.onSurfaceVariant
                            : colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
