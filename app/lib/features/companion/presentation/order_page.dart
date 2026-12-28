import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/features/coach/domain/coach.dart';
import 'package:mismetas/features/coach/presentation/coach_widgets.dart';
import 'package:mismetas/features/companion/domain/companion.dart';
import 'package:mismetas/features/companion/domain/companion_use_cases.dart';
import 'package:mismetas/features/companion/domain/day_order.dart';
import 'package:mismetas/features/companion/presentation/companion_widgets.dart';
import 'package:mismetas/features/companion/presentation/order_cubit.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/today/presentation/goal_tile.dart';

/// Dice cuánto tiempo tiene y recibe un orden para hoy (RF-23.6).
class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _minutes = TextEditingController();
  bool _isOther = false;
  bool _isWrong = false;

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  void _propose() {
    final cubit = context.read<OrderCubit>();
    if (_isOther) {
      final minutes = int.tryParse(_minutes.text) ?? 0;
      if (minutes < 1 || minutes > CompanionUseCases.maxMinutes) {
        setState(() => _isWrong = true);
        return;
      }
      FocusScope.of(context).unfocus();
      cubit.choose(minutes);
    }
    unawaited(cubit.propose());
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<OrderCubit, OrderState>(
    builder: (context, state) => switch (state) {
      OrderState(:final offer?, :final pending?)
          when offer.order.steps.isNotEmpty =>
        _Offer(offer, pending, state),
      OrderState(isThinking: true) => CompanionScaffold(
        title: AppLocalizations.of(context).orderMyDay,
        children: [
          const Center(child: SolAlone(150, mood: SolMood.thinking)),
          CoachMessage(AppLocalizations.of(context).solThinking),
        ],
      ),
      OrderState(pending: []) => CompanionScaffold(
        title: AppLocalizations.of(context).orderMyDay,
        actions: [
          FilledButton(
            onPressed: () => context.pop(),
            child: Text(AppLocalizations.of(context).done),
          ),
        ],
        children: [
          const Center(child: SolAlone(150, mood: SolMood.happy)),
          CoachMessage(AppLocalizations.of(context).nothingLeft),
        ],
      ),
      OrderState(:final pending) => _question(context, state, pending?.length),
    },
  );

  Widget _question(BuildContext context, OrderState state, int? pending) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final choices = [
      for (final minutes in const [15, 30, 45, 60, 120])
        _Choice(
          texts.timeText(minutes),
          isSelected: !_isOther && state.minutes == minutes,
          onTap: () {
            setState(() => _isOther = false);
            context.read<OrderCubit>().choose(minutes);
          },
        ),
      _Choice(
        texts.otherTime,
        isSelected: _isOther,
        onTap: () => setState(() => _isOther = true),
      ),
    ];
    final columns = isLargeText(context) ? 2 : 3;
    return CompanionScaffold(
      title: texts.orderMyDay,
      actions: [
        QueriesLeft(state.left),
        FilledButton(
          onPressed: pending == null ? null : _propose,
          child: Text(texts.proposeOrder, textAlign: TextAlign.center),
        ),
      ],
      children: [
        const Center(child: SolAlone(150)),
        Text(
          texts.askTime,
          textAlign: TextAlign.center,
          style: theme.appBarTheme.titleTextStyle?.copyWith(fontSize: 26),
        ),
        const SizedBox(height: 16),
        for (var row = 0; row < choices.length; row += columns)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                for (var i = row; i < row + columns; i++) ...[
                  if (i > row) const SizedBox(width: 10),
                  Expanded(child: choices[i]),
                ],
              ],
            ),
          ),
        if (_isOther)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: TextField(
              controller: _minutes,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              onChanged: (_) {
                if (_isWrong) setState(() => _isWrong = false);
              },
              onSubmitted: (_) => _propose(),
              decoration: InputDecoration(
                labelText: texts.howManyMinutes,
                errorText: _isWrong
                    ? texts.timeNotAllowed(CompanionUseCases.maxMinutes)
                    : null,
                errorMaxLines: 3,
              ),
            ),
          ),
        if (pending != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              texts.goalsLeft(pending, state.knownMinutes),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

extension on AppLocalizations {
  /// «45 min» o «2 horas».
  String timeText(int minutes) =>
      minutes % 60 == 0 ? hoursText(minutes ~/ 60) : shortMinutes(minutes);
}

class _Choice extends StatelessWidget {
  const _Choice(this.text, {required this.isSelected, required this.onTap});

  final String text;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? colors.primary : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          side: isSelected
              ? BorderSide.none
              : BorderSide(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(22),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isSelected ? colors.onPrimary : null,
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

class _Offer extends StatelessWidget {
  const _Offer(this.offer, this.pending, this.state);

  final OrderOffer offer;
  final List<TrackedGoal> pending;
  final OrderState state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return CompanionScaffold(
      title: texts.orderFor(texts.timeText(state.minutes)),
      actions: [
        QueriesLeft(state.left),
        FilledButton(
          onPressed: () async {
            await context.read<OrderCubit>().use();
            if (context.mounted) context.pop();
          },
          child: Text(texts.useOrder, textAlign: TextAlign.center),
        ),
        TextButton(
          onPressed: () => context.pop(),
          child: Text(texts.keepOrder, textAlign: TextAlign.center),
        ),
      ],
      children: [
        Semantics(
          liveRegion: true,
          child: Text(switch (offer.failure) {
            null => texts.orderHelp,
            CoachFailure.offline => texts.orderOffline,
            CoachFailure.limit => texts.orderLimit,
            CoachFailure.tooLong ||
            CoachFailure.unavailable => texts.orderUnavailable,
          }),
        ),
        const SizedBox(height: 4),
        for (final ordered in offer.order.arrange(pending))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _Step(ordered),
          ),
        const SizedBox(height: 14),
        Text(
          texts.orderOnlyToday,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.ordered);

  final OrderedGoal ordered;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final details = ordered.goal.goal.details;
    final notes = [
      if (details.important) texts.important,
      if (details.measure case Minutes(:final minutes))
        texts.minutesText(minutes),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: MergeSemantics(
          child: Row(
            children: [
              Text(
                '${ordered.number}',
                style: theme.appBarTheme.titleTextStyle?.copyWith(
                  fontSize: 24,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(details.text, style: theme.textTheme.titleMedium),
                    if (notes.isNotEmpty)
                      Text(
                        notes.join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (details.minimalVersion case final minimal?
                        when ordered.useMinimal)
                      ShortVersion(minimal),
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
