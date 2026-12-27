import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/app/sol/sol_header.dart';
import 'package:mismetas/app/sol/sol_scene.dart';
import 'package:mismetas/app/text_size.dart';
import 'package:mismetas/features/goals/presentation/trash_cubit.dart';

class TrashPage extends StatelessWidget {
  const TrashPage({super.key});

  Future<void> _restore(BuildContext context, String id) async {
    final messenger = ScaffoldMessenger.of(context);
    final texts = AppLocalizations.of(context);
    final restored = await context.read<TrashCubit>().restore(id);
    messenger.showSnackBar(
      SnackBar(content: Text(restored ? texts.goalRestored : texts.notSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Scaffold(
      body: BlocBuilder<TrashCubit, TrashState>(
        builder: (context, state) => ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SolHeader(stage: 0, mood: SolMood.reading, height: 240),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: SceneTitle(texts.trash),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: switch (state) {
                TrashLoading() => const SizedBox.shrink(),
                TrashEmpty() => Text(texts.trashEmpty, style: muted),
                TrashError() => Text(texts.loadFailed, style: muted),
                TrashReady() => Text(texts.trashExplanation, style: muted),
              },
            ),
            if (state case TrashReady(:final goals))
              for (final (goal, daysLeft) in goals)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: _DeletedGoal(
                    goal.details.text,
                    daysLeft: daysLeft,
                    onRestore: () => _restore(context, goal.id),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _DeletedGoal extends StatelessWidget {
  const _DeletedGoal(
    this.text, {
    required this.daysLeft,
    required this.onRestore,
  });

  final String text;
  final int daysLeft;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isLarge = isLargeText(context);
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: theme.textTheme.titleMedium),
        Text(
          texts.daysLeft(daysLeft),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
        child: Flex(
          direction: isLarge ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: isLarge
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.center,
          children: [
            if (isLarge) about else Expanded(child: about),
            const SizedBox(width: 10, height: 10),
            TextButton(
              style: TextButton.styleFrom(
                backgroundColor: theme.colorScheme.primaryContainer,
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: onRestore,
              child: Text(texts.restore),
            ),
          ],
        ),
      ),
    );
  }
}
