import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/app/theme.dart';
import 'package:mismetas/features/goals/domain/goal.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// El cielo de cada momento del día (S-56).
int skyOf(DayPart part) => switch (part) {
  DayPart.morning => 4,
  DayPart.afternoon => 2,
  DayPart.night => 0,
  DayPart.anytime => 5,
};

/// Los 4 momentos como pequeños paisajes.
class DayPartPicker extends StatelessWidget {
  const DayPartPicker({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final DayPart selected;
  final ValueChanged<DayPart> onSelected;

  @override
  Widget build(BuildContext context) {
    final perRow = isLargeText(context) ? 2 : 4;
    const parts = DayPart.values;
    return Column(
      children: [
        for (var row = 0; row < parts.length; row += perRow)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : 8),
            child: Row(
              children: [
                for (var i = row; i < row + perRow; i++) ...[
                  if (i > row) const SizedBox(width: 8),
                  Expanded(
                    child: _Moment(
                      parts[i],
                      isOn: parts[i] == selected,
                      onTap: () => onSelected(parts[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Moment extends StatelessWidget {
  const _Moment(this.part, {required this.isOn, required this.onTap});

  final DayPart part;
  final bool isOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sky = theme.extension<SkyColors>()!.stages[skyOf(part)];
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isOn,
        child: Material(
          color: sky.sky,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: isOn
                ? BorderSide(color: theme.colorScheme.primary, width: 4)
                : BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              children: [
                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: CustomPaint(painter: _MomentPainter(part, sky)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                  child: Text(
                    part == DayPart.anytime
                        ? texts.anytimeShort
                        : texts.dayPart(part),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: sky.text,
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w800,
                      fontVariations: const [FontVariation.weight(800)],
                    ),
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

class _MomentPainter extends CustomPainter {
  const _MomentPainter(this.part, this.sky);

  final DayPart part;
  final SkyStage sky;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    // El sol sale, está arriba y baja; de noche está la luna.
    final (x, y) = switch (part) {
      DayPart.morning => (0.24, 0.62),
      DayPart.afternoon => (0.78, 0.5),
      DayPart.night => (0.7, 0.42),
      DayPart.anytime => (0.5, 0.42),
    };
    canvas
      ..drawCircle(
        Offset(width * x, height * y),
        10,
        Paint()..color = const Color(0xFFFFF1C9),
      )
      ..drawPath(
        Path()
          ..moveTo(0, height * 0.84)
          ..quadraticBezierTo(width * 0.35, height * 0.55, width, height * 0.82)
          ..lineTo(width, height)
          ..lineTo(0, height)
          ..close(),
        Paint()..color = sky.near,
      );
  }

  @override
  bool shouldRepaint(_MomentPainter old) => old.part != part || old.sky != sky;
}
