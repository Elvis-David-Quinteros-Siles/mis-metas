import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/area.dart';

extension AreaTexts on AppLocalizations {
  String areaName(Area area) =>
      area.name ??
      switch (Area.builtIn.indexWhere((a) => a.id == area.id)) {
        0 => areaHealth,
        1 => areaLearning,
        2 => areaWork,
        3 => areaPeople,
        4 => areaHome,
        _ => areaMe,
      };
}

const _icons = [
  Icons.favorite_outline, Icons.menu_book_outlined, Icons.work_outline, //
  Icons.people_outline, Icons.home_outlined, Icons.star_outline,
  Icons.music_note_outlined, Icons.savings_outlined, Icons.eco_outlined,
  Icons.brush_outlined, Icons.pets_outlined, Icons.flight_outlined,
];

/// Otra versión puede enviar un estilo que esta no conoce.
IconData areaIcon(int style) => _icons[style % _icons.length];

Color areaColor(BuildContext context, int style) {
  final colors = Theme.of(context).extension<AreaColors>()!.styles;
  return colors[style % colors.length];
}

/// El color y el ícono de un área, o de no tener ninguna.
class AreaBadge extends StatelessWidget {
  const AreaBadge(this.style, {super.key});

  final int? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: switch (style) {
          final style? => areaColor(context, style),
          null => theme.colorScheme.onSurfaceVariant,
        },
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        style == null ? Icons.label_outline : areaIcon(style!),
        color: theme.extension<AreaColors>()!.onArea,
      ),
    );
  }
}

/// Un botón ovalado que se elige: filtros y áreas.
class PillChoice extends StatelessWidget {
  const PillChoice(
    this.label, {
    required this.onTap,
    this.isSelected = false,
    this.leading,
    this.leadingColor,
    this.trailing,
    super.key,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? leading;
  final Color? leadingColor;
  final IconData? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = isSelected ? colors.onPrimary : colors.onSurface;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? colors.primary : colors.surfaceContainerLow,
        shape: StadiumBorder(
          side: BorderSide(color: isSelected ? colors.primary : colors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leading case final icon?) ...[
                    Icon(
                      icon,
                      size: 20,
                      color: isSelected ? text : leadingColor ?? colors.primary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: text,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        fontVariations: const [FontVariation.weight(600)],
                      ),
                    ),
                  ),
                  if (trailing case final icon?) ...[
                    const SizedBox(width: 2),
                    Icon(icon, size: 20, color: text),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
