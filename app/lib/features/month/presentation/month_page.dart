import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/bottom_bar.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/month/domain/month.dart';
import 'package:mismetas/features/month/presentation/month_cubit.dart';
import 'package:mismetas/features/month/presentation/month_wheel.dart';

bool _isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13;

class MonthPage extends StatefulWidget {
  const MonthPage({super.key});

  @override
  State<MonthPage> createState() => _MonthPageState();
}

class _MonthPageState extends State<MonthPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<MonthCubit>().refresh(),
    );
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
    bottomNavigationBar: const BottomBar(MainTab.month),
    body: SafeArea(
      bottom: false,
      child: BlocBuilder<MonthCubit, MonthState>(
        builder: (context, state) => switch (state) {
          MonthLoading() => const SizedBox.shrink(),
          MonthEmpty() => _Message(
            AppLocalizations.of(context).monthWithoutGoals,
            SolMood.asleep,
          ),
          MonthError() => _Message(
            AppLocalizations.of(context).loadFailed,
            SolMood.tender,
          ),
          final MonthReady state => _Month(state),
        },
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.text, this.mood);

  final String text;
  final SolMood mood;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          SolScene(
            stage: 5,
            mood: mood,
            place: SolPlace.alone,
            child: const SizedBox.square(dimension: 200),
          ),
          const SizedBox(height: 16),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).appBarTheme.titleTextStyle,
          ),
        ],
      ),
    ),
  );
}

class _Month extends StatelessWidget {
  const _Month(this.state);

  final MonthReady state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MonthCubit>();
    final MonthReady(:summary, :focus) = state;
    return ListView(
      padding: const EdgeInsets.only(bottom: 56),
      children: [
        _MonthBar(state),
        _Result(summary),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: MonthWheel(
                summary: summary,
                focus: focus,
                onDay: cubit.selectDay,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _Switch(focus),
        const SizedBox(height: 8),
        _Focus(summary, focus),
        const SizedBox(height: 8),
        _Goals(summary, focus),
      ],
    );
  }
}

class _MonthBar extends StatelessWidget {
  const _MonthBar(this.state);

  final MonthReady state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<MonthCubit>();
    final month = state.summary.month;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              toBeginningOfSentenceCase(
                '${DateFormat.MMMM(texts.localeName).format(month.dayAt(1).midnight)} ${month.year}',
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontVariations: const [FontVariation.weight(800)],
              ),
            ),
          ),
          IconButton(
            tooltip: texts.previousMonth,
            icon: const Icon(Icons.chevron_left),
            onPressed: state.canGoBack ? cubit.showPrevious : null,
          ),
          IconButton(
            tooltip: texts.nextMonth,
            icon: const Icon(Icons.chevron_right),
            onPressed: state.canGoForward ? cubit.showNext : null,
          ),
        ],
      ),
    );
  }
}

/// Lo bueno del mes, con Sol al lado. Nunca cuenta lo que faltó.
class _Result extends StatelessWidget {
  const _Result(this.summary);

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sunny = summary.sunnyDays.length;
    final result = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            summary.done == 0
                ? texts.monthStart
                : texts.fulfilledGoals(summary.done),
            style: theme.appBarTheme.titleTextStyle?.copyWith(
              fontSize: 26,
              // Altos de línea enteros: medio píxel se redondea distinto en cada
              // sistema.
              height: 32 / 26,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            const ExcludeSemantics(child: _SunDot()),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                sunny == 0 ? texts.sunnyDayMeaning : texts.sunnyDays(sunny),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 15,
                  height: 20 / 15,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
    final sol = SolScene(
      stage: 5,
      mood: summary.done == 0 ? SolMood.awake : SolMood.happy,
      place: SolPlace.alone,
      child: const SizedBox.square(dimension: 92),
    );
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 8),
      // Con letra grande, Sol va debajo para que las palabras no se partan.
      child: _isLargeText(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [result, sol],
            )
          : Row(
              children: [
                Expanded(child: result),
                sol,
              ],
            ),
    );
  }
}

class _SunDot extends StatelessWidget {
  const _SunDot();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFFFFC83D),
      border: Border.all(color: const Color(0xFF9A6200), width: 1.5),
    ),
    child: const SizedBox.square(dimension: 14),
  );
}

class _Switch extends StatelessWidget {
  const _Switch(this.focus);

  final MonthFocus focus;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<MonthCubit>();
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Row(
            children: [
              _option(
                context,
                texts.byDay,
                isOn: focus is DayFocus,
                onTap: cubit.lookAtDays,
              ),
              _option(
                context,
                texts.byGoal,
                isOn: focus is GoalFocus,
                onTap: cubit.lookAtGoals,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(
    BuildContext context,
    String text, {
    required bool isOn,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      child: Semantics(
        button: true,
        selected: isOn,
        child: Material(
          color: isOn ? theme.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Center(
                heightFactor: 1,
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isOn
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation.weight(800)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El día o la meta que se mira, con flechas para pasar al de al lado.
class _Focus extends StatelessWidget {
  const _Focus(this.summary, this.focus);

  final MonthSummary summary;
  final MonthFocus focus;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cubit = context.read<MonthCubit>();
    final (title, detail) = switch (focus) {
      DayFocus(:final day) => (
        '${_weekday(texts, day)} $day',
        switch ((summary.doneOn(day), summary.dueOn(day))) {
          (_, 0) => texts.freeDay,
          (final done, final due) when done == due => texts.sunnyDayDetail,
          (0, _) => texts.quietDay,
          (final done, final due) => texts.fulfilledOf(done, due),
        },
      ),
      GoalFocus(goal: null) => (texts.allYourGoals, texts.tapAGoal),
      GoalFocus(:final goal?) => (
        goal.goal.details.text,
        goal.bestStreak == 0
            ? texts.goalMonthStart
            : texts.bestStreak(goal.bestStreak),
      ),
    };
    final (back, forward, canBack, canForward) = switch (focus) {
      DayFocus(:final day) => (
        texts.previousDay,
        texts.nextDay,
        day > 1,
        day < summary.lastDay,
      ),
      GoalFocus() => (texts.previousGoal, texts.nextGoal, true, true),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: back,
            icon: const Icon(Icons.chevron_left),
            onPressed: canBack ? () => cubit.step(-1) : null,
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      height: 24 / 19,
                      fontWeight: FontWeight.w800,
                      fontVariations: const [FontVariation.weight(800)],
                    ),
                  ),
                  Text(
                    detail,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 15,
                      height: 20 / 15,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: forward,
            icon: const Icon(Icons.chevron_right),
            onPressed: canForward ? () => cubit.step(1) : null,
          ),
        ],
      ),
    );
  }

  String _weekday(AppLocalizations texts, int day) => toBeginningOfSentenceCase(
    DateFormat.EEEE(texts.localeName).format(summary.month.dayAt(day).midnight),
  );
}

/// Todo lo de la rueda, en texto (RF-14.5).
class _Goals extends StatelessWidget {
  const _Goals(this.summary, this.focus);

  final MonthSummary summary;
  final MonthFocus focus;

  @override
  Widget build(BuildContext context) {
    // Con letra grande no caben dos por fila.
    final perRow = _isLargeText(context) ? 1 : 2;
    final goals = summary.goals;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (var row = 0; row < goals.length; row += perRow)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = row; i < row + perRow; i++) ...[
                      if (i > row) const SizedBox(width: 8),
                      Expanded(
                        child: i < goals.length
                            ? _Goal(goals[i], focus)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Goal extends StatelessWidget {
  const _Goal(this.goal, this.focus);

  final GoalMonth goal;
  final MonthFocus focus;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final goalColors = theme.extension<GoalColors>()!;
    final accent = goalColors.accent(goal.order);
    final mark = switch (focus) {
      DayFocus(:final day) => goal.marks[day - 1],
      GoalFocus() => null,
    };
    final isPicked = focus == GoalFocus(goal);
    final isFilled = mark == null || mark.isFulfilled;
    return Semantics(
      button: true,
      selected: isPicked,
      child: Card(
        color: isPicked
            ? goalColors.tint(accent, theme.cardTheme.color!)
            : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: isPicked ? accent : colors.outlineVariant),
        ),
        child: InkWell(
          onTap: () => context.read<MonthCubit>().selectGoal(goal.goal.id),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isFilled ? accent : null,
                    border: Border.all(
                      width: 2,
                      color: isFilled
                          ? accent
                          : mark == DayMark.open
                          ? colors.outline
                          : colors.outlineVariant,
                    ),
                  ),
                  child: SizedBox.square(
                    dimension: 24,
                    child: switch (mark) {
                      DayMark.done => Icon(
                        Icons.check_rounded,
                        size: 20,
                        color: goalColors.onAccent,
                      ),
                      DayMark.minimal => Icon(
                        Icons.remove_rounded,
                        size: 20,
                        color: goalColors.onAccent,
                      ),
                      _ => null,
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        goal.goal.details.text,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          fontVariations: const [FontVariation.weight(700)],
                        ),
                      ),
                      Text(
                        switch (mark) {
                          null when goal.done == 0 => texts.goalMonthStart,
                          null => texts.doneOfDays(goal.done, goal.total),
                          DayMark.done => texts.markDone,
                          DayMark.minimal => texts.minimalVersion,
                          DayMark.open => texts.markOpen,
                          DayMark.free => texts.markFree,
                          DayMark.before => texts.markBefore,
                          DayMark.future => texts.markFuture,
                        },
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
