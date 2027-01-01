import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/features/planner/presentation/add_sheet.dart';

enum MainTab { today, month }

/// Hoy y Tu mes, con «+» en medio (S-50).
///
/// Tu mes se abre encima de Hoy: el botón de volver del teléfono regresa ahí, y
/// Hoy queda como estaba.
class BottomBar extends StatelessWidget {
  const BottomBar(this.current, {super.key});

  final MainTab current;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _Tab(
              icon: Icons.wb_sunny_outlined,
              label: texts.todayTitle,
              isCurrent: current == MainTab.today,
              onTap: () => context.pop(),
            ),
            const SizedBox(width: 76),
            _Tab(
              icon: Icons.data_saver_off,
              label: texts.monthTitle,
              isCurrent: current == MainTab.month,
              onTap: () => unawaited(context.push(Routes.month)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.isCurrent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isCurrent
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        button: true,
        selected: isCurrent,
        child: InkWell(
          onTap: isCurrent ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 26, color: color),
                const SizedBox(height: 2),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontVariations: const [FontVariation.weight(800)],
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

/// El botón «+», a medias sobre [BottomBar].
class AddButton extends StatelessWidget {
  const AddButton({super.key});

  @override
  Widget build(BuildContext context) => FloatingActionButton(
    tooltip: AppLocalizations.of(context).add,
    onPressed: () => unawaited(showAddSheet(context)),
    child: const Icon(Icons.add),
  );
}
