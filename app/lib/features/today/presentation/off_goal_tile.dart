import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';

/// Una meta que ese día no toca, por descanso o «Hoy no puedo». Un toque la
/// cumple igual (S-87).
class OffGoalTile extends StatelessWidget {
  const OffGoalTile({
    required this.text,
    required this.detail,
    required this.onFulfill,
    required this.onOpen,
    this.onUndo,
    super.key,
  });

  final String text;
  final String? detail;
  final VoidCallback onFulfill;
  final VoidCallback onOpen;

  /// Nulo en un descanso, que se quita para todas a la vez.
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
      child: Card(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: MergeSemantics(
                    child: Semantics(
                      checked: false,
                      child: InkWell(
                        onTap: onFulfill,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
                          child: Row(
                            children: [
                              SizedBox.square(
                                dimension: 44,
                                child: Center(
                                  child: CircleAvatar(
                                    radius: 17,
                                    backgroundColor: colors.primaryContainer,
                                    child: Icon(
                                      Icons.nightlight_round,
                                      size: 18,
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      text,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                    if (detail case final detail?)
                                      Text(
                                        detail,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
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
                  ),
                ),
                IconButton(
                  tooltip: texts.seeGoal(text),
                  icon: const Icon(Icons.chevron_right),
                  color: colors.onSurfaceVariant,
                  onPressed: onOpen,
                ),
                const SizedBox(width: 4),
              ],
            ),
            if (onUndo case final onUndo?)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  // Debajo del nombre.
                  padding: const EdgeInsets.fromLTRB(52, 0, 8, 6),
                  child: TextButton(
                    onPressed: onUndo,
                    child: Text(
                      texts.undo,
                      semanticsLabel: '${texts.undo}: $text',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
