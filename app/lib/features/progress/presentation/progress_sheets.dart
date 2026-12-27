import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/goal_failure.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';
import 'package:mismetas/features/progress/domain/challenge.dart';
import 'package:mismetas/features/progress/domain/reward.dart';
import 'package:mismetas/features/progress/presentation/progress_cubit.dart';

typedef SaveReward = Future<Result<void, GoalFailure>> Function(
  int days,
  String reward,
);

/// Devuelve si el reto empezó (RF-19.1).
Future<bool> showChallengeSheet(BuildContext context, String goalId) {
  final texts = AppLocalizations.of(context);
  final cubit = context.read<ProgressCubit>();
  return _show(
    context,
    _DaysAndReward(
      title: texts.startChallenge,
      help: texts.challengeHelp,
      options: Challenge.lengths,
      fieldHelp: texts.challengeRewardHelp,
      confirm: texts.start,
      onSave: (days, reward) => cubit.startChallenge(goalId, days, reward),
    ),
  );
}

/// Escribir el premio de un reto o de un logro que falta (RF-18.5).
/// [milestones] son los logros entre los que se elige; vacío si es de un reto.
Future<bool> showRewardSheet(
  BuildContext context, {
  required SaveReward onSave,
  List<int> milestones = const [],
  Reward? current,
}) {
  final texts = AppLocalizations.of(context);
  final cubit = context.read<ProgressCubit>();
  return _show(
    context,
    _DaysAndReward(
      title: texts.rewardTitle,
      help: texts.rewardHelp,
      options: milestones,
      initial: current?.text ?? '',
      confirm: texts.save,
      onSave: onSave,
      onRemove: current == null ? null : () => cubit.removeReward(current),
    ),
  );
}

Future<bool> _show(BuildContext context, Widget content) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      clipBehavior: Clip.antiAlias,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => content,
    ) ??
    false;

class _DaysAndReward extends StatefulWidget {
  const _DaysAndReward({
    required this.title,
    required this.help,
    required this.options,
    required this.confirm,
    required this.onSave,
    this.fieldHelp,
    this.initial = '',
    this.onRemove,
  });

  final String title;
  final String help;
  final List<int> options;
  final String? fieldHelp;
  final String confirm;
  final String initial;
  final SaveReward onSave;
  final Future<Result<void, GoalFailure>> Function()? onRemove;

  @override
  State<_DaysAndReward> createState() => _DaysAndRewardState();
}

class _DaysAndRewardState extends State<_DaysAndReward> {
  late final _reward = TextEditingController(text: widget.initial);
  late int _days = widget.options.firstOrNull ?? 0;
  GoalFailure? _failure;
  bool _saving = false;

  @override
  void dispose() {
    _reward.dispose();
    super.dispose();
  }

  Future<void> _do(Future<Result<void, GoalFailure>> Function() change) async {
    if (_saving) return;
    _saving = true;
    final result = await change();
    _saving = false;
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context, true);
      case Err(:final failure):
        setState(() => _failure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = switch (_failure) {
      null => null,
      GoalFailure.textRequired => texts.rewardRequired,
      final failure => texts.goalFailure(failure),
    };
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        // El teclado no tapa el botón.
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SceneTitle(widget.title, size: 24),
            const SizedBox(height: 4),
            Text(
              widget.help,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (widget.options.isNotEmpty) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    for (final days in widget.options)
                      Expanded(
                        child: _DaysOption(
                          days,
                          selected: days == _days,
                          onTap: () => setState(() => _days = days),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
            TextField(
              controller: _reward,
              maxLength: Reward.maxLength,
              maxLines: null,
              keyboardType: TextInputType.text,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_failure != null) setState(() => _failure = null);
              },
              decoration: InputDecoration(
                labelText: texts.yourReward,
                helperText: widget.fieldHelp,
                helperMaxLines: 3,
                prefixIcon: const Icon(Icons.card_giftcard),
                errorText: error,
                errorMaxLines: 3,
                counterText: '',
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => _do(() => widget.onSave(_days, _reward.text)),
              child: Text(widget.confirm),
            ),
            if (widget.onRemove case final remove?)
              TextButton(
                onPressed: () => _do(remove),
                child: Text(texts.removeReward),
              ),
          ],
        ),
      ),
    );
  }
}

class _DaysOption extends StatelessWidget {
  const _DaysOption(this.days, {required this.selected, required this.onTap});

  final int days;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected
              ? colors.primaryContainer
              : colors.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
              child: Column(
                children: [
                  Text(
                    '$days',
                    style: theme.textTheme.titleLarge?.copyWith(
                      height: 38 / 34,
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context).fulfilledDaysCaption,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
