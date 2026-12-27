import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/progress/domain/plant.dart';
import 'package:mismetas/features/progress/presentation/plant_painter.dart';

/// El peso de letra que usa la app para lo importante.
TextStyle? strong(TextStyle? style) => style?.copyWith(
  fontWeight: FontWeight.w800,
  fontVariations: const [FontVariation.weight(800)],
);

/// La planta sola. Quien la usa dice la etapa con palabras (RF-18.7).
class PlantPicture extends StatelessWidget {
  const PlantPicture(this.stage, {required this.height, super.key});

  final PlantStage stage;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scale = height / PlantPainter.tallest;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(PlantPainter.widest * scale, height),
        painter: PlantPainter(stage, scale: scale),
      ),
    );
  }
}

class RewardBox extends StatelessWidget {
  const RewardBox(this.reward, {super.key});

  final String reward;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(Icons.card_giftcard, color: colors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context).yourReward,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      reward,
                      style: strong(theme.textTheme.bodyMedium)
                          ?.copyWith(color: colors.onPrimaryContainer),
                    ),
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
