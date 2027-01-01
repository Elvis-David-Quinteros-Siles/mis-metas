import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/goals/domain/goal_use_cases.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/area_templates.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';
import 'package:mismetas/features/goals/presentation/goal_texts.dart';

/// Se cierra con la plantilla elegida: el formulario la deja cambiar (RF-26.5).
class TemplatesPage extends StatefulWidget {
  const TemplatesPage({super.key});

  @override
  State<TemplatesPage> createState() => _TemplatesPageState();
}

class _TemplatesPageState extends State<TemplatesPage> {
  /// Nulo: todas.
  String? _areaId;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final groups = texts.areaTemplates(context.watch<AreasCubit>().state.areas);
    return Scaffold(
      appBar: AppBar(title: Text(texts.templatesTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: Text(texts.templatesHelp, style: theme.textTheme.bodyMedium),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              spacing: 8,
              children: [
                PillChoice(
                  texts.everyArea,
                  isSelected: _areaId == null,
                  onTap: () => setState(() => _areaId = null),
                ),
                for (final (area, _) in groups)
                  PillChoice(
                    texts.areaName(area),
                    leading: areaIcon(area.style),
                    leadingColor: areaColor(context, area.style),
                    isSelected: _areaId == area.id,
                    onTap: () => setState(() => _areaId = area.id),
                  ),
              ],
            ),
          ),
          for (final (area, templates) in groups)
            if (_areaId == null || _areaId == area.id) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  children: [
                    Icon(
                      areaIcon(area.style),
                      size: 20,
                      color: areaColor(context, area.style),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          texts.areaName(area),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontVariations: const [FontVariation.weight(700)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (final template in templates)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: _Template(template),
                ),
            ],
        ],
      ),
    );
  }
}

class _Template extends StatelessWidget {
  const _Template(this.template);

  final GoalDraft template;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: () => context.pop(template),
        child: Semantics(
          button: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(template.text, style: theme.textTheme.titleMedium),
                      Text(
                        '${texts.dayPart(template.dayPart)} · '
                        '${texts.shortVersion(template.minimalVersion)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 14,
                          height: 20 / 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.add, color: theme.colorScheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
