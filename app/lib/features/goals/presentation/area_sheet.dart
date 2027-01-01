import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/goals/domain/area.dart';
import 'package:mismetas/features/goals/domain/areas_repository.dart';
import 'package:mismetas/features/goals/presentation/area_look.dart';
import 'package:mismetas/features/goals/presentation/areas_cubit.dart';

/// Crea un área, o cambia o quita [area]. Devuelve la guardada.
Future<Area?> showAreaSheet(BuildContext context, {Area? area}) {
  final cubit = context.read<AreasCubit>();
  return showModalBottomSheet<Area>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _AreaSheet(area: area),
    ),
  );
}

class _AreaSheet extends StatefulWidget {
  const _AreaSheet({required this.area});

  final Area? area;

  @override
  State<_AreaSheet> createState() => _AreaSheetState();
}

class _AreaSheetState extends State<_AreaSheet> {
  final _name = TextEditingController();
  late int _style =
      widget.area?.style ?? context.read<AreasCubit>().state.freeStyle;
  AreaFailure? _failure;
  bool _isStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // El nombre de las de la app está en los textos.
    if (_isStarted) return;
    _isStarted = true;
    if (widget.area case final area?) {
      _name.text = AppLocalizations.of(context).areaName(area);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final result = await context.read<AreasCubit>().save(
      widget.area,
      _name.text,
      _style,
    );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        Navigator.pop(context, value);
      case Err(:final failure):
        setState(() => _failure = failure);
    }
  }

  Future<void> _remove(Area area) async {
    final texts = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: texts.removeAreaQuestion(texts.areaName(area)),
      help: texts.removeAreaHelp,
      confirm: texts.removeArea,
    );
    if (!sure || !mounted) return;
    final removed = await context.read<AreasCubit>().remove(area);
    if (!mounted) return;
    if (removed) {
      Navigator.pop(context);
    } else {
      setState(() => _failure = AreaFailure.storage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final area = widget.area;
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
            SceneTitle(
              area == null ? texts.newAreaTitle : texts.editAreaTitle,
              size: 24,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _name,
              autofocus: area == null,
              maxLength: Area.maxName,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: texts.areaNameLabel,
                errorMaxLines: 3,
                errorText: switch (_failure) {
                  null => null,
                  AreaFailure.nameRequired => texts.areaNameRequired,
                  AreaFailure.nameTooLong => texts.goalTooLong,
                  AreaFailure.tooMany => texts.areaTooMany,
                  AreaFailure.storage => texts.notSaved,
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(texts.areaLook, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 6,
              children: [
                for (var style = 0; style < Area.styles; style++)
                  _Style(
                    style,
                    isSelected: style == _style,
                    onTap: () => setState(() => _style = style),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => unawaited(_save()),
              child: Text(texts.save),
            ),
            if (area != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: Text(texts.removeArea),
                onPressed: () => unawaited(_remove(area)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Style extends StatelessWidget {
  const _Style(this.style, {required this.isSelected, required this.onTap});

  final int style;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    label: AppLocalizations.of(context).areaStyle(style + 1),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            width: 2,
            color: isSelected
                ? Theme.of(context).colorScheme.onSurface
                : Colors.transparent,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AreaBadge(style),
        ),
      ),
    ),
  );
}
