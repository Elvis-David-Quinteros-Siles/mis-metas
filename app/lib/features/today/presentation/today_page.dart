import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/onboarding/presentation/guide_cubit.dart';
import 'package:mismetas/features/reminders/presentation/reminders_page.dart';
import 'package:mismetas/features/sync/presentation/sync_cubit.dart';
import 'package:mismetas/features/sync/presentation/sync_indicator.dart';
import 'package:mismetas/features/today/domain/day_plan.dart';
import 'package:mismetas/features/today/presentation/goal_tile.dart';
import 'package:mismetas/features/today/presentation/sunrise.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';
import 'package:mismetas/features/today/presentation/week_strip.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  late final _lifecycle = AppLifecycleListener(
    onResume: () => context.read<TodayBloc>().add(const TodayResumed()),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton(
      tooltip: AppLocalizations.of(context).newGoal,
      onPressed: () => context.push(Routes.newGoal),
      child: const Icon(Icons.add),
    ),
    body: MultiBlocListener(
      listeners: [
        // Si la persona ya está en otra pantalla, no se la interrumpe.
        BlocListener<GuideCubit, bool>(
          listener: (context, _) {
            if (ModalRoute.of(context)?.isCurrent ?? false) {
              unawaited(context.push(Routes.ideas));
            }
          },
        ),
        BlocListener<TodayBloc, TodayState>(
          listenWhen: (_, state) =>
              state is TodayReady && state.failure != null,
          listener: (context, _) => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).notSaved)),
          ),
        ),
        BlocListener<TodayBloc, TodayState>(
          listenWhen: _isMark,
          listener: (_, state) => (state as TodayReady).plan.isComplete
              ? HapticFeedback.mediumImpact()
              : HapticFeedback.lightImpact(),
        ),
      ],
      child: BlocBuilder<TodayBloc, TodayState>(
        builder: (context, state) => CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _Header(state: state)),
            switch (state) {
              TodayLoading() => const SliverToBoxAdapter(),
              TodayEmpty() => const _NoGoals(),
              TodayError() => _Message(AppLocalizations.of(context).loadFailed),
              TodayReady(:final suggestion?) => _WelcomeBack(
                state: state,
                suggestion: suggestion,
              ),
              TodayReady() => _Day(state: state),
            },
          ],
        ),
      ),
    ),
  );

  /// Cambió lo cumplido del mismo día: la persona acaba de marcar.
  static bool _isMark(TodayState before, TodayState after) =>
      before is TodayReady &&
      after is TodayReady &&
      before.plan.date == after.plan.date &&
      before.plan.total == after.plan.total &&
      before.plan.done != after.plan.done;
}

class _Header extends StatelessWidget {
  const _Header({required this.state});

  final TodayState state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final plan = switch (state) {
      // Al volver no se cuentan las metas: se empieza con una.
      TodayReady(:final plan, suggestion: null) => plan,
      _ => null,
    };
    return Sunrise(
      progress: plan?.progress ?? 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          // El texto queda sobre el cielo, nunca sobre las montañas (S-25). El
          // avance puede acercarse más: lleva su propio fondo.
          padding: const EdgeInsets.fromLTRB(18, 4, 4, Sunrise.compact - 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        texts.todayTitle,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    if (plan != null)
                      Text(
                        DateFormat.MMMMEEEEd(texts.localeName)
                            .format(plan.date.midnight),
                        style: theme.textTheme.bodyMedium,
                      ),
                    if (plan != null && plan.total > 0) ...[
                      const SizedBox(height: 8),
                      _Progress(plan),
                    ],
                  ],
                ),
              ),
              const SyncIndicator(),
              IconButton(
                tooltip: texts.settingsTitle,
                icon: const Icon(Icons.settings_outlined),
                color: theme.colorScheme.onSurface,
                onPressed: () => context.push(Routes.settings),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «1 de 3» o «¡Cumpliste todo!», legible sobre cualquier parte del cielo.
class _Progress extends StatelessWidget {
  const _Progress(this.plan);

  final DayPlan plan;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              plan.isComplete ? Icons.check_circle : Icons.wb_twilight,
              size: 22,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  plan.isComplete
                      ? texts.allDone
                      : texts.progress(plan.done, plan.total),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}

class _NoGoals extends StatelessWidget {
  const _NoGoals();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return SliverMainAxisGroup(
      slivers: [
        const SliverToBoxAdapter(child: _NoGoalsIcon()),
        BlocBuilder<SyncCubit, SyncState>(
          builder: (context, sync) => _Message(
            sync is SyncDownloading ? texts.searchingGoals : texts.noGoals,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                FilledButton(
                  onPressed: () => context.push(Routes.newGoal),
                  child: Text(
                    texts.writeFirstGoal,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(texts.helpMeChoose),
                  onPressed: () => context.push(Routes.ideas),
                ),
                // Para que «+» no tape el botón con letra grande.
                const SizedBox(height: 96),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _NoGoalsIcon extends StatelessWidget {
  const _NoGoalsIcon();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: CircleAvatar(
          radius: 44,
          backgroundColor: colors.primaryContainer,
          child: Icon(Icons.flag_outlined, size: 44, color: colors.primary),
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.state});

  final TodayReady state;

  Widget _tile(BuildContext context, TrackedGoal goal) =>
      _GoalRow(goal: goal, date: state.plan.date, today: state.today);

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<TodayBloc>();
    final plan = state.plan;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 12),
            child: WeekStrip(
              week: state.week,
              selected: plan.date,
              onSelected: (date) => bloc.add(DaySelected(date)),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: ReminderOffer()),
        if (plan.total == 0) _Message(texts.noGoalsThatDay),
        SliverList.builder(
          itemCount: plan.rescue.length,
          itemBuilder: (context, index) => _tile(context, plan.rescue[index]),
        ),
        for (final section in plan.sections)
          SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                  child: Semantics(
                    header: true,
                    child: Row(
                      children: [
                        Icon(
                          switch (section.part) {
                            DayPart.morning => Icons.wb_twilight,
                            DayPart.afternoon => Icons.wb_sunny_outlined,
                            DayPart.night => Icons.nightlight_outlined,
                            DayPart.anytime => Icons.schedule,
                          },
                          size: 20,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            texts.dayPart(section.part),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: section.goals.length,
                itemBuilder: (context, index) =>
                    _tile(context, section.goals[index]),
              ),
            ],
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  _GoalRow({required this.goal, required this.date, required this.today})
    : super(key: ValueKey(goal.goal.id));

  final TrackedGoal goal;
  final LocalDate date;
  final LocalDate today;

  /// Abre el detalle. Si se pidió borrar, ofrece «Deshacer» (RF-08.1).
  static Future<void> _open(BuildContext context, String id) async {
    final texts = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final bloc = context.read<TodayBloc>();
    if (await context.push<bool>(Routes.goal(id)) != true) return;
    bloc.add(GoalDeleted(id));
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(texts.goalDeleted),
          duration: const Duration(seconds: 8),
          // Con un botón, por defecto no se cerraría solo.
          persist: false,
          action: SnackBarAction(
            label: texts.undo,
            onPressed: () => bloc.add(GoalRestored(id)),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TodayBloc>();
    final id = goal.goal.id;
    return GoalTile(
      goal: goal,
      date: date,
      today: today,
      onToggle: () => bloc.add(GoalToggled(id)),
      onMinimal: () => bloc.add(MinimalRecorded(id)),
      onOpen: () => _open(context, id),
    );
  }
}

/// «Qué bueno verte» y una sola meta. Nunca lo que faltó (RF-11).
class _WelcomeBack extends StatelessWidget {
  const _WelcomeBack({required this.state, required this.suggestion});

  final TodayReady state;
  final TrackedGoal suggestion;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return SliverToBoxAdapter(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 32, 18, 16),
            child: Text(
              texts.welcomeBack,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          _GoalRow(goal: suggestion, date: state.today, today: state.today),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () =>
                context.read<TodayBloc>().add(const AllGoalsRequested()),
            child: Text(texts.seeAll),
          ),
          const SizedBox(height: 96),
        ],
      ),
    );
  }
}
