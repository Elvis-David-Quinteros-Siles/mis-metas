import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';

/// Pregunta antes de algo que no se puede deshacer, con Sol al lado.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  required String help,
  required String confirm,
  String? cancel,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      clipBehavior: Clip.antiAlias,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: SolScene(
                    stage: 5,
                    mood: SolMood.greeting,
                    place: SolPlace.alone,
                    child: SizedBox.square(dimension: 130),
                  ),
                ),
                const SizedBox(height: 8),
                DefaultTextStyle.merge(
                  textAlign: TextAlign.center,
                  child: SceneTitle(title, size: 24),
                ),
                const SizedBox(height: 6),
                Text(
                  help,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(confirm),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(cancel ?? AppLocalizations.of(context).notNow),
                ),
              ],
            ),
          ),
        );
      },
    ) ??
    false;
