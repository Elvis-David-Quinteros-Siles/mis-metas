import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/features/goals/domain/check_in.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';

/// Ofrece contar por qué hoy no se puede. Nulo si se cerró sin elegir: el día
/// ya quedó guardado (S-148).
Future<DayReason?> showSkipReasonSheet(BuildContext context, String goal) =>
    showModalBottomSheet<DayReason>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      clipBehavior: Clip.antiAlias,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _SkipReasonSheet(goal),
    );

class _SkipReasonSheet extends StatefulWidget {
  const _SkipReasonSheet(this.goal);

  final String goal;

  @override
  State<_SkipReasonSheet> createState() => _SkipReasonSheetState();
}

class _SkipReasonSheetState extends State<_SkipReasonSheet> {
  final _text = TextEditingController();
  SkipReason? _reason;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    final text = _text.text.trim();
    Navigator.pop(context, switch (_reason) {
      null => null,
      SkipReason.other when text.isNotEmpty => (
        reason: SkipReason.other,
        text: text,
      ),
      final reason => (reason: reason, text: null),
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          18,
          0,
          18,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SceneTitle(texts.notTodayTitle, size: 24),
            const SizedBox(height: 4),
            Text(texts.waitsForYou(widget.goal), style: style),
            const SizedBox(height: 16),
            Text(texts.whyNotToday, style: style),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final reason in SkipReason.values)
                  PillChoice(
                    texts.reasonName(reason),
                    isSelected: _reason == reason,
                    onTap: () => setState(
                      () => _reason = _reason == reason ? null : reason,
                    ),
                  ),
              ],
            ),
            if (_reason == SkipReason.other) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _text,
                autofocus: true,
                maxLength: DayRecord.maxReasonText,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(labelText: texts.reasonOtherLabel),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: _done, child: Text(texts.done)),
          ],
        ),
      ),
    );
  }
}
