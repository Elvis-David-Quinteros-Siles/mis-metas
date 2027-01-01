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
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/companion/presentation/day_order_cubit.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/journal/presentation/close_day_card.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/skip_reason_sheet.dart';
import 'package:mismetas/features/month/presentation/review_cards.dart';
import 'package:mismetas/features/month/presentation/review_offer_cubit.dart';
import 'package:mismetas/features/onboarding/presentation/guide_cubit.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/progress/presentation/plant_cards.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';
import 'package:mismetas/features/reminders/presentation/reminders_page.dart';
import 'package:mismetas/features/sync/presentation/sync_cubit.dart';
import 'package:mismetas/features/sync/presentation/sync_indicator.dart';
import 'package:mismetas/features/timer/presentation/timer_actions.dart';
import 'package:mismetas/features/timer/presentation/timer_bloc.dart';
import 'package:mismetas/features/today/domain/day_view.dart';
import 'package:mismetas/features/today/presentation/amount_sheet.dart';
import 'package:mismetas/features/today/presentation/daily_phrase.dart';
import 'package:mismetas/features/today/presentation/goal_tile.dart';
import 'package:mismetas/features/today/presentation/day_plans.dart';
import 'package:mismetas/features/today/presentation/hard_day_sheet.dart';
import 'package:mismetas/features/today/presentation/off_goal_tile.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';
import 'package:mismetas/features/today/presentation/week_strip.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      context.read<TodayBloc>().add(const TodayResumed());
      context.read<PlannerCubit>().refresh();
      context.read<ReviewOfferCubit>().refresh();
    },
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
    floatingActionButton: const AddButton(),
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
          listenWhen: (before, after) =>
              before is TodayReady &&
              after is TodayReady &&
              before.today == after.today &&
              !before.restsTomorrow &&
              after.restsTomorrow,
          listener: (context, _) => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).restTomorrowDone),
            ),
          ),
        ),
        BlocListener<TodayBloc, TodayState>(
          listenWhen: (_, state) => state is TodayReady && state.raised != null,
          listener: (context, state) {
            final raised = (state as TodayReady).raised!;
            if (raised.isFinal) {
              return context.read<ProgressCubit>().celebrate(
                RampCelebration(raised.goalId, raised.measure),
              );
            }
            final texts = AppLocalizations.of(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  raised.accepted
                      ? texts.valueChanged(texts.valueText(raised.measure))
                      : texts.valueKept(texts.valueText(raised.measure)),
                ),
              ),
            );
          },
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
            // Sin metas todavía se pueden tener tareas.
            if (state is TodayEmpty && !_hasPlans(context))
              const _NoGoals()
            else
              SliverToBoxAdapter(child: _Header(state: state)),
            switch (state) {
              TodayLoading() => const SliverToBoxAdapter(),
              TodayEmpty() => const _OnlyPlans(),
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

  static bool _hasPlans(BuildContext context) => context.select(
    (PlannerCubit c) => switch (c.state) {
      final PlannerReady ready => !ready.agendaOn(ready.today).isEmpty,
      PlannerLoading() || PlannerError() => false,
    },
  );

  /// Cambió lo cumplido del mismo día: la persona acaba de marcar.
  static bool _isMark(TodayState before, TodayState after) =>
      before is TodayReady &&
      after is TodayReady &&
      before.plan.date == after.plan.date &&
      before.plan.goals.length == after.plan.goals.length &&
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
    final resting = plan?.isRest ?? false;
    final stage = returning
        ? 5
        : resting
        ? 0
        : solStage(done, total);
    final cheer = switch (state) {
      TodayReady(isToday: true) when resting => texts.restCheer,
      TodayReady(isToday: true) when total > 0 => _cheer(texts, done, total),
      TodayReady(isToday: true) when plan?.goals.isNotEmpty ?? false =>
        texts.cheerStart,
      _ => null,
    };
    final color = theme.extension<SkyColors>()!.stages[stage].text;
    return SolScene(
      stage: stage,
      mood: returning
          ? SolMood.greeting
          : resting
          ? SolMood.asleep
          : solMood(done, total),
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
                        resting
                            ? texts.restTitle
                            : plan != null && plan.isComplete
                            ? texts.sunnyDay
                            : texts.todayTitle,
                        // Ya es muy grande: más, partiría «descanso».
                        textScaler: resting
                            ? MediaQuery.textScalerOf(context)
                                  .clamp(maxScaleFactor: 1.3)
                            : null,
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
                    if (total > 0 && !resting)
                      _Count(done, total, color)
                    else if (resting)
                      const SizedBox(height: 12),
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
                      tooltip: texts.goalListTitle,
                      icon: const Icon(Icons.format_list_bulleted),
                      color: color,
                      onPressed: () => context.push(Routes.goalList),
                    ),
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

/// Lo que dice Sol. Al tocarlo se conversa con él.
class _Bubble extends StatelessWidget {
  const _Bubble(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final shape = const BorderRadius.all(Radius.circular(18))
        .copyWith(bottomRight: const Radius.circular(4));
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
      child: Semantics(
        key: ValueKey(text),
        button: true,
        onTapHint: AppLocalizations.of(context).talkToSol,
        child: Material(
          color: colors.surfaceContainerLow,
          borderRadius: shape,
          child: InkWell(
            borderRadius: shape,
            onTap: () => unawaited(context.push(Routes.sol)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                // Con letra grande el ícono va arriba, para no quitarle ancho.
                child: Flex(
                  direction: large ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: large
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 20,
                      color: colors.primary,
                    ),
                    const SizedBox.square(dimension: 8),
                    Flexible(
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
                            tooltip: texts.goalListTitle,
                            icon: const Icon(Icons.format_list_bulleted),
                            color: night.text,
                            onPressed: () => context.push(Routes.goalList),
                          ),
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

/// Hoy sin ninguna meta, pero con tareas o una fecha especial.
class _OnlyPlans extends StatelessWidget {
  const _OnlyPlans();

  @override
  Widget build(BuildContext context) =>
      switch (context.watch<PlannerCubit>().state) {
        final PlannerReady ready => () {
          final agenda = ready.agendaOn(ready.today);
          return SliverMainAxisGroup(
            slivers: [
              SpecialDatesToday(agenda.dates, isToday: true),
              TasksOfDay(agenda.entries, today: ready.today, isToday: true),
              const SliverToBoxAdapter(child: SizedBox(height: 56)),
            ],
          );
        }(),
        PlannerLoading() || PlannerError() => const SliverToBoxAdapter(),
      };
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

  Widget _off(BuildContext context, TrackedGoal goal) {
    final texts = AppLocalizations.of(context);
    final bloc = context.read<TodayBloc>();
    final id = goal.goal.id;
    return OffGoalTile(
      key: ValueKey(id),
      text: goal.goal.details.text,
      detail: !state.plan.isRest
          ? texts.skippedDetail(goal.reasons[state.plan.date])
          : texts.streakText(goal, state.today),
      onFulfill: () => bloc.add(GoalToggled(id)),
      onOpen: () => _GoalRow._open(context, id),
      onUndo: state.plan.isRest
          ? null
          : () => bloc.add(SkipChanged(id, skipped: false)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final bloc = context.read<TodayBloc>();
    final plan = state.plan;
    final plans = switch (context.watch<PlannerCubit>().state) {
      // Sin esperar, lo elegido cambiaría las metas de sitio al abrir.
      PlannerLoading() => null,
      // Sin lo planeado, las metas se ven igual.
      PlannerError() => const Planner(),
      PlannerReady(:final planner) => planner,
    };
    final offer = context.watch<ReviewOfferCubit>().state;
    if (plans == null || offer is ReviewOfferLoading) {
      return const SliverToBoxAdapter();
    }
    final agenda = DayAgenda.of(plans, plan.date, today: state.today);
    final saved = context.watch<DayOrderCubit>().state;
    // Vale solo en su fecha: a medianoche deja de usarse (RF-23.6).
    final order = state.isToday && !plan.isRest && saved?.date == state.today
        ? saved
        : null;
    final view = DayView.of(
      plan,
      agenda,
      // Lo elegido vale solo ese día (RF-31.7), y el orden de la IA manda
      // (S-116).
      focus: state.isToday && order == null
          ? plans.focusOn(state.today)
          : const [],
    );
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
        if (state.isToday && !plan.isRest)
          SliverToBoxAdapter(child: DailyPhrase(state.today)),
        const SliverToBoxAdapter(child: PreviousAchievements()),
        // Una sola oferta a la vez.
        SliverToBoxAdapter(
          child: offer is ReviewOffered && state.isToday
              ? ReviewOfferCard(offer)
              : const ReminderOffer(),
        ),
        SpecialDatesToday(agenda.dates, isToday: state.isToday),
        if (plan.goals.isEmpty && plan.off.isEmpty)
          _Message(texts.noGoalsThatDay),
        if (order != null)
          _Ordered(order.arrange(plan.goals), state)
        else ...[
          SliverList.builder(
            itemCount: view.rescue.length,
            itemBuilder: (context, index) => _tile(context, view.rescue[index]),
          ),
          if (view.first.isNotEmpty) ...[
            _SectionTitle(Icons.star_outline, texts.firstThings),
            SliverList.builder(
              itemCount: view.first.length,
              itemBuilder: (context, index) => switch (view.first[index]) {
                FirstGoal(:final goal) => _tile(context, goal),
                FirstEntry(:final entry) => EntryCard(
                  key: ValueKey(entry.id),
                  entry,
                  today: state.today,
                ),
              },
            ),
          ],
          for (final section in view.sections)
            SliverMainAxisGroup(
              slivers: [
                _SectionTitle(switch (section.part) {
                  DayPart.morning => Icons.wb_twilight,
                  DayPart.afternoon => Icons.wb_sunny_outlined,
                  DayPart.night => Icons.nightlight_outlined,
                  DayPart.anytime => Icons.schedule,
                }, texts.dayPart(section.part)),
                SliverList.builder(
                  itemCount: section.goals.length,
                  itemBuilder: (context, index) =>
                      _tile(context, section.goals[index]),
                ),
              ],
            ),
        ],
        if (order == null && plan.completed.isNotEmpty) ...[
          _SectionTitle(Icons.check_rounded, texts.readyThisWeek),
          SliverList.builder(
            itemCount: plan.completed.length,
            itemBuilder: (context, index) =>
                _tile(context, plan.completed[index]),
          ),
        ],
        if (plan.off.isNotEmpty) ...[
          _SectionTitle(
            Icons.spa_outlined,
            plan.isRest
                ? texts.restingGoals
                : state.isToday
                ? texts.notToday
                : texts.notThatDay,
          ),
          SliverList.builder(
            itemCount: plan.off.length,
            itemBuilder: (context, index) => _off(context, plan.off[index]),
          ),
        ],
        TasksOfDay(view.entries, today: state.today, isToday: state.isToday),
        if (state.isToday)
          SliverToBoxAdapter(
            child: CloseDayCard(
              state.today,
              isRest: plan.isRest,
              hasPlans: plans != const Planner(),
            ),
          ),
        if (state.isToday &&
            !plan.isRest &&
            order == null &&
            plan.pending.length > 1)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  foregroundColor: Theme.of(context)
                      .colorScheme
                      .onPrimaryContainer,
                ),
                icon: const Icon(Icons.format_list_numbered_rounded),
                label: Text(texts.orderMyDay),
                onPressed: () => unawaited(context.push(Routes.order)),
              ),
            ),
          ),
        SliverToBoxAdapter(child: Center(child: _HardDay(state))),
        const SliverToBoxAdapter(child: SizedBox(height: 56)),
      ],
    );
  }
}

/// Las metas en el orden que la persona aceptó para hoy (RF-23.6).
class _Ordered extends StatelessWidget {
  const _Ordered(this.goals, this.state);

  final List<OrderedGoal> goals;
  final TodayReady state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return SliverMainAxisGroup(
      slivers: [
        _SectionTitle(
          Icons.format_list_numbered_rounded,
          texts.yourOrder,
          action: Semantics(
            label: texts.removeOrderHint,
            excludeSemantics: true,
            button: true,
            child: TextButton(
              onPressed: () =>
                  unawaited(context.read<DayOrderCubit>().remove()),
              child: Text(texts.removeOrder),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: goals.length,
          itemBuilder: (context, index) {
            final (:goal, :number, :useMinimal) = goals[index];
            return _GoalRow(
              goal: goal,
              order: state.order.indexOf(goal.goal.id),
              date: state.today,
              today: state.today,
              number: number,
              useMinimal: useMinimal,
            );
          },
        ),
      ],
    );
  }
}

/// «¿Un día difícil?», o quitar el descanso si ya se tomó (S-86).
class _HardDay extends StatelessWidget {
  const _HardDay(this.state);

  final TodayReady state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final plan = state.plan;
    final bloc = context.read<TodayBloc>();
    if (plan.isRest) {
      return TextButton(
        onPressed: () => bloc.add(RestChanged(plan.date, resting: false)),
        child: Text(texts.removeRest),
      );
    }
    // Un día anterior sin nada pendiente no lo necesita.
    if (!state.isToday && plan.pending.isEmpty) return const SizedBox.shrink();
    return TextButton.icon(
      icon: const Icon(Icons.nightlight_outlined),
      label: Text(texts.hardDay),
      onPressed: () async {
        final choice = await showHardDaySheet(context, state);
        if (choice == null || bloc.isClosed) return;
        bloc.add(choice);
        if (choice case SkipChanged(:final goalId)
            when state.isToday && context.mounted) {
          final goal = state.goalOf(goalId)!.goal.details.text;
          final why = await showSkipReasonSheet(context, goal);
          if (why != null && !bloc.isClosed) {
            bloc.add(SkipReasonChosen(goalId, why));
          }
        }
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.icon, this.text, {this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  _GoalRow({
    required this.goal,
    required this.order,
    required this.date,
    required this.today,
    this.number,
    this.useMinimal = false,
  }) : super(key: ValueKey(goal.goal.id));

  final TrackedGoal goal;
  final int order;
  final LocalDate date;
  final LocalDate today;
  final int? number;
  final bool useMinimal;

  /// Una sola oferta a la vez: si varias metas pueden subir, la primera.
  static String? _firstToRaise(TodayState state) => switch (state) {
    TodayReady(:final plan, :final today) =>
      plan.goals.where((g) => g.raiseOffer(today) != null).firstOrNull?.goal.id,
    _ => null,
  };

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
    final bloc = context.read<TodayBloc>();
    final id = goal.goal.id;
    final challenge = date == today
        ? context.select(
            (ProgressCubit c) => c.state.progress.activeChallenge(id),
          )
        : null;
    final timer = date == today
        ? context.select(
            (TimerBloc bloc) => switch (bloc.state) {
              final TimerActive active when active.goal.goal.id == id => (
                clockText(active.remaining),
                isPaused: active.timer.isPaused,
              ),
              _ => null,
            },
          )
        : null;
    final hasTime = goal.goal.details.measure is Minutes;
    return GoalTile(
      canOffer:
          context.select((ReviewOfferCubit c) => c.state is! ReviewOffered) &&
          context.select((TodayBloc b) => _firstToRaise(b.state)) == id,
      goal: goal,
      order: order,
      date: date,
      today: today,
      number: number,
      useMinimal: useMinimal,
      challenge: challenge == null
          ? null
          : (challenge.progress(goal), challenge.days),
      onToggle: () => bloc.add(GoalToggled(id)),
      onAdd: (delta) => bloc.add(AmountAdded(id, delta)),
      onAmount: () => unawaited(showAmountSheet(context, id)),
      clock: switch (timer) {
        (final clock, isPaused: true) => texts.clockPaused(clock),
        (final clock, isPaused: false) => texts.clockLeft(clock),
        null => null,
      },
      onTimer:
          timer != null ||
              hasTime && date == today && !goal.isFulfilledOn(today)
          ? () => openTimer(context, goal)
          : null,
      onMinimal: () => bloc.add(MinimalRecorded(id)),
      onRaise: ({required accepted}) =>
          bloc.add(RaiseAnswered(id, accepted: accepted)),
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
