import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/domain/tracked_goal.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/today/presentation/today_bloc.dart';

/// Sumar, restar, escribir el número o completar de una vez (RF-20.3).
Future<void> showAmountSheet(BuildContext context, String goalId) {
  final bloc = context.read<TodayBloc>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    clipBehavior: Clip.antiAlias,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) =>
        BlocProvider.value(value: bloc, child: _AmountSheet(goalId)),
  );
}

class _AmountSheet extends StatelessWidget {
  const _AmountSheet(this.goalId);

  final String goalId;

  @override
  Widget build(BuildContext context) => BlocBuilder<TodayBloc, TodayState>(
    builder: (context, state) {
      if (state is! TodayReady) return const SizedBox.shrink();
      final goal = state.goalOf(goalId);
      final target = goal?.targetOn(state.plan.date, state.today);
      // Otro teléfono la borró o le quitó la cantidad.
      if (goal == null || target == null) return const SizedBox.shrink();
      return _Content(goal: goal, target: target, state: state);
    },
  );
}

class _Content extends StatelessWidget {
  const _Content({
    required this.goal,
    required this.target,
    required this.state,
  });

  final TrackedGoal goal;
  final int target;
  final TodayReady state;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bloc = context.read<TodayBloc>();
    final id = goal.goal.id;
    final date = state.plan.date;
    final amount = goal.amountOn(date);
    final fulfilled = goal.isFulfilledOn(date);
    final minimal = goal.goal.details.minimalVersion;
    void closeWith(TodayEvent event) {
      bloc.add(event);
      Navigator.pop(context);
    }

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DefaultTextStyle.merge(
              textAlign: TextAlign.center,
              child: SceneTitle(goal.goal.details.text, size: 24),
            ),
            const SizedBox(height: 16),
            _Counter(
              amount: amount,
              onAdded: (delta) => bloc.add(AmountAdded(id, delta)),
              onWritten: (total) => bloc.add(AmountSet(id, total)),
            ),
            const SizedBox(height: 4),
            Text(
              texts.targetText(target, goal.goal.details.measure),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            if (!fulfilled) ...[
              FilledButton(
                onPressed: () => closeWith(GoalToggled(id)),
                child: Text(texts.completeAll),
              ),
              if (minimal != null)
                TextButton(
                  onPressed: () => closeWith(MinimalRecorded(id)),
                  child: Text(
                    texts.tryMinimal(minimal),
                    textAlign: TextAlign.center,
                  ),
                ),
            ] else ...[
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(texts.done),
              ),
              TextButton(
                onPressed: () => closeWith(GoalToggled(id)),
                child: Text(texts.unmark),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.label, this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    tooltip: label,
    icon: Icon(icon),
    iconSize: 30,
    style: IconButton.styleFrom(minimumSize: const Size.square(60)),
    onPressed: onPressed,
  );
}

/// Restar, el número y sumar. El número se puede escribir: se guarda al
/// terminar, no con cada tecla.
class _Counter extends StatefulWidget {
  const _Counter({
    required this.amount,
    required this.onAdded,
    required this.onWritten,
  });

  final int amount;
  final ValueChanged<int> onAdded;
  final ValueChanged<int> onWritten;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  late final _text = TextEditingController(text: '${widget.amount}');
  late final _focus = FocusNode()..addListener(_onFocus);

  int get _written => int.tryParse(_text.text) ?? widget.amount;

  void _onFocus() {
    if (_focus.hasFocus) {
      _text.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
    } else {
      _save();
    }
  }

  void _save() {
    final total = _written;
    _text.text = '$total';
    if (total != widget.amount) widget.onWritten(total);
  }

  void _add(int delta) {
    final total = _written;
    // Lo que se acaba de escribir también cuenta.
    if (total == widget.amount) return widget.onAdded(delta);
    final next = (total + delta).clamp(0, DayRecord.maxAmount);
    _text.text = '$next';
    widget.onWritten(next);
  }

  @override
  void didUpdateWidget(_Counter old) {
    super.didUpdateWidget(old);
    if (old.amount != widget.amount) _text.text = '${widget.amount}';
  }

  @override
  void deactivate() {
    // Cerrar la hoja también termina de escribir.
    if (_focus.hasFocus && _written != widget.amount) {
      widget.onWritten(_written);
    }
    super.deactivate();
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Step(
          icon: Icons.remove_rounded,
          label: texts.subtractOne,
          onPressed: widget.amount == 0 ? null : () => _add(-1),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 124,
          // Tres cifras al 200 % no caben: ya es muy grande.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Semantics(
              label: texts.amountToday,
              child: TextField(
                controller: _text,
                focusNode: _focus,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontSize: 48, height: 1.2),
                decoration: const InputDecoration(
                  contentPadding: EdgeInsets.symmetric(vertical: 4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        _Step(
          icon: Icons.add_rounded,
          label: texts.addOne,
          onPressed: widget.amount == DayRecord.maxAmount
              ? null
              : () => _add(1),
        ),
      ],
    );
  }
}
