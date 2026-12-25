import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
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
      TodayReady(:final plan) => plan,
      _ => null,
    };
    return Sunrise(
      progress: plan?.progress ?? 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          // El texto queda sobre el cielo, nunca sobre las montañas (S-25).
          padding: const EdgeInsets.fromLTRB(18, 4, 4, 96),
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
                    if (plan != null && plan.total > 0)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          plan.isComplete
                              ? texts.allDone
                              : texts.progress(plan.done, plan.total),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                  ],
                ),
              ),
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
        _Message(texts.noGoals),
        SliverToBoxAdapter(
          child: Center(
            child: FilledButton(
              onPressed: () => context.push(Routes.newGoal),
              child: Text(texts.writeFirstGoal),
            ),
          ),
        ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.state});

  final TodayReady state;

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
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<TodayBloc>();
    final plan = state.plan;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: WeekStrip(
              week: state.week,
              selected: plan.date,
              onSelected: (date) => bloc.add(DaySelected(date)),
            ),
          ),
        ),
        if (!state.isToday)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                DateFormat.MMMMEEEEd(texts.localeName)
                    .format(plan.date.midnight),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        if (plan.sections.isEmpty) _Message(texts.noGoalsThatDay),
        for (final section in plan.sections)
          SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
                  child: Semantics(
                    header: true,
                    child: Text(
                      texts.dayPart(section.part),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: section.goals.length,
                itemBuilder: (context, index) {
                  final goal = section.goals[index];
                  return GoalTile(
                    key: ValueKey(goal.goal.id),
                    goal: goal,
                    date: plan.date,
                    today: state.today,
                    onToggle: () => bloc.add(GoalToggled(goal.goal.id)),
                    onOpen: () => _open(context, goal.goal.id),
                  );
                },
              ),
            ],
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}
