import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/confirm_sheet.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/router.dart';
import 'package:mismetas/core/result.dart';
import 'package:mismetas/features/journal/domain/journal_use_cases.dart';
import 'package:mismetas/features/journal/domain/letter.dart';
import 'package:mismetas/features/journal/presentation/journal_texts.dart';
import 'package:mismetas/features/journal/presentation/memories_cubit.dart';

/// Verdadero si se guardó. Si no, lo dice.
Future<bool> keptOrTold(
  BuildContext context,
  Future<JournalResult> change,
) async {
  final texts = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  if (await change case Err(:final failure)) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texts.journalFailure(failure))));
    return false;
  }
  return true;
}

/// La primera vez queda abierta para siempre (RF-34.3).
Future<void> readLetter(BuildContext context, Letter letter) async {
  final router = GoRouter.of(context);
  final cubit = context.read<MemoriesCubit>();
  if (letter.isOpened || await keptOrTold(context, cubit.open(letter))) {
    await router.push(Routes.letter(letter.id));
  }
}

/// Verdadero si la borró.
Future<bool> deleteLetter(BuildContext context, Letter letter) async {
  final texts = AppLocalizations.of(context);
  final cubit = context.read<MemoriesCubit>();
  final sure = await showConfirmSheet(
    context,
    title: texts.deleteLetterQuestion,
    help: letter.isOpened
        ? texts.deleteLetterHelp
        : texts.deleteClosedLetterHelp,
    confirm: texts.delete,
  );
  return sure &&
      context.mounted &&
      await keptOrTold(context, cubit.remove(letter));
}
