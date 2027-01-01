import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/features/goals/domain/local_date.dart';
import 'package:mismetas/features/planner/domain/day_agenda.dart';
import 'package:mismetas/features/planner/domain/planner.dart';
import 'package:mismetas/features/planner/presentation/entry_sheet.dart';
import 'package:mismetas/features/planner/presentation/planner_cubit.dart';
import 'package:mismetas/features/planner/presentation/planner_look.dart';

/// Escribe una tarea para [day]. Nulo: «Algún día».
Future<void> addTask(
  BuildContext context, {
  required LocalDate today,
  LocalDate? day,
}) async {
  final texts = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final saved = await showEntrySheet(
    context,
    title: texts.newTask,
    today: today,
    day: day,
    noDayHelp: texts.taskNoDayHelp,
    onSave: context.read<PlannerCubit>().addTask,
  );
  // Puede que el día elegido no se vea en esta pantalla.
  if (saved) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texts.taskSaved)));
  }
}

Future<void> editTask(
  BuildContext context,
  Task task, {
  required LocalDate today,
}) {
  final texts = AppLocalizations.of(context);
  final cubit = context.read<PlannerCubit>();
  return showEntrySheet(
    context,
    title: texts.editTask,
    today: today,
    text: task.text,
    day: task.plannedOn,
    noDayHelp: texts.taskNoDayHelp,
    onSave: (text, day) => cubit.editTask(task, text, day),
    removeLabel: texts.removeTask,
    onRemove: () async {
      final sure = await showConfirmSheet(
        context,
        title: texts.removeItemQuestion(task.text),
        help: texts.cannotUndo,
        confirm: texts.removeTask,
      );
      return sure &&
          context.mounted &&
          await savedOrTold(context, cubit.removeTask(task));
    },
  );
}

/// Una tarea o un paso, con su cuadrado. Tocar el texto lo abre.
class EntryRow extends StatelessWidget {
  const EntryRow(
    this.entry, {
    required this.today,
    this.canMark = true,
    this.detail,
    this.trailing,
    super.key,
  });

  final AgendaEntry entry;
  final LocalDate today;

  /// En un día anterior solo se lee (S-140).
  final bool canMark;
  final String? detail;
  final Widget? trailing;

  void _mark(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    unawaited(
      savedOrTold(
        context,
        context.read<PlannerCubit>().mark(entry, done: !entry.isDone),
      ),
    );
  }

  void _open(BuildContext context) {
    switch (entry) {
      case TaskEntry(:final task):
        unawaited(editTask(context, task, today: today));
      case StepEntry(:final project):
        unawaited(context.push(Routes.project(project.id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        const SizedBox(width: 6),
        SquareCheck(
          text: entry.text,
          isDone: entry.isDone,
          color: muted,
          onTap: canMark ? () => _mark(context) : null,
        ),
        Expanded(
          child: InkWell(
            onTap: () => _open(context),
            child: Semantics(
              button: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        entry.text,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: entry.isDone ? muted : null,
                          decoration: entry.isDone
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: muted,
                        ),
                      ),
                      if (detail case final detail?)
                        Text(detail, style: soft(context)),
                      // Al lado, dejaría muy poco sitio al texto.
                      if (trailing case final trailing?
                          when isLargeText(context))
                        Align(alignment: Alignment.centerLeft, child: trailing),
                      if (entry case StepEntry(:final project))
                        Row(
                          children: [
                            Icon(Icons.flag_outlined, size: 16, color: muted),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(project.name, style: soft(context)),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (!isLargeText(context)) ?trailing,
      ],
    );
  }
}

/// Un botón ancho al final de una tarjeta.
class AddRow extends StatelessWidget {
  const AddRow(this.text, {required this.onTap, super.key});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(
      alignment: Alignment.centerLeft,
      minimumSize: const Size.fromHeight(50),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      shape: const RoundedRectangleBorder(),
    ),
    icon: const Icon(Icons.add),
    label: Text(text),
    onPressed: onTap,
  );
}
