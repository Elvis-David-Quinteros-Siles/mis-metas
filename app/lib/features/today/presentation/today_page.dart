import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/bottom_bar.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/onboarding/presentation/guide_cubit.dart';
import 'package:mismetas/features/reminders/presentation/reminders_page.dart';
import 'package:mismetas/features/sync/presentation/sync_cubit.dart';
import 'package:mismetas/features/sync/presentation/sync_indicator.dart';
import 'package:mismetas/features/today/presentation/goal_tile.dart';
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
    floatingActionButton: const NewGoalButton(),
    floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    bottomNavigationBar: const BottomBar(MainTab.today),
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
            if (state is TodayEmpty)
              const _NoGoals()
            else
              SliverToBoxAdapter(child: _Header(state: state)),
            switch (state) {
              TodayLoading() || TodayEmpty() => const SliverToBoxAdapter(),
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
    final returning = switch (state) {
      TodayReady(suggestion: _?) => true,
      _ => false,
    };
    final done = plan?.done ?? 0;
    final total = plan?.total ?? 0;
    final stage = returning ? 5 : solStage(done, total);
    final cheer = switch (state) {
      TodayReady(isToday: true) when total > 0 => _cheer(texts, done, total),
      _ => null,
    };
    final color = theme.extension<SkyColors>()!.stages[stage].text;
    return SolScene(
      stage: stage,
      mood: returning ? SolMood.greeting : solMood(done, total),
      place: SolPlace.corner,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Padding(
              // A la derecha va Sol; abajo, las montañas. La frase puede ir
              // sobre ellas porque lleva su propio fondo (S-25).
              padding: const EdgeInsets.fromLTRB(20, 4, 140, 44),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 156,
                  minWidth: double.infinity,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        plan != null && plan.isComplete
                            ? texts.sunnyDay
                            : texts.todayTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: color,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (plan != null)
                      Text(
                        DateFormat.MMMMEEEEd(texts.localeName)
                            .format(plan.date.midnight),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (total > 0) _Count(done, total, color),
                    if (cheer != null) _Bubble(cheer),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SyncIndicator(color: color),
                    IconButton(
                      tooltip: texts.settingsTitle,
                      icon: const Icon(Icons.settings_outlined),
                      color: color,
                      onPressed: () => context.push(Routes.settings),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _cheer(AppLocalizations texts, int done, int total) {
    if (done == 0) return texts.cheerStart;
    if (done == total) return texts.cheerAll;
    if (done == 1) return texts.cheerFirst;
    return done * 2 > total ? texts.cheerMost : texts.cheerSome;
  }
}

/// «2 de 5», con lo cumplido en grande.
class _Count extends StatelessWidget {
  const _Count(this.done, this.total, this.color);

  final int done;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$done',
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontSize: 48,
                height: 1.3,
              ),
            ),
            TextSpan(
              text: ' ${AppLocalizations.of(context).ofTotal(total)}',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontVariations: const [FontVariation.weight(800)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lo que dice Sol.
class _Bubble extends StatelessWidget {
  const _Bubble(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      // La frase anterior se va sin ocupar sitio.
      layoutBuilder: (current, _) => current!,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
        alignment: Alignment.bottomRight,
        child: child,
      ),
      child: DecoratedBox(
        key: ValueKey(text),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: const BorderRadius.all(Radius.circular(18))
              .copyWith(bottomRight: const Radius.circular(4)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 16,
              height: 1.25,
              fontWeight: FontWeight.w700,
              fontVariations: const [FontVariation.weight(700)],
            ),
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

/// De noche y con Sol dormido, hasta que haya una meta.
class _NoGoals extends StatelessWidget {
  const _NoGoals();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final night = theme.extension<SkyColors>()!.stages.first;
    return SliverFillRemaining(
      hasScrollBody: false,
      child: ColoredBox(
        color: night.near,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SolScene(
                stage: 0,
                mood: SolMood.asleep,
                sheet: false,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 340),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 4, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                texts.todayTitle,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: night.text,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ),
                          SyncIndicator(color: night.text),
                          IconButton(
                            tooltip: texts.settingsTitle,
                            icon: const Icon(Icons.settings_outlined),
                            color: night.text,
                            onPressed: () => context.push(Routes.settings),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: BlocBuilder<SyncCubit, SyncState>(
                builder: (context, sync) => Text(
                  sync is SyncDownloading
                      ? texts.searchingGoals
                      : texts.noGoals,
                  textAlign: TextAlign.center,
                  style: theme.appBarTheme.titleTextStyle?.copyWith(
                    color: night.text,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC83D),
                  foregroundColor: const Color(0xFF3A1440),
                ),
                onPressed: () => context.push(Routes.newGoal),
                child: Text(texts.writeFirstGoal, textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: night.text),
                icon: const Icon(Icons.auto_awesome),
                label: Text(texts.helpMeChoose),
                onPressed: () => context.push(Routes.ideas),
              ),
            ),
            // Para que «+» no tape el botón con letra grande.
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.state});

  final TodayReady state;

  Widget _tile(BuildContext context, TrackedGoal goal) => _GoalRow(
    goal: goal,
    order: state.order.indexOf(goal.goal.id),
    date: state.plan.date,
    today: state.today,
  );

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
        const SliverToBoxAdapter(child: SizedBox(height: 56)),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  _GoalRow({
    required this.goal,
    required this.order,
    required this.date,
    required this.today,
  }) : super(key: ValueKey(goal.goal.id));

  final TrackedGoal goal;
  final int order;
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
      order: order,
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
          _GoalRow(
            goal: suggestion,
            order: state.order.indexOf(suggestion.goal.id),
            date: state.today,
            today: state.today,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () =>
                context.read<TodayBloc>().add(const AllGoalsRequested()),
            child: Text(texts.seeAll),
          ),
          const SizedBox(height: 56),
        ],
      ),
    );
  }
}
