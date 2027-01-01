import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';

/// Un número entre dos botones.
class NumberStepper extends StatelessWidget {
  const NumberStepper({
    required this.label,
    required this.text,
    required this.onLess,
    required this.onMore,
    super.key,
  });

  /// Qué se cambia, para el lector de pantalla.
  final String label;
  final String text;

  /// Nulo si ya no puede bajar o subir más.
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: texts.lessOf(label),
              icon: const Icon(Icons.remove),
              onPressed: onLess,
            ),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation.weight(800)],
                  ),
                ),
              ),
            ),
            IconButton.filledTonal(
              tooltip: texts.moreOf(label),
              icon: const Icon(Icons.add),
              onPressed: onMore,
            ),
          ],
        ),
      ),
    );
  }
}
