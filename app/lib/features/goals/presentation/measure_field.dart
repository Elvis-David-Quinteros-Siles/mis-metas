import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/option_switch.dart';
import 'package:mismetas/features/goals/domain/goal.dart';

enum _Kind { once, amount, time }

/// Una vez, cantidad o tiempo (RF-20.1, RF-21.1). Nunca dos a la vez (S-67).
class MeasureField extends StatefulWidget {
  const MeasureField({
    required this.measure,
    required this.onChanged,
    this.error,
    this.unitError,
    super.key,
  });

  final GoalMeasure? measure;
  final ValueChanged<GoalMeasure?> onChanged;
  final String? error;
  final String? unitError;

  @override
  State<MeasureField> createState() => _MeasureFieldState();
}

class _MeasureFieldState extends State<MeasureField> {
  static const _usualMinutes = [5, 10, 15, 20, 30, 45];

  // Lo escrito se conserva al pasar de una opción a otra.
  late final _target = TextEditingController(
    text: switch (widget.measure) {
      Quantity(:final target) => '$target',
      _ => '',
    },
  );
  late final _unit = TextEditingController(
    text: switch (widget.measure) {
      Quantity(:final unit?) => unit,
      _ => '',
    },
  );
  late final _minutes = TextEditingController(
    text: switch (widget.measure) {
      Minutes(:final minutes) => '$minutes',
      _ => '20',
    },
  );

  @override
  void dispose() {
    _target.dispose();
    _unit.dispose();
    _minutes.dispose();
    super.dispose();
  }

  static int _number(TextEditingController text) =>
      int.tryParse(text.text) ?? 0;

  void _changeTo(_Kind kind) => widget.onChanged(switch (kind) {
    _Kind.once => null,
    _Kind.amount => Quantity(
      _number(_target),
      _unit.text.isEmpty ? null : _unit.text,
    ),
    _Kind.time => Minutes(_number(_minutes)),
  });

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final measure = widget.measure;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(texts.howToCount, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        OptionSwitch(
          options: {
            _Kind.once: texts.countOnce,
            _Kind.amount: texts.countAmount,
            _Kind.time: texts.countTime,
          },
          selected: switch (measure) {
            null => _Kind.once,
            Quantity() => _Kind.amount,
            Minutes() => _Kind.time,
          },
          onSelected: _changeTo,
        ),
        ...switch (measure) {
          null => const [],
          Quantity() => [
            const SizedBox(height: 16),
            _numberField(_target, texts.targetLabel, _Kind.amount),
            const SizedBox(height: 16),
            TextField(
              controller: _unit,
              onChanged: (_) => _changeTo(_Kind.amount),
              decoration: InputDecoration(
                labelText: texts.unitLabel,
                hintText: texts.unitHint,
                errorText: widget.unitError,
                errorMaxLines: 3,
              ),
            ),
          ],
          Minutes(:final minutes) => [
            const SizedBox(height: 16),
            _numberField(_minutes, texts.minutesLabel, _Kind.time),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final usual in _usualMinutes)
                  ChoiceChip(
                    label: Text('$usual'),
                    tooltip: texts.minutesText(usual),
                    selected: usual == minutes,
                    onSelected: (_) {
                      _minutes.text = '$usual';
                      _changeTo(_Kind.time);
                    },
                  ),
              ],
            ),
          ],
        },
      ],
    );
  }

  Widget _numberField(
    TextEditingController controller,
    String label,
    _Kind kind,
  ) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(3),
    ],
    onChanged: (_) => _changeTo(kind),
    decoration: InputDecoration(
      labelText: label,
      errorText: widget.error,
      errorMaxLines: 3,
    ),
  );
}
