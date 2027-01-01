import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/text_size.dart';

/// Elegir una entre dos o tres opciones cortas.
class OptionSwitch<T> extends StatelessWidget {
  const OptionSwitch({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      for (final MapEntry(key: option, value: text) in options.entries)
        _option(context, option, text),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child:
            isLargeText(context) &&
                (buttons.length > 2 || options.values.any((t) => t.length > 12))
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: buttons,
              )
            : Row(
                children: [
                  for (final button in buttons) Expanded(child: button),
                ],
              ),
      ),
    );
  }

  Widget _option(BuildContext context, T option, String text) {
    final theme = Theme.of(context);
    final isOn = option == selected;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isOn,
        child: Material(
          color: isOn ? theme.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelected(option),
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
