import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/sync/presentation/sync_cubit.dart';

/// Aparece solo si hay cambios sin enviar (RF-12.3).
class SyncIndicator extends StatelessWidget {
  const SyncIndicator({this.color, super.key});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final color = this.color ?? Theme.of(context).colorScheme.onSurface;
    return switch (context.watch<SyncCubit>().state) {
      SyncUpToDate() || SyncDownloading() => const SizedBox.shrink(),
      SyncPending(:final offline) => IconButton(
        tooltip: texts.pendingChanges,
        icon: const Icon(Icons.cloud_upload_outlined),
        color: color,
        onPressed: () {
          context.read<SyncCubit>().synchronize();
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(offline ? texts.savedOffline : texts.savedHere),
              ),
            );
        },
      ),
      SyncRejected() => IconButton(
        tooltip: texts.rejectedChange,
        icon: const Icon(Icons.sync_problem),
        color: color,
        onPressed: () => unawaited(_decide(context)),
      ),
    };
  }

  /// La persona decide qué hacer con el cambio rechazado (S-31).
  static Future<void> _decide(BuildContext context) async {
    final sync = context.read<SyncCubit>();
    final texts = AppLocalizations.of(context);
    final retry = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(texts.rejectedChange),
        content: Text(texts.rejectedExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(texts.discard),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(texts.retry),
          ),
        ],
      ),
    );
    if (retry == null) return;
    await (retry ? sync.retryRejected() : sync.discardRejected());
  }
}
